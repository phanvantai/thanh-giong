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
## 19/10 thêm: phong_so_do [{phong, so_do, loai, giay (tới lúc sạch; −1 nếu chưa sạch), mat_mau, chet}] (02 §13 / THIET_KE_MAN §7.3: số liệu
## theo sơ đồ), quai_gap (số quái thường đã hoạt động), quai_ket (số quái đó từng KẸT), giay_ket (tổng giây kẹt) — xem `_sample_stuck`;
## vò dầu rái (THIET_KE_MAN §3.4): vo_dau_no (số lần nổ), vo_dau_ta_no / vo_dau_quai_no (đòn làm vỡ của đạn ta / đạn quái),
## vo_dau_trung_quai (tổng lượt quái trúng nổ), vo_dau_no_cum (lần nổ trúng ≥ 2 quái), vo_dau_trung_ta (số lần nổ trúng người chơi).
## M2 (20/10) thêm: ky_nang_den_11 / ky_nang_den_20 {id: chồng} (build lúc vào phòng 11 / 20 — theo kỹ năng / Song Kỹ của tỉ lệ thắng chương),
## song_ky [id Song Kỹ đã lấy], cho_mua [id món đã mua ở Chợ], sat_nung {nhat, nem, trung} (Khối Sắt Nung Ngư Tinh: nhặt / ném / trúng miệng);
## mỗi trận trùm thêm pha_cuoi (pha cao nhất đã tới), sat_nung_trung (số lần ném trúng trong trận), pha_giap (Mộc Tinh: số lần đủ 4 trống, 29/10),
## hinh_rong (Giao Long: số lần lấy Hình Rồng ở chum mực, bản 1.1), tre_nga (Yêu Khói Binh: số lần nhổ Tre Ngà ở bụi tre, bản 1.2 —
## docs/11 §6 "Tre Ngà trung vị ≥ 3 lần / trận").

## Quái kẹt (THIET_KE_MAN §7.3): lấy mẫu vị trí mỗi STUCK_SAMPLE bước; quái coi là kẹt khi trong STUCK_WINDOW_S giây gần nhất dời
## < STUCK_MOVE_PX, không bị Choáng/Trói, cách người chơi xa hơn thân + 24 px, và không phải "quái bắn đang có đường bắn" (đứng bắn là cố ý).
const STUCK_SAMPLE := 30
const STUCK_WINDOW_S := 3.0
const STUCK_MOVE_PX := 6.0

## Phòng không sạch sau ngần này giây → coi là kẹt (bot không tới được quái / cửa) và dừng lượt.
const DEFAULT_ROOM_CAP_S := 180.0
## Phòng trùm phụ / trùm được gấp ngần này lần (Ngư Tinh 7.500 máu: trận dài 90–150 s là đúng thiết kế, bot chậm có thể quá 180 s).
const BOSS_ROOM_CAP_MULT := 3


## Tiêu đề lượt từ tùy chọn: seed (int), chuong, do_kho, vu_khi, cap_vu_khi, bat_tu (bool), ho_so (Dictionary ghép vào ho_so),
## M1: phong_dau (int, bắt đầu ở phòng N), ky_nang (mảng id, lặp = chồng), than_khi (mảng id), long_khi (số) — cờ kiểm thử `go_loi`
## (API.md §6), dùng cho "Luyện trùm" bằng bot (mo_phong.gd --luyen-trum).
static func make_header(opts: Dictionary = {}) -> Dictionary:
	var st := RunState.new()
	st.seed_value = int(opts.get("seed", 1))
	st.chapter = int(opts.get("chuong", 5))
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
	var h := st.to_header()
	if opts.has("nhan_vat") and str(opts["nhan_vat"]) != "":
		# Ép nhân vật (--nhan-vat, bản 1.2): ghi rõ cả "lac_long_quan" để World không suy lại từ chương (vd. Long Quân ở chương 5).
		h["nhan_vat"] = str(opts["nhan_vat"])
	return h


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
		"phong_so_do": [], "quai_gap": 0, "quai_ket": 0, "giay_ket": 0.0,
		"vo_dau_no": 0, "vo_dau_ta_no": 0, "vo_dau_quai_no": 0, "vo_dau_trung_quai": 0, "vo_dau_trung_ta": 0, "vo_dau_no_cum": 0,
		"ky_nang_den_11": {}, "ky_nang_den_20": {}, "song_ky": [], "cho_mua": [], "sat_nung": {"nhat": 0, "nem": 0, "trung": 0},
		"vo_so_den_11": -1,
	}
	var ctx := {"room_start": 0, "room": w.state.room_index, "boss": {}, "map": {}, "stuck": {}}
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
		var cap_now := room_cap * BOSS_ROOM_CAP_MULT if w.room != null and w.room.is_boss_room() else room_cap
		if room_cap > 0 and w.step_index - int(ctx["room_start"]) > cap_now:
			r["ket_qua"] = "ket"
			var left: PackedStringArray = []   # 29/10: quái còn sống + chỗ người chơi, để chẩn đoán phòng kẹt
			for e in w.enemies:
				if e.alive:
					left.append("%s@%d,%d(%d)" % [e.kind, int(e.pos.x), int(e.pos.y), int(e.hp)])
			(r["loi"] as Array).append("kẹt ở phòng %d (%s) quá %d s — người chơi @%d,%d, còn: %s" % [w.state.room_index, w.room.map_id,
				int(float(cap_now) * World.DT), int(w.player.pos.x), int(w.player.pos.y), ", ".join(left)])
			break
		var f := bot.next_frame(w)
		if rec != null:
			rec.record_input(w.step_index, f)
		_absorb(r, ctx, w.step(f), w)
		if w.step_index % STUCK_SAMPLE == 0:
			_sample_stuck(r, ctx, w)
		n += 1
	if r["ket_qua"] == "":
		r["ket_qua"] = "loi"
		(r["loi"] as Array).append("vượt vòng lặp bảo vệ")
	_close_boss(r, ctx, w, false)
	_close_map(r, ctx)
	r["giay_ket"] = snappedf(float(r["giay_ket"]), 0.1)
	r["phong"] = w.state.room_index
	r["buoc"] = w.step_index
	r["giay"] = float(w.step_index) * World.DT
	r["mau_cuoi"] = w.player.hp
	r["vo_so_cuoi"] = w.state.shells   # vỏ sò mang về (màn Kết quả cộng đúng số này vào hồ sơ) — chuỗi lượt (ChuoiLuot)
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
				_close_map(r, ctx)
				ctx["room_start"] = w.step_index
				ctx["room"] = int(e["room"])
				_open_map(r, ctx, w, str(e.get("map_id", "")), str(e.get("room_type", "")))
				if w != null:
					match int(e["room"]):
						10:
							r["ky_nang_den_10"] = w.skills.to_dict()
						11:
							r["ky_nang_den_11"] = w.skills.to_dict()
							r["vo_so_den_11"] = w.state.shells
						20:
							r["ky_nang_den_20"] = w.skills.to_dict()
			Events.ROOM_CLEARED:
				(r["phong_giay"] as Array).append([int(e["room"]), snappedf(float(w.step_index - int(ctx["room_start"])) * World.DT, 0.01)])
				var mc: Dictionary = ctx.get("map", {})
				if not mc.is_empty() and float(mc["giay"]) < 0.0:
					mc["giay"] = snappedf(float(w.step_index - int(ctx["room_start"])) * World.DT, 0.01)
			Events.BOSS_APPEARED:
				ctx["boss"] = {"phong": int(ctx.get("room", 0)), "kind": str(e.get("kind", "")), "phu": bool(e.get("sub_boss", false)),
					"uid": int(e.get("uid", 0)), "start": w.step_index if w != null else 0, "dealt": 0, "trung": 0, "mat_mau": 0, "hoa_rong": 0,
					"pha": 1, "sat_nung": 0, "pha_giap": 0, "hinh_rong": 0, "tre_nga": 0}
			Events.PHASE_CHANGED:
				var bp: Dictionary = ctx.get("boss", {})
				if not bp.is_empty() and int(e.get("uid", 0)) == int(bp["uid"]):
					bp["pha"] = maxi(int(bp["pha"]), int(e.get("phase", 1)))
			"iron_picked", "iron_thrown", "iron_hit":
				var key: String = {"iron_picked": "nhat", "iron_thrown": "nem", "iron_hit": "trung"}[str(e["type"])]
				var sn: Dictionary = r["sat_nung"]
				sn[key] = int(sn[key]) + 1
				if key == "trung":
					var bi: Dictionary = ctx.get("boss", {})
					if not bi.is_empty():
						bi["sat_nung"] = int(bi["sat_nung"]) + 1
			Events.ENEMY_ACTION:
				# Mộc Tinh (03 §5.3, 02 §13 "phá giáp trung vị ≥ 3 lần/trận"): đủ 4 trống → `pha_giap`.
				if str(e.get("action", "")) == "pha_giap":
					var bg: Dictionary = ctx.get("boss", {})
					if not bg.is_empty() and int(e.get("uid", 0)) == int(bg["uid"]):
						bg["pha_giap"] = int(bg["pha_giap"]) + 1
			Events.HINH_RONG_TAKEN:
				# Giao Long (docs/10 §5, §10 tiêu chí 4 "Hình Rồng trung vị ≥ 3 lần / trận"): chạm chum mực sáng → Hình Rồng.
				var bh: Dictionary = ctx.get("boss", {})
				if not bh.is_empty() and int(e.get("uid", 0)) == int(bh["uid"]):
					bh["hinh_rong"] = int(bh["hinh_rong"]) + 1
			Events.TRE_NGA_TAKEN:
				# Yêu Khói Binh (docs/11 §2 #9, §6 "Tre Ngà trung vị ≥ 3 lần / trận"): tới bụi tre đang sáng → Tre Ngà.
				var bt: Dictionary = ctx.get("boss", {})
				if not bt.is_empty() and int(e.get("uid", 0)) == int(bt["uid"]):
					bt["tre_nga"] = int(bt["tre_nga"]) + 1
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
				var mh: Dictionary = ctx.get("map", {})
				if not mh.is_empty():
					mh["mat_mau"] = int(mh["mat_mau"]) + int(e["amount"])
				var by := _hit_key(e)
				var tb: Dictionary = r["trung_boi"]
				tb[by] = int(tb.get(by, 0)) + 1
				var b: Dictionary = ctx.get("boss", {})
				if not b.is_empty():
					b["trung"] = int(b["trung"]) + 1
					b["mat_mau"] = int(b["mat_mau"]) + int(e["amount"])
				ctx["last_hit"] = by
			Events.PLAYER_DIED:
				var md: Dictionary = ctx.get("map", {})
				if not md.is_empty():
					md["chet"] = true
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
			Events.PROP_HIT:
				if str(e.get("kind", "")) == "vo_dau" and int(e.get("hp", 1)) <= 0:
					var vk := "vo_dau_ta_no" if str(e.get("side", "")) == "player" else "vo_dau_quai_no"
					r[vk] = int(r.get(vk, 0)) + 1
			Events.PROP_EXPLODED:
				r["vo_dau_no"] = int(r.get("vo_dau_no", 0)) + 1
				r["vo_dau_trung_quai"] = int(r.get("vo_dau_trung_quai", 0)) + int(e.get("hits", 0))
				if int(e.get("hits", 0)) >= 2:
					r["vo_dau_no_cum"] = int(r.get("vo_dau_no_cum", 0)) + 1
				if bool(e.get("hit_player", false)):
					r["vo_dau_trung_ta"] = int(r.get("vo_dau_trung_ta", 0)) + 1
			Events.SKILL_TAKEN:
				(r["ky_nang"] as Array).append(str(e["id"]))
				if str(e.get("tier", "")) == Skills.THAN:
					(r["song_ky"] as Array).append(str(e["id"]))
			Events.DECISION_APPLIED:
				if str(e["kind"]) == RunDecision.REROLL:
					r["doi_the"] = int(r["doi_the"]) + 1
				elif str(e["kind"]) == RunDecision.MARKET and not str(e.get("value", "")) in ["leave", "roi"]:
					(r["cho_mua"] as Array).append(str(e.get("value", "")))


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
		"mat_mau": b["mat_mau"], "hoa_rong": b["hoa_rong"], "pha_cuoi": int(b.get("pha", 1)), "sat_nung_trung": int(b.get("sat_nung", 0)),
		"pha_giap": int(b.get("pha_giap", 0)), "hinh_rong": int(b.get("hinh_rong", 0)),
		"tre_nga": int(b.get("tre_nga", 0))})
	ctx["boss"] = {}


## Mở bản ghi theo sơ đồ cho phòng vừa vào (id/loại lấy từ sự kiện room_started, thiếu thì đọc `w.room`).
static func _open_map(_r: Dictionary, ctx: Dictionary, w: World, map_id: String = "", room_type: String = "") -> void:
	if w == null or w.room == null:
		return
	# ngan_sach = B(r) của phòng (02 §8): phòng 1 luôn chỉ 5 điểm quái nên so sơ đồ theo "giây mỗi điểm ngân sách", không theo giây thô.
	ctx["map"] = {"phong": w.state.room_index, "so_do": map_id if map_id != "" else w.room.map_id,
		"loai": room_type if room_type != "" else w.room.room_type, "giay": -1.0, "mat_mau": 0, "chet": false,
		"ngan_sach": Spawner.budget(w.rules, w.state.room_index)}
	ctx["stuck"] = {}


static func _close_map(r: Dictionary, ctx: Dictionary) -> void:
	var m: Dictionary = ctx.get("map", {})
	if m.is_empty():
		return
	(r["phong_so_do"] as Array).append(m)
	ctx["map"] = {}


## Lấy mẫu vị trí quái thường đang hoạt động (không trùm) để đếm quái kẹt — chỉ đọc World.
static func _sample_stuck(r: Dictionary, ctx: Dictionary, w: World) -> void:
	if w.room == null or w.room.cleared or w.player.state == Player.State.DEAD:
		return
	var st: Dictionary = ctx["stuck"]
	var win := maxi(2, roundi(STUCK_WINDOW_S * float(World.STEPS_PER_SECOND) / float(STUCK_SAMPLE)))
	var pp := w.player.pos
	for e in w.enemies:
		if not e.is_active() or e.boss or e.speed <= 0.0:
			continue
		if not st.has(e.uid):
			st[e.uid] = {"hist": PackedVector2Array(), "ket": false}
			r["quai_gap"] = int(r["quai_gap"]) + 1
		var rec: Dictionary = st[e.uid]
		if e.is_stunned() or e.is_rooted():
			rec["hist"] = PackedVector2Array()
			continue
		var hist: PackedVector2Array = rec["hist"]
		hist.append(e.pos)
		if hist.size() > win + 1:
			hist.remove_at(0)
		rec["hist"] = hist
		if hist.size() <= win:
			continue
		var moved := 0.0
		for q in hist:
			moved = maxf(moved, q.distance_to(hist[0]))
		if moved >= STUCK_MOVE_PX or pp.distance_to(e.pos) <= e.radius + 24.0:
			continue
		if e.bullet_damage > 0.0 and w.grid.line_of_sight(e.pos, pp):
			continue   # quái bắn đứng bắn khi có đường bắn là cố ý, không phải kẹt
		r["giay_ket"] = float(r["giay_ket"]) + float(STUCK_SAMPLE) * World.DT
		if not bool(rec["ket"]):
			rec["ket"] = true
			r["quai_ket"] = int(r["quai_ket"]) + 1
