class_name BotSim
extends RefCounted
## Chạy một lượt bằng bot, không hình (docs/07 §9.3) và gom số liệu cho báo cáo mô phỏng (`tools/mo_phong.gd`, test).
## Chỉ đọc sự kiện World trả về; không đo thời gian thật (việc của công cụ gọi).
##
##   var r := BotSim.run(BotSim.make_header({"seed": 7}), "trung_binh", World.steps(20 * 60))
##   r["ket_qua"]  # "thang" | "thua" | "bo" | "het_gio" (chạm `max_steps`) | "ket" (kẹt một phòng quá `room_cap_s`) | "loi"
##
## Khóa báo cáo (tiếng Việt không dấu, ghi thẳng ra JSON): seed, bot, ket_qua, phong (phòng cuối), buoc, giay, trung (số lần trúng),
## mat_mau, ne ("Né!"), ha_quai, don (đòn chính), hoa_rong, ky_nang [id...], the_hoi (số lần chọn thẻ Hồi), doi_the, nguyen_nhan
## (nguồn đòn của lần chết cuối chưa được hồi sinh — rỗng nếu còn sống/đã hồi sinh), hoi_sinh (số lần hồi sinh), chet_vi [nguồn mỗi lần
## chết, kể cả lần đã hồi sinh], phong_giay [[phòng, giây tới lúc sạch]...], mau_cuoi, loi [...]; có `ghi = true` thì thêm `ban_ghi`
## (bản phát lại định dạng 07 §7, khóa `tao_boi` = {cong_cu: "BotInput", bot, seed, giay}).

## Phòng không sạch sau ngần này giây → coi là kẹt (bot không tới được quái / cửa) và dừng lượt.
const DEFAULT_ROOM_CAP_S := 180.0


## Tiêu đề lượt từ tùy chọn: seed (int), chuong, do_kho, vu_khi, cap_vu_khi, bat_tu (bool), ho_so (Dictionary ghép vào ho_so).
static func make_header(opts: Dictionary = {}) -> Dictionary:
	var st := RunState.new()
	st.seed_value = int(opts.get("seed", 1))
	st.chapter = int(opts.get("chuong", 1))
	st.difficulty = str(opts.get("do_kho", "thuong"))
	st.weapon_id = str(opts.get("vu_khi", "lao_dong"))
	var pf: Variant = opts.get("ho_so", null)
	if pf is Dictionary:
		st.profile.merge((pf as Dictionary).duplicate(true), true)
	if opts.has("cap_vu_khi"):
		var vk: Dictionary = (st.profile.get("vu_khi", {}) as Dictionary).duplicate()
		vk[st.weapon_id] = int(opts["cap_vu_khi"])
		st.profile["vu_khi"] = vk
	if bool(opts.get("bat_tu", false)):
		st.debug = {"bat_tu": true}
	return st.to_header()


## Phần hồ sơ ảnh hưởng luật (mat_trong, vu_khi, ky_nang_mo — như Profile.run_profile()) từ file hồ sơ JSON (tests/ho_so/*.json,
## user://ho_so.json); khóa ở gốc hoặc dưới "ho_so". Rỗng nếu không đọc được / không có khóa nào.
static func load_profile(path: String) -> Dictionary:
	var v: Variant = RulesData.read_json(path)
	if not (v is Dictionary):
		return {}
	var d: Dictionary = v
	if d.has("ho_so") and d["ho_so"] is Dictionary:
		d = d["ho_so"]
	var out := {}
	for k: String in ["mat_trong", "vu_khi", "ky_nang_mo"]:
		if d.has(k):
			out[k] = d[k]
	return out


## Chạy một lượt từ `header` bằng bot mức `level`, tối đa `max_steps` bước mô phỏng.
## `revive`: chính sách Hồi sinh? ("no" / "ad" / "gem"); `record`: kèm bản ghi phát lại; `room_cap_s`: giới hạn kẹt mỗi phòng.
static func run(header: Dictionary, level: String, max_steps: int, revive: String = "no", record: bool = false,
		room_cap_s: float = DEFAULT_ROOM_CAP_S, rules: RulesData = null) -> Dictionary:
	var w := World.new()
	w.start(header, rules)
	var bot := BotInput.for_world(w, level)
	bot.brain.profile.revive = revive
	var rec: RunRecorder = null
	if record:
		rec = RunRecorder.new()
		rec.begin(header)
	var r := {
		"seed": str(w.state.seed_value), "bot": bot.brain.profile.name, "ket_qua": "", "phong": 1, "buoc": 0, "giay": 0.0,
		"trung": 0, "mat_mau": 0, "ne": 0, "ha_quai": 0, "don": 0, "hoa_rong": 0, "ky_nang": [], "the_hoi": 0, "doi_the": 0,
		"nguyen_nhan": "", "hoi_sinh": 0, "chet_vi": [], "phong_giay": [], "mau_cuoi": 0, "loi": [],
	}
	var ctx := {"room_start": 0, "room": 1}
	_absorb(r, ctx, w.take_events(), w)
	var room_cap := World.steps(room_cap_s)
	var n := 0
	for _guard in max_steps * 2 + 10000:
		if w.is_over():
			r["ket_qua"] = w.result
			break
		if n >= max_steps:
			r["ket_qua"] = "het_gio"
			break
		if w.is_awaiting():
			var d := bot.poll_decision(w)
			var heal_pick := d != null and d.kind == RunDecision.CARD and w.awaiting_options is PackedStringArray \
				and int(d.value) >= 0 and int(d.value) < (w.awaiting_options as PackedStringArray).size() \
				and (w.awaiting_options as PackedStringArray)[int(d.value)] == Skills.HEAL_CARD
			if d == null or not w.apply_decision(d):
				(r["loi"] as Array).append("quyết định bị từ chối ở bước %d (%s): %s" % [w.step_index, w.awaiting_kind,
					w.last_error if d != null else "bot trả null"])
				r["ket_qua"] = "loi"
				break
			if heal_pick:
				r["the_hoi"] = int(r["the_hoi"]) + 1
			if rec != null:
				rec.record_decision(d)
			_absorb(r, ctx, w.take_events(), w)
			continue
		if room_cap > 0 and w.step_index - int(ctx["room_start"]) > room_cap:
			r["ket_qua"] = "ket"
			(r["loi"] as Array).append("kẹt ở phòng %d (%s) quá %d s" % [w.state.room_index, w.room.map_id, int(room_cap_s)])
			break
		var f := bot.next_frame(w)
		if rec != null:
			rec.record_input(w.step_index, f)
		_absorb(r, ctx, w.step(f), w)
		n += 1
	if r["ket_qua"] == "":
		r["ket_qua"] = "loi"
		(r["loi"] as Array).append("vượt vòng lặp bảo vệ")
	r["phong"] = w.state.room_index
	r["buoc"] = w.step_index
	r["giay"] = float(w.step_index) * World.DT
	r["mau_cuoi"] = w.player.hp
	r["ky_nang_cuoi"] = w.skills.to_dict()
	if rec != null:
		var data := rec.finish(w)
		data["tao_boi"] = {"cong_cu": "BotInput", "bot": bot.brain.profile.name, "seed": str(w.state.seed_value),
			"giay": float(max_steps) * World.DT, "hoi_sinh": revive}
		r["ban_ghi"] = data
	r["bam_cuoi"] = w.state_hash() if rec == null else str((r["ban_ghi"] as Dictionary)["bam_cuoi"])
	return r


static func _absorb(r: Dictionary, ctx: Dictionary, events: Array[Dictionary], w: World) -> void:
	for e in events:
		match str(e["type"]):
			Events.ROOM_STARTED:
				ctx["room_start"] = w.step_index
				ctx["room"] = int(e["room"])
			Events.ROOM_CLEARED:
				(r["phong_giay"] as Array).append([int(e["room"]), snappedf(float(w.step_index - int(ctx["room_start"])) * World.DT, 0.01)])
			Events.PLAYER_HIT:
				r["trung"] = int(r["trung"]) + 1
				r["mat_mau"] = int(r["mat_mau"]) + int(e["amount"])
			Events.PLAYER_DIED:
				r["nguyen_nhan"] = str(e["source"])
				(r["chet_vi"] as Array).append(str(e["source"]))
			Events.PLAYER_REVIVED:
				r["nguyen_nhan"] = ""
				r["hoi_sinh"] = int(r["hoi_sinh"]) + 1
			Events.NEAR_MISS:
				r["ne"] = int(r["ne"]) + 1
			Events.ENEMY_KILLED:
				r["ha_quai"] = int(r["ha_quai"]) + 1
			Events.ATTACK_FIRED:
				r["don"] = int(r["don"]) + 1
			Events.DRAGON_STARTED:
				r["hoa_rong"] = int(r["hoa_rong"]) + 1
			Events.SKILL_TAKEN:
				(r["ky_nang"] as Array).append(str(e["id"]))
			Events.DECISION_APPLIED:
				if str(e["kind"]) == RunDecision.REROLL:
					r["doi_the"] = int(r["doi_the"]) + 1
