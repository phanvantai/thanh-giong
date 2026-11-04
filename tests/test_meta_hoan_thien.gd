extends RefCounted
## Luật meta story 007 (docs/04 §2.2, §5.2, §6, §7.1, §8; 02 §9; 05 §4.11–§4.12): thành tựu (ThanhTuu), theo dõi lượt (TheoDoiLuot), thử thách
## ngày (ThuThach), trang phục (TrangPhuc), rương ngày (RuongNgay), Luyện trùm (LuyenTrum), phần hồ sơ sau lượt (KetThucLuot), hồ sơ
## save_version 1 → 2. Hàm thuần trên Dictionary hồ sơ — không đĩa, không cây cảnh. Quy ước tests/run_tests.gd.


func _p(extra: Dictionary = {}) -> Dictionary:
	var d := Profile.defaults()
	d.merge(extra, true)
	return d


# --- Thành tựu ------------------------------------------------------------------------------------------------

## 04 §5.2: 25 thành tựu tt01..tt25, tổng ngọc 455 (04 §2.2); bản 1.1 thêm tt26–tt28 (chương 4, 30 + 30 + 20 ngọc) → 28, 535; bản 1.2
## thêm tt29–tt31 (chương 5, 30 + 30 + 20 ngọc, docs/11 §2 #14) → 31, 615; mỗi cái
## thuộc 1 trong 8 nhóm biểu tượng.
func test_thanh_tuu_du_28_tong_535_ngoc(t: Object) -> bool:
	var ids := ThanhTuu.ids()
	t.eq(ids.size(), 31, "31 thành tựu")
	var sum := 0
	var groups: Array = ThanhTuu.data().get("nhom", [])
	t.eq(groups.size(), 8, "8 nhóm biểu tượng")
	for i in 31:
		t.eq(ids[i], "tt%02d" % (i + 1), "id thứ %d" % (i + 1))
		sum += ThanhTuu.gems(ids[i])
		t.check(groups.has(ThanhTuu.group(ids[i])), "%s có nhóm hợp lệ" % ids[i])
	t.eq(sum, 615, "tổng ngọc thành tựu 615 (455 của 1.0 + 80 của 1.1 + 80 của 1.2)")
	return true


## Theo hồ sơ: hướng dẫn xong, thắng chương, đếm cộng dồn, vũ khí — sync xong đúng cái; Nhận cộng ngọc một lần.
func test_thanh_tuu_theo_ho_so_va_nhan(t: Object) -> bool:
	var p := _p({"huong_dan_xong": true, "chuong_thang": [1], "vu_khi": {"lao_dong": 5, "no_dong": 1, "riu_xeo": 1, "long_chau": 1}})
	p["dem"]["quai_ha"] = 1000
	p["dem"]["hoa_rong"] = 49
	var got := ThanhTuu.sync(p)
	for id: String in ["tt01", "tt02", "tt16", "tt20", "tt21"]:
		t.check(got.has(id), "sync xong %s" % id)
	for id: String in ["tt03", "tt13", "tt17", "tt08"]:
		t.check(not got.has(id), "chưa xong %s" % id)
	t.eq(ThanhTuu.progress(p, "tt13"), [49, 50], "tiến độ Long hóa 49/50")
	t.eq(ThanhTuu.progress(p, "tt17"), [1000, 10000], "tiến độ Nghìn yêu")
	t.eq(ThanhTuu.sync(p).size(), 0, "sync lần hai không lặp")
	t.eq(ThanhTuu.claimable_count(p), 5, "5 cái chờ Nhận")
	t.eq(ThanhTuu.claim(p, "tt01"), 10, "Nhận Lên bờ: 10 ngọc")
	t.eq(int(p["ngoc_trai"]), 10, "ngọc vào hồ sơ")
	t.eq(ThanhTuu.claim(p, "tt01"), 0, "Nhận lại: 0")
	t.eq(ThanhTuu.claim(p, "tt03"), 0, "chưa xong: không nhận được")
	t.eq(p["thanh_tuu"]["tt01"], {"xong": true, "nhan": true}, "lược đồ 04 §8 {xong, nhan}")
	t.check(ThanhTuu.summary(p).begins_with("xong:5/31,nhan:1,cho:"), "kiem thanh_tuu: %s" % ThanhTuu.summary(p))
	return true


## Mặt Trống: vòng 1 khắc đủ (cấp tối đa) → tt18; chưa đủ → không.
func test_thanh_tuu_mat_trong_vong_1(t: Object) -> bool:
	var p := _p()
	var ring := MatTrong.ring_ids(1)
	t.check(ring.size() > 0, "có ô vòng 1")
	for i in ring.size():
		p["mat_trong"][ring[i]] = MatTrong.max_level(ring[i]) if i > 0 else maxi(0, MatTrong.max_level(ring[i]) - 1)
	t.check(not ThanhTuu.sync(p).has("tt18"), "thiếu một cấp: chưa xong")
	p["mat_trong"][ring[0]] = MatTrong.max_level(ring[0])
	t.check(ThanhTuu.sync(p).has("tt18"), "đủ vòng 1: Khắc trống")
	return true


# --- Theo dõi lượt -----------------------------------------------------------------------------------------------

func _e(type: String, f: Dictionary = {}) -> Dictionary:
	return Events.make(type, f)


## Sự kiện lõi → tổng kết: quái hạ (trừ quái phụ), Né!, Sắt nung, phá giáp, 5 hành, Song Kỹ, Hồ Tinh pha 3 sạch, chuỗi phòng sạch.
func test_theo_doi_luot_tong_ket(t: Object) -> bool:
	var rd := RulesData.get_default()
	var by_el := {}
	for id: String in rd.skills:
		var h := str((rd.skills[id] as Dictionary).get("hanh", ""))
		if h != "" and not by_el.has(h) and h in ["kim", "thuy", "moc", "hoa", "tho"]:
			by_el[h] = id
	t.eq(by_el.size(), 5, "đủ 5 hành trong ky_nang.json")
	var twin := str(rd.twins.keys()[0]) if not rd.twins.is_empty() else ""
	var tr := TheoDoiLuot.new(rd, 8)
	var ev: Array = [_e(Events.ENEMY_KILLED, {"minion": false}), _e(Events.ENEMY_KILLED, {"minion": true}),
		_e(Events.NEAR_MISS), _e(Events.NEAR_MISS), _e(Events.DRAGON_STARTED),
		_e(Events.ENEMY_ACTION, {"kind": "ngu_tinh", "action": "sat_trung"}),
		_e(Events.ENEMY_ACTION, {"kind": "moc_tinh", "action": "pha_giap"}),
		_e(Events.SKILL_TAKEN, {"id": twin})]
	for h: String in by_el:
		ev.append(_e(Events.SKILL_TAKEN, {"id": by_el[h]}))
	# 3 phòng chiến đấu sạch (8 → 11), phòng thứ tư trúng đòn → chuỗi về 0.
	for i in 3:
		ev.append(_e(Events.ROOM_STARTED, {"room_type": "chien_dau"}))
		ev.append(_e(Events.ROOM_CLEARED, {"room_type": "chien_dau"}))
	ev.append(_e(Events.ROOM_STARTED, {"room_type": "tinh_anh"}))
	ev.append(_e(Events.PLAYER_HIT, {"amount": 5}))
	ev.append(_e(Events.ROOM_CLEARED, {"room_type": "tinh_anh"}))
	# Hồ Tinh: pha 3 không trúng đòn → hạ.
	ev.append(_e(Events.BOSS_APPEARED, {"kind": "ho_tinh"}))
	ev.append(_e(Events.PHASE_CHANGED, {"kind": "ho_tinh", "phase": 3}))
	ev.append(_e(Events.BOSS_DEFEATED, {"kind": "ho_tinh", "sub_boss": false}))
	tr.feed(ev)
	var st := RunState.new()
	st.chapter = 2
	var tk := tr.tong_ket(st, "thang")
	t.eq(int(tk["dem"]["quai_ha"]), 1, "quái phụ không tính")
	t.eq(int(tk["dem"]["ne"]), 2, "2 Né!")
	t.eq(int(tk["dem"]["sat_trung"]), 1, "1 sắt nung")
	t.eq(int(tk["dem"]["pha_giap"]), 1, "1 phá giáp Mộc Tinh")
	t.eq(int(tk["dem"]["so_hanh"]), 5, "5 hành")
	t.eq(bool(tk["co"]["song_ky"]), twin != "", "Song Kỹ")
	t.check(bool(tk["co"]["ho_tinh_pha3_sach"]), "Hồ Tinh pha 3 sạch")
	t.eq(int(tk["khong_xuoc_lien"]), 0, "chuỗi đứt ở phòng trúng đòn")
	t.eq(int(tk["dem"]["khong_xuoc_lien_max"]), 11, "đỉnh chuỗi 8 + 3 = 11")
	t.eq(tk["trum_gap"], PackedStringArray(["ho_tinh"]), "trùm đã gặp")
	var p := _p()
	var got := ThanhTuu.record_run(p, tk)
	for id: String in ["tt09", "tt12", "tt15"]:
		t.check(got.has(id), "trong lượt xong %s" % id)
	t.check(not got.has("tt14"), "2 Né! chưa đủ 100")
	# Hồ Tinh trúng đòn ở pha 3 → không.
	var tr2 := TheoDoiLuot.new(rd)
	tr2.feed([_e(Events.PHASE_CHANGED, {"kind": "ho_tinh", "phase": 3}), _e(Events.PLAYER_HIT, {"amount": 3}),
		_e(Events.BOSS_DEFEATED, {"kind": "ho_tinh"})])
	t.check(not bool(tr2.tong_ket(st, "thang")["co"]["ho_tinh_pha3_sach"]), "trúng đòn pha 3: không Chín đuôi")
	return true


## Một lao (chương 1, Lao Đồng, không Kim) và Không cần phúc (không hồi sinh, Thần khí ở cả hai Miếu) chỉ khi THẮNG.
func test_theo_doi_luot_mot_lao_khong_can_phuc(t: Object) -> bool:
	var tr := TheoDoiLuot.new()
	var relic := {"kind": RunDecision.SHRINE, "value": "relic"}
	tr.feed([_e(Events.DECISION_APPLIED, relic), _e(Events.DECISION_APPLIED, relic)])
	var st := RunState.new()
	st.chapter = 1
	st.weapon_id = "lao_dong"
	var won := tr.tong_ket(st, "thang")
	t.check(bool(won["co"]["mot_lao"]), "thắng chương 1 bằng Lao Đồng, không Kim")
	t.check(bool(won["co"]["khong_can_phuc"]), "2 Thần khí Miếu, không hồi sinh")
	t.check(not bool(tr.tong_ket(st, "thua")["co"]["mot_lao"]), "thua: không")
	tr.feed([_e(Events.PLAYER_REVIVED, {"how": "gem"})])
	t.check(not bool(tr.tong_ket(st, "thang")["co"]["khong_can_phuc"]), "có hồi sinh: không")
	return true


# --- Thử thách ngày ---------------------------------------------------------------------------------------------

## 02 §9: seed = YYYYMMDD; cùng ngày → cùng luật / chương / hành (tất định); 2 luật khác nhau trong pool; chương chưa mở → chương cao nhất mở.
func test_thu_thach_tat_dinh_theo_ngay(t: Object) -> bool:
	t.eq(ThuThach.seed_for("20261029"), 20261029, "seed = ngày")
	t.eq(ThuThach.rules_for("20261029"), ThuThach.rules_for("20261029"), "cùng ngày cùng luật")
	var r := ThuThach.rules_for("20261029")
	t.eq(r.size(), mini(2, ThuThach.pool().size()), "2 luật")
	if r.size() == 2:
		t.check(r[0] != r[1], "2 luật khác nhau")
	for id in r:
		t.check(ThuThach.pool().has(id), "luật %s trong pool có hiệu lực" % id)
	t.eq(ThuThach.all_rule_ids().size(), 10, "10 luật (02 §9)")
	var trong := _p()
	# Tổng chữ số: 20261028 → 21 (%3 = 0) chương 1; 20261029 → 22 (%3 = 1) chương 2; 20261030 → 14 (%3 = 2) chương 3.
	t.eq(ThuThach.chapter_for(trong, "20261028"), 1, "seed%3=0 → chương 1")
	t.eq(ThuThach.chapter_for(trong, "20261029"), 1, "chương 2 chưa mở → chương 1")
	t.eq(ThuThach.chapter_for(_p({"chuong_thang": [1]}), "20261029"), 2, "đã mở → chương 2")
	t.eq(ThuThach.chapter_for(_p({"chuong_thang": [1]}), "20261030"), 2, "chương 3 chưa mở → cao nhất đã mở (2)")
	t.eq(ThuThach.chapter_for(_p({"chuong_thang": [1, 2]}), "20261030"), 3, "đã mở → chương 3")
	t.eq(ThuThach.element_for("20261029"), ThuThach.element_for("20261029"), "hành tất định")
	t.check(ThuThach.ELEMENTS.has(ThuThach.element_for("20261101")), "hành hợp lệ")
	var h := ThuThach.header_patch(trong, "20261029", "lao_dong")
	t.eq(str(h["thu_thach"]), "20261029", "tiêu đề: thu_thach = ngày")
	t.eq(int(h["seed"]), 20261029, "tiêu đề: seed")
	t.eq(Array(h["thu_thach_luat"]["luat"]), Array(r), "tiêu đề: luật")
	return true


## Chỉ Rìu: Rìu Xéo nếu đã mở, không thì Lao Đồng; Phúc trời: 3 kỹ năng Quý không trùng, tất định.
func test_thu_thach_chi_riu_va_phuc_troi(t: Object) -> bool:
	var day := ""
	for d in range(1, 29):
		var s := "202611%02d" % d
		if ThuThach.rules_for(s).has("chi_riu"):
			day = s
			break
	t.check(day != "", "có ngày có Chỉ Rìu trong tháng 11")
	if day != "":
		t.eq(ThuThach.weapon_for(_p(), day, "no_dong"), "lao_dong", "chưa mở Rìu → Lao Đồng")
		t.eq(ThuThach.weapon_for(_p({"vu_khi": {"lao_dong": 1, "riu_xeo": 2}}), day), "riu_xeo", "đã mở Rìu → Rìu Xéo")
	var sk := ThuThach.start_skills(_p(), "20261029")
	t.eq(sk.size(), 3, "3 kỹ năng Quý")
	for id in sk:
		t.eq(str((RulesData.get_default().skills[id] as Dictionary).get("bac", "")), "quy", "%s bậc Quý" % id)
	t.eq(Array(sk), Array(ThuThach.start_skills(_p(), "20261029")), "tất định")
	var uniq := {}
	for id in sk:
		uniq[id] = true
	t.eq(uniq.size(), sk.size(), "không trùng")
	return true


## 04 §2.2, 02 §9: thắng lần đầu trong ngày 300 vỏ sò + 10 ngọc (+100 mốc phòng 10), chơi lại không thưởng; tới phòng 10 thua: 100.
func test_thu_thach_thuong_mot_lan_moi_ngay(t: Object) -> bool:
	var p := _p()
	var a := ThuThach.apply_reward(p, "20261029", 7, false)
	t.eq([int(a["vo_so"]), int(a["ngoc_trai"])], [0, 0], "phòng 7 thua: không thưởng")
	a = ThuThach.apply_reward(p, "20261029", 12, false)
	t.eq(int(a["vo_so"]), 100, "tới phòng 10: 100 vỏ sò")
	a = ThuThach.apply_reward(p, "20261029", 20, true)
	t.eq([int(a["vo_so"]), int(a["ngoc_trai"])], [300, 10], "thắng: 300 + 10 (mốc phòng 10 đã nhận)")
	t.check(ThuThach.won_today(p, "20261029"), "Đã nhận hôm nay")
	t.eq(int(p["dem"]["thu_thach_thang"]), 1, "đếm thắng thử thách (tt23)")
	a = ThuThach.apply_reward(p, "20261029", 20, true)
	t.eq([int(a["vo_so"]), int(a["ngoc_trai"])], [0, 0], "chơi lại: không thưởng thêm")
	t.eq([int(p["vo_so"]), int(p["ngoc_trai"])], [400, 10], "hồ sơ: 400 vỏ sò, 10 ngọc")
	a = ThuThach.apply_reward(p, "20261030", 20, true)
	t.eq([int(a["vo_so"]), int(a["ngoc_trai"])], [400, 10], "ngày mới thắng ngay: 100 + 300, 10 ngọc")
	return true


# --- Trang phục ---------------------------------------------------------------------------------------------------

## 04 §6: 4 trang phục; mặc định có sẵn; Đông Sơn mua 300 ngọc; Long Vương chỉ qua Ấn Thủy Phủ; Hắc Long 300 ngọc hoặc thắng Ác Mộng c3.
func test_trang_phuc_mua_mac_va_dieu_kien(t: Object) -> bool:
	t.eq(TrangPhuc.ids(), PackedStringArray(["tp_mac_dinh", "tp_long_vuong", "tp_dong_son", "tp_hac_long"]), "4 trang phục 04 §6")
	var p := _p({"ngoc_trai": 299})
	t.eq(TrangPhuc.equipped(p), "tp_mac_dinh", "mặc định")
	t.eq(TrangPhuc.state(p, "tp_mac_dinh"), TrangPhuc.EQUIPPED, "đang dùng")
	t.eq(TrangPhuc.state(p, "tp_dong_son"), TrangPhuc.NO_GEMS, "299 ngọc: thiếu")
	t.eq(TrangPhuc.state(p, "tp_long_vuong"), TrangPhuc.SEAL_ONLY, "Long Vương: có trong Ấn Thủy Phủ")
	t.check(not TrangPhuc.buy(p, "tp_dong_son"), "thiếu ngọc: không mua")
	p["ngoc_trai"] = 650
	t.check(TrangPhuc.buy(p, "tp_dong_son"), "mua Đông Sơn")
	t.eq(int(p["ngoc_trai"]), 350, "trừ 300 ngọc")
	t.check(not TrangPhuc.buy(p, "tp_long_vuong"), "Long Vương không bán bằng ngọc")
	t.check(TrangPhuc.equip(p, "tp_dong_son"), "mặc Đông Sơn")
	t.eq(TrangPhuc.equipped(p), "tp_dong_son", "đang mặc Đông Sơn")
	t.check(not TrangPhuc.equip(p, "tp_hac_long"), "chưa có Hắc Long: không mặc")
	CuaHang.grant(p, CuaHang.AN_THUY_PHU)
	t.eq(TrangPhuc.state(p, "tp_long_vuong"), TrangPhuc.OWNED, "Ấn Thủy Phủ cấp Long Vương")
	t.check(TrangPhuc.equip(p, "tp_mac_dinh"), "về mặc định")
	t.eq(str(p["trang_phuc_dung"]), "", "mặc định lưu là \"\"")
	t.eq(TrangPhuc.summary(p), "dung=tp_mac_dinh,co=tp_dong_son+tp_long_vuong", "kiem trang_phuc")
	t.check(TrangPhuc.material("tp_mac_dinh") == null, "mặc định: không shader")
	var m := TrangPhuc.material("tp_hac_long")
	t.check(m != null and m.shader != null, "Hắc Long: ShaderMaterial")
	if m != null:
		t.check(float(m.get_shader_parameter("doi_ao")) == 1.0, "đổi nhóm áo")
	return true


# --- Rương ngày ---------------------------------------------------------------------------------------------------

## 04 §7.1: nội dung theo thứ (T2 150, T3 5 ngọc, T4 200, T5 150 + 1 đổi thẻ dự trữ, T6 250, T7 10 ngọc, CN 300); 1 lần/ngày.
func test_ruong_ngay_theo_thu_mot_lan(t: Object) -> bool:
	# 26/10/2026 là thứ Hai.
	var expect := [["20261026", "thu2", {"vo_so": 150}], ["20261027", "thu3", {"ngoc_trai": 5}], ["20261028", "thu4", {"vo_so": 200}],
		["20261029", "thu5", {"vo_so": 150, "doi_the_du_tru": 1}], ["20261030", "thu6", {"vo_so": 250}],
		["20261031", "thu7", {"ngoc_trai": 10}], ["20261101", "cn", {"vo_so": 300}]]
	for row: Array in expect:
		t.eq(Lich.thu(str(row[0])), str(row[1]), "thứ của %s" % row[0])
		t.eq(RuongNgay.contents(str(row[0])), row[2], "rương %s" % row[1])
	var p := _p()
	t.eq(RuongNgay.open(p, "20261029"), {"vo_so": 150, "doi_the_du_tru": 1}, "mở thứ Năm")
	t.eq([int(p["vo_so"]), int(p["doi_the_du_tru"])], [150, 1], "hồ sơ +150, +1 dự trữ")
	t.eq(RuongNgay.open(p, "20261029"), {}, "mở lại cùng ngày: không")
	t.eq(RuongNgay.summary(p, "20261029"), "thu5:vo_so=150+doi_the_du_tru=1,mo=co", "kiem ruong")
	t.check(not RuongNgay.opened_today(p, "20261030"), "ngày sau mở lại được")
	t.eq(Profile.run_profile().has("doi_the_du_tru"), int(Profile.data().get("doi_the_du_tru", 0)) > 0, "run_profile chỉ có dự trữ khi > 0")
	return true


## Lich: ngày giả thắng đồng hồ máy; ngày sai dạng bị bỏ.
func test_lich_ngay_gia(t: Object) -> bool:
	var old := Lich.ngay_gia
	Lich.ngay_gia = "20261029"
	t.eq(Lich.hom_nay(), "20261029", "ngày giả")
	Lich.ngay_gia = "2026-10"
	t.eq(Lich.hom_nay(), Time.get_date_string_from_system().replace("-", ""), "sai dạng → đồng hồ máy")
	Lich.ngay_gia = old
	t.check(not Lich.hop_le("20261329"), "tháng 13 sai")
	return true


# --- Luyện trùm -------------------------------------------------------------------------------------------------

## 02 §9: chỉ trùm đã gặp; tiêu đề vào thẳng phòng trùm, 8 / 16 kỹ năng tất định theo seed, Long Khí 50; trùm phụ hết lượt khi hạ.
func test_luyen_trum_tieu_de(t: Object) -> bool:
	var p := _p({"trum_da_gap": ["thuong_luong"], "trum_da_ha": ["ngu_tinh"]})
	var av := LuyenTrum.available(p)
	t.check(av.has("thuong_luong") and av.has("ngu_tinh"), "gặp / hạ → Luyện được")
	t.check(not av.has("ho_tinh"), "chưa gặp Hồ Tinh")
	t.eq(LuyenTrum.kind_of_page("trum_ngu_tinh"), "ngu_tinh", "trang trùm → trùm")
	t.eq(LuyenTrum.kind_of_page("quai_tom_binh"), "", "trang quái → không")
	var rp := {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []}
	var sub := LuyenTrum.make_header(rp, "thuong_luong", 7, "lao_dong")
	var b := LuyenTrum.boss("thuong_luong")
	t.eq(int(sub["go_loi"]["phong_dau"]), int(b["phong"]), "vào thẳng phòng trùm phụ")
	t.eq(int(sub["cai_dat_luat"]["het_sau"]), int(b["phong"]), "hạ trùm phụ là hết lượt")
	t.eq(str(sub["cai_dat_luat"]["luyen_trum"]), "thuong_luong", "đánh dấu Luyện trùm")
	t.eq(str(sub["go_loi"]["ky_nang"]).split(",", false).size(), LuyenTrum.SKILLS_SUB, "8 kỹ năng")
	t.eq(float(sub["go_loi"]["long_khi"]), 50.0, "Long Khí 50")
	t.eq(var_to_str(LuyenTrum.make_header(rp, "thuong_luong", 7, "lao_dong")), var_to_str(sub), "tất định theo seed")
	var boss := LuyenTrum.make_header(rp, "ngu_tinh", 7, "lao_dong")
	t.eq(int(boss["go_loi"]["phong_dau"]), int(LuyenTrum.boss("ngu_tinh")["phong"]), "phòng trùm chương")
	t.check(not (boss["cai_dat_luat"] as Dictionary).has("het_sau"), "trùm chương: thắng là hết lượt tự nhiên")
	t.eq(str(boss["go_loi"]["ky_nang"]).split(",", false).size(), LuyenTrum.SKILLS_BOSS, "16 kỹ năng")
	t.check(LuyenTrum.is_practice(boss), "is_practice")
	# Lượt thật dựng được, vào đúng phòng, có trùm.
	var w := World.new()
	w.start(boss)
	t.eq(w.state.room_index, int(LuyenTrum.boss("ngu_tinh")["phong"]), "World vào phòng trùm")
	t.eq(w.player.hp, w.player.hp_max, "máu đầy")
	return true


# --- Phần hồ sơ sau lượt -----------------------------------------------------------------------------------------

## 04 §2.2: lần đầu hạ trùm phụ 20 / trùm 50; kỹ năng mở theo trùm; Ác Mộng lần đầu 100 (+ Hắc Long chương 3); Luyện trùm: không gì.
func test_ket_thuc_luot_thuong_va_luyen_trum(t: Object) -> bool:
	var rd := RulesData.get_default()
	var p := _p()
	var tk := {"dem": {"quai_ha": 40, "hoa_rong": 3}, "co": {}, "trum_gap": ["thuong_luong", "ngu_tinh"],
		"trum_ha": [{"kind": "thuong_luong", "sub_boss": true}, {"kind": "ngu_tinh", "sub_boss": false}], "khong_xuoc_lien": 4}
	var practice := KetThucLuot.apply(p, tk, {"che_do": "luyen_trum", "ket_qua": "thang", "chuong": 1})
	t.eq(int(practice["ngoc"]), 0, "Luyện trùm: 0 ngọc")
	t.eq(int(p["dem"]["quai_ha"]), 0, "Luyện trùm: không đếm")
	t.eq((p["trum_da_ha"] as Array).size(), 0, "Luyện trùm: không lần đầu hạ trùm")
	var r := KetThucLuot.apply(p, tk, {"che_do": "thuong", "ket_qua": "thang", "chuong": 1, "do_kho": "thuong"}, rd)
	t.eq(int(r["ngoc"]), 70, "lần đầu hạ Thuồng Luồng 20 + Ngư Tinh 50")
	t.eq(int(p["ngoc_trai"]), 70, "ngọc vào hồ sơ")
	t.eq(int(p["dem"]["quai_ha"]), 40, "đếm quái hạ")
	t.eq(int(p["dem"]["khong_xuoc_lien"]), 4, "chuỗi phòng sạch")
	t.check((p["trum_da_gap"] as Array).has("ngu_tinh"), "trùm đã gặp")
	var unlocked := 0
	for sid: String in rd.skills:
		if str((rd.skills[sid] as Dictionary).get("mo_khoa", "")) in ["thuong_luong", "ngu_tinh"]:
			unlocked += 1
			t.check((p["ky_nang_mo"] as Array).has(sid), "mở kỹ năng %s" % sid)
	t.eq((r["ky_nang"] as Array).size(), unlocked, "báo kỹ năng mới")
	r = KetThucLuot.apply(p, tk, {"che_do": "thuong", "ket_qua": "thang", "chuong": 1, "do_kho": "thuong"}, rd)
	t.eq(int(r["ngoc"]), 0, "hạ lại: không thưởng")
	var night := KetThucLuot.apply(p, {"dem": {}, "co": {}, "trum_ha": []}, {"che_do": "thuong", "ket_qua": "thang", "chuong": 3,
		"do_kho": "ac_mong"}, rd)
	t.eq(int(night["ngoc"]), 100, "lần đầu thắng Ác Mộng: 100")
	t.check(TrangPhuc.owns(p, "tp_hac_long"), "Ác Mộng chương 3: Hắc Long")
	return true


## Rương thứ Năm: lượt dùng dự trữ thì hồ sơ trừ đi; Thư Tịch mỗi 10 trang 30 ngọc, một lần mỗi mốc.
func test_ket_thuc_luot_du_tru_va_moc_thu_tich(t: Object) -> bool:
	var p := _p({"doi_the_du_tru": 2})
	KetThucLuot.apply(p, {}, {"che_do": "thuong", "doi_the_du_tru_da_dung": 1})
	t.eq(int(p["doi_the_du_tru"]), 1, "dùng 1 → còn 1")
	var pages: Array = []
	for pg: Variant in ThuTich.pages():
		if pages.size() < 21:
			pages.append(str((pg as Dictionary)["id"]))
	p["thu_tich"] = pages
	t.eq(KetThucLuot.codex_milestones(p), 60, "21 trang: 2 mốc × 30")
	t.eq(KetThucLuot.codex_milestones(p), 0, "không trả lại")
	return true


# --- Hồ sơ v2 ---------------------------------------------------------------------------------------------------

## 1 → 2: long_vuong_giap → tp_long_vuong; trum_da_gap bù từ trum_da_ha; khóa mới bù mặc định.
func test_ho_so_chuyen_1_len_2(t: Object) -> bool:
	var v1 := {"save_version": 1, "trang_phuc_co": ["long_vuong_giap"], "trang_phuc_dung": "long_vuong_giap",
		"trum_da_ha": ["thuong_luong"], "trum_da_gap": []}
	Profile.last_migration = []
	var d := Profile.migrate(v1)
	t.eq(Profile.last_migration, [1], "chạy 1 → 2")
	t.eq(int(d["save_version"]), 2, "save_version 2")
	t.eq(d["trang_phuc_co"], ["tp_long_vuong"], "đổi id trang phục")
	t.eq(str(d["trang_phuc_dung"]), "tp_long_vuong", "đang mặc đổi id")
	t.eq(d["trum_da_gap"], ["thuong_luong"], "đã hạ → đã gặp")
	t.check(Profile.defaults().has("thu_tich_moc"), "khóa thu_tich_moc")
	t.check((Profile.defaults()["cai_dat"] as Dictionary).has("giam_chuyen_dong"), "cài đặt Giảm chuyển động")
	return true
