extends RefCounted
## Màn Kết quả "Bị hạ bởi: <quái> (<đòn>)" + mẹo (05 §4.8; chơi thử story 005: in mã thô "Hồ Tinh (mua_lua)", "Yêu Binh Khiên (dam_giao)",
## mẹo "lách giữa hai viên" cho lửa cáo đuổi, "vạch" cho mưa lửa là vòng). Danh sách id đòn **rút từ dữ liệu và mã AI**, không liệt kê tay:
## - trùm của chương 1–2 (`chuong.json` trum_phu / trum → `assets/data/trum/<id>.json` › don.*.ten + ac_mong_them.don.*.ten) + "cham";
## - quái thường chương 1–2 (`quai.json` › ai → `src/core/ai/<ai>.gd`): chuỗi cuối trong lời gọi `spawn_enemy_bullet(` / `damage_player(`
##   và `contact_attack = "<id>"`; mặc định chạm thân "cham" (Enemy.contact_attack);
## - vật thể không chủ (`src/core/props.gd`: damage_player(..., SRC_X) → hằng SRC_X).
## Mỗi id phải có tên `don.<id>` (vi + en) trong chuoi.csv; killer_text không bao giờ in id thô; mỗi đòn có sát thương của trùm chương 2
## và mỗi quái chương 2 có mẹo riêng (vi + en) trong meo.json.

const CSV := "res://localization/chuoi.csv"
const TIPS := "res://assets/data/meo.json"


static func _csv_keys() -> Dictionary:
	var keys := {}
	var f := FileAccess.open(CSV, FileAccess.READ)
	while f != null and not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() >= 3 and row[1] != "" and row[2] != "":
			keys[row[0]] = true
	return keys


static func _json(path: String) -> Dictionary:
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


## Đòn của trùm `id` theo dữ liệu: {ten: có_sát_thương}.
static func _boss_attacks(id: String) -> Dictionary:
	var d := _json("res://assets/data/trum/%s.json" % id)
	var out := {"cham": true}
	var all: Dictionary = (d.get("don", {}) as Dictionary).duplicate()
	all.merge((d.get("ac_mong_them", {}) as Dictionary).get("don", {}) if d.get("ac_mong_them") is Dictionary else {})
	for k: String in all:
		var row: Dictionary = all[k]
		var hurts := false
		for f: String in row:
			if f.begins_with("st"):
				hurts = true
		out[str(row.get("ten", k))] = hurts
	return out


## Id đòn mà một file mã AI phát ra (chuỗi cuối của lời gọi gây sát thương / đặt id chạm thân).
static func _code_attacks(path: String) -> PackedStringArray:
	var src := FileAccess.get_file_as_string(path)
	var out := PackedStringArray()
	var consts := {}
	var rc := RegEx.create_from_string("const\\s+(SRC_[A-Z_]+)\\s*:?=\\s*\"([a-z_]+)\"")
	for m in rc.search_all(src):
		consts[m.get_string(1)] = m.get_string(2)
	var r_lit := RegEx.create_from_string("\"([a-z_]+)\"\\)\\s*(:|$)")
	var r_const := RegEx.create_from_string("(SRC_[A-Z_]+)\\)\\s*(:|$)")
	var r_contact := RegEx.create_from_string("contact_attack\\s*=\\s*\"([a-z_]+)\"")
	for line in src.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		if line.find("spawn_enemy_bullet(") >= 0 or line.find("damage_player(") >= 0:
			var m := r_lit.search(line)
			if m != null:
				out.append(m.get_string(1))
			var mc := r_const.search(line)
			if mc != null and consts.has(mc.get_string(1)):
				out.append(str(consts[mc.get_string(1)]))
		var mk := r_contact.search(line)
		if mk != null:
			out.append(mk.get_string(1))
	return out


## [[kind, attack], ...] mọi cặp quái/trùm chương 1–2 + vật thể ("" , id) có thể là nguyên nhân chết.
static func death_causes() -> Array:
	var out: Array = []
	var chuong := _json("res://assets/data/chuong.json")
	for c: Dictionary in chuong.get("chuong", []):
		if int(c.get("id", 0)) > 2:
			continue
		for k: String in ["trum_phu", "trum"]:
			if c.has(k):
				for atk: String in _boss_attacks(str(c[k])):
					out.append([str(c[k]), atk])
	var quai: Dictionary = _json("res://assets/data/quai.json")
	for q: Dictionary in quai.get("quai", []):
		if int(q.get("chuong", 0)) > 2:
			continue
		var ais: Array = q["ai"] if q.get("ai") is Array else [q.get("ai")]
		var ids := PackedStringArray(["cham"])
		for ai: Variant in ais:
			ids.append_array(_code_attacks("res://src/core/ai/%s.gd" % str(ai)))
		for atk in ids:
			out.append([str(q["id"]), atk])
	for atk in _code_attacks("res://src/core/props.gd"):
		out.append(["", atk])
	return out


func test_moi_don_gay_chet_chuong_1_2_co_ten_dich(t: Object) -> bool:
	var keys := _csv_keys()
	var causes := death_causes()
	t.check(causes.size() > 30, "rút được đủ nguyên nhân chết từ dữ liệu + mã (%d)" % causes.size())
	var seen := {}
	for pair: Array in causes:
		var kind := str(pair[0])
		var atk := str(pair[1])
		if seen.has("%s/%s" % pair):
			continue
		seen["%s/%s" % pair] = true
		t.check(keys.has("don.%s" % atk) or keys.has("don.%s.%s" % [kind, atk]),
			"thiếu tên đòn don.%s (vi + en) trong chuoi.csv (của %s)" % [atk, kind if kind != "" else "vật thể"])
	# Các đòn chơi thử thấy in mã thô phải có trong danh sách rút ra (danh sách không rỗng nhầm).
	for must: String in ["lua_cao", "mua_lua", "dam_giao", "bong_no", "vo_cheo", "phan_than", "bao_lua", "bay_kep", "lau_chay"]:
		var found := false
		for pair: Array in causes:
			if str(pair[1]) == must:
				found = true
		t.check(found, "rút được id đòn %s" % must)
	return true


func test_bi_ha_khong_in_ma_tho(t: Object) -> bool:
	var old := TranslationServer.get_locale()
	for lang: String in ["vi", "en"]:
		TranslationServer.set_locale(lang)
		for pair: Array in death_causes():
			var kind := str(pair[0])
			var atk := str(pair[1])
			var hit := {"source": "dan", "owner_kind": kind, "attack": atk} if kind != "" else {"source": atk, "owner_kind": "", "attack": atk}
			var s := RunOverlay.killer_text(hit)
			t.check(s.find("(%s)" % atk) < 0 and s != atk and (kind == "" or s.find(kind) < 0),
				"%s: \"%s\" in mã thô (%s / %s)" % [lang, s, kind, atk])
		# Thiếu khóa: tên chung, không phải id.
		var miss := RunOverlay.killer_text({"source": "dan", "owner_kind": "ho_tinh_gia", "attack": "don_chua_co"})
		t.check(miss.find("don_chua_co") < 0 and miss.find("ho_tinh_gia") < 0, "%s: thiếu khóa → tên chung (%s)" % [lang, miss])
	TranslationServer.set_locale("vi")
	t.eq(RunOverlay.killer_text({"source": "mua_lua", "owner_kind": "ho_tinh", "attack": "mua_lua"}), "Hồ Tinh (mưa lửa)", "vi: mưa lửa")
	t.eq(RunOverlay.killer_text({"source": "cham:yeu_binh", "owner_kind": "yeu_binh", "attack": "dam_giao"}), "Yêu Binh Khiên (đâm giáo)",
		"vi: đâm giáo")
	TranslationServer.set_locale(old)
	return true


## Mẹo riêng (vi + en) cho mọi đòn có sát thương của Cáo Ba Đuôi / Hồ Tinh và cho chạm thân / đòn của 5 quái chương 2; tip_for chọn đúng mẹo đó.
func test_meo_chuong_2_theo_tung_don(t: Object) -> bool:
	var meo := _json(TIPS)
	var chuong := _json("res://assets/data/chuong.json")
	var c2: Dictionary = {}
	for c: Dictionary in chuong.get("chuong", []):
		if int(c.get("id", 0)) == 2:
			c2 = c
	var old := TranslationServer.get_locale()
	for boss: String in [str(c2.get("trum_phu", "")), str(c2.get("trum", ""))]:
		var tk: Dictionary = (meo.get("trum", {}) as Dictionary).get(boss, {})
		t.check(not tk.is_empty(), "meo.json › trum.%s" % boss)
		var atks := _boss_attacks(boss)
		for atk: String in atks:
			if not bool(atks[atk]):
				continue   # đòn không gây sát thương (gọi Cáo Lửa) — chết do Cáo Lửa thì lấy mẹo của Cáo Lửa
			var row: Dictionary = (tk.get("don", {}) as Dictionary).get(atk, {})
			t.check(not (row.get("vi", []) as Array).is_empty() and not (row.get("en", []) as Array).is_empty(),
				"mẹo trum.%s.don.%s (vi + en)" % [boss, atk])
			TranslationServer.set_locale("vi")
			var tip := RunOverlay.tip_for({"source": "dan", "owner_kind": boss, "attack": atk}, 0)
			t.check(not row.is_empty() and (row["vi"] as Array).has(tip), "%s/%s → mẹo riêng (%s)" % [boss, atk, tip])
	var quai: Dictionary = _json("res://assets/data/quai.json")
	for q: Dictionary in quai.get("quai", []):
		if int(q.get("chuong", 0)) != 2:
			continue
		var id := str(q["id"])
		var qk: Dictionary = (meo.get("quai", {}) as Dictionary).get(id, {})
		t.check(not (qk.get("vi", []) as Array).is_empty() and not (qk.get("en", []) as Array).is_empty(), "meo.json › quai.%s (vi + en)" % id)
		t.check((qk.get("don", {}) as Dictionary).has("cham"), "mẹo quai.%s.don.cham" % id)
	TranslationServer.set_locale("vi")
	var rain := RunOverlay.tip_for({"source": "mua_lua", "owner_kind": "ho_tinh", "attack": "mua_lua"}, 0)
	t.check(rain.find("vòng") >= 0 and rain.find("vạch") < 0, "mưa lửa: mẹo nói vòng, không nói vạch (%s)" % rain)
	var fox := RunOverlay.tip_for({"source": "dan", "owner_kind": "ho_tinh", "attack": "lua_cao"}, 1)
	t.check(fox.find("lách giữa hai viên") < 0 and fox.find("quay chậm") >= 0, "lửa cáo: mẹo chạy vòng (%s)" % fox)
	var spear := RunOverlay.tip_for({"source": "cham:yeu_binh", "owner_kind": "yeu_binh", "attack": "dam_giao"}, 0)
	t.check(spear.find("40 px") >= 0, "đâm giáo: mẹo riêng (%s)" % spear)
	var trap := RunOverlay.tip_for({"source": "bay_kep", "owner_kind": "", "attack": "bay_kep"}, 0)
	t.check(trap.find("bẫy kẹp") >= 0, "bẫy kẹp: mẹo riêng (%s)" % trap)
	TranslationServer.set_locale(old)
	return true


## Chơi thử B 29/10 lỗi 4: Ngư Tinh (trùm cuối chương 1) không có mẹo riêng — chết vì "há miệng" chỉ có mẹo chung. MỌI trùm trong
## Duyệt RC 30/10 N8: chết vì Cua Đá "kẹp càng" chỉ có mẹo chung ("Giữ khoảng cách…"). Mọi quái thường chương 1 (quai.json chuong 1): có mẹo
## chung vi + en ở meo.json › quai.<id> và mẹo riêng vi + en cho TỪNG đòn có thể hạ người chơi (death_causes: chạm thân "cham" + mọi id đòn
## trong mã AI của con đó, kể cả `contact_attack` như kep_cang); tip_for chọn đúng mẹo riêng đó ở cả hai ngôn ngữ.
func test_moi_don_quai_chuong_1_co_meo_rieng(t: Object) -> bool:
	var meo := _json(TIPS)
	var quai: Dictionary = _json("res://assets/data/quai.json")
	var c1 := {}
	for q: Dictionary in quai.get("quai", []):
		if int(q.get("chuong", 0)) == 1:
			c1[str(q["id"])] = q.get("tham_so_ai", {})
	# Đòn của AI dùng chung chỉ bật khi con đó có tham số bật (mặc định trong mã = tắt): đâm giáo (khien.gd, Yêu Binh `cung_khien`),
	# bóng giả nổ (ban_thang.gd, Hồ Ly `bong_chu_ky` > 0), dậm đất (ban_toa.gd, Mộc Nhân `st_vong` > 0).
	var gate := {"dam_giao": "cung_khien", "bong_no": "bong_chu_ky", "dam_dat": "st_vong"}
	t.check(c1.has("cua_da"), "chương 1 có Cua Đá")
	var old := TranslationServer.get_locale()
	var seen := 0
	for pair: Array in death_causes():
		var kind := str(pair[0])
		if not c1.has(kind):
			continue
		var atk := str(pair[1])
		var ts: Dictionary = c1[kind]
		if gate.has(atk) and float(ts.get(str(gate[atk]), 0.0)) <= 0.0:
			continue
		seen += 1
		var qk: Dictionary = (meo.get("quai", {}) as Dictionary).get(kind, {})
		t.check(not (qk.get("vi", []) as Array).is_empty() and not (qk.get("en", []) as Array).is_empty(), "meo.json › quai.%s (vi + en)" % kind)
		var row: Dictionary = (qk.get("don", {}) as Dictionary).get(atk, {})
		t.check(not (row.get("vi", []) as Array).is_empty() and not (row.get("en", []) as Array).is_empty(),
			"mẹo quai.%s.don.%s (vi + en)" % [kind, atk])
		if row.is_empty():
			continue
		for lang: String in ["vi", "en"]:
			TranslationServer.set_locale(lang)
			var hit := {"source": "cham:" + kind if atk == "cham" else "dan", "owner_kind": kind, "attack": "" if atk == "cham" else atk}
			var tip := RunOverlay.tip_for(hit, 0)
			t.check((row.get(lang, []) as Array).has(tip), "%s/%s/%s → mẹo riêng (%s)" % [lang, kind, atk, tip])
	t.check(seen >= c1.size(), "đã soát mọi quái chương 1 (%d cặp)" % seen)
	TranslationServer.set_locale("vi")
	var crab := RunOverlay.tip_for({"source": "cham:cua_da", "owner_kind": "cua_da", "attack": "kep_cang"}, 0)
	t.check(crab.find("càng") >= 0, "Cua Đá kẹp càng: mẹo nói về càng (%s)" % crab)
	TranslationServer.set_locale(old)
	return true


## `assets/data/trum/*.json` (rút từ thư mục, không liệt kê tay): mỗi đòn `don.*.ten` + `ac_mong_them.don.*.ten` + chạm thân "cham" có mẹo
## riêng vi + en ở meo.json › trum.<id>.don.<đòn> và tip_for chọn đúng mẹo đó; mỗi trùm có gợi ý HUD lúc hiện (goi_y_trum.<id>.mo_dau).
func test_moi_don_cua_moi_trum_co_meo_rieng(t: Object) -> bool:
	var meo := _json(TIPS)
	var ids := PackedStringArray()
	for f in DirAccess.get_files_at("res://assets/data/trum"):
		if f.ends_with(".json"):
			ids.append(f.get_basename())
	t.check(ids.size() >= 6, "đủ trùm trong assets/data/trum (%d)" % ids.size())
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("vi")
	for boss in ids:
		var tk: Dictionary = (meo.get("trum", {}) as Dictionary).get(boss, {})
		t.check(not (tk.get("vi", []) as Array).is_empty() and not (tk.get("en", []) as Array).is_empty(), "meo.json › trum.%s mẹo chung (vi + en)" % boss)
		var atks := _boss_attacks(boss)
		for atk: String in atks:
			var row: Dictionary = (tk.get("don", {}) as Dictionary).get(atk, {})
			t.check(not (row.get("vi", []) as Array).is_empty() and not (row.get("en", []) as Array).is_empty(),
				"mẹo trum.%s.don.%s (vi + en)" % [boss, atk])
			if row.is_empty():
				continue
			var src := "cham:" + boss if atk == "cham" else "dan"
			var tip := RunOverlay.tip_for({"source": src, "owner_kind": boss, "attack": "" if atk == "cham" else atk}, 0)
			t.check((row.get("vi", []) as Array).has(tip), "%s/%s → mẹo riêng (%s)" % [boss, atk, tip])
		t.check(Hud.boss_hint_id(boss, "mo_dau") != "", "goi_y_trum.%s.mo_dau là một gợi ý HUD có chữ" % boss)
	TranslationServer.set_locale(old)
	return true

