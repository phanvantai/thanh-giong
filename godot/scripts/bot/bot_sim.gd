class_name BotSim
extends RefCounted
## Chạy một lượt bằng bot, không hình (docs/07 §9.3) và gom số liệu cho báo cáo mô phỏng (`tools/mo_phong.gd`, test).
## Chỉ đọc sự kiện World trả về; không đo thời gian thật (việc của công cụ gọi).
##
##   var r := BotSim.run(BotSim.make_header({"seed": 7}), "trung_binh", World.steps(20 * 60))
##   r["ket_qua"]  # "thang" | "thua" | "bo" | "het_gio" (chạm `max_steps`) | "dung" (tới `stop_room`) | "ket" (kẹt một phòng quá `room_cap_s`) | "loi"
##
## Khóa báo cáo (tiếng Việt không dấu, ghi thẳng ra JSON): seed, bot, ket_qua, phong (phòng cuối), buoc, giay, trung (số lần trúng),
## mat_mau, ne ("Né!"), ha_quai, don (đòn chính), hoa_rong, ky_nang [id...], the_hoi (số lần chọn thẻ Hồi), doi_the, nguyen_nhan
## (nguồn đòn của lần chết cuối chưa được hồi sinh — rỗng nếu còn sống/đã hồi sinh), hoi_sinh (số lần hồi sinh), chet_vi [nguồn mỗi lần
## chết, kể cả lần đã hồi sinh], phong_giay [[phòng, giây tới lúc sạch]...], mau_cuoi, loi [...]; có `ghi = true` thì thêm `ban_ghi`
## (bản phát lại định dạng 07 §7, khóa `tao_boi` = {cong_cu: "BotInput", bot, seed, giay}).
## M1 thêm: qua_10 (bool: đã ra khỏi phòng 10 / thắng), ky_nang_den_10 {id: chồng} (build lúc vào phòng 10 — hoặc lúc chết nếu chết trước),
## than_khi [id...], mat_mau_phong {"phòng": máu mất}, trung_boi {"<quái>:<đòn>": số lần trúng}, chet_boi ("<quái>:<đòn>" lần chết cuối),
## trum [{phong, kind, phu, giay (từ lúc hiện tới khi hạ / chết), dealt (máu trùm thật mất), dps, thang, trung, mat_mau, hoa_rong}].

## Phòng không sạch sau ngần này giây → coi là kẹt (bot không tới được quái / cửa) và dừng lượt.
const DEFAULT_ROOM_CAP_S := 180.0


## Tiêu đề lượt từ tùy chọn: seed (int), chuong, do_kho, vu_khi, cap_vu_khi, bat_tu (bool), ho_so (Dictionary ghép vào ho_so),
## M1: phong_dau (int, bắt đầu ở phòng N), ky_nang (mảng id, lặp = chồng), than_khi (mảng id), long_khi (số) — cờ kiểm thử `go_loi`
## (API.md §6), dùng cho "Luyện trùm" bằng bot (mo_phong.gd --luyen-trum).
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
	var dbg := {}
	if bool(opts.get("bat_tu", false)):
		dbg["bat_tu"] = true
	for k: String in ["phong_dau", "ky_nang", "than_khi", "long_khi"]:
		if opts.has(k):
			dbg[k] = opts[k]
	if not dbg.is_empty():
		st.debug = dbg
	return st.to_header()


## Build ngẫu nhiên như khi tới một phòng sau `picks` lần chọn thẻ (02 §9 "Luyện trùm": rút theo `trong_so_bot`): mỗi lần rút 3 thẻ
## bằng luật thật (`Skills.draw_offer`, bể theo `unlocked`) rồi chọn theo `trong_so_bot` × (1 + 0,2 × số chồng cùng hành). RNG riêng
## suy từ `seed_v` (không đụng RNG của lượt). Trả mảng id (lặp = chồng) cho `go_loi.ky_nang`.
static func random_build(rules: RulesData, seed_v: int, picks: int, unlocked: Array = []) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = RngStreams.derive_seed(seed_v, 0xB11D)
	var owned := {}
	var out: Array = []
	for _i in picks:
		var offer := Skills.draw_offer(rules, owned, unlocked, rng, 3)
		var weights := PackedFloat32Array()
		var total := 0.0
		for id in offer:
			var w := 0.0
			if id != Skills.HEAL_CARD:
				var row: Dictionary = rules.skills.get(id, {})
				w = maxf(0.0, float(row.get("trong_so_bot", 10)))
				var same := 0
				for k: String in owned:
					if Skills.element_of(rules, k) == Skills.element_of(rules, id) and Skills.element_of(rules, id) != "trung_tinh":
						same += int(owned[k])
				w *= 1.0 + 0.2 * float(mini(same, 3))
			weights.append(w)
			total += w
		if total <= 0.0:
			continue
		var roll := rng.randf() * total
		var acc := 0.0
		for i in offer.size():
			acc += weights[i]
			if roll < acc:
				owned[offer[i]] = int(owned.get(offer[i], 0)) + 1
				out.append(offer[i])
				break
	return out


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
## `revive`: chính sách Hồi sinh? ("no" / "ad" / "gem"); `record`: kèm bản ghi phát lại; `room_cap_s`: giới hạn kẹt mỗi phòng;
## `stop_room` > 0: dừng (ket_qua "dung") ngay khi vào phòng này (M1: 11 — nội dung M1 hết ở phòng 10).
static func run(header: Dictionary, level: String, max_steps: int, revive: String = "no", record: bool = false,
		room_cap_s: float = DEFAULT_ROOM_CAP_S, rules: RulesData = null, stop_room: int = 0) -> Dictionary:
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
		"qua_10": false, "ky_nang_den_10": {}, "than_khi": [], "mat_mau_phong": {}, "trung_boi": {}, "chet_boi": "", "trum": [],
	}
	var ctx := {"room_start": 0, "room": w.state.room_index, "boss": {}}
	if w.state.room_index >= 10:
		r["ky_nang_den_10"] = w.skills.to_dict()
	_absorb(r, ctx, w.take_events(), w)
	var room_cap := World.steps(room_cap_s)
	var n := 0
	for _guard in max_steps * 2 + 10000:
		if w.is_over():
			r["ket_qua"] = w.result
			break
		if stop_room > 0 and w.state.room_index >= stop_room:
			r["ket_qua"] = "dung"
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
	_close_boss(r, ctx, w, false)
	r["phong"] = w.state.room_index
	r["buoc"] = w.step_index
	r["giay"] = float(w.step_index) * World.DT
	r["mau_cuoi"] = w.player.hp
	r["ky_nang_cuoi"] = w.skills.to_dict()
	r["than_khi"] = w.state.relics.duplicate()
	r["qua_10"] = w.state.room_index > 10 or str(r["ket_qua"]) == "thang"
	if not bool(r["qua_10"]) and w.state.room_index < 10:
		r["ky_nang_den_10"] = w.skills.to_dict()   # chết trước phòng 10: build lúc chết
	if rec != null:
		var data := rec.finish(w)
		data["tao_boi"] = {"cong_cu": "BotInput", "bot": bot.brain.profile.name, "seed": str(w.state.seed_value),
			"giay": float(max_steps) * World.DT, "hoi_sinh": revive}
		if stop_room > 0:
			data["tao_boi"]["dung_phong"] = stop_room
		r["ban_ghi"] = data
	r["bam_cuoi"] = w.state_hash() if rec == null else str((r["ban_ghi"] as Dictionary)["bam_cuoi"])
	return r


static func _absorb(r: Dictionary, ctx: Dictionary, events: Array[Dictionary], w: World) -> void:
	for e in events:
		match str(e["type"]):
			Events.ROOM_STARTED:
				_close_boss(r, ctx, w, false)
				ctx["room_start"] = w.step_index
				ctx["room"] = int(e["room"])
				if int(e["room"]) == 10 and w != null:
					r["ky_nang_den_10"] = w.skills.to_dict()
			Events.ROOM_CLEARED:
				(r["phong_giay"] as Array).append([int(e["room"]), snappedf(float(w.step_index - int(ctx["room_start"])) * World.DT, 0.01)])
			Events.BOSS_APPEARED:
				ctx["boss"] = {"phong": int(ctx.get("room", 0)), "kind": str(e.get("kind", "")), "phu": bool(e.get("sub_boss", false)),
					"uid": int(e.get("uid", 0)), "start": w.step_index if w != null else 0, "dealt": 0, "trung": 0, "mat_mau": 0, "hoa_rong": 0}
			Events.BOSS_DEFEATED:
				var b: Dictionary = ctx.get("boss", {})
				if not b.is_empty() and int(e.get("uid", 0)) == int(b["uid"]):
					_close_boss(r, ctx, w, true)
			Events.ENEMY_HIT:
				var b: Dictionary = ctx.get("boss", {})
				if not b.is_empty() and int(e.get("uid", 0)) == int(b["uid"]):
					b["dealt"] = int(b["dealt"]) + int(e.get("dealt", e.get("amount", 0)))
			Events.PLAYER_HIT:
				r["trung"] = int(r["trung"]) + 1
				r["mat_mau"] = int(r["mat_mau"]) + int(e["amount"])
				var room_key := str(ctx.get("room", 0))
				var mp: Dictionary = r["mat_mau_phong"]
				mp[room_key] = int(mp.get(room_key, 0)) + int(e["amount"])
				var by := _hit_key(e)
				var tb: Dictionary = r["trung_boi"]
				tb[by] = int(tb.get(by, 0)) + 1
				var b: Dictionary = ctx.get("boss", {})
				if not b.is_empty():
					b["trung"] = int(b["trung"]) + 1
					b["mat_mau"] = int(b["mat_mau"]) + int(e["amount"])
				ctx["last_hit"] = by
			Events.PLAYER_DIED:
				r["nguyen_nhan"] = str(e["source"])
				r["chet_boi"] = str(ctx.get("last_hit", e["source"]))
				(r["chet_vi"] as Array).append(str(e["source"]))
			Events.PLAYER_REVIVED:
				r["nguyen_nhan"] = ""
				r["chet_boi"] = ""
				r["hoi_sinh"] = int(r["hoi_sinh"]) + 1
			Events.NEAR_MISS:
				r["ne"] = int(r["ne"]) + 1
			Events.ENEMY_KILLED:
				r["ha_quai"] = int(r["ha_quai"]) + 1
			Events.ATTACK_FIRED:
				r["don"] = int(r["don"]) + 1
			Events.DRAGON_STARTED:
				r["hoa_rong"] = int(r["hoa_rong"]) + 1
				var b: Dictionary = ctx.get("boss", {})
				if not b.is_empty():
					b["hoa_rong"] = int(b["hoa_rong"]) + 1
			Events.SKILL_TAKEN:
				(r["ky_nang"] as Array).append(str(e["id"]))
			Events.DECISION_APPLIED:
				if str(e["kind"]) == RunDecision.REROLL:
					r["doi_the"] = int(r["doi_the"]) + 1


## "<quái>:<đòn>" của một lần trúng (gai: "gai"; không rõ quái: nguồn).
static func _hit_key(e: Dictionary) -> String:
	var kind := str(e.get("owner_kind", ""))
	var atk := str(e.get("attack", ""))
	var src := str(e.get("source", ""))
	if kind == "":
		return src
	return "%s:%s" % [kind, atk if atk != "" else src]


## Chốt số liệu trận trùm đang mở (hạ được / chết / rời phòng / hết lượt).
static func _close_boss(r: Dictionary, ctx: Dictionary, w: World, won: bool) -> void:
	var b: Dictionary = ctx.get("boss", {})
	if b.is_empty():
		return
	var secs := float((w.step_index if w != null else int(b["start"])) - int(b["start"])) * World.DT
	(r["trum"] as Array).append({"phong": b["phong"], "kind": b["kind"], "phu": b["phu"], "giay": snappedf(secs, 0.01),
		"dealt": int(b["dealt"]), "dps": snappedf(float(b["dealt"]) / maxf(0.01, secs), 0.01), "thang": won, "trung": b["trung"],
		"mat_mau": b["mat_mau"], "hoa_rong": b["hoa_rong"]})
	ctx["boss"] = {}
