extends RefCounted
## Đa ngôn ngữ Việt / Anh (docs/05 §9; story 007 AC2 "Tiếng Việt và tiếng Anh đủ: 0 khóa dịch thiếu"). Quy ước tests/run_tests.gd.
##
## Bốn lớp kiểm, mỗi lớp bắt một kiểu sót khác:
##   1. `chuoi.csv` tự nó: đủ vi + en, không chữ nháp, chỗ giữ (%d, %s, {tham_so}) khớp giữa hai cột, cột en không sót chữ Việt
##      (trừ tên riêng giữ dấu theo bảng thuật ngữ 05 §9).
##   2. Khóa viết thẳng trong `src/**/*.gd` (chuỗi "ui.*", "quai.*.ten", "don.*"...) đều có trong csv.
##   3. Khóa DỰNG khi chạy (`"vk.%s.ten" % id`, `"bac." + tier`, `ten_pha` của trùm...) — mỗi mẫu khóa động trong code phải có một
##      dòng trong DYNAMIC (mẫu → cách liệt kê id từ dữ liệu); thêm mẫu mới mà quên liệt kê → test hỏng ("mẫu khóa động chưa liệt kê").
##   4. Chữ trong dữ liệu (`meo.json`, `thu_tich.json`, `truyen.json` mang {vi, en} tại chỗ; `khoa` của truyen.json): đủ hai thứ tiếng.
## Thêm: chữ cứng có dấu trong `src/ui`, `src/view` (ngoài vị trí dự phòng của tr_or / trf) bị cấm, trừ HARDCODED_OK (có lý do);
## và dựng từng màn meta trong cây ở cả vi lẫn en: không nhãn nào lộ khóa thô, bản en không hiện chữ Việt ngoài tên riêng, không nhãn nào
## tràn ra ngoài khung 270 px.

const CSV := "res://localization/chuoi.csv"
const VI_CHARS := "àáảãạăằắẳẵặâầấẩẫậèéẻẽẹêềếểễệìíỉĩịòóỏõọôồốổỗộơờớởỡợùúủũụưừứửữựỳýỷỹỵđ" \
	+ "ÀÁẢÃẠĂẰẮẲẴẶÂẦẤẨẪẬÈÉẺẼẸÊỀẾỂỄỆÌÍỈĨỊÒÓỎÕỌÔỒỐỔỖỘƠỜỚỞỠỢÙÚỦŨỤƯỪỨỬỮỰỲÝỶỸỴĐ"
## Tên riêng giữ dấu trong bản tiếng Anh (05 §9: "Lạc Long Quân giữ dấu", địa danh giữ dấu). Dài trước ngắn (thay lần lượt).
## "Tiếng Việt" là tên tự gọi của ngôn ngữ trên nút chọn ngôn ngữ ở Cài đặt (05 §5) — luôn hiện đúng chữ đó.
const PROPER_NAMES: PackedStringArray = ["Tiếng Việt", "Lạc Long Quân", "Lĩnh Nam chích quái", "Đầm Xác Cáo", "Long Quân", "Long Biên", "Hồ Tây",
	"Đông Sơn", "Lĩnh Nam", "Âu Cơ", "Lạc",
	"Phong Châu", "Hùng Vương", "Văn Lang", "Hồng Bàng", "Bạch Hạc", "Bách Việt",   # bản 1.1 (chương 4, docs/10)
	"Phù Đổng Thiên Vương", "Xung Thiên Thần Vương", "Lý Thái Tổ", "Thánh Gióng", "Trâu Sơn", "Vũ Ninh", "Phù Đổng", "Tiên Du",
	"Gióng", "Đổng", "Sóc", "Cháy", "Ân"]   # bản 1.2 (chương 5, docs/11)
## Khóa mà vi == en là đúng ý: mẫu chữ kiểm phông (05 §8), địa danh giữ nguyên.
const SAME_OK: PackedStringArray = ["ui.kiem_chu.mau", "ui.hud.chuong_2", "ui.chon_the.song_ky_ngan", "ui.hud.chuong_4",
	"ui.hud.chuong_5"]   # "» %s": chỉ dấu + tên Song Kỹ đã dịch
## Chữ nháp / chỗ trống bị cấm trong mọi cột (không phân biệt hoa thường).
const PLACEHOLDER_WORDS: PackedStringArray = ["TODO", "TBD", "FIXME", "XXX", "???", "lorem", "[en]", "[vi]", "(dịch)", "chưa dịch",
	"untranslated"]
## Phần mở rộng tệp: chuỗi "quai.json", "khung_hinh.json" trong code là đường dẫn, không phải khóa.
const FILE_EXT: PackedStringArray = ["json", "png", "gd", "tscn", "tres", "txt", "ogg", "wav", "gdshader", "csv", "ttf", "import"]
## Chữ cứng có dấu được phép trong src/ui, src/view: "<tệp>|<một đoạn của dòng>" → lý do.
const HARDCODED_OK := {
	"src/ui/settings.gd|\"Tiếng Việt\"": "tên ngôn ngữ tự gọi (endonym) — nút chọn ngôn ngữ luôn hiện đúng chữ của ngôn ngữ đó",
	"src/view/perf_probe.gd|": "cảnh đo hiệu năng --do-hieu-nang (công cụ dev, không phải màn người chơi)",
	"src/view/perf_log.gd|": "nhật ký hiệu năng --log-hieu-nang (in ra log, không hiện ra màn)",
	"src/view/world_view.gd|// Bản in": "chú thích trong mã shader (chuỗi shader), không hiện ra màn",
	"src/monetization/cau_hinh_kiem_tien.gd|": "lỗi đọc assets/data/kiem_tien.json (CauHinhKiemTien.loi → push_warning / công cụ build), không hiện ra màn",
	"src/monetization/admob_ads.gd|loi_cuoi": "chẩn đoán AdMob cho log / `kiem kiem_tien` (AdMobAds.mo_ta), không hiện ra màn",
}


# =====================================================================================================
# Đọc csv
# =====================================================================================================

## khóa → [vi, en]; `dups` nhận các khóa lặp.
static func read_csv(dups: Array = []) -> Dictionary:
	var out := {}
	var f := FileAccess.open(CSV, FileAccess.READ)
	if f == null:
		return out
	f.get_csv_line()
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < 1 or row[0] == "":
			continue
		if out.has(row[0]):
			dups.append(row[0])
		out[row[0]] = [row[1] if row.size() > 1 else "", row[2] if row.size() > 2 else ""]
	return out


static func prefixes(keys: Dictionary) -> Dictionary:
	var out := {}
	for k: String in keys:
		out[k.get_slice(".", 0)] = true
	return out


static func has_vi_chars(s: String) -> bool:
	for i in s.length():
		if VI_CHARS.contains(s[i]):
			return true
	return false


static func strip_names(s: String) -> String:
	var out := s
	for n in PROPER_NAMES:
		out = out.replace(n, "")
	return out


## Chỗ giữ dạng printf (%d, %s, %.0f, %%) theo thứ tự xuất hiện.
static func printf_marks(s: String) -> Array:
	var re := RegEx.new()
	re.compile("%(?:%|[-+0#]*\\d*(?:\\.\\d+)?[dsfi])")
	var out: Array = []
	for m in re.search_all(s):
		out.append(m.get_string(0))
	return out


## Chỗ giữ tham số dữ liệu `{khoa}`, `{khoa%}`, `{khoa[i]}` (UiKit.format_params) — tập, không thứ tự.
static func param_marks(s: String) -> Array:
	var re := RegEx.new()
	re.compile("\\{[a-z_0-9]+%?(?:\\[\\d+\\])?\\}")
	var out: Array = []
	for m in re.search_all(s):
		if not out.has(m.get_string(0)):
			out.append(m.get_string(0))
	out.sort()
	return out


static func gd_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(gd_files(dir.path_join(sub)))
	return out


## Bỏ phần chú thích `#` (ngoài chuỗi) của một dòng GDScript.
static func code_part(line: String) -> String:
	var in_str := false
	for i in line.length():
		var ch := line[i]
		if ch == "\"" and (i == 0 or line[i - 1] != "\\"):
			in_str = not in_str
		elif ch == "#" and not in_str:
			return line.substr(0, i)
	return line


static func string_literals(code: String) -> Array[RegExMatch]:
	var re := RegEx.new()
	re.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	return re.search_all(code)


# =====================================================================================================
# 1. chuoi.csv tự nó
# =====================================================================================================

func test_csv_moi_khoa_du_vi_en_khong_nhap(t: Object) -> bool:
	var dups: Array = []
	var keys := read_csv(dups)
	t.check(keys.size() > 600, "đọc được chuoi.csv (%d khóa)" % keys.size())
	t.eq(dups, [], "không khóa lặp")
	var key_re := RegEx.new()
	key_re.compile("^[a-z][a-z_0-9]*(\\.[a-z_0-9]+)+$")
	for k: String in keys:
		var vi: String = keys[k][0]
		var en: String = keys[k][1]
		t.check(key_re.search(k) != null, "khóa '%s' sai dạng (nhóm.tên — dòng chú thích '#' không được nằm trong csv)" % k)
		t.check(vi.strip_edges() != "", "%s: thiếu vi" % k)
		t.check(en.strip_edges() != "", "%s: thiếu en" % k)
		for w in PLACEHOLDER_WORDS:
			t.check(vi.findn(w) < 0 and en.findn(w) < 0, "%s: chữ nháp '%s'" % [k, w])
		t.eq(printf_marks(en), printf_marks(vi), "%s: chỗ giữ %%d/%%s khác nhau giữa vi và en" % k)
		t.eq(param_marks(en), param_marks(vi), "%s: tham số {…} khác nhau giữa vi và en" % k)
		if not SAME_OK.has(k) and vi.length() > 2:
			t.check(vi != en, "%s: en y hệt vi ('%s') — chưa dịch?" % [k, en])
		if k != "ui.kiem_chu.mau":
			t.check(not has_vi_chars(strip_names(en)), "%s: bản en còn chữ Việt ngoài tên riêng: '%s'" % [k, en])
	return true


# =====================================================================================================
# 2. Khóa viết thẳng trong code
# =====================================================================================================

## Mọi chuỗi trong src/**/*.gd có dạng khóa của một nhóm csv (ui., kn., quai., don., ...) phải có trong csv.
func test_khoa_viet_thang_trong_code_co_trong_csv(t: Object) -> bool:
	var keys := read_csv()
	var pre := prefixes(keys)
	var key_re := RegEx.new()
	key_re.compile("^[a-z][a-z_0-9]*(\\.[a-z_0-9]+)+$")
	var seen := 0
	for path in gd_files("res://src"):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			for m in string_literals(code_part(lines[i])):
				var s := m.get_string(1)
				if key_re.search(s) == null or not pre.has(s.get_slice(".", 0)):
					continue
				if FILE_EXT.has(s.get_slice(".", s.get_slice_count(".") - 1)):
					continue
				seen += 1
				t.check(keys.has(s), "%s:%d: khóa '%s' không có trong chuoi.csv" % [path, i + 1, s])
	t.check(seen > 250, "quét được khóa trong code (%d)" % seen)
	return true


# =====================================================================================================
# 3. Khóa dựng khi chạy
# =====================================================================================================

static func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


static func _boss_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at("res://assets/data/trum"):
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out


## Mẫu khóa động trong code → danh sách khóa phải có. Khóa cho mẫu = mọi id mà dữ liệu có thể đưa vào.
static func dynamic_keys() -> Dictionary:
	var rules := RulesData.get_default()
	var out := {}
	var each := func(pattern: String, ids: Variant) -> Array:
		var a: Array = []
		for id: Variant in ids:
			a.append(pattern % str(id))
		return a
	var monsters := PackedStringArray(rules.enemies.keys())
	monsters.append_array(_boss_ids())
	out["quai.%s.ten"] = each.call("quai.%s.ten", monsters)
	var skill_keys: Array = []
	for id: String in rules.skills:
		skill_keys.append_array(["kn.%s.ten" % id, "kn.%s.mo_ta" % id])
	for id: String in rules.twins:
		skill_keys.append_array(["sk.%s.ten" % id, "sk.%s.mo_ta" % id])
	for id: String in rules.relics:
		skill_keys.append_array(["tk.%s.ten" % id, "tk.%s.mo_ta" % id])
	out["kn."] = skill_keys
	out["sk."] = skill_keys
	out["tk."] = skill_keys
	var weapons := rules.weapons.keys()
	out["vk.%s.ten"] = each.call("vk.%s.ten", weapons)
	out["vk.%s.mo_ta"] = each.call("vk.%s.mo_ta", weapons)
	out["vk.%s.cap3"] = each.call("vk.%s.cap3", weapons)
	out["vk.%s.cap5"] = each.call("vk.%s.cap5", weapons)
	var drum := MatTrong.ids(rules)
	out["mt.%s.ten"] = each.call("mt.%s.ten", drum)
	out["mt.%s.mo_ta"] = each.call("mt.%s.mo_ta", drum)
	out["thanh_tuu.%s.ten"] = each.call("thanh_tuu.%s.ten", ThanhTuu.ids())
	out["thanh_tuu.%s.mo_ta"] = each.call("thanh_tuu.%s.mo_ta", ThanhTuu.ids())
	out["thanh_tuu.%s.loi"] = each.call("thanh_tuu.%s.loi", ThanhTuu.ids())
	out["trang_phuc.%s.ten"] = each.call("trang_phuc.%s.ten", TrangPhuc.ids())
	out["trang_phuc.%s.loi"] = each.call("trang_phuc.%s.loi", TrangPhuc.ids())
	out["thu_thach.luat.%s.ten"] = each.call("thu_thach.luat.%s.ten", ThuThach.all_rule_ids())
	out["thu_thach.luat.%s.mo_ta"] = each.call("thu_thach.luat.%s.mo_ta", ThuThach.all_rule_ids())
	out["ui.cua_hang.sp.%s.ten"] = each.call("ui.cua_hang.sp.%s.ten", CuaHang.ids())
	var days := ["thu2", "thu3", "thu4", "thu5", "thu6", "thu7", "cn"]
	out["ui.ruong.thu."] = each.call("ui.ruong.thu.%s", days)
	out["ruong.loi."] = each.call("ruong.loi.%s", days)
	out["ui.hud.chuong_%d"] = each.call("ui.hud.chuong_%s", rules.chapters.keys())
	out["ui.cho.thoai_%d"] = each.call("ui.cho.thoai_%s", range(1, MarketPick.LINES + 1))
	out["ui.do_kho."] = each.call("ui.do_kho.%s", ["thuong", "ac_mong"])
	var beta_ids: Array = []
	for id in TinhNangBeta.BAN:
		beta_ids.append(id.replace(".", "_"))
	out["ui.cai_dat.beta."] = each.call("ui.cai_dat.beta.%s", beta_ids)   # công tắc từng bản beta (settings.gd, docs/10 §11)
	var elements := ["kim", "thuy", "moc", "hoa", "tho", "trung_tinh"]
	out["hanh."] = each.call("hanh.%s", elements)
	out["hanh.%s"] = out["hanh."]
	out["bac."] = each.call("bac.%s", ["thuong", "quy", "than"])
	var groups: Array = []
	for g: Variant in ThuTich.groups():
		groups.append(str((g as Dictionary).get("id", "")))
	out["ui.thu_tich.dai.%s"] = each.call("ui.thu_tich.dai.%s", groups)
	var labels: Array = []
	for p: Variant in ThuTich.pages():
		var n: Variant = (p as Dictionary).get("nhan")
		if n != null and not labels.has(str(n)):
			labels.append(str(n))
	out["ui.thu_tich.nhan."] = each.call("ui.thu_tich.nhan.%s", labels)
	# Tên pha trùm (`ten_pha` của assets/data/trum/<id>.json → phase_changed.name → Hud._phase_text) và tên đòn trùm ("Bị hạ bởi:
	# <trùm> (<đòn>)": `don.<ten>` của mọi đòn trong `don`). Đòn quái thường: `don.%s.%s` / `don.%s` có dòng dự phòng `nguon.don`.
	var phases: Array = []
	var attacks: Array = []
	for b in _boss_ids():
		var d: Variant = _json("res://assets/data/trum/%s.json" % b)
		if not d is Dictionary:
			continue
		for p: Variant in (d as Dictionary).get("ten_pha", []):
			phases.append(str(p))
		var don: Variant = (d as Dictionary).get("don", {})
		if don is Dictionary:
			for row: Variant in (don as Dictionary).values():
				if row is Dictionary and (row as Dictionary).has("ten") and not attacks.has("don.%s" % row["ten"]):
					attacks.append("don.%s" % row["ten"])
	out["<ten_pha>"] = phases
	out["don.%s"] = attacks
	out["don.%s.%s"] = []
	# Gợi ý trùm theo mẹo (meo.json goi_y_trum.<id> → ui.goi_y.<id>), chữ HUD đi qua Hud.HINT_TEXTS (khóa viết thẳng — lớp 2).
	var tips: Variant = _json("res://assets/data/meo.json")
	var hints: Array = []
	if tips is Dictionary:
		var gy: Variant = (tips as Dictionary).get("goi_y_trum", {})
		if gy is Dictionary:
			for v: Variant in (gy as Dictionary).values():
				for id: Variant in (v.values() if v is Dictionary else (v if v is Array else [v])):
					hints.append("ui.goi_y.%s" % str(id))
	out["<goi_y_trum>"] = hints
	# `"ui." + hint` ở TutorialStrip.text_for chỉ dùng khi hint không có trong TEXTS (khóa viết thẳng) — liệt kê TEXTS.
	out["ui."] = []
	return out


## Mọi mẫu khóa động trong code đều có dòng trong dynamic_keys(); mọi khóa liệt kê ra có trong csv.
func test_khoa_dung_khi_chay_co_trong_csv(t: Object) -> bool:
	var keys := read_csv()
	var pre := prefixes(keys)
	var table := dynamic_keys()
	var pat_re := RegEx.new()
	pat_re.compile("^[a-z][a-z_0-9]*(\\.[a-z_0-9%]*)*$")
	for path in gd_files("res://src"):
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			for m in string_literals(code_part(lines[i])):
				var s := m.get_string(1)
				if pat_re.search(s) == null or not pre.has(s.get_slice(".", 0)) or not s.contains("."):
					continue
				if s.contains("%") or s.ends_with("."):
					t.check(table.has(s), "%s:%d: mẫu khóa động '%s' chưa liệt kê trong test_ngon_ngu.dynamic_keys()" % [path, i + 1, s])
	var total := 0
	for pattern: String in table:
		for k: String in table[pattern]:
			total += 1
			t.check(keys.has(k), "khóa động %s (mẫu '%s') không có trong chuoi.csv" % [k, pattern])
	t.check(total > 300, "liệt kê được khóa động (%d)" % total)
	t.check((table["<ten_pha>"] as Array).size() >= 3, "đọc được ten_pha của trùm chương 5 (Yêu Khói Binh 3 pha)")
	return true


# =====================================================================================================
# 4. Chữ trong dữ liệu
# =====================================================================================================

static func _lang_dicts(v: Variant, path: String, out: Array) -> void:
	if v is Dictionary:
		var d: Dictionary = v
		if d.has("vi") or d.has("en"):
			out.append([path, d])
		for k: Variant in d:
			if str(k) in ["vi", "en"] or str(k).begins_with("_"):
				continue
			_lang_dicts(d[k], "%s.%s" % [path, k], out)
	elif v is Array:
		for i in (v as Array).size():
			_lang_dicts(v[i], "%s[%d]" % [path, i], out)


static func _blank(v: Variant) -> bool:
	if v is Array:
		if (v as Array).is_empty():
			return true
		for x: Variant in v:
			if str(x).strip_edges() == "":
				return true
		return false
	return v == null or str(v).strip_edges() == ""


## Dữ liệu mang chữ tại chỗ ({vi, en}): cả hai thứ tiếng đều có (en thiếu thì ThuTich.text rơi về vi → chữ Việt trong bản Anh).
## `khoa` của truyen.json: khóa đề nghị cho từng trường — đạt khi csv có khóa đó, HOẶC trường cùng tên của mục có đủ {vi, en} tại chỗ
## (truyen.json là bản gốc, TranhTruyen / StoryViewer đọc thẳng ThuTich.text(e.ten / e.loi)).
func test_du_lieu_vi_en_day_du(t: Object) -> bool:
	var keys := read_csv()
	var dir := "res://assets/data"
	var files := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			files.append(dir.path_join(f))
	for f in DirAccess.get_files_at(dir.path_join("trum")):
		if f.ends_with(".json"):
			files.append(dir.path_join("trum").path_join(f))
	var n := 0
	for path in files:
		var d: Variant = _json(path)
		var found: Array = []
		_lang_dicts(d, path.get_file(), found)
		for pair: Array in found:
			var ld: Dictionary = pair[1]
			n += 1
			t.check(not _blank(ld.get("vi")), "%s: thiếu vi" % pair[0])
			t.check(not _blank(ld.get("en")), "%s: thiếu en" % pair[0])
			if ld.get("vi") is Array and ld.get("en") is Array:
				t.eq((ld["en"] as Array).size(), (ld["vi"] as Array).size(), "%s: số câu en ≠ vi" % pair[0])
			# en y hệt vi chỉ đúng khi chữ toàn tên riêng (trang "Lạc Long Quân").
			if ld.get("vi") is String and ld.get("en") is String and strip_names(str(ld["vi"])).strip_edges() != "":
				t.check(ld["vi"] != ld["en"], "%s: en y hệt vi — chưa dịch?" % pair[0])
			for w in PLACEHOLDER_WORDS:
				t.check(str(ld.get("vi")).findn(w) < 0 and str(ld.get("en")).findn(w) < 0, "%s: chữ nháp '%s'" % [pair[0], w])
	t.check(n > 150, "đọc được chữ tại chỗ của meo / thu_tich / truyen (%d)" % n)
	var story: Variant = _json("res://assets/data/truyen.json")
	var entries: Array = []
	if story is Dictionary:
		entries.append_array((story as Dictionary).get("tranh", []))
		for k: String in ["ket", "ket_2", "ket_3"]:
			if (story as Dictionary).has(k):
				entries.append(story[k])
	var refs := 0
	for e: Variant in entries:
		if not (e is Dictionary and (e as Dictionary).get("khoa") is Dictionary):
			continue
		var kh: Dictionary = e["khoa"]
		for field: Variant in kh:
			refs += 1
			var inline: Variant = (e as Dictionary).get(str(field))
			var ok := keys.has(str(kh[field])) or (inline is Dictionary and not _blank(inline.get("vi")) and not _blank(inline.get("en")))
			t.check(ok, "truyen.json %s.khoa.%s = '%s': không có trong csv và không có chữ tại chỗ" % [e.get("id", "?"), field, kh[field]])
	t.check(refs >= 10, "truyen.json: 5 mục × khoa ten / loi (%d)" % refs)
	return true


# =====================================================================================================
# Chữ cứng trong giao diện
# =====================================================================================================

## Chữ có dấu viết thẳng trong src/ui, src/view, src/monetization là chữ người chơi thấy mà không qua tr(): chỉ được đứng ở chỗ dự phòng
## (ngay sau khóa: `tr_or("khoa", "chữ")`, `["khoa", "chữ"]`; hoặc trong lời gọi tr_or / trf trên cùng dòng), trong print / lỗi, hoặc
## trong HARDCODED_OK.
func test_khong_chu_cung_trong_giao_dien(t: Object) -> bool:
	var after_key := RegEx.new()
	after_key.compile("\"[a-z][a-z_0-9]*(?:\\.[a-z_0-9%]+)+\"\\s*(?:%\\s*[^,]+)?,\\s*$")
	var debug_call := RegEx.new()
	debug_call.compile("\\b(print|printerr|push_error|push_warning|assert)\\(")
	var tr_call := RegEx.new()
	tr_call.compile("\\b(tr_or|trf)\\(")
	var files := gd_files("res://src/ui")
	files.append_array(gd_files("res://src/view"))
	files.append_array(gd_files("res://src/monetization"))
	var bad := 0
	for path in files:
		var rel := path.trim_prefix("res://")
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			var code := code_part(lines[i])
			if not has_vi_chars(code) or debug_call.search(code) != null:
				continue
			var allowed := false
			for k: String in HARDCODED_OK:
				var parts := k.split("|")
				if parts[0] == rel and (parts[1] == "" or code.contains(parts[1])):
					allowed = true
			if allowed:
				continue
			for m in string_literals(code):
				if not has_vi_chars(m.get_string(1)):
					continue
				var before := code.substr(0, m.get_start())
				if after_key.search(before) != null or tr_call.search(code) != null:
					continue
				bad += 1
				t.check(false, "%s:%d: chữ cứng '%s' không qua tr() (thêm khóa vào chuoi.csv, hoặc ghi lý do vào HARDCODED_OK)" % [
					rel, i + 1, m.get_string(1)])
	t.eq(bad, 0, "0 chữ cứng trong giao diện")
	return true


# =====================================================================================================
# Dựng màn trong cây: không lộ khóa thô, bản en không chữ Việt (bố cục / tràn khung: tests/kiem_chu_man.gd — cần chờ khung)
# =====================================================================================================

const DIR := "user://test_ngon_ngu/"


## Hồ sơ mở mọi thứ (tests/ho_so/day_du.json + mọi trang Thư Tịch): mọi ô Làng, mọi trang, mọi vũ khí đều có chữ để soát.
static func with_full_profile() -> String:
	var old := SaveIO.base_dir
	SaveIO.base_dir = DIR
	Profile.reset()
	Profile.load_sample("res://tests/ho_so/day_du.json")
	var p := Profile.data()
	var pages: Array = []
	for pg: Variant in ThuTich.pages():
		pages.append(str((pg as Dictionary).get("id", "")))
	p["thu_tich"] = pages
	p["huong_dan_xong"] = true
	p["so_luot"] = 120
	p["vo_so"] = 5000
	p["ngoc_trai"] = 900
	return old


static func restore(old: String) -> void:
	Profile.reset()
	Profile.unload()
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR))
	SaveIO.base_dir = old
	UiKit.clear_cache()
	Lich.ngay_gia = ""


## Chữ hiện ra của một Control (Label / Button / RichTextLabel), "" nếu không phải loại có chữ.
static func shown_text(n: Node) -> String:
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	if n is RichTextLabel:
		return (n as RichTextLabel).get_parsed_text()
	return ""


## `c` và mọi cha tới `root` đều visible (không dùng is_visible_in_tree: trong SceneTree._init cây chưa chạy, root báo ẩn).
static func shown(c: CanvasItem, root: Node) -> bool:
	var n: Node = c
	while n != null:
		if n is CanvasItem and not (n as CanvasItem).visible:
			return false
		if n == root:
			return true
		n = n.get_parent()
	return true


## Chữ lấy từ dữ liệu (Thư Tịch, tranh truyện, mẹo) mang tên riêng Việt trong bản en (học giả, địa danh) — không xét chữ Việt cho chúng.
static func data_text_set() -> Dictionary:
	var out := {}
	for path: String in ["res://assets/data/thu_tich.json", "res://assets/data/truyen.json", "res://assets/data/meo.json"]:
		var found: Array = []
		_lang_dicts(_json(path), path, found)
		for pair: Array in found:
			for lang: String in ["vi", "en"]:
				var v: Variant = (pair[1] as Dictionary).get(lang)
				for x: Variant in (v if v is Array else [v]):
					if x != null:
						out[str(x).strip_edges()] = true
	return out


## Lỗi chữ (không cần bố cục) của cây `root` ở ngôn ngữ `lang`: khóa thô lộ ra; bản en hiện chữ Việt ngoài tên riêng / chữ dữ liệu.
static func text_problems(root: Node, lang: String, data_texts: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var key_re := RegEx.new()
	key_re.compile("^[a-z][a-z_0-9]*(\\.[a-z_0-9]+)+$")
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == null or not shown(c, root):
			continue
		for s: String in [shown_text(c).strip_edges(), c.tooltip_text.strip_edges()]:
			if s == "":
				continue
			var where := "%s '%s'" % [c.name, s.substr(0, 48)]
			if key_re.search(s) != null:
				out.append("lộ khóa thô: " + where)
			if lang == "en" and not data_texts.has(s) and has_vi_chars(strip_names(s)):
				out.append("chữ Việt trong bản en: " + where)
	return out


## Các màn meta (05 §4.2–4.12, §5) theo thứ tự Làng › ô; mỗi mục [id, Callable tạo màn].
static func screens() -> Array:
	return [
		["lang", func() -> Control: return Village.new()],
		["chon_chuong", func() -> Control: return ChapterSelect.new()],
		["mat_trong", func() -> Control: return DrumTree.new()],
		["lo_duc", func() -> Control: return Forge.new()],
		["thu_tich", func() -> Control: return Codex.new()],
		["cua_hang", func() -> Control: return Shop.new()],
		["thanh_tuu", func() -> Control: return Achievements.new()],
		["trang_phuc", func() -> Control: return Wardrobe.new()],
		["thu_thach", func() -> Control: return DailyChallenge.new()],
		["ruong", func() -> Control: return DailyChest.new()],
		["cai_dat", func() -> Control: return Settings.new()],
	]


## Trạng thái con của một màn để soát hết chữ: Thư Tịch mở từng trang, Mặt Trống chọn từng ô, Lò Đúc chọn từng vũ khí. Gọi `visit`
## (Callable(tag: String)) sau mỗi bước.
static func walk_substates(n: Control, visit: Callable) -> void:
	if n is Codex:
		for pg: Variant in ThuTich.pages():
			var id := str((pg as Dictionary).get("id", ""))
			(n as Codex).open_page(id)
			await visit.call("trang/" + id)
			(n as Codex).close_page()
	elif n is DrumTree:
		for id in MatTrong.ids():
			(n as DrumTree).select(id)
			await visit.call("o/" + id)
	elif n is Forge:
		for id: String in RulesData.get_default().weapons:
			(n as Forge).select(id)
			await visit.call("vk/" + id)


## Mọi id có thẻ chọn (kỹ năng, Song Kỹ, Thần khí) — CardPick.make_card dựng được không cần World.
static func card_ids() -> PackedStringArray:
	var r := RulesData.get_default()
	var out := PackedStringArray(r.skills.keys())
	out.append_array(PackedStringArray(r.twins.keys()))
	out.append_array(PackedStringArray(r.relics.keys()))
	return out


func test_man_meta_va_the_hai_ngon_ngu_khong_lo_khoa(t: Object) -> bool:
	var tree := t as SceneTree
	var old_locale := TranslationServer.get_locale()
	var old := with_full_profile()
	Lich.ngay_gia = "20261029"
	var data_texts := data_text_set()
	var nodes := 0
	for lang: String in ["vi", "en"]:
		TranslationServer.set_locale(lang)
		UiKit.clear_cache()
		for spec: Array in screens():
			var n: Control = (spec[1] as Callable).call()
			tree.root.add_child(n)
			if not n.is_node_ready():
				n.call("_ready")
			var texts := 0
			for c in n.find_children("*", "Control", true, false):
				if shown_text(c) != "" and shown(c, n):
					texts += 1
			nodes += texts
			t.check(texts >= 3, "%s [%s]: có chữ để soát (%d)" % [spec[0], lang, texts])
			for p in text_problems(n, lang, data_texts):
				t.check(false, "%s [%s]: %s" % [spec[0], lang, p])
			walk_substates(n, func(tag: String) -> void:
				for p in text_problems(n, lang, data_texts):
					t.check(false, "%s/%s [%s]: %s" % [spec[0], tag, lang, p]))
			tree.root.remove_child(n)
			n.free()
		for id in card_ids():
			var card := CardPick.make_card(id, null)
			for p in text_problems(card, lang, data_texts):
				t.check(false, "thẻ %s [%s]: %s" % [id, lang, p])
			card.free()
	t.check(nodes > 400, "soát đủ chữ trên 11 màn × 2 ngôn ngữ (%d)" % nodes)
	TranslationServer.set_locale(old_locale)
	restore(old)
	return true
