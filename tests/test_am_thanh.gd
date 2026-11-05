extends RefCounted
## Test âm thanh (luồng E): danh sách âm hợp lệ, file nạp được, chọn kênh, tra sự kiện → âm; hành vi chạy thật trong
## cây cảnh (tests/cay_am_thanh.gd, tiến trình Godot con) và luật âm lượng/loa nhỏ/nối lặp (tools/sinh_am/kiem_am.py).
## Mỗi hàm test_*(t) gọi t.check / t.eq và trả true ở cuối (quy ước của tests/run_tests.gd).

const M1_SFX: Array[String] = [
	"sfx_lao_nem", "sfx_trung_quai", "sfx_chi_mang", "sfx_quai_chet", "sfx_tinh_anh_chet", "sfx_nguoi_trung",
	"sfx_ne", "sfx_hoa_rong", "sfx_hoa_rong_ket", "sfx_long_khi_day", "sfx_nhat_so", "sfx_the_lat",
	"sfx_the_hiem", "sfx_chon_the", "sfx_cua_mo", "sfx_quai_hien", "sfx_dan_dich", "sfx_bao_truoc",
	"sfx_trum_chet", "sfx_ui_cham",
]


const M1_THEM: Array[String] = [
	"sfx_huc", "sfx_hoi_mau", "sfx_trum_gam", "sfx_song_quet", "sfx_nuoc_lan", "sfx_nuoc_troi", "sfx_rong_trung",
	"sfx_no_toa", "sfx_mieu", "sfx_ky_nang_quy", "sfx_ky_nang_than", "sfx_trong_danh", "sfx_can_chet", "sfx_the_quy",
]


func _manifest() -> Dictionary:
	return AudioDirector.load_manifest(AudioDirector.MANIFEST_PATH)


func test_danh_sach_hop_le(t: Object) -> bool:
	var m: Dictionary = _manifest()
	t.check(not m.is_empty(), "danh_sach.json phải có (chạy tools/sinh_am/tat_ca.py)")
	var errs: PackedStringArray = AudioDirector.validate_manifest(m)
	t.eq(errs.size(), 0, "lỗi danh sách âm: %s" % ", ".join(errs))
	return true


func test_du_bo_am_m1(t: Object) -> bool:
	var m: Dictionary = _manifest()
	var sfx: Dictionary = m.get("hieu_ung", {}) as Dictionary
	var so_m1: int = 0
	for id: String in sfx:
		if str((sfx[id] as Dictionary).get("nhom", "")) == "m1":
			so_m1 += 1
	t.eq(so_m1, 20, "M1 cần đúng 20 hiệu ứng ưu tiên (08 §1)")
	for id: String in M1_SFX:
		t.check(sfx.has(id), "thiếu %s" % id)
	var music: Dictionary = m.get("nhac", {}) as Dictionary
	t.check(music.has("nh_c1"), "thiếu nh_c1")
	t.check(music.has("nh_trum"), "thiếu nh_trum")
	var trum: Dictionary = music.get("nh_trum", {}) as Dictionary
	t.check((trum.get("lop", {}) as Dictionary).has("lop2"), "nh_trum cần lớp 2 (trống dồn, 06 §7.2)")
	# dan_dich giới hạn 3 tiếng; mặc định 4 (06 §7.4)
	t.eq(int((sfx.get("sfx_dan_dich", {}) as Dictionary).get("toi_da", 0)), 3, "sfx_dan_dich tối đa 3 tiếng")
	t.eq(int((sfx.get("sfx_trung_quai", {}) as Dictionary).get("toi_da", 0)), 4, "sfx_trung_quai tối đa 4 tiếng")
	# âm bổ sung cho nội dung M1 (Thuồng Luồng, Hóa Rồng, Miếu, kỹ năng theo bậc, cận chết, Thần khí)
	for id: String in M1_THEM:
		t.check(sfx.has(id), "thiếu %s (nội dung M1)" % id)
	t.check(bool((sfx.get("sfx_can_chet", {}) as Dictionary).get("lap", false)), "sfx_can_chet phải lặp")
	return true


func test_nap_duoc_am(t: Object) -> bool:
	var m: Dictionary = _manifest()
	var sfx: Dictionary = m.get("hieu_ung", {}) as Dictionary
	for id: String in sfx:
		var e: Dictionary = sfx[id] as Dictionary
		var s: AudioStream = load(AudioDirector.ASSET_ROOT + str(e["tep"])) as AudioStream
		t.check(s is AudioStreamWAV, "%s phải nạp được thành AudioStreamWAV" % id)
		if s != null:
			t.check(s.get_length() > 0.02 and s.get_length() <= 5.0, "%s dài %.2f s" % [id, s.get_length()])
	var music: Dictionary = m.get("nhac", {}) as Dictionary
	for id: String in music:
		var e: Dictionary = music[id] as Dictionary
		var dai: float = float(e.get("so_o", 0)) * 4.0 * 60.0 / maxf(float(e.get("nhip", 1)), 1.0)
		var files: Array[String] = [str(e["tep"])]
		var lop: Dictionary = e.get("lop", {}) as Dictionary
		for k: String in lop:
			files.append(str(lop[k]))
		for f: String in files:
			var s: AudioStream = load(AudioDirector.ASSET_ROOT + f) as AudioStream
			t.check(s is AudioStreamOggVorbis, "%s phải là OGG Vorbis" % f)
			if s != null:
				# lặp ở đầu ô nhịp: độ dài = số nguyên ô nhịp (sai số < 1 khung)
				t.check(absf(s.get_length() - dai) < 0.05, "%s dài %.3f s, cần %.3f s" % [f, s.get_length(), dai])
	return true


func test_chon_kenh(t: Object) -> bool:
	var ids: PackedStringArray = ["a", "a", "", "b"]
	var busy: Array[bool] = [true, true, false, true]
	var started: PackedInt64Array = [100, 50, 0, 10]
	# còn chỗ cho "a" (tối đa 4) → kênh rảnh 2
	t.eq(AudioDirector.pick_voice(ids, busy, started, "a", 4), 2, "kênh rảnh đầu tiên")
	# "a" đã đủ 2 tiếng (tối đa 2) → cướp kênh "a" cũ nhất (1)
	t.eq(AudioDirector.pick_voice(ids, busy, started, "a", 2), 1, "cướp tiếng cũ nhất cùng id")
	# hết kênh rảnh → cướp kênh cũ nhất bất kỳ (3)
	var busy_all: Array[bool] = [true, true, true, true]
	var started2: PackedInt64Array = [100, 50, 70, 10]
	t.eq(AudioDirector.pick_voice(ids, busy_all, started2, "c", 4), 3, "cướp kênh cũ nhất")
	return true


func test_tra_su_kien(t: Object) -> bool:
	var table: Dictionary = (_manifest().get("su_kien", {}) as Dictionary)
	t.eq(AudioDirector.match_event(table, {"type": "enemy_hit", "crit": false}), "sfx_trung_quai", "trúng thường")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_hit", "crit": true}), "sfx_chi_mang", "chí mạng")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_killed", "elite": true}), "sfx_tinh_anh_chet", "Tinh Anh chết")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_killed", "elite": false}), "sfx_quai_chet", "quái chết")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_killed", "elite": false, "boss": false}), "sfx_quai_chet",
		"quái chết (có trường boss)")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_killed", "elite": false, "boss": true}), "sfx_trum_chet",
		"trùm phụ/trùm chết")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_killed", "elite": true, "boss": false}), "sfx_tinh_anh_chet",
		"Tinh Anh chết (có trường boss)")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_dash", "uid": 3, "kind": "ca_kiem"}), "sfx_huc", "quái húc")
	t.eq(AudioDirector.match_event(table, {"type": "boss_roar", "uid": 1}), "sfx_trum_gam", "trùm gầm")
	t.eq(AudioDirector.match_event(table, {"type": "phase_changed", "uid": 1, "phase": 2}), "sfx_trum_chuyen_pha",
		"trùm chuyển pha")
	t.eq(AudioDirector.match_event(table, {"type": "bullet_spawned", "side": "player"}), "", "đạn ta không kêu píu")
	t.eq(AudioDirector.match_event(table, {"type": "bullet_spawned", "side": "enemy"}), "sfx_dan_dich", "đạn địch")
	t.eq(AudioDirector.match_event(table, {"type": "khong_co"}), "", "sự kiện lạ")
	# mọi loại sự kiện trong bảng phải là hằng của Events (hợp đồng luồng A), sự kiện AmThanh tự suy, hoặc đã đề nghị
	# luồng A (`su_kien_de_nghi` — ghi ở bao-cao/giao-viec.md; có hằng rồi thì bỏ khỏi tools/sinh_am/hieu_ung.py).
	# Sự kiện đề nghị đã có hằng chỉ NHẮC (không tính lỗi): A thêm hằng đúng như E nhờ thì suite của A không được đỏ;
	# known_event_types chấp nhận cả hai nên luật vẫn đúng, và tat_ca.py tự bỏ loại đã có hằng khi sinh lại.
	var known: Dictionary = AudioDirector.known_event_types(_manifest())
	for ev: String in table:
		t.check(known.has(ev), "su_kien '%s' không có trong src/core/events.gd (cũng không tự suy / đề nghị)" % ev)
	var de_nghi: Dictionary = _manifest().get("su_kien_de_nghi", {}) as Dictionary
	var consts: Dictionary = (Events as Script).get_script_constant_map()
	for ev: String in de_nghi:
		if consts.values().has(ev):
			print("    NHẮC luồng E: '%s' đã có hằng trong events.gd — chạy lại tools/sinh_am/tat_ca.py (tự bỏ khỏi su_kien_de_nghi)"
				% ev)
	return true


## Điều kiện số trong luật: JSON đọc số thành float (2 → 2.0), sự kiện dùng int — phải khớp theo giá trị.
func test_dieu_kien_so(t: Object) -> bool:
	var table: Dictionary = JSON.parse_string(
		'{"phase_changed": [{"id": "sfx_pha_2", "khi": {"phase": 2}}, {"id": "sfx_pha_khac", "khi": {}}],'
		+ ' "enemy_hit": [{"id": "sfx_crit", "khi": {"crit": true}}, {"id": "sfx_hit", "khi": {}}],'
		+ ' "pickup_collected": [{"id": "sfx_so", "khi": {"kind": "vo_so"}}]}') as Dictionary
	t.eq(AudioDirector.match_event(table, {"type": "phase_changed", "phase": 2}), "sfx_pha_2", "int 2 khớp 2.0 của JSON")
	t.eq(AudioDirector.match_event(table, {"type": "phase_changed", "phase": 2.0}), "sfx_pha_2", "float 2.0 khớp")
	t.eq(AudioDirector.match_event(table, {"type": "phase_changed", "phase": 3}), "sfx_pha_khac", "3 không khớp 2")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_hit", "crit": 1}), "sfx_hit", "bool true không khớp số 1")
	t.eq(AudioDirector.match_event(table, {"type": "enemy_hit", "crit": true}), "sfx_crit", "bool khớp bool")
	t.eq(AudioDirector.match_event(table, {"type": "pickup_collected", "kind": &"vo_so"}), "sfx_so", "StringName khớp chuỗi")
	t.check(not AudioDirector.values_equal("2", 2), "chuỗi '2' không khớp số 2")
	t.check(AudioDirector.values_equal(0.1 + 0.2, 0.3), "số thực so gần đúng")
	return true


## Đường dẫn tuyệt đối tới gốc repo (cũng là res://).
func _game_dir() -> String:
	return ProjectSettings.globalize_path("res://").simplify_path()


## Hành vi chạy thật trong cây cảnh: giảm/trả nhạc khi sạch phòng/vào phòng, lớp 2 trùm, đổi bản, Ác Mộng, cach_ms,
## toi_da, shutdown. Cần frame thật nên chạy tests/cay_am_thanh.gd trong một tiến trình Godot con.
func test_cay_am_thanh(t: Object) -> bool:
	var out: Array = []
	var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"-s", "res://tests/cay_am_thanh.gd"]
	var code: int = OS.execute(OS.get_executable_path(), args, out, true)
	var text: String = "\n".join(PackedStringArray(out))
	var done: bool = false
	for line: String in text.split("\n"):
		if line.begins_with("KIEM_AM FAIL"):
			t.check(false, line.substr(8))
		elif line.begins_with("KIEM_AM OK"):
			t.check(true)
		elif line.begins_with("KIEM_AM XONG"):
			done = true
		elif line.contains("SCRIPT ERROR") or line.contains("Parse Error"):
			t.check(false, "cay_am_thanh.gd: " + line.strip_edges())
	t.check(done, "cay_am_thanh.gd không chạy xong (mã %d):\n%s" % [code, text.right(1500)])
	t.eq(code, 0, "cay_am_thanh.gd mã thoát")
	return true


## Luật âm lượng (06 §7.4) trên đúng file đang có: đỉnh, LUFS, clipping, chỗ nối lặp, loa nhỏ, ngoại lệ cao độ.
## Cần python3 + numpy/scipy + oggdec; thiếu thì bỏ qua có cảnh báo (máy CI không có công cụ sinh âm).
func test_kiem_am_python(t: Object) -> bool:
	var script: String = _game_dir().path_join("tools/sinh_am/kiem_am.py")
	if not FileAccess.file_exists(script):
		push_warning("bỏ qua kiem_am.py: không thấy %s" % script)
		return true
	var out: Array = []
	var code: int = OS.execute("python3", PackedStringArray([script, "--json"]), out, true)
	var text: String = "\n".join(PackedStringArray(out))
	var start: int = text.find("{")
	var parsed: Variant = JSON.parse_string(text.substr(start)) if start >= 0 else null
	if not parsed is Dictionary:
		if code != 0 and code != 1:
			push_warning("bỏ qua kiem_am.py (python3/numpy/scipy/oggdec chưa có? mã %d): %s" % [code, text.left(300)])
			return true
		t.check(false, "kiem_am.py không trả JSON (mã %d): %s" % [code, text.left(500)])
		return true
	var errs: Array = (parsed as Dictionary).get("loi", []) as Array
	for e: Variant in errs:
		t.check(false, "kiem_am: %s" % str(e))
	t.eq(code, 0 if errs.is_empty() else 1, "kiem_am.py mã thoát")
	t.check(((parsed as Dictionary).get("ket_qua", []) as Array).size() > 0, "kiem_am.py không đo file nào")
	return true


## Luật M1: biến thể theo nguồn sát thương / mảnh trùm, luật im lặng, trùm xuất hiện, kỹ năng theo bậc, Miếu, đòn Thuồng Luồng.
func test_luat_m1(t: Object) -> bool:
	var table: Dictionary = (_manifest().get("su_kien", {}) as Dictionary)
	var m := func(e: Dictionary) -> String: return AudioDirector.match_event(table, e)
	# Hóa Rồng: thân rồng / sóng nước kết thúc (nguồn theo src/core/long_khi.gd)
	t.eq(m.call({"type": "enemy_hit", "source": "hoa_rong", "crit": false}), "sfx_rong_trung", "thân rồng trúng quái")
	t.eq(m.call({"type": "enemy_hit", "source": "hoa_rong", "crit": false, "boss": true, "manh": "dot"}), "sfx_rong_trung",
		"thân rồng trúng đốt trùm vẫn là tiếng rồng")
	var song: Dictionary = AudioDirector.match_rule(table, {"type": "enemy_hit", "source": "song_rong", "crit": false})
	t.eq(str(song.get("id", "")), "sfx_rong_trung", "sóng nước Hóa Rồng")
	t.check(float(song.get("cao_do", 1.0)) < 1.0, "sóng nước trầm hơn thân rồng")
	# Chain trùm: đốt thân trầm/nhỏ hơn đầu; chí mạng vẫn "keng"
	var dot: Dictionary = AudioDirector.match_rule(table, {"type": "enemy_hit", "crit": false, "boss": true, "manh": "dot"})
	t.eq(str(dot.get("id", "")), "sfx_trung_quai", "trúng đốt trùm")
	t.check(float(dot.get("db", 0.0)) < 0.0 and float(dot.get("cao_do", 1.0)) < 1.0, "đốt trùm: nhỏ và trầm hơn")
	t.eq(m.call({"type": "enemy_hit", "crit": true, "boss": true, "manh": "dot"}), "sfx_chi_mang", "chí mạng trên trùm")
	# sát thương theo thời gian, vạch ngắm mờ: im
	t.eq(m.call({"type": "enemy_hit", "source": "chay", "crit": false}), "", "nhịp Cháy không kêu")
	t.eq(m.call({"type": "enemy_hit", "source": "doc", "crit": false, "boss": true}), "", "nhịp Độc trên trùm không kêu")
	t.eq(m.call({"type": "telegraph_started", "soft": true}), "", "vạch ngắm mờ (Tôm Binh) không kêu")
	t.eq(m.call({"type": "telegraph_started", "soft": false}), "sfx_bao_truoc", "báo trước thật kêu")
	t.eq(m.call({"type": "telegraph_started"}), "sfx_bao_truoc", "báo trước (không có World) kêu như M0b")
	# trùm xuất hiện gầm; quái thường lấp lánh
	t.eq(m.call({"type": "enemy_spawn_started", "boss": true}), "sfx_trum_gam", "Thuồng Luồng xuất hiện gầm")
	t.eq(m.call({"type": "enemy_spawn_started", "boss": false}), "sfx_quai_hien", "quái thường hiện")
	# kỹ năng theo bậc, Thần khí
	t.eq(m.call({"type": "skill_taken", "bac": "thuong"}), "", "kỹ năng Thường: chỉ tiếng mõ của ui")
	t.eq(m.call({"type": "skill_taken", "bac": "quy"}), "sfx_ky_nang_quy", "kỹ năng Quý")
	t.eq(m.call({"type": "skill_taken", "bac": "than"}), "sfx_ky_nang_than", "kỹ năng Thần")
	t.eq(m.call({"type": "skill_taken", "than_khi": true, "bac": "than"}), "sfx_ky_nang_than", "Thần khí")
	# Miếu, vỏ sò, Ốc Mượn Hồn vỡ vỏ
	t.eq(m.call({"type": "room_started", "room_type": "mieu"}), "sfx_mieu", "vào Miếu")
	t.eq(m.call({"type": "room_started", "room_type": "chien_dau"}), "", "phòng chiến đấu: không tiếng vào phòng")
	t.eq(m.call({"type": "pickup_collected", "kind": "vo_so", "amount": 1}), "sfx_nhat_so", "nhặt vỏ sò")
	var oc: Dictionary = AudioDirector.match_rule(table, {"type": "enemy_killed", "kind": "oc_muon_hon", "elite": false,
		"boss": false})
	t.check(str(oc.get("id", "")) == "sfx_quai_chet" and float(oc.get("cao_do", 1.0)) < 1.0, "Ốc Mượn Hồn vỡ vỏ: bụp trầm")
	t.eq(m.call({"type": "enemy_killed", "kind": "oc_muon_hon", "elite": true, "boss": false}), "sfx_tinh_anh_chet",
		"Ốc Mượn Hồn Tinh Anh vẫn là tiếng Tinh Anh")
	# Thuồng Luồng: đòn suy từ báo trước hết giờ (khi B chưa phát enemy_action) và từ enemy_action
	t.eq(m.call({"type": "telegraph_ended", "owner_kind": "thuong_luong", "kind": "quat"}), "sfx_song_quet", "quẫy đuôi")
	t.eq(m.call({"type": "telegraph_ended", "owner_kind": "thuong_luong", "kind": "vong"}), "sfx_nuoc_troi", "trồi lên")
	t.eq(m.call({"type": "telegraph_ended", "owner_kind": "tom_binh", "kind": "vach"}), "", "báo trước quái thường hết: im")
	t.eq(m.call({"type": "enemy_action", "action": "lan"}), "sfx_nuoc_lan", "lặn")
	t.eq(m.call({"type": "enemy_action", "action": "troi"}), "sfx_nuoc_troi", "trồi")
	# nguồn sát thương của kỹ năng = id kỹ năng (events.gd ENEMY_HIT)
	t.eq(m.call({"type": "enemy_hit", "source": "thuy_nuoc_xoay", "crit": false}), "", "xoáy nước nhịp 0,5 s không kêu")
	t.eq(m.call({"type": "enemy_hit", "source": "hoa_lua_lan", "crit": false}), "sfx_no_toa", "Lửa Lan nổ")
	t.eq(m.call({"type": "enemy_hit", "source": "thuy_ran_nuoc", "crit": false}), "sfx_trung_quai", "Rắn Nước chạm")
	# Hóa Rồng: sóng vỡ theo dragon_wave; bị cắt khi chuyển phòng (không sóng) thì im
	t.eq(m.call({"type": "dragon_wave", "radius": 40.0}), "sfx_hoa_rong_ket", "sóng nước cuối Hóa Rồng")
	t.eq(m.call({"type": "dragon_ended", "wave": false}), "", "Hóa Rồng bị cắt: không sóng vỡ")
	# trùm xuất hiện (lõi M1), Thần khí ở Miếu
	t.eq(m.call({"type": "boss_appeared", "uid": 5, "kind": "thuong_luong", "sub_boss": true}), "sfx_trum_gam", "trùm phụ xuất hiện")
	t.eq(m.call({"type": "relic_gained", "id": "tk_vay_rong"}), "sfx_ky_nang_than", "nhận Thần khí")
	# Thần khí theo nhịp
	t.eq(m.call({"type": "skill_proc", "id": "tk_trong_dong"}), "sfx_trong_danh", "Trống Đồng")
	t.eq(m.call({"type": "skill_proc", "id": "tk_chieng_dong"}), "sfx_cua_mo", "Chiêng Đồng")
	return true


const VAT_THE: Array[String] = [
	"sfx_vo_go", "sfx_vo_vo", "sfx_dau_chay", "sfx_vo_dau_no", "sfx_luoi_rach", "sfx_coc", "sfx_dam_da", "sfx_loi_nuoc",
	"sfx_trieu_bao", "sfx_trieu_dang", "sfx_trieu_rut", "sfx_so_mo", "sfx_so_ngoc", "sfx_nhu_vang",
]


## Thiết kế màn mới + Khắc gỗ (THIET_KE_MAN §3.4, 06 §0): luật âm của vật tương tác, địa hình, tiếng tự suy, nhũ vàng, giao diện giấy.
func test_luat_vat_the(t: Object) -> bool:
	var man: Dictionary = _manifest()
	var sfx: Dictionary = man.get("hieu_ung", {}) as Dictionary
	for id: String in VAT_THE:
		t.check(sfx.has(id), "thiếu %s (vật tương tác / nhũ vàng)" % id)
		t.eq(str((sfx.get(id, {}) as Dictionary).get("nhom", "")), "m1_vat_the", "%s thuộc nhóm m1_vat_the" % id)
	var table: Dictionary = man.get("su_kien", {}) as Dictionary
	var m := func(e: Dictionary) -> String: return AudioDirector.match_event(table, e)
	# vò sành / vò dầu rái (Props, sự kiện của lõi)
	t.eq(m.call({"type": "prop_hit", "kind": "vo", "hp": 2, "side": "player"}), "sfx_vo_go", "đạn trúng vò sành")
	t.eq(m.call({"type": "prop_hit", "kind": "vo", "hp": 1, "side": "enemy"}), "sfx_vo_go", "đạn địch trúng vò cũng kêu")
	var dau: Dictionary = AudioDirector.match_rule(table, {"type": "prop_hit", "kind": "vo_dau", "hp": 1, "side": "player"})
	t.check(str(dau.get("id", "")) == "sfx_vo_go" and float(dau.get("cao_do", 1.0)) < 1.0, "vò dầu đầy: cộc trầm hơn")
	# đòn làm vỡ: Props phát prop_hit hp 0 ngay trước prop_broken → im, chỉ còn tiếng vỡ (không "cộc" chồng "loảng xoảng")
	t.eq(m.call({"type": "prop_hit", "kind": "vo", "hp": 0, "side": "player"}), "", "đòn vỡ vò sành: im")
	t.eq(m.call({"type": "prop_hit", "kind": "vo_dau", "hp": 0, "side": "enemy"}), "", "đòn vỡ vò dầu (đạn địch): im")
	t.eq(m.call({"type": "prop_broken", "kind": "vo", "drop": "vo_so"}), "sfx_vo_vo", "vò sành vỡ")
	t.eq(m.call({"type": "prop_broken", "kind": "vo_dau", "drop": ""}), "sfx_vo_vo", "vò dầu vỡ")
	t.eq(m.call({"type": "prop_broken", "kind": "luoi", "drop": ""}), "sfx_luoi_rach", "Hóa Rồng xé lưới")
	t.eq(m.call({"type": "prop_ignited", "seconds": 0.6}), "sfx_dau_chay", "vò dầu cháy âm ỉ")
	t.eq(m.call({"type": "prop_exploded", "hit_player": true, "hits": 3}), "sfx_vo_dau_no", "vò dầu nổ")
	t.eq(m.call({"type": "enemy_hit", "source": "vo_dau", "crit": false}), "", "nổ trúng quái: tiếng nổ đã phủ, không thêm tiếng trúng")
	t.eq(m.call({"type": "player_hit", "source": "vo_dau", "amount": 14}), "sfx_nguoi_trung", "nổ trúng Long Quân vẫn kêu trúng đòn")
	t.check(float((sfx.get("sfx_dau_chay", {}) as Dictionary).get("dai", 9.0)) <= 0.62, "tiếng ngòi ≤ 0,6 s (vòng đỏ) — nối liền tiếng nổ")
	# bãi triều, sò tai tượng
	t.eq(m.call({"type": "tide_changed", "state": "bao_truoc", "seconds": 1.0}), "sfx_trieu_bao", "triều sắp dâng")
	t.eq(m.call({"type": "tide_changed", "state": "dang", "seconds": 5.0}), "sfx_trieu_dang", "triều dâng")
	t.eq(m.call({"type": "tide_changed", "state": "kho", "seconds": 8.0}), "sfx_trieu_rut", "triều rút")
	t.eq(m.call({"type": "tide_changed", "state": "kho", "seconds": -1.0}), "sfx_trieu_rut", "sạch phòng: triều rút hẳn")
	t.eq(m.call({"type": "clam_changed", "state": "mo"}), "sfx_so_mo", "sò mở")
	t.eq(m.call({"type": "clam_changed", "state": "he"}), "", "sò hé: im (đỡ ồn)")
	t.eq(m.call({"type": "clam_pearl", "amount": 8.0}), "sfx_so_ngoc", "sò nhả ngọc")
	# quái húc đâm vật chặn: huc.gd phát enemy_action "dam" + tile (ô chặn trước mặt, Grid.TILE_NAMES)
	t.eq(m.call({"type": "enemy_action", "kind": "ca_kiem", "action": "dam", "tile": "coc"}), "sfx_coc", "Cá Kiếm húc cọc")
	t.eq(m.call({"type": "enemy_action", "kind": "ca_kiem", "action": "dam", "tile": "nuoc_sau"}), "sfx_rong_trung",
		"Cá Kiếm húc mép nước sâu = nước quất (không phải rầm đá)")
	t.eq(m.call({"type": "enemy_action", "kind": "ca_kiem", "action": "dam", "tile": "tuong"}), "sfx_dam_da", "Cá Kiếm húc đá")
	t.eq(m.call({"type": "enemy_action", "kind": "ca_kiem", "action": "dam", "tile": "cua"}), "sfx_dam_da", "Cá Kiếm húc cửa đóng")
	t.eq(m.call({"type": "enemy_action", "kind": "ca_kiem", "action": "dam"}), "sfx_dam_da", "đâm không rõ ô → đá")
	t.check(not table.has("enemy_crashed"), "bỏ luật tự suy enemy_crashed (huc.gd tự báo dam)")
	var vao: Dictionary = AudioDirector.match_rule(table, {"type": "player_waded", "vao": true, "tile": "nuoc_nong"})
	t.check(str(vao.get("id", "")) == "sfx_loi_nuoc" and float(vao.get("db", 0.0)) > 0.0, "bước đầu xuống nước to hơn")
	t.eq(m.call({"type": "player_waded", "vao": false, "tile": "trieu"}), "sfx_loi_nuoc", "lội bãi triều đang dâng")
	# nhũ vàng (06 §0): kèm Hóa Rồng, kỹ năng Thần; vành thẻ Thần
	t.check(_kem_ids(sfx, "sfx_hoa_rong").has("sfx_nhu_vang"), "Hóa Rồng kèm nhũ vàng")
	t.check(_kem_ids(sfx, "sfx_ky_nang_than").has("sfx_nhu_vang"), "kỹ năng Thần kèm nhũ vàng")
	var than_ids: Array = []
	for x: Variant in (man.get("the_theo_bac", {}) as Dictionary).get("than", []) as Array:
		than_ids.append(str((x as Array)[0]))
	t.check(than_ids.has("sfx_nhu_vang"), "thẻ Thần lật có nhũ vàng")
	var thuong_ids: Array = []
	for x: Variant in (man.get("the_theo_bac", {}) as Dictionary).get("thuong", []) as Array:
		thuong_ids.append(str((x as Array)[0]))
	t.check(not thuong_ids.has("sfx_nhu_vang"), "thẻ Thường không có nhũ (≤ 5% khoảnh khắc 'đã')")
	t.check(not _kem_ids(sfx, "sfx_long_khi_day").has("sfx_nhu_vang"), "Long Khí đầy không phải nhũ")
	# giao diện giấy + mực: lật giấy, đóng triện
	t.check(str((sfx.get("sfx_the_lat", {}) as Dictionary).get("mo_ta", "")).contains("giấy"), "lật thẻ = lật giấy dó")
	t.check(str((sfx.get("sfx_chon_the", {}) as Dictionary).get("mo_ta", "")).contains("triện"), "chọn thẻ = đóng triện")
	t.eq(str((sfx.get("sfx_chon_the", {}) as Dictionary).get("bus", "")), "GiaoDien", "đóng triện ở bus Giao diện")
	# tự suy được khai trong danh sách
	var tu_suy: Dictionary = man.get("su_kien_tu_suy", {}) as Dictionary
	t.check(tu_suy.has("player_waded") and not tu_suy.has("enemy_crashed"), "danh sách khai sự kiện tự suy (lội nước)")
	t.check(float((man.get("loi_nuoc", {}) as Dictionary).get("buoc_px", 0.0)) > 4.0, "loi_nuoc.buoc_px")
	# kiểm tiếng kèm: thiếu id → lỗi danh sách
	var hong: Dictionary = man.duplicate(true)
	((hong["hieu_ung"] as Dictionary)["sfx_hoa_rong"] as Dictionary)["kem"] = [["sfx_khong_co", 0.0, 1.0]]
	var errs: PackedStringArray = AudioDirector.validate_manifest(hong)
	t.check(errs.size() == 1 and errs[0].contains("sfx_khong_co"), "tiếng kèm trỏ id lạ → lỗi: %s" % [errs])
	return true


const VT := preload("res://tests/test_core_vat_the.gd")


## Hợp đồng chuỗi lõi ↔ luật âm vật tương tác (review E): mọi `khi.state` / `khi.kind` / `khi.tile` của luật phải là tên lõi thật
## (Props.TIDE_NAMES, Props.CLAM_NAMES, Grid.TILE_NAMES) — lõi đổi tên một trạng thái thì test đỏ thay vì tiếng câm.
func test_hop_dong_ten_vat_the(t: Object) -> bool:
	var table: Dictionary = _manifest().get("su_kien", {}) as Dictionary
	var ten: Dictionary = {
		Events.TIDE_CHANGED: {"state": Props.TIDE_NAMES},
		Events.CLAM_CHANGED: {"state": Props.CLAM_NAMES},
		Events.PROP_HIT: {"kind": Grid.TILE_NAMES},
		Events.PROP_BROKEN: {"kind": Grid.TILE_NAMES},
		Events.ENEMY_ACTION: {"tile": Grid.TILE_NAMES},
		"player_waded": {"tile": Grid.TILE_NAMES},
	}
	for ty: String in ten:
		t.check(table.has(ty), "danh sách có luật %s" % ty)
		var n_khoa: int = 0
		for r: Variant in table.get(ty, []) as Array:
			var khi: Dictionary = (r as Dictionary).get("khi", {}) as Dictionary
			for k: String in ten[ty]:
				if khi.has(k):
					n_khoa += 1
					var names: PackedStringArray = (ten[ty] as Dictionary)[k]
					t.check(names.has(str(khi[k])), "%s.khi.%s = \"%s\" không có trong tên lõi %s" % [ty, k, khi[k], names])
		if ty != "player_waded":
			t.check(n_khoa > 0, "%s có luật lọc theo tên lõi" % ty)
	return true


## Kịch bản World thật (lõi luồng A) → AudioDirector.match_event: vò dầu vỡ/cháy/nổ, nhịp triều, sò mở/nhả ngọc ra đúng tiếng.
func test_vat_the_world_that(t: Object) -> bool:
	var table: Dictionary = _manifest().get("su_kien", {}) as Dictionary
	var ids := func(ev: Array[Dictionary]) -> Array:
		var out: Array = []
		for e: Dictionary in ev:
			var id: String = AudioDirector.match_event(table, e)
			if id != "":
				out.append(id)
		return out
	# vò dầu rái: đòn 1 cộc, đòn 2 vỡ (không cộc chồng) + ngòi, rồi nổ
	var w: World = VT.sandbox_rows(VT.rows_with({8: "#...x..........#"}))
	w.player.pos = Grid.cell_center(Vector2i(8, 20))
	w.player.cooldown = 1.0e6
	var a := Vector2i(4, 8)
	var s1: Array = ids.call(VT.shoot_cell(w, a, "player"))
	t.check(s1.has("sfx_vo_go"), "đòn 1 vò dầu: sfx_vo_go (%s)" % [s1])
	var s2: Array = ids.call(VT.shoot_cell(w, a, "player"))
	t.check(s2.has("sfx_vo_vo") and s2.has("sfx_dau_chay"), "đòn 2: vỡ + ngòi (%s)" % [s2])
	t.check(not s2.has("sfx_vo_go"), "đòn vỡ không kèm tiếng cộc (%s)" % [s2])
	var s3: Array = ids.call(VT.run(w, 40))
	t.check(s3.has("sfx_vo_dau_no"), "vò dầu nổ: sfx_vo_dau_no (%s)" % [s3])
	# bãi triều: một chu kỳ đủ ba tiếng
	var rows := VT.open_rows()
	for y in range(10, 16):
		rows[y] = "#tttttttttttttt#"
	var wt: World = VT.sandbox_rows(rows, 3)
	wt.player.cooldown = 1.0e6
	var st: Array = ids.call(VT.run(wt, 2 * 840))
	for id: String in ["sfx_trieu_bao", "sfx_trieu_dang", "sfx_trieu_rut"]:
		t.check(st.has(id), "nhịp triều thật phát %s" % id)
	# sò tai tượng: mở rồi nhả ngọc
	var wc: World = VT.sandbox_rows(VT.rows_with({8: "#.......z......#"}))
	wc.player.cooldown = 1.0e6
	var sc: Array = []
	for _i in 2000:
		sc.append_array(ids.call(wc.step(InputFrame.new())))
		if wc.props.clam_state == Props.Clam.OPEN:
			break
	t.check(sc.has("sfx_so_mo"), "sò mở thật: sfx_so_mo (%s)" % [sc])
	var sp: Array = ids.call(VT.shoot_cell(wc, Vector2i(8, 8), "player"))
	t.check(sp.has("sfx_so_ngoc"), "sò nhả ngọc thật: sfx_so_ngoc (%s)" % [sp])
	return true


func _kem_ids(sfx: Dictionary, id: String) -> Array:
	var out: Array = []
	for k: Variant in (sfx.get(id, {}) as Dictionary).get("kem", []) as Array:
		out.append(str((k as Array)[0]))
	return out


## Hàm thuần của tiếng tự suy: bước lội nước, ô quái húc đâm vào.
func test_tu_suy_vat_the(t: Object) -> bool:
	var s := 20.0
	t.eq(AudioDirector.wade_step(false, false, 5.0, 3.0, s), [0, 0.0], "ngoài nước: im, xóa tích lũy")
	t.eq(AudioDirector.wade_step(false, true, 0.0, 1.5, s), [2, 0.0], "đang đi bước xuống nước: tiếng đầu")
	t.eq(AudioDirector.wade_step(false, true, 0.0, 0.0, s), [0, 0.0], "triều dâng dưới chân đứng yên: im")
	t.eq(AudioDirector.wade_step(true, true, 12.0, 3.0, s), [0, 15.0], "chưa đủ một bước")
	t.eq(AudioDirector.wade_step(true, true, 18.0, 3.0, s), [1, 1.0], "đủ 20 px: một bước, giữ phần dư")
	t.eq(AudioDirector.wade_step(true, true, 0.0, 70.0, s), [1, 10.0], "khung dài: một tiếng, phần dư kẹp ≤ nửa bước")
	t.eq(AudioDirector.wade_step(true, true, 3.0, 0.0, s), [0, 3.0], "đứng yên trong nước: im")
	# 1 s đi trong nước ở tốc chạy chậm 25%: ≈ 2–4 tiếng bước (không thành tiếng ồn liên tục)
	var acc: float = 0.0
	var n: int = 0
	var on: bool = false
	for i: int in 60:
		var r: Array = AudioDirector.wade_step(on, true, acc, 60.0 * 0.75 / 60.0 * 1.0, s)
		on = true
		acc = float(r[1])
		if int(r[0]) != 0:
			n += 1
	t.check(n >= 2 and n <= 4, "1 s lội nước ở 45 px/s: %d tiếng bước" % n)
	return true


## Bổ sung trường từ World thật (lượt mới, phòng 1): quái, báo trước mờ, kỹ năng theo bậc, Thần khí, máu.
func test_bo_sung_tu_world(t: Object) -> bool:
	var st := RunState.new()
	st.seed_value = 4242
	st.debug = {"bat_tu": true}
	var w := World.new()
	w.start(st.to_header())
	var spawn: Dictionary = {}
	for e: Dictionary in w.take_events():
		if str(e["type"]) == "enemy_spawn_started":
			spawn = e
			break
	t.check(not spawn.is_empty(), "phòng 1 có quái hiện")
	if spawn.is_empty():
		return true
	var en: Enemy = w.find_enemy(int(spawn["uid"]))
	var hit: Dictionary = AudioDirector.enrich_event({"type": "enemy_hit", "uid": en.uid, "crit": false, "source": "dan"}, w)
	t.eq(str(hit.get("kind", "")), en.kind, "enemy_hit có kind")
	t.eq(bool(hit.get("boss", true)), false, "enemy_hit có boss = false")
	t.check(not hit.has("hp_ratio"), "quái thường không cần hp_ratio")
	var raw: Dictionary = {"type": "enemy_hit", "uid": en.uid}
	AudioDirector.enrich_event(raw, w)
	t.check(not raw.has("kind"), "không sửa sự kiện gốc (view cũng đọc)")
	# báo trước mờ (vạch ngắm) — thêm thẳng vào World cho test
	var tg := Telegraph.line(en.pos, Vector2.DOWN, 100.0, 4.0, 0.5, en.uid, 8.0)
	tg.uid = 777
	tg.soft = true
	w.telegraphs.append(tg)
	var te: Dictionary = AudioDirector.enrich_event({"type": "telegraph_started", "uid": 777, "kind": "vach", "owner": en.uid}, w)
	t.eq(bool(te.get("soft", false)), true, "telegraph_started có soft")
	t.eq(str(te.get("owner_kind", "")), en.kind, "telegraph_started có owner_kind")
	t.eq(AudioDirector.match_event(_manifest().get("su_kien", {}) as Dictionary, te), "", "vạch mờ thật trong World: im")
	w.telegraphs.erase(tg)
	# kỹ năng: bậc đọc từ assets/data/ky_nang.json
	var quy: String = ""
	for id: String in w.rules.skills:
		if str((w.rules.skills[id] as Dictionary).get("bac", "")) == "quy":
			quy = id
			break
	t.check(not quy.is_empty(), "ky_nang.json có kỹ năng Quý")
	t.eq(str(AudioDirector.enrich_event({"type": "skill_taken", "id": quy, "stacks": 1}, w).get("bac", "")), "quy", "bậc Quý")
	var tk: Dictionary = AudioDirector.enrich_event({"type": "skill_taken", "id": "tk_trong_dong", "stacks": 1}, w)
	t.check(bool(tk.get("than_khi", false)) and str(tk.get("bac", "")) == "than", "Thần khí → than_khi, bậc Thần")
	var ph: Dictionary = AudioDirector.enrich_event({"type": "player_hit", "amount": 10, "hp": 50}, w)
	t.eq(int(ph.get("hp_max", 0)), w.player.hp_max, "player_hit có hp_max")
	t.eq(int(ph.get("hp", 0)), 50, "giữ hp của sự kiện")
	t.eq(AudioDirector.enrich_event({"type": "enemy_hit", "uid": en.uid}, null).size(), 2, "không World: giữ nguyên")
	return true


## Báo trước hết giờ → "đòn vừa ra" chỉ khi chủ còn sống và chưa tự phát enemy_action.
func test_bao_truoc_het(t: Object) -> bool:
	var pending: Dictionary = {
		1: {"type": "telegraph_ended", "uid": 1, "kind": "quat", "owner": 10},
		2: {"type": "telegraph_ended", "uid": 2, "kind": "vong", "owner": 11},
		3: {"type": "telegraph_ended", "uid": 3, "kind": "vong", "owner": 12},
		4: {"type": "telegraph_ended", "uid": 4, "kind": "vach", "owner": 10},
	}
	var live: Dictionary = {4: true}            # 4 còn hiện
	var alive: Dictionary = {10: true, 12: true}  # chủ 11 đã chết
	var actions: Dictionary = {12: true}        # chủ 12 tự phát enemy_action
	var out: Array[Dictionary] = AudioDirector.ended_telegraphs(pending, live, alive, actions)
	t.eq(out.size(), 1, "chỉ 1 đòn ra thật")
	t.eq(int(out[0]["uid"]) if not out.is_empty() else -1, 1, "đòn của chủ 10")
	t.eq(pending.size(), 1, "còn đúng báo trước đang hiện")
	t.check(pending.has(4), "báo trước 4 vẫn chờ")
	# trùm chuyển pha: World xóa báo trước của trùm còn sống — bỏ khỏi danh sách chờ, không suy thành đòn vừa ra
	var pha: Dictionary = {
		5: {"type": "telegraph_ended", "uid": 5, "kind": "quat", "owner": 20},
		6: {"type": "telegraph_ended", "uid": 6, "kind": "vong", "owner": 20},
		7: {"type": "telegraph_ended", "uid": 7, "kind": "vong", "owner": 21},
	}
	AudioDirector.drop_owner_telegraphs(pha, 20)
	t.eq(pha.keys(), [7], "chuyển pha: bỏ mọi báo trước của trùm 20, giữ của chủ khác")
	var out_pha: Array[Dictionary] = AudioDirector.ended_telegraphs(pha, {}, {20: true, 21: true}, {})
	t.eq(out_pha.size(), 1, "sau chuyển pha chỉ còn đòn của chủ 21")
	return true


## Nhạc theo phòng, cận chết (trễ), chuỗi cao độ, đổi cao độ không lặp, chọn kênh theo ưu tiên, trộn bus.
func test_tron_am(t: Object) -> bool:
	var m: Dictionary = _manifest()
	var music: Dictionary = m.get("nhac", {}) as Dictionary
	var map: Dictionary = m.get("nhac_theo_phong", {}) as Dictionary
	var quiet: Array = m.get("phong_yen", []) as Array
	t.eq(AudioDirector.music_for_room(map, music, "phu", "nh_c1", quiet), ["nh_trum", false], "trùm phụ → nh_trum")
	t.eq(AudioDirector.music_for_room(map, music, "trum", "nh_c1", quiet), ["nh_trum", false], "trùm → nh_trum")
	t.eq(AudioDirector.music_for_room(map, music, "chien_dau", "nh_c1", quiet), ["nh_c1", false], "phòng thường → nhạc chương")
	var mieu: Array = AudioDirector.music_for_room(map, music, "mieu", "nh_c1", quiet)
	if music.has("nh_lang"):
		t.eq(mieu, ["nh_lang", false], "Miếu → nh_lang")
	else:
		t.eq(mieu, ["nh_c1", true], "Miếu (chưa có nh_lang) → nhạc chương, giảm 6 dB")
	t.eq(AudioDirector.music_for_room(map, music, "cho", "nh_c1", quiet), ["nh_lang", false], "Chợ → nh_lang")
	# Làng + kết quả lượt (story 004): nh_lang lặp; st_thang / st_thua là đoạn ngắn không lặp
	t.eq(str(m.get("nhac_lang", "")), "nh_lang", "nhac_lang = nh_lang")
	t.check(bool((music.get("nh_lang", {}) as Dictionary).get("lap", false)), "nh_lang lặp")
	# story 006: nh_c3 (chương 3) và nh_ket (lời kết) đều là bản lặp (06 §7.2 "6 bản lặp")
	for lid: String in ["nh_c3", "nh_ket"]:
		t.check(music.has(lid) and bool((music[lid] as Dictionary).get("lap", false)), "%s: bản lặp" % lid)
	t.eq(str(m.get("nhac_ket", "")), "nh_ket", "nhac_ket = nh_ket")
	var res: Dictionary = m.get("nhac_ket_qua", {}) as Dictionary
	t.eq(AudioDirector.music_for_result(res, music, "thang"), "st_thang", "thắng → st_thang")
	t.eq(AudioDirector.music_for_result(res, music, "het_lat_cat"), "st_thang", "hết lát cắt (qua phòng) → st_thang")
	t.eq(AudioDirector.music_for_result(res, music, "thua"), "st_thua", "thua → st_thua")
	t.eq(AudioDirector.music_for_result(res, music, "bo"), "", "bỏ lượt → không đoạn ngắn (tắt nhạc dần)")
	t.eq(AudioDirector.music_for_result({"thang": "st_khong_co"}, music, "thang"), "", "bản không có → tắt nhạc dần")
	for sid: String in ["st_thang", "st_thua"]:
		t.check(music.has(sid) and not bool((music[sid] as Dictionary).get("lap", true)), "%s: đoạn ngắn lap = false" % sid)
	# cận chết: vào ≤ 25%, ra > 32%, chết tắt
	t.check(AudioDirector.low_hp_state(false, 0.25, 0.25, 0.32), "25% → bật")
	t.check(not AudioDirector.low_hp_state(false, 0.30, 0.25, 0.32), "30% từ trên xuống → chưa bật")
	t.check(AudioDirector.low_hp_state(true, 0.30, 0.25, 0.32), "đang bật, hồi lên 30% → vẫn bật (trễ)")
	t.check(not AudioDirector.low_hp_state(true, 0.40, 0.25, 0.32), "hồi lên 40% → tắt")
	t.check(not AudioDirector.low_hp_state(true, 0.0, 0.25, 0.32), "chết → tắt")
	# chuỗi cao độ vỏ sò
	var sfx: Dictionary = m.get("hieu_ung", {}) as Dictionary
	var cfg: Dictionary = (sfx.get("sfx_nhat_so", {}) as Dictionary).get("chuoi", {}) as Dictionary
	t.check(not cfg.is_empty(), "sfx_nhat_so có chuỗi cao độ")
	t.eq(AudioDirector.chain_count(-1, -1000000, 0, 350), 0, "lần đầu")
	t.eq(AudioDirector.chain_count(0, 0, 100, 350), 1, "liên tiếp +1")
	t.eq(AudioDirector.chain_count(5, 0, 1000, 350), 0, "ngắt quá lâu → về 0")
	t.check(is_equal_approx(AudioDirector.chain_pitch(3, 0.035, 8), 1.105), "3 bước × 3,5%")
	t.check(is_equal_approx(AudioDirector.chain_pitch(20, 0.035, 8), 1.28), "trần 8 bước")
	# đổi cao độ: trong biên, không sát lần trước
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var last: float = 0.0
	var ok_range: bool = true
	var ok_apart: bool = true
	for i: int in 200:
		var r: float = AudioDirector.pick_jitter(rng, 0.05, last)
		ok_range = ok_range and absf(r) <= 0.05 + 1e-6
		ok_apart = ok_apart and absf(r - last) >= 0.05 * 0.3 - 1e-6
		last = r
	t.check(ok_range, "đổi cao độ trong ±5%")
	t.check(ok_apart, "hai lần liền nhau cách ≥ 30% biên độ")
	t.eq(AudioDirector.pick_jitter(rng, 0.0, 0.0), 0.0, "cao_do 0 → không đổi")
	# nhạc nhường: hai tiếng lớn chồng nhau → mức sâu hơn, hết giữ muộn hơn (không trả nhạc sớm)
	t.eq(AudioDirector.yield_plan(0.0, 0.0, -8.0, 3.0), [-8.0, 3.0], "không đang nhường → lùi theo tiếng mới")
	t.eq(AudioDirector.yield_plan(-8.0, 2.5, -3.0, 0.3), [], "trùm chết đang giữ, trúng đòn nông + ngắn → bỏ qua")
	t.eq(AudioDirector.yield_plan(-8.0, 0.5, -4.0, 1.4), [-8.0, 1.4], "nông hơn nhưng giữ lâu hơn → giữ −8 tới mốc mới")
	t.eq(AudioDirector.yield_plan(-4.0, 1.0, -8.0, 0.3), [-8.0, 1.0], "sâu hơn nhưng ngắn → −8, giữ phần còn lại 1 s")
	t.eq(AudioDirector.yield_plan(-2.0, 0.0, -3.0, 0.3), [-3.0, 0.3], "đang trả lại (−2) → lùi sâu hơn theo tiếng mới")
	# thẻ theo bậc (02 §12): trống đồng chỉ cho thẻ Thần
	var tiers: Dictionary = m.get("the_theo_bac", {}) as Dictionary
	var quy_ids: Array = []
	for x: Variant in tiers.get("quy", []) as Array:
		quy_ids.append(str((x as Array)[0]))
	var than_ids: Array = []
	for x: Variant in tiers.get("than", []) as Array:
		than_ids.append(str((x as Array)[0]))
	t.check(not quy_ids.is_empty() and not quy_ids.has("sfx_the_hiem"), "thẻ Quý không có trống đồng: %s" % [quy_ids])
	t.check(quy_ids.size() >= 2, "thẻ Quý khác thẻ Thường (thêm một lớp tiếng)")
	t.check(than_ids.has("sfx_the_hiem"), "thẻ Thần có trống đồng")
	# chọn kênh theo ưu tiên: hết kênh → cướp kênh ưu tiên thấp nhất (cũ nhất), không cướp kênh ưu tiên cao hơn
	var ids: PackedStringArray = ["a", "b", "c", "d"]
	var busy: Array[bool] = [true, true, true, true]
	var started: PackedInt64Array = [10, 20, 5, 30]
	var prios: PackedInt32Array = [1, 0, 3, 0]
	t.eq(AudioDirector.pick_voice(ids, busy, started, "x", 4, prios, 1), 1, "cướp kênh ưu tiên 0 cũ nhất")
	t.eq(AudioDirector.pick_voice(ids, busy, started, "x", 4, PackedInt32Array([3, 3, 3, 3]), 1), -1,
		"mọi kênh ưu tiên cao hơn → bỏ tiếng mới")
	t.eq(AudioDirector.pick_voice(ids, busy, started, "x", 4, PackedInt32Array([3, 3, 3, 3]), 3), 2,
		"cùng ưu tiên 3 → cướp kênh cũ nhất")
	t.eq(int((sfx["sfx_dan_dich"] as Dictionary).get("uu_tien", -1)), 0, "píu đạn là tiếng nền")
	t.eq(int((sfx["sfx_nguoi_trung"] as Dictionary).get("uu_tien", -1)), 3, "trúng đòn không bao giờ bị cướp")
	t.eq(int((sfx["sfx_trum_chet"] as Dictionary).get("uu_tien", -1)), 3, "trùm chết không bao giờ bị cướp")
	# trộn bus: nhạc thấp hơn hiệu ứng
	var bus: Dictionary = m.get("bus", {}) as Dictionary
	var bn: Dictionary = bus["Nhac"] as Dictionary
	var bh: Dictionary = bus["HieuUng"] as Dictionary
	var nhac_db: float = linear_to_db(float(bn["mac_dinh"])) + float(bn.get("tron_db", 0.0))
	var hu_db: float = linear_to_db(float(bh["mac_dinh"])) + float(bh.get("tron_db", 0.0))
	t.check(nhac_db < hu_db - 3.0, "bus Nhac mặc định thấp hơn HieuUng ≥ 3 dB (%.1f / %.1f)" % [nhac_db, hu_db])
	return true


## Nhạc mỗi chương (chuong.json → `nhac`) có trong danh_sach.json và là bản lặp; chương 4 (bản 1.1, docs/10 §4 #15)
## có bản riêng nh_c4, không mượn nh_c3; chương 5 (bản 1.2, docs/11 §2 #17) có nh_c5, không còn tạm nh_c1.
## Trùm phụ / trùm chương 4–5 vẫn nh_trum (nhac_theo_phong).
func test_nhac_chuong_co_ban_lap(t: Object) -> bool:
	var m: Dictionary = _manifest()
	var music: Dictionary = m.get("nhac", {}) as Dictionary
	var rules := RulesData.get_default()
	var mong: Array[String] = ["nh_c1", "nh_c2", "nh_c3", "nh_c4", "nh_c5"]
	for n: int in range(1, mong.size() + 1):
		var ch: Dictionary = rules.chapter(n)
		t.check(not ch.is_empty(), "chuong.json có chương %d" % n)
		var id: String = str(ch.get("nhac", ""))
		t.eq(id, mong[n - 1], "chương %d nhạc" % n)
		t.check(music.has(id) and bool((music.get(id, {}) as Dictionary).get("lap", false)),
			"chương %d: '%s' phải có trong danh_sach.json và là bản lặp" % [n, id])
	var c4: Dictionary = music.get("nh_c4", {}) as Dictionary
	t.eq(int(c4.get("so_o", 0)), 30, "nh_c4: 30 ô")
	t.near(float(c4.get("nhip", 0)), 90.0, 0.001, "nh_c4: 90 BPM (30 ô = 80,0 s)")
	var map: Dictionary = m.get("nhac_theo_phong", {}) as Dictionary
	var quiet: Array = m.get("phong_yen", []) as Array
	for loai: String in ["phu", "trum"]:
		t.eq(AudioDirector.music_for_room(map, music, loai, "nh_c4", quiet), ["nh_trum", false], "chương 4 %s → nh_trum" % loai)
	t.eq(AudioDirector.music_for_room(map, music, "chien_dau", "nh_c4", quiet), ["nh_c4", false], "chương 4 phòng thường → nh_c4")
	var c5: Dictionary = music.get("nh_c5", {}) as Dictionary
	t.eq(int(c5.get("so_o", 0)), 32, "nh_c5: 32 ô")
	t.near(float(c5.get("nhip", 0)), 96.0, 0.001, "nh_c5: 96 BPM (32 ô = 80,0 s)")
	t.check(ResourceLoader.exists(AudioDirector.ASSET_ROOT + str(c5.get("tep", ""))), "nh_c5: có file OGG đã nhập")
	for loai: String in ["phu", "trum"]:
		t.eq(AudioDirector.music_for_room(map, music, loai, "nh_c5", quiet), ["nh_trum", false], "chương 5 %s → nh_trum" % loai)
	t.eq(AudioDirector.music_for_room(map, music, "chien_dau", "nh_c5", quiet), ["nh_c5", false], "chương 5 phòng thường → nh_c5")
	return true


## 1.2 Ngựa Sắt (docs/11 §2 #3): Thánh Gióng dùng đúng lõi Hóa Rồng (`kieu` "rong") — audio.gd thêm `nhan_vat` vào
## sự kiện dragon_* khi không phải Long Quân; luật Gióng: vó ngựa sắt + lửa khi bắt đầu, nổ lửa khi kết — không gầm rồng,
## không sóng vỡ. Long Quân không đổi (sự kiện không thêm trường, vẫn sfx_hoa_rong / _ket).
func test_ngua_sat_khong_gam_rong(t: Object) -> bool:
	var m: Dictionary = _manifest()
	var table: Dictionary = m.get("su_kien", {}) as Dictionary
	var sfx: Dictionary = m.get("hieu_ung", {}) as Dictionary
	var giong := {"type": Events.DRAGON_STARTED, "kieu": LongKhi.KIEU_RONG, "nhan_vat": RunState.THANH_GIONG}
	var bat: String = AudioDirector.match_event(table, giong)
	t.eq(bat, "sfx_vo_ngua", "Ngựa Sắt bắt đầu → vó ngựa sắt + lửa")
	t.check(bat != "sfx_hoa_rong", "Gióng không phát tiếng gầm rồng")
	t.check(sfx.has("sfx_vo_ngua"), "danh_sach.json có sfx_vo_ngua")
	var ket: String = AudioDirector.match_event(table, {"type": Events.DRAGON_WAVE, "kieu": LongKhi.KIEU_RONG,
		"nhan_vat": RunState.THANH_GIONG})
	t.check(ket != "" and ket != "sfx_hoa_rong_ket", "kết Ngựa Sắt không phát sóng vỡ (%s)" % ket)
	t.eq(AudioDirector.match_event(table, {"type": Events.DRAGON_STARTED, "kieu": LongKhi.KIEU_RONG}), "sfx_hoa_rong",
		"Hóa Rồng của Long Quân vẫn gầm")
	t.eq(AudioDirector.match_event(table, {"type": Events.DRAGON_WAVE}), "sfx_hoa_rong_ket", "Long Quân giữ sóng vỡ")
	# enrich_event đọc nhân vật từ World thật
	for nv: String in [RunState.LAC_LONG_QUAN, RunState.THANH_GIONG]:
		var st := RunState.new()
		st.seed_value = 4242
		st.nhan_vat = nv
		var w := World.new()
		w.start(st.to_header())
		w.take_events()
		var ev: Dictionary = AudioDirector.enrich_event({"type": Events.DRAGON_STARTED, "kieu": LongKhi.KIEU_RONG}, w)
		if nv == RunState.LAC_LONG_QUAN:
			t.check(not ev.has("nhan_vat"), "Long Quân: sự kiện Hóa Rồng không thêm trường")
			t.eq(AudioDirector.match_event(table, ev), "sfx_hoa_rong", "Long Quân (World) → gầm rồng")
		else:
			t.eq(str(ev.get("nhan_vat", "")), RunState.THANH_GIONG, "Gióng: enrich thêm nhan_vat")
			t.eq(AudioDirector.match_event(table, ev), "sfx_vo_ngua", "Gióng (World) → vó ngựa sắt")
			var wv: Dictionary = AudioDirector.enrich_event({"type": Events.DRAGON_WAVE}, w)
			t.check(AudioDirector.match_event(table, wv) != "sfx_hoa_rong_ket", "Gióng (World) kết không sóng vỡ")
	return true
