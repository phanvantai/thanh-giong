extends RefCounted
## Test chương 3 "Rừng Thiêng" — story 006 phần A (docs/03 §2.3, §5, §5.1; docs/02 §5, §6, §14; THIET_KE_MAN §4.1, §4.4; docs/07 §6):
## 5 quái chương 3 + Mầm Gỗ (Nấm Độc `ban_toa` + mây độc khi chết, Rễ Quỷ `don_tho` chui_dat, Ong Vò Vẽ `bay` vong_quanh theo bầy 5,
## Khỉ Ném Quả `nem_vong`, Mộc Nhân `lao` + `ban_toa` dậm đất), 12 sơ đồ c3_01–c3_12 + c3_phu + c3_tru (luật test_phong + lối ≥ 3 ô + điểm s
## đứng vừa Mộc Nhân hb 9 + rễ trồi không cắt phòng), chuong.json chương 3 (nhịp rút sơ đồ, giới thiệu quái, bể quái), cơ chế phòng chương 3
## (nấm phấn → mây độc, rễ trồi thành tường tạm, tổ ong mật hồi 5% máu, chiêng rừng `G`), vũ khí Long Châu (lái 180°/s, Chậm 15%/25%,
## cấp 5 nảy 2 lần ×0,8, khiên Yêu Binh không chặn, Xuyên Giáp +15%), và hàng vũ khí cầm tay theo vũ khí (WorldView.weapon_row).
## Số lấy từ dữ liệu (quai.json, vu_khi.json, chuong.json, vat_the.json); bảng tài liệu chép ở đây chỉ để đối chiếu với 03 §2.3.

const BT := preload("res://tests/test_ai_ban_thang.gd")
const QA := preload("res://tests/test_ai_quai.gd")
const TP := preload("res://tests/test_phong.gd")
const VT := preload("res://tests/test_core_vat_the.gd")
const VC2 := preload("res://tests/test_vat_the_c2.gd")
const C2 := preload("res://tests/test_chuong_2.gd")
const BH := preload("res://tests/test_bi_ha.gd")

const C3_MAPS: PackedStringArray = ["c3_01", "c3_02", "c3_03", "c3_04", "c3_05", "c3_06", "c3_07", "c3_08", "c3_09", "c3_10", "c3_11",
	"c3_12", "c3_phu", "c3_tru"]
## 03 §2.3: id → [hb, máu, chạm, đạn (null), tốc, giá (null = quái phụ), kiểu AI, bay].
## Máu 29/10 (story 006 AC4, luồng C): ×≈0,53 so với số đầu (90/120/25/100/300/60) — bot trung_binh giua_game 200 lượt: thắng chương 3 28,5% (bao-cao/2026-10-29-can-bang-c3-story006.md).
const BANG_C3: Dictionary = {
	"nam_doc": [6, 48, 10, 15, 0, 2, "ban_toa", false],
	"re_quy": [6, 64, 12, 14, 0, 3, "don_tho", false],
	"ong_vo_ve": [4, 13, 10, null, 80, 3, "bay", true],
	"khi_nem": [6, 52, 10, 22, 50, 2, "nem_vong", false],
	"moc_nhan": [8, 160, 18, 15, 22, 4, ["lao", "ban_toa"], false],   # hb 8 (03 §2.3 ghi 9 — quai.json _ghi_chu: hb 9 kẹt NavField)
	"mam_go": [5, 32, 15, null, 30, null, "lao", false],
}
## Điểm s đứng vừa thân 9 px (03 §2.3 gốc của Mộc Nhân — dữ liệu dùng 8, sơ đồ vẫn chừa chỗ cho 9).
const HB_MOC_NHAN := 9.0


func _rules() -> RulesData:
	return RulesData.get_default()


func _row(id: String) -> Dictionary:
	return _rules().enemies.get(id, {})


func _ps(id: String) -> Dictionary:
	return _row(id).get("tham_so_ai", {})


static func _hits(evs: Array[Dictionary], attack: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ev in evs:
		if ev["type"] == Events.PLAYER_HIT and str(ev.get("attack", "")) == attack:
			out.append(ev)
	return out


## Sân thử chương 3 (Props dựng theo theo_chuong.3) trên lưới `rows`; người chơi không tự bắn.
static func sandbox_c3(rows: Array) -> World:
	return VC2.sandbox_c2(rows, {"san": "co"}, 3)


# ---------------------------------------------------------------- dữ liệu

func test_quai_chuong_3_dung_bang(t: Object) -> bool:
	for id: String in BANG_C3:
		var exp: Array = BANG_C3[id]
		var row := _row(id)
		t.check(not row.is_empty(), "quai.json có %s" % id)
		if row.is_empty():
			continue
		t.eq(int(row["chuong"]), 3, "%s chương 3" % id)
		t.eq(int(row["hb"]), exp[0], "%s HB" % id)
		t.eq(int(row["mau"]), exp[1], "%s máu" % id)
		t.eq(int(row["cham"]), exp[2], "%s chạm" % id)
		t.check((row["dan"] == null) == (exp[3] == null) and (exp[3] == null or int(row["dan"]) == exp[3]), "%s đạn" % id)
		t.eq(int(row["toc"]), exp[4], "%s tốc" % id)
		t.check((row["gia"] == null) == (exp[5] == null) and (exp[5] == null or int(row["gia"]) == exp[5]), "%s giá" % id)
		t.eq(row["ai"], exp[6], "%s kiểu AI" % id)
		t.eq(bool(row["bay"]), exp[7], "%s bay" % id)
		var kinds: Array = row["ai"] if row["ai"] is Array else [row["ai"]]
		for k: Variant in kinds:
			t.check(EnemyAI.has_kind(str(k)), "%s có file AI %s" % [id, str(k)])
	t.eq(_row("ong_vo_ve").get("bay_dan"), [5.0, 5.0], "Ong theo bầy 5 (giá cho cả bầy)")
	t.check(bool(_row("ong_vo_ve").get("ngoai_tran", false)), "Ong không tính vào trần 12 quái (02 §5.7)")
	t.eq(int(_row("khi_nem").get("can_diem_h", 0)), 3, "Khỉ chỉ ở sơ đồ có ≥ 3 điểm h (07 §6)")
	var nd := _ps("nam_doc")
	t.near(float(nd["chu_ky"]), 3.0, 0.0001, "Nấm Độc mỗi 3 s")
	t.near(float(nd["bao_truoc"]), 0.5, 0.0001, "phồng 0,5 s")
	t.eq(int(nd["so_vien"]), 6, "6 bào tử")
	t.near(float(nd["toc_dan"]), 80.0, 0.0001, "80 px/s")
	t.near(float(nd["may_doc"]), 20.0, 0.0001, "mây độc 20 px")
	t.near(float(nd["may_doc_giay"]), 3.0, 0.0001, "mây 3 s")
	t.near(float(nd["may_doc_st"]), 8.0, 0.0001, "8 mỗi 0,5 s")
	var rq := _ps("re_quy")
	t.eq(str(rq["kieu"]), "chui_dat", "Rễ Quỷ chui đất")
	t.near(float(rq["chui"]), 1.0, 0.0001, "chui 1 s")
	t.near(float(rq["bao_truoc"]), 0.7, 0.0001, "vòng đỏ 0,7 s")
	t.near(float(rq["ban_kinh_troi"]), 12.0, 0.0001, "trồi 12 px")
	t.near(float(rq["st_troi"]), 25.0, 0.0001, "trồi 25")
	t.near(float(rq["tren_mat"]), 2.0, 0.0001, "trên mặt 2 s")
	t.near(float(rq["toc_dan"]), 90.0, 0.0001, "1 viên 90 px/s")
	var ov := _ps("ong_vo_ve")
	t.near(float(ov["ban_kinh_vong"]), 60.0, 0.0001, "vòng 60 px")
	t.near(float(ov["vong"]), 2.0, 0.0001, "vòng 2 s")
	t.near(float(ov["cach_lao"]), 0.3, 0.0001, "cách 0,3 s")
	t.near(float(ov["rung"]), 0.45, 0.0001, "nháy 0,45 s")
	t.near(float(ov["toc_lao"]), 120.0, 0.0001, "lao 120 px/s")
	var kn := _ps("khi_nem")
	t.near(float(kn["ban_kinh"]), 16.0, 0.0001, "vòng quả 16 px")
	t.near(float(kn["bao_truoc"]), 0.9, 0.0001, "báo 0,9 s")
	t.near(float(kn["chu_ky"]), 2.5, 0.0001, "mỗi 2,5 s")
	var mn := _ps("moc_nhan")
	t.near(float(mn["chu_ky"]), 4.0, 0.0001, "Mộc Nhân dậm mỗi 4 s")
	t.near(float(mn["vong_dam"]), 32.0, 0.0001, "vòng 32 px")
	t.near(float(mn["bao_truoc"]), 0.7, 0.0001, "vòng đỏ 0,7 s")
	t.near(float(mn["st_vong"]), 28.0, 0.0001, "dậm 28")
	t.eq(int(mn["so_vien"]), 12, "12 viên")
	t.near(float(mn["toc_dan"]), 70.0, 0.0001, "70 px/s")
	return true


## Neo khung (assets/khung_hinh.json của luồng mỹ thuật là nguồn; quai.json chép lại vì lõi không đọc assets/). Chưa có hình thì bỏ qua.
func test_quai_chuong_3_khop_khung_hinh(t: Object) -> bool:
	var sheet: Variant = RulesData.read_json("res://assets/khung_hinh.json")
	if not (sheet is Dictionary):
		return true
	for id: String in BANG_C3:
		var meta: Dictionary = (sheet as Dictionary).get("quai/c3_%s.png" % id, {})
		if meta.is_empty():
			continue
		var ps := _ps(id)
		t.eq(ps.get("tam"), meta.get("tam"), "%s tam khớp khung_hinh" % id)
		t.eq(ps.get("khung"), meta.get("khung"), "%s khung khớp khung_hinh" % id)
		if meta.has("neo_ban"):
			t.eq(ps.get("neo_ban"), meta.get("neo_ban"), "%s neo_ban khớp" % id)
	return true


## Luật đọc được (02 §5.1, docs/06 §2): đòn > 15 của quái thường báo ≥ 0,45 s; đạn ≤ 110 px/s; đạn quái mang lõi dành riêng (loai_dan 0 / 1).
func test_luat_doc_duoc_quai_chuong_3(t: Object) -> bool:
	t.check(float(_ps("re_quy")["st_troi"]) <= 15.0 or float(_ps("re_quy")["bao_truoc"]) >= 0.45, "Rễ Quỷ trồi 25 có vòng ≥ 0,45 s")
	t.check(float(_row("khi_nem")["dan"]) <= 15.0 or float(_ps("khi_nem")["bao_truoc"]) >= 0.45, "quả rơi 22 có vòng ≥ 0,45 s")
	t.check(float(_ps("moc_nhan")["bao_truoc"]) >= 0.45, "dậm đất 28 có vòng ≥ 0,45 s")
	t.check(float(_ps("ong_vo_ve")["rung"]) >= 0.45, "Ong nháy ≥ 0,45 s trước khi lao")
	for id: String in ["nam_doc", "re_quy", "moc_nhan"]:
		t.check(float(_ps(id)["toc_dan"]) <= 110.0, "%s đạn ≤ 110 px/s" % id)
		t.check(int(_ps(id).get("loai_dan", -1)) in [0, 1], "%s đạn mang lõi hồng / chanh (loai_dan 0 | 1)" % id)
	t.check(float(_row("moc_nhan")["toc"]) <= 40.0, "Mộc Nhân chạm 18 > 15 → tốc ≤ 40")
	return true


## Mọi đòn quái chương 3 + vật thể có tên `don.*` (vi + en) và mẹo `meo.json › quai.<id>` (05 §4.8) — rút id đòn từ mã AI như test_bi_ha.
func test_don_quai_chuong_3_co_ten_va_meo(t: Object) -> bool:
	var keys := BH._csv_keys()
	var meo := BH._json("res://assets/data/meo.json")
	for id: String in BANG_C3:
		var row := _row(id)
		var kinds: Array = row["ai"] if row["ai"] is Array else [row["ai"]]
		var ids := PackedStringArray(["cham"])
		for k: Variant in kinds:
			ids.append_array(BH._code_attacks("res://src/core/ai/%s.gd" % str(k)))
		for atk in ids:
			t.check(keys.has("don.%s" % atk) or keys.has("don.%s.%s" % [id, atk]), "thiếu tên đòn don.%s (của %s)" % [atk, id])
		t.check(keys.has("quai.%s.ten" % id), "thiếu quai.%s.ten" % id)
		var qk: Dictionary = (meo.get("quai", {}) as Dictionary).get(id, {})
		t.check(not (qk.get("vi", []) as Array).is_empty() and not (qk.get("en", []) as Array).is_empty(), "meo.json › quai.%s (vi + en)" % id)
	t.check(keys.has("don.may_doc"), "mây độc có tên đòn")
	t.check((meo.get("vat", {}) as Dictionary).has("may_doc"), "mẹo vật mây độc")
	return true


# ---------------------------------------------------------------- Nấm Độc

func test_nam_doc_phong_roi_phun_6_bao_tu(t: Object) -> bool:
	var w := QA.vulnerable(31)
	var e := QA.spawn(w, "nam_doc", Vector2(136, 160))
	var start := e.pos
	var evs := BT.run(w, 60 * 4)
	var shots := 0
	var soft := false
	for ev in evs:
		if ev["type"] == Events.BULLET_SPAWNED and str(ev.get("side", "")) == "enemy":
			shots += int(ev["count"])
	for tg in QA.telegraphs_of(w, e.uid):
		soft = soft or tg.soft
	t.eq(e.pos, start, "Nấm Độc đứng yên")
	t.check(shots >= 6 and shots % 6 == 0, "phun theo loạt 6 bào tử (%d viên)" % shots)
	return true


func test_nam_doc_chet_de_may_doc_chi_hai_nguoi_choi(t: Object) -> bool:
	var w := QA.vulnerable(32)
	var e := QA.spawn(w, "nam_doc", Vector2(136, 380))
	var other := C2.dummy(w, Vector2(140, 384))
	w.player.pos = Vector2(136, 392)
	w.kill_enemy(e)
	t.eq(w.props.clouds.size(), 1, "chết để lại một đám mây")
	var cl: Array = w.props.clouds[0]
	t.near(float(cl[2]), 20.0, 0.001, "bán kính 20 px")
	var hp0 := w.player.hp
	var ohp := other.hp
	var evs := BT.run(w, 31)
	t.eq(_hits(evs, Props.SRC_CLOUD).size(), 1, "người chơi trong mây: trúng một nhịp sau 0,5 s")
	t.check(w.player.hp < hp0, "mất máu")
	t.eq(other.hp, ohp, "mây Nấm Độc không hại quái")
	BT.run(w, 180)
	t.eq(w.props.clouds.size(), 0, "mây tan sau 3 s")
	return true


# ---------------------------------------------------------------- Rễ Quỷ

func test_re_quy_ban_chui_vong_do_troi_len(t: Object) -> bool:
	var w := QA.vulnerable(33)
	var e := QA.spawn(w, "re_quy", Vector2(136, 200))
	var ai := QA.ai_of(e, AmbushAI) as AmbushAI
	t.check(ai.burrow, "nhánh chui_dat bật theo kieu")
	ai.timer = ai.shot_at + 1
	var evs := BT.run(w, 3)
	t.eq(BT.of_type(evs, Events.BULLET_SPAWNED, "enemy").size(), 1, "trên mặt: bắn 1 viên")
	BT.run(w, ai.shot_at + ai.fade_steps + 1)
	t.eq(ai.mode, AmbushAI.Mode.AN, "chui xuống rồi ẩn")
	t.check(not e.is_targetable(), "đang ẩn: không bị chọn")
	t.check(e.pos.distance_to(w.player.pos) < 1.0, "dời tới dưới chân người chơi")
	var rings := QA.telegraphs_of(w, e.uid)
	t.eq(rings.size(), 1, "một vòng đỏ")
	if rings.size() == 1:
		t.check(not rings[0].soft and rings[0].damage > 15.0, "vòng đỏ thật, sát thương trồi > 15")
		t.near(rings[0].radius, 12.0, 0.001, "bán kính 12")
		t.check(rings[0].time_total >= 0.7, "báo ≥ 0,7 s")
	w.enemy_bullets.clear()   # viên gai rễ vừa bắn có thể trúng trước (bất tử sau trúng) — chỉ đo cú trồi
	w.player.invuln_steps = 0
	var hits := _hits(BT.run(w, ai.warn_steps + 2), "troi_len")
	t.eq(hits.size(), 1, "đứng yên trong vòng: trúng trồi lên")
	if hits.size() == 1:
		t.eq(int(hits[0]["amount"]), 25, "trồi 25 (phòng 1)")
	t.check(e.is_targetable(), "trồi lên rồi bị đánh được")
	return true


## Chơi thử B 29/10 lỗi 2: đứng yên tự đánh trên chỗ Rễ Quỷ trồi → trước khi sửa bị cắn chạm thân 12 mỗi lần hết bất tử (7 nhát / 6 s).
## Cú trồi là MỘT đòn (`troi_len`, 03 §2.3): còn trong vòng trồi thì không chạm thân; ra khỏi vòng rồi đụng thân thì chạm như cũ.
func test_re_quy_troi_duoi_chan_khong_can_lien_tuc(t: Object) -> bool:
	var w := QA.vulnerable(36)
	w.player.pos = Vector2(136, 300)
	var e := QA.spawn(w, "re_quy", Vector2(136, 200))
	var ai := QA.ai_of(e, AmbushAI) as AmbushAI
	ai.timer = 1   # chui ngay → dời xuống dưới chân người chơi đứng yên
	ai.shot_done = true
	var troi := 0
	var cham := 0
	for ev in BT.run(w, World.steps(6.0)):
		w.enemy_bullets.clear()   # chỉ đo đòn của thân (gai rễ là đòn khác, có vạch riêng)
		if ev["type"] == Events.PLAYER_HIT and str(ev.get("source", "")) == "cham:re_quy":
			if str(ev.get("attack", "")) == "troi_len":
				troi += 1
			else:
				cham += 1
	t.check(troi >= 1, "đứng yên: trúng trồi lên (%d lần trong 6 s)" % troi)
	t.eq(cham, 0, "đứng yên trên chỗ trồi: không bị cắn chạm thân")
	# Ra khỏi vòng trồi rồi bước vào thân lúc Rễ Quỷ đang trên mặt → chạm như mọi quái.
	ai.mode = AmbushAI.Mode.AN
	ai.timer = 1
	BT.run(w, 2)
	t.eq(ai.mode, AmbushAI.Mode.HIEN, "trồi lại")
	t.check(not e.contact_enabled, "vừa trồi dưới chân: tắt chạm thân")
	w.player.pos = e.pos + Vector2(40, 0)
	BT.run(w, 1)
	t.check(e.contact_enabled, "người chơi ra khỏi vòng trồi: bật chạm thân")
	w.player.pos = e.pos + Vector2(4, 0)
	w.player.invuln_steps = 0
	var bites := 0
	for ev in BT.run(w, 3):
		if ev["type"] == Events.PLAYER_HIT and str(ev.get("source", "")) == "cham:re_quy" and str(ev.get("attack", "")) != "troi_len":
			bites += 1
	t.eq(bites, 1, "đụng thân sau khi đã ra khỏi vòng: chạm thân")
	return true


# ---------------------------------------------------------------- Ong Vò Vẽ

func test_ong_vo_ve_bay_vong_roi_lao_tung_con(t: Object) -> bool:
	var w := QA.vulnerable(34)
	w.player.pos = Vector2(136, 300)
	var n := Spawner.spawn_unit(w, "ong_vo_ve", Vector2(136, 200), false)
	t.eq(n, 5, "bầy 5 con")
	var bees: Array[Enemy] = []
	for e in w.enemies:
		e.spawn_steps = 0
		e.first_attack_steps = 0
		e.hp_max = 100000.0
		e.hp = e.hp_max
		bees.append(e)
	t.eq(Spawner.capped_count(w), 0, "Ong không tính vào trần quái sống")
	BT.run(w, 100)
	var d_ok := 0
	for e in bees:
		var d := e.pos.distance_to(w.player.pos)
		if d > 45.0 and d < 75.0:
			d_ok += 1
	t.check(d_ok >= 4, "bay vòng quanh người chơi ≈ 60 px (%d/5)" % d_ok)
	var dash_steps: Array[int] = []
	for ev in BT.run(w, 200):
		if ev["type"] == Events.ENEMY_DASH:
			dash_steps.append(int(ev["step"]))
	t.check(dash_steps.size() >= 5, "cả bầy lao (%d)" % dash_steps.size())
	if dash_steps.size() >= 2:
		t.eq(dash_steps[1] - dash_steps[0], World.steps(0.3), "từng con cách 0,3 s")
	return true


func test_ong_vach_nhay_truoc_khi_lao(t: Object) -> bool:
	var w := QA.vulnerable(35)
	var e := QA.spawn(w, "ong_vo_ve", Vector2(136, 300))
	var ai := QA.ai_of(e, FlyAI) as FlyAI
	BT.run(w, 1)
	ai.orbit_timer = 1
	BT.run(w, 2)
	var lines := QA.telegraphs_of(w, e.uid)
	t.eq(lines.size(), 1, "vạch lao")
	if lines.size() == 1:
		t.eq(lines[0].kind, Telegraph.LINE, "vạch thẳng")
		t.check(lines[0].time_total >= 0.45, "nháy ≥ 0,45 s")
	return true


## Chơi thử B 29/10 lỗi 3: Ong Vò Vẽ bay vòng mà điểm trên vòng nằm sau rễ cái / tường chéo → ép vào tường, nháy + húc tại chỗ mỗi ~3 s,
## lao người chơi trúng tường — phòng đứng ~45 s. Mọi sơ đồ chiến đấu chương 3: người chơi đứng ở một điểm `s` / `P`, một con Ong hiện ở
## điểm `s` khác. Kẹt = trong `seconds` (14 s) chưa lần nào thấy người chơi, hoặc đã thấy rồi lại mất đường nhìn liền ≥ ONG_KET_S (không
## thấy nhau thì lao của người chơi và lao của Ong đều trúng vật chắn). Lần thấy đầu tính riêng: Ong hiện ở điểm `s` xa sau mấy lớp rễ phải
## bay đường vòng dài. Trả [số cặp, số cặp kẹt, cặp kẹt đầu tiên].
const ONG_KET_S := 4.0


static func measure_wasp_stuck(ids: PackedStringArray, seconds: float = 14.0) -> Array:
	var rules := RulesData.get_default()
	var pairs := 0
	var stuck := 0
	var first := ""
	for id in ids:
		var m := rules.room(id)
		if str(m.get("loai", "")) != "chien_dau":
			continue
		var rows: Array = m.get("luoi", [])
		var spots: Array[Vector2i] = []
		var starts: Array[Vector2i] = []
		for y in rows.size():
			var line := str(rows[y])
			for x in line.length():
				if line[x] == "s":
					spots.append(Vector2i(x, y))
					starts.append(Vector2i(x, y))
				elif line[x] == "P":
					starts.append(Vector2i(x, y))
		for pi in starts.size():
			var pc := starts[pi]
			for si in spots.size():
				var sc := spots[si]
				if sc == pc or (pi + si) % 2 == 1:   # nửa số cặp (xen kẽ) — đủ phủ mọi sơ đồ, test nhanh gấp đôi
					continue
				var w := sandbox_c3(rows)
				BT.pacify(w)
				w.player.hp_max = 100000
				w.player.hp = 100000
				w.player.pos = Grid.cell_center(pc)
				QA.spawn(w, "ong_vo_ve", Grid.cell_center(sc))
				var e: Enemy = w.enemies[0]
				var blind := 0
				var worst := 0
				var seen := false
				for i in World.steps(seconds):
					w.step(BT.idle())
					w.enemy_bullets.clear()
					w.player.pos = Grid.cell_center(pc)   # đứng yên (không bị đẩy lùi đi chỗ khác)
					if w.grid.line_of_sight(e.pos, w.player.pos):
						seen = true
						blind = 0
					elif seen:
						blind += 1
						worst = maxi(worst, blind)
				pairs += 1
				if not seen:
					worst = World.steps(seconds)
				if float(worst) * World.DT >= ONG_KET_S:
					stuck += 1
					if first == "":
						first = "%s người chơi %s, Ong từ %s → kẹt ở %s (%.1f s không thấy nhau)" % [id, pc, sc, e.pos.round(), float(worst) * World.DT]
	return [pairs, stuck, first]


func test_ong_vo_ve_khong_ket_sau_vat_chan_c3(t: Object) -> bool:
	var m := measure_wasp_stuck(C3_MAPS)
	t.check(int(m[0]) > 50, "đủ cặp đo (%d)" % int(m[0]))
	t.eq(int(m[1]), 0, "Ong không kẹt sau vật chắn (%d/%d cặp; %s)" % [int(m[1]), int(m[0]), str(m[2])])
	return true


# ---------------------------------------------------------------- Khỉ Ném Quả

func test_khi_chi_o_so_do_co_3_diem_h(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(3)
	for id in C3_MAPS:
		var m := rules.room(id)
		if str(m.get("loai", "")) != "chien_dau":
			continue
		var has := Spawner.allowed_kinds(rules, ch, m, 6).has("khi_nem")
		t.eq(has, Spawner.high_points(m) >= 3, "%s: Khỉ được rút ⇔ ≥ 3 điểm h (%d)" % [id, Spawner.high_points(m)])
	t.check(Spawner.high_points(rules.room("c3_07")) >= 3, "c3_07 Ruộng Bậc Thang có điểm cao cho Khỉ")
	t.check((rules.room("c3_07").get("uu_tien", {}) as Dictionary).has("khi_nem"), "c3_07: Khỉ ưu tiên")
	t.check(not Spawner.allowed_kinds(rules, rules.chapter(1), rules.room("c1_02"), 6).has("khi_nem"), "chương 1 không có Khỉ")
	return true


func test_khi_nhay_len_diem_h_nem_qua_vong_do(t: Object) -> bool:
	var w := QA.vulnerable(36, {6: "#...h......h...#", 10: "#.......h......#"})
	var e := QA.spawn(w, "khi_nem", Vector2(136, 230))
	var ai := QA.ai_of(e, LobAI) as LobAI
	BT.run(w, 120)
	t.eq(Grid.cell_of(e.pos), Vector2i(8, 10), "nhảy lên điểm h gần nhất")
	ai.timer = 1
	BT.run(w, 2)
	var rings := QA.telegraphs_of(w, e.uid)
	t.eq(rings.size(), 1, "vòng đỏ chỗ người chơi")
	if rings.size() == 1:
		t.check(rings[0].pos.distance_to(w.player.pos) < 1.0, "vòng ở chân người chơi")
		t.near(rings[0].radius, 16.0, 0.001, "bán kính 16")
		t.check(rings[0].time_total >= 0.9, "báo 0,9 s")
	t.check(ai.throw_progress() >= 0.0, "quả đang bay (view vẽ cung)")
	var hits := _hits(BT.run(w, ai.throw_total + 2), "qua_roi")
	t.eq(hits.size(), 1, "đứng yên: quả rơi trúng")
	if hits.size() == 1:
		t.eq(int(hits[0]["amount"]), 22, "quả 22")
	return true


# ---------------------------------------------------------------- Mộc Nhân, Mầm Gỗ

func test_moc_nhan_dam_dat_vong_32_roi_12_vien(t: Object) -> bool:
	var w := QA.vulnerable(37)
	var e := QA.spawn(w, "moc_nhan", Vector2(136, 370))
	var burst := QA.ai_of(e, BurstAI) as BurstAI
	burst.timer = 1
	BT.run(w, 2)
	var rings := QA.telegraphs_of(w, e.uid)
	t.eq(rings.size(), 1, "vòng đỏ dậm đất")
	if rings.size() == 1:
		t.check(not rings[0].soft, "vòng thật (vẽ đỏ)")
		t.near(rings[0].radius, 32.0, 0.001, "bán kính 32")
	var at := e.pos
	var evs := BT.run(w, burst.charge_steps - 1)
	t.eq(e.pos, at, "đứng yên lúc dậm")
	evs.append_array(BT.run(w, 2))
	var hits := _hits(evs, "dam_dat")
	t.eq(hits.size(), 1, "người chơi trong vòng: trúng dậm đất")
	if hits.size() == 1:
		t.eq(int(hits[0]["amount"]), 28, "dậm 28")
	var n := 0
	for ev in BT.of_type(evs, Events.BULLET_SPAWNED, "enemy"):
		n += int(ev["count"])
	t.eq(n, 12, "12 viên tỏa")
	return true


func test_moc_nhan_di_cham_ve_nguoi_choi(t: Object) -> bool:
	var w := QA.vulnerable(38)
	var e := QA.spawn(w, "moc_nhan", Vector2(136, 150))
	(QA.ai_of(e, BurstAI) as BurstAI).timer = 100000
	var d0 := e.pos.distance_to(w.player.pos)
	BT.run(w, 60)
	var moved := d0 - e.pos.distance_to(w.player.pos)
	t.check(moved > 15.0 and moved < 26.0, "đi ≈ 22 px/s (%.1f px trong 1 s)" % moved)
	var m := QA.spawn(w, "mam_go", Vector2(60, 150))
	var dm := m.pos.distance_to(w.player.pos)
	BT.run(w, 60)
	t.check(dm - m.pos.distance_to(w.player.pos) > 20.0, "Mầm Gỗ đuổi người chơi")
	return true


# ---------------------------------------------------------------- vật chương 3 (THIET_KE_MAN §4.1, §4.4)

func test_nam_phan_vo_tha_may_doc_hai_phia(t: Object) -> bool:
	var w := sandbox_c3(VT.rows_with({10: "#.......x......#"}))
	var jar := Vector2i(8, 10)
	t.check(w.props.cloud_mode and w.props.c3_on, "chương 3: nấm phấn thả mây")
	var foe := VT.dummy(w, Grid.cell_center(jar) + Vector2(10, 0), 1000.0)
	w.player.pos = Grid.cell_center(jar) + Vector2(-12, 0)
	VT.shoot_cell(w, jar, "player")
	VT.shoot_cell(w, jar, "player")
	t.eq(w.grid.tile(jar), Grid.FLOOR, "2 đòn: nấm vỡ")
	var hp0 := w.player.hp
	var evs := VT.run(w, 36 + 2)
	t.eq(VT.count_type(evs, Events.CLOUD_STARTED), 1, "0,6 s sau: mây độc")
	t.eq(w.player.hp, hp0, "không nổ (không sát thương tức thì)")
	evs = VT.run(w, 32)
	t.check(w.player.hp < hp0 or bool(w.state.debug.get("bat_tu", false)), "người chơi trong mây mất máu")
	t.check(foe.hp < 1000.0, "quái trong mây mất máu (hai phía)")
	var cl: Array = w.props.clouds[0] if not w.props.clouds.is_empty() else [0, 0, 0]
	t.near(float(cl[2]), 24.0, 0.001, "mây 24 px")
	return true


func test_re_troi_thanh_tuong_tam_tru_o_co_nguoi(t: Object) -> bool:
	var w := sandbox_c3(VT.rows_with({12: "#....ttttt.....#"}))
	t.check(w.props.root_walls and w.props.tide_on, "chương 3: `t` là rễ trồi theo nhịp")
	w.player.pos = Grid.cell_center(Vector2i(5, 12))
	var warn := -1
	var wet := -1
	for i in 60 * 10:
		for ev in w.step(InputFrame.new()):
			if ev["type"] == Events.TIDE_CHANGED and bool(ev.get("re", false)):
				if str(ev["state"]) == "bao_truoc" and warn < 0:
					warn = i
				elif str(ev["state"]) == "dang" and wet < 0:
					wet = i
		if wet >= 0:
			break
	t.check(warn >= 0 and wet >= 0, "có vạch nứt rồi rễ trồi")
	t.eq(wet - warn, World.steps(0.8), "vạch nứt 0,8 s")
	t.eq(w.grid.tile(Vector2i(7, 12)), Grid.ROOT, "ô `t` thành tường rễ")
	t.check(w.grid.blocks_walk(Vector2i(7, 12)) and w.grid.blocks_bullet(Vector2i(7, 12)), "tường rễ chặn đi + đạn")
	t.eq(w.grid.tile(Vector2i(5, 12)), Grid.TIDE, "ô người chơi đang đứng không trồi")
	t.check(not w.grid.tide_wet, "không thành nước")
	VT.run(w, World.steps(3.0) + 1)
	t.eq(w.grid.tile(Vector2i(7, 12)), Grid.TIDE, "3 s sau rễ rút")
	return true


func test_to_ong_mat_hoi_5_phan_tram(t: Object) -> bool:
	var w := sandbox_c3(VT.rows_with({10: "#.......z......#"}))
	w.player.hp = 50
	var heal := roundi(float(w.player.hp_max) * 0.05)
	var evs := VT.shoot_cell(w, Vector2i(8, 10), "player")
	t.eq(w.player.hp, 50 + heal, "bắn rơi tổ: hồi 5% máu tối đa")
	t.eq(str(VT.first_of(evs, Events.CLAM_PEARL).get("kind", "")), "to_ong", "sự kiện tổ ong")
	VT.shoot_cell(w, Vector2i(8, 10), "player")
	t.eq(w.player.hp, 50 + heal, "mỗi tổ một lần")
	return true


func test_chieng_rung_day_lui_choang_roi_nghi_12s(t: Object) -> bool:
	var w := sandbox_c3(VT.rows_with({10: "#.......G......#"}))
	var g := Grid.cell_center(Vector2i(8, 10))
	var foe := VT.dummy(w, g + Vector2(30, 0), 1000.0)
	var far := VT.dummy(w, g + Vector2(0, 100), 1000.0)
	w.player.pos = g + Vector2(0, 13)
	var evs := VT.run(w, 1)
	t.eq(VT.count_type(evs, Events.GONG_STRUCK), 1, "tới gần: Long Quân đánh chiêng")
	t.check(foe.stun_steps > 0, "quái trong 48 px choáng")
	t.check(foe.pos.distance_to(g) > 30.0 + 20.0, "bị đẩy lùi")
	t.eq(far.stun_steps, 0, "quái ngoài vòng không sao")
	t.check(not w.props.gong_ready(0), "chiêng nghỉ")
	evs = VT.run(w, World.steps(12.0) - 2)
	t.eq(VT.count_type(evs, Events.GONG_STRUCK), 0, "chưa đủ 12 s: không đánh lại")
	evs = VT.run(w, 3)
	t.eq(VT.count_type(evs, Events.GONG_STRUCK), 1, "đủ 12 s: đánh lại")
	return true


## Lớp vỏ chương 3 không đổi băm chương 1 / 2 (bản phát lại khớp): phòng chương 2 không bật phần băm chương 3.
func test_vat_chuong_3_khong_doi_bam_chuong_1_2(t: Object) -> bool:
	var w2 := VC2.sandbox_c2(VC2.rows_cong())
	t.check(not w2.props.c3_on, "chương 2: không bật phần chương 3")
	var w1 := VT.sandbox_rows(VT.open_rows())
	t.check(not w1.props.c3_on, "chương 1: không bật phần chương 3")
	t.check(not w1.props.root_walls and not w1.props.cloud_mode, "chương 1: triều / vò dầu như cũ")
	return true


# ---------------------------------------------------------------- sơ đồ

func test_so_do_chuong_3_dung_luat(t: Object) -> bool:
	var rules := _rules()
	var tp: Object = TP.new()
	for id in C3_MAPS:
		t.check(rules.has_room(id), "có assets/data/phong/%s.json" % id)
		var m := rules.room(id)
		t.eq(int(m.get("chuong", 0)), 3, "%s chương 3" % id)
		var hep: Array = tp.call("loi_hep_cua", id)
		t.check(hep.is_empty(), "%s: mọi lối có quái đi qua rộng ≥ 3 ô (lối hẹp: %s)" % [id, str(hep)])
		var g := Grid.from_rows(m.get("luoi", []))
		for c in g.spawn_ground:
			t.check(not g.circle_blocked(Grid.cell_center(c), HB_MOC_NHAN, false), "%s: điểm s %s đứng vừa Mộc Nhân (hb 9)" % [id, str(c)])
		# Rễ trồi: mọi ô `t` thành tường cùng lúc mà phòng vẫn liền (không nhốt ai) và còn đường tới cửa.
		if not g.tide_cells.is_empty():
			for c in g.tide_cells:
				g.set_tile(c, Grid.ROOT)
			g.door_open = true
			var seen := {}
			var q: Array[Vector2i] = [g.player_start]
			seen[g.player_start] = true
			while not q.is_empty():
				var c: Vector2i = q.pop_back()
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := c + d
					if not seen.has(n) and not g.blocks_walk(n):
						seen[n] = true
						q.append(n)
			var lost := 0
			for y in Grid.H:
				for x in Grid.W:
					if not g.blocks_walk(Vector2i(x, y)) and not seen.has(Vector2i(x, y)):
						lost += 1
			t.eq(lost, 0, "%s: rễ trồi không cắt phòng" % id)
			for dc in g.door_cells:
				t.check(seen.has(dc), "%s: rễ trồi không chặn cửa" % id)
	tp.call("kiem_thiet_ke_man", t, 3)
	tp.call("kiem_be_da_dang", t, 3)
	# Ghi chú quái 03 §5.1.
	t.eq(int((rules.room("c3_08").get("gioi_han", {}) as Dictionary).get("moc_nhan", -1)), 0, "c3_08: không Mộc Nhân")
	t.eq(int((rules.room("c3_12").get("gioi_han", {}) as Dictionary).get("moc_nhan", -1)), 1, "c3_12: không quá 1 Mộc Nhân")
	t.check((rules.room("c3_04").get("uu_tien", {}) as Dictionary).has("nam_doc"), "c3_04: Nấm Độc ưu tiên")
	var g9 := Grid.from_rows(rules.room("c3_09").get("luoi", []))
	var pools := 0
	var seen9 := {}
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			if g9.tile(c) != Grid.DEEP or seen9.has(c):
				continue
			pools += 1
			var q9: Array[Vector2i] = [c]
			seen9[c] = true
			while not q9.is_empty():
				var cc: Vector2i = q9.pop_back()
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n := cc + d
					if g9.tile(n) == Grid.DEEP and not seen9.has(n):
						seen9[n] = true
						q9.append(n)
	t.eq(pools, 3, "c3_09 Đầm Lá Mục: 3 vũng")
	var gt := Grid.from_rows(rules.room("c3_tru").get("luoi", []))
	t.eq(gt.door_cells.size(), 0, "c3_tru: không cửa")
	t.eq(gt.drum_cells.size(), 4, "c3_tru: 4 trống đồng `T`")
	var gp := Grid.from_rows(rules.room("c3_phu").get("luoi", []))
	t.check(not gp.boss_points.is_empty(), "c3_phu: có điểm trùm")
	t.check(not Grid.from_rows(rules.room("c3_10").get("luoi", [])).gong_cells.is_empty(), "c3_10 Vòng Cây Cổ: chiêng giữa vòng")
	return true


# ---------------------------------------------------------------- chuong.json chương 3

func test_chuong_3_du_lieu(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(3)
	t.check(not ch.is_empty(), "chuong.json có chương 3")
	if ch.is_empty():
		return true
	var c1 := rules.chapter(1)
	t.eq(ch["thu_tu_phong"], c1["thu_tu_phong"], "thứ tự 20 phòng như mọi chương (02 §1.1)")
	t.eq(ch["so_dot"], c1["so_dot"], "số đợt như chương 1")
	t.eq(str(ch["so_do_phong_1"]), "c3_01", "phòng 1 = c3_01")
	t.eq((ch["so_do_chien_dau"] as Array).size(), 12, "12 sơ đồ chiến đấu")
	t.eq(str(ch["so_do_phu"]), "c3_phu", "trùm phụ c3_phu")
	t.eq(str(ch["so_do_trum"]), "c3_tru", "trùm c3_tru")
	t.eq(str(ch["trum_phu"]), "ret_tinh", "trùm phụ Rết Tinh (03 §5.2)")
	t.eq(str(ch["trum"]), "moc_tinh", "trùm Mộc Tinh (03 §5.3)")
	t.eq(PackedStringArray(ch["quai"]), PackedStringArray(["nam_doc", "re_quy", "ong_vo_ve", "khi_nem", "moc_nhan"]), "5 quái chương 3")
	t.eq(int(ch["tran_dan"]), 60, "trần đạn chương 3 = 60 (03 §6)")
	t.near(float(ch["he_so_so"]), 1.8, 0.0001, "hệ số vỏ sò chương 3 ×1,8 (04 §2.1)")
	t.eq(str(ch["nhac"]), "nh_c3", "nhạc nh_c3")
	t.check(ch.get("ac_mong") is Dictionary, "có khối ac_mong riêng")
	t.eq(Unlocks.chapter_state({"chuong_thang": [1, 2]}, 3), "mo", "thắng chương 2 → chương 3 chơi được")
	var mo: Dictionary = ch["yeu_to_tu_phong"]
	for k: String in ["o", ",", "|", "n", "G", "x", "t", "z", "^"]:
		t.check(mo.has(k), "yeu_to_tu_phong có mốc '%s'" % k)
	return true


## Chuỗi rút sơ đồ thật (RoomRunner.pick_map) phòng 1–19, 200 seed: yếu tố đã mở, cấp trong giới hạn, so_do_tu_phong, không hai phòng liền
## nhau cùng khuôn, không trùng 5 sơ đồ gần nhất; dùng đủ 12 sơ đồ; phòng 19 là cấp 3.
func test_chuong_3_chuoi_rut_so_do(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(3)
	var order: Array = ch["thu_tu_phong"]
	var caps: Array = ch["cap_toi_da_theo_phong"]
	var open: Dictionary = ch["yeu_to_tu_phong"]
	var from_room: Dictionary = ch.get("so_do_tu_phong", {})
	var bad := []
	var used := {}
	var r19_c310 := 0
	for seed_v in range(1, 201):
		var st := RunState.new()
		st.chapter = 3
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_v
		var prev_shape := ""
		for r in range(1, 20):
			if not (str(order[r - 1]) in ["chien_dau", "tinh_anh"]):
				continue
			st.room_index = r
			var id := RoomRunner.pick_map(rules, st, rng)
			used[id] = true
			var m := rules.room(id)
			if not RoomRunner.map_unlocked(rules, id, open, r):
				bad.append("seed %d phòng %d: %s có yếu tố chưa mở" % [seed_v, r, id])
			if int(caps[r - 1]) > 0 and int(m.get("cap", 1)) > int(caps[r - 1]):
				bad.append("seed %d phòng %d: %s cấp %d > %d" % [seed_v, r, id, int(m.get("cap", 1)), int(caps[r - 1])])
			if int(from_room.get(id, 1)) > r:
				bad.append("seed %d phòng %d: %s trước phòng %d" % [seed_v, r, id, int(from_room.get(id, 1))])
			if r > 1 and str(m.get("khuon", "")) == prev_shape:
				bad.append("seed %d phòng %d: %s cùng khuôn với phòng trước" % [seed_v, r, id])
			var tail: Array = st.recent_maps.slice(maxi(0, st.recent_maps.size() - 5))
			if tail.has(id):
				bad.append("seed %d phòng %d: %s trùng 5 sơ đồ gần nhất" % [seed_v, r, id])
			if r == 19:
				t.check(int(m.get("cap", 1)) == 3, "seed %d phòng 19 cấp 3 (%s)" % [seed_v, id])
				if id == "c3_10":
					r19_c310 += 1
			prev_shape = str(m.get("khuon", ""))
			st.recent_maps.append(id)
	t.eq(bad.size(), 0, "chuỗi rút sơ đồ chương 3 đúng nhịp: %s" % str(bad.slice(0, 4)))
	t.eq(used.size(), 12, "200 lượt rút đủ 12 sơ đồ (%s)" % str(used.keys()))
	t.check(r19_c310 >= 100, "phòng 19 phần lớn là Vòng Cây Cổ (chiêng báo trước trống đồng): %d/200" % r19_c310)
	return true


func test_chuong_3_be_quai(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(3)
	var r1 := Spawner.allowed_kinds(rules, ch, rules.room("c3_01"), 1)
	r1.sort()
	t.eq(r1, PackedStringArray(["nam_doc", "re_quy"]), "phòng 1: Nấm Độc + Rễ Quỷ")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c3_02"), 2).has("ong_vo_ve"), "Ong từ phòng 2")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c3_07"), 2).has("khi_nem"), "Khỉ từ phòng 3")
	t.check(Spawner.allowed_kinds(rules, ch, rules.room("c3_07"), 3).has("khi_nem"), "Khỉ ở c3_07 phòng 3")
	t.check(not Spawner.allowed_kinds(rules, ch, rules.room("c3_04"), 3).has("moc_nhan"), "Mộc Nhân từ phòng 4")
	var rng := RandomNumberGenerator.new()
	var mn8 := 0
	var mn12 := 0
	for seed_v in range(1, 301):
		rng.seed = seed_v
		var k8 := Spawner.allowed_kinds(rules, ch, rules.room("c3_08"), 16)
		for id in Spawner.plan_wave(rules, k8, rules.room("c3_08"), 15, rng):
			if id == "moc_nhan":
				mn8 += 1
		var k12 := Spawner.allowed_kinds(rules, ch, rules.room("c3_12"), 16)
		var w1 := Spawner.plan_wave(rules, k12, rules.room("c3_12"), 15, rng)
		var prior := {}
		for id in w1:
			prior[id] = int(prior.get(id, 0)) + 1
		var w2 := Spawner.plan_wave(rules, k12, rules.room("c3_12"), 12, rng, prior)
		var n := 0
		for id in w1 + w2:
			if id == "moc_nhan":
				n += 1
		mn12 = maxi(mn12, n)
	t.eq(mn8, 0, "c3_08: 300 đợt không có Mộc Nhân")
	t.check(mn12 <= 1, "c3_12: tối đa 1 Mộc Nhân cả phòng (%d)" % mn12)
	return true


## `--phong=N` chương 3 cho sơ đồ khác nhau theo N (World._preroll_maps — lỗi chơi thử chương 2 29/10 số 10).
func test_phong_n_chuong_3_so_do_doi_theo_n(t: Object) -> bool:
	var TC2: GDScript = load("res://tests/test_sua_choi_thu_c2.gd")
	for sd: int in [3, 4]:
		var seen := {}
		for n: int in [3, 4, 6, 7, 8, 9]:
			seen[TC2.call("_map_at", 3, sd, n)] = true
		t.check(seen.size() >= 4, "seed %d: phòng 3,4,6–9 chương 3 ra ≥ 4 sơ đồ khác nhau (%d: %s)" % [sd, seen.size(), seen.keys()])
	return true


## Lượt bot chương 3 tới phòng 5 không lỗi, không kẹt.
func test_chuong_3_bot_qua_phong_dau(t: Object) -> bool:
	for seed_v: int in [1, 2]:
		var h := BotSim.make_header({"seed": seed_v, "chuong": 3, "bat_tu": true})
		var r := BotSim.run(h, "trung_binh", 60 * 60 * 8, "no", false, BotSim.DEFAULT_ROOM_CAP_S, null, 5)
		t.eq(str(r["ket_qua"]), "dung", "seed %d: tới phòng 5 (%s %s)" % [seed_v, str(r["ket_qua"]), str(r["loi"])])
	return true


# ---------------------------------------------------------------- Long Châu (02 §6)

func _pearl_world(seed_v: int, level: int = 1, extra_rows: Dictionary = {}) -> World:
	var w := BT.sandbox(seed_v, {"vu_khi_chon": "long_chau", "ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1, "long_chau": level},
		"ky_nang_mo": []}}, extra_rows)
	BT.pacify(w)
	w.player.stats["knockback"] = 0.0
	return w


func test_long_chau_du_lieu(t: Object) -> bool:
	var row: Dictionary = _rules().weapons.get("long_chau", {})
	t.check(not row.is_empty(), "vu_khi.json có long_chau")
	t.near(float(row["he_so_st"]), 0.8, 0.0001, "×0,8 sát thương")
	t.near(float(row["he_so_toc"]), 1.0, 0.0001, "×1,0 tốc đánh")
	t.near(float(row["dan"]["toc"]), 160.0, 0.0001, "160 px/s")
	t.near(float(row["dan"]["quay"]), 180.0, 0.0001, "quay tối đa 180°/s")
	t.near(float(row["dan"]["cham"]), 0.15, 0.0001, "Chậm 15% 1 s")
	t.near(float(row["cap3"]["cham"]), 0.25, 0.0001, "cấp 3 Chậm 25%")
	t.eq(int(row["cap5"]["nay"]), 2, "cấp 5 nảy 2 mục tiêu")
	t.near(float(row["cap5"]["nay_he_so"]), 0.8, 0.0001, "mỗi lần −20%")
	t.eq(row["mo_khoa"], {"thang_chuong": 3.0, "do_kho": "thuong"}, "mở khi thắng chương 3 (Thường)")
	var p := {"vu_khi": {"lao_dong": 1}, "chuong_thang": [1, 2], "vo_so": 0}
	t.eq(LoDuc.state(p, "long_chau"), LoDuc.LOCKED, "Lò Đúc: khóa khi chưa thắng chương 3")
	p["chuong_thang"] = [1, 2, 3]
	t.eq(LoDuc.state(p, "long_chau"), LoDuc.CAN_UNLOCK, "Lò Đúc: thắng chương 3 → mở được")
	var w := _pearl_world(1)
	t.near(float(w.player.stats["w_dmg"]), 0.8, 0.0001, "stats w_dmg")
	t.near(float(w.player.stats["pearl_slow"]), 0.15, 0.0001, "cấp 1 Chậm 15%")
	t.near(float(_pearl_world(1, 3).player.stats["pearl_slow"]), 0.25, 0.0001, "cấp 3 Chậm 25%")
	t.eq(int(_pearl_world(1, 4).player.stats["pearl_hops"]), 0, "cấp 4 chưa nảy")
	t.eq(int(_pearl_world(1, 5).player.stats["pearl_hops"]), 2, "cấp 5 nảy 2")
	t.check(not BT.sandbox(1).player.stats.has("pearl_turn"), "Lao Đồng không có khóa Long Châu")
	return true


func test_long_chau_lai_ve_muc_tieu_quay_180_do(t: Object) -> bool:
	var w := _pearl_world(2)
	var target := C2.dummy(w, Vector2(136, 200))
	t.check(w.fire_player_volley(), "bắn ngọc")
	t.eq(w.player_bullets.count, 1, "một viên")
	t.check((w.player_bullets.flags[0] & BulletManager.F_HOMING) != 0, "cờ F_HOMING (view vẽ ngọc, khiên không chặn)")
	# Mục tiêu né sang ngang: ngọc lái theo, mỗi bước quay ≤ 3°.
	target.pos = Vector2(60, 200)
	var max_turn := 0.0
	var hit := false
	for i in 120:
		var v0 := w.player_bullets.vel[0] if w.player_bullets.count > 0 else Vector2.ZERO
		for ev in w.step(BT.idle()):
			if ev["type"] == Events.ENEMY_HIT and int(ev["uid"]) == target.uid:
				hit = true
		if w.player_bullets.count == 0 or hit:
			break
		max_turn = maxf(max_turn, absf(v0.angle_to(w.player_bullets.vel[0])))
	t.check(hit, "ngọc đổi hướng trúng mục tiêu đã dời")
	t.check(max_turn <= deg_to_rad(3.0) + 0.0001, "quay ≤ 180°/s (%.2f° mỗi bước)" % rad_to_deg(max_turn))
	return true


func test_long_chau_cham_15_roi_25_cap_3(t: Object) -> bool:
	for lv: int in [1, 3]:
		var w := _pearl_world(3, lv)
		var target := C2.dummy(w, Vector2(136, 250))
		w.fire_player_volley()
		for i in 120:
			BT.run(w, 1)
			if target.slow_steps > 0:
				break
		t.near(target.slow, 0.15 if lv == 1 else 0.25, 0.0001, "cấp %d: Chậm %.0f%%" % [lv, target.slow * 100.0])
		t.eq(target.slow_steps, World.steps(1.0), "Chậm 1 s")
	return true


func test_long_chau_cap_5_nay_2_lan_giam_20(t: Object) -> bool:
	var w := _pearl_world(4, 5)
	var a := C2.dummy(w, Vector2(136, 250))
	var b := C2.dummy(w, Vector2(180, 220))
	var c := C2.dummy(w, Vector2(100, 190))
	var d := C2.dummy(w, Vector2(60, 120))
	w.player.target_uid = a.uid
	w.fire_player_volley()
	var order: Array[int] = []
	var amounts: Array[int] = []
	for i in 240:
		for ev in w.step(BT.idle()):
			if ev["type"] == Events.ENEMY_HIT and str(ev.get("source", "")) == "dan":
				order.append(int(ev["uid"]))
				amounts.append(int(ev["amount"]))
		if w.player_bullets.count == 0:
			break
	t.eq(order.size(), 3, "trúng 3 mục tiêu (1 + nảy 2): %s" % str(order))
	if order.size() == 3:
		t.check(order[0] != order[1] and order[1] != order[2] and order[0] != order[2], "mỗi lần một mục tiêu khác")
		t.check(not order.has(d.uid) or order.size() == 3, "không nảy quá 2 lần")
		t.check(amounts[1] < amounts[0] and amounts[2] < amounts[1], "mỗi lần nảy giảm sát thương (%s)" % str(amounts))
	return true


func test_long_chau_khien_yeu_binh_khong_chan(t: Object) -> bool:
	var w := _pearl_world(5)
	var yb := QA.spawn(w, "yeu_binh", Vector2(136, 260))
	yb.facing = Vector2.DOWN
	var shield := QA.ai_of(yb, ShellAI)
	t.check(shield != null and shield.blocks_bullet(yb, w, yb.pos + Vector2(0, 6), Vector2(0, -160), 0), "khiên chặn đạn thường phía trước")
	t.check(not shield.blocks_bullet(yb, w, yb.pos + Vector2(0, 6), Vector2(0, -160), BulletManager.F_HOMING), "khiên không chặn Long Châu")
	return true


# ---------------------------------------------------------------- vũ khí cầm tay (WorldView)

## Lỗi cũ (story 006): WorldView._update_weapon đặt `frame = cột` nên mọi vũ khí vẽ như Lao Đồng. Hàng = chỉ số vũ khí trong tờ.
func test_vu_khi_cam_tay_dung_hang(t: Object) -> bool:
	var v := WorldView.new()
	v.frames = RulesData.read_json("res://assets/khung_hinh.json")
	t.eq(v.weapon_row("lao_dong"), 0, "Lao Đồng hàng 0 (chương 1 không đổi)")
	t.eq(v.weapon_row("no_dong"), 1, "Nỏ hàng 1")
	t.eq(v.weapon_row("riu_xeo"), 2, "Rìu hàng 2")
	t.eq(v.weapon_row("long_chau"), 3, "Long Châu hàng 3")
	t.eq(v.weapon_row("khong_co"), 0, "lạ → Lao")
	v.free()
	return true
