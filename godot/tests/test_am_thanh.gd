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
	# mọi loại sự kiện trong bảng phải là hằng của Events (hợp đồng luồng A)
	var known: Dictionary = {}
	var consts: Dictionary = (Events as Script).get_script_constant_map()
	for k: String in consts:
		if consts[k] is String:
			known[consts[k]] = true
	for ev: String in table:
		t.check(known.has(ev), "su_kien '%s' không có trong scripts/core/events.gd" % ev)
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


## Đường dẫn tuyệt đối tới games/lac-long-quan/ (cha của godot/).
func _game_dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()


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
