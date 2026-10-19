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
		t.check(known.has(ev), "su_kien '%s' không có trong scripts/core/events.gd (cũng không tự suy / đề nghị)" % ev)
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


## Luật M1: biến thể theo nguồn sát thương / mảnh trùm, luật im lặng, trùm xuất hiện, kỹ năng theo bậc, Miếu, đòn Thuồng Luồng.
func test_luat_m1(t: Object) -> bool:
	var table: Dictionary = (_manifest().get("su_kien", {}) as Dictionary)
	var m := func(e: Dictionary) -> String: return AudioDirector.match_event(table, e)
	# Hóa Rồng: thân rồng / sóng nước kết thúc (nguồn theo scripts/core/long_khi.gd)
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
	# kỹ năng: bậc đọc từ data/ky_nang.json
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
