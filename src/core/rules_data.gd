class_name RulesData
extends RefCounted
## Số liệu luật mà mô phỏng cần, đọc từ `res://assets/data/` (docs/07 §5). Thuần (chỉ FileAccess, không Node) để test headless dùng được.
## `DataDB` (luồng F, src/meta/) có thể bọc lớp này; mô phỏng chỉ nhận một RulesData.
## Mỗi file JSON là object; danh sách hàng nằm dưới khóa trùng tên file (vd. "quai": [...]) hoặc là mảng gốc.
## File bắt buộc (thiếu là lỗi trong `errors`): nguoi_choi, vu_khi, quai, ky_nang, ngan_sach, chuong.
## File tùy chọn (luồng khác thêm dần, thiếu thì bảng rỗng + mặc định trong code = số tài liệu): than_khi, song_ky, kinh_te, trum/<id>,
## vat_the (số vật tương tác + trường dòng, THIET_KE_MAN §3.4 / §7.3), mat_trong (28 ô Mặt Trống, 04 §3 — luồng F; thiếu thì MetaEffects.DEFAULTS).

const DATA_DIR := "res://assets/data"

var player: Dictionary = {}
var weapons: Dictionary = {}       # id → hàng vu_khi.json
var weapon_meta: Dictionary = {}   # phần ngoài danh sách (he_so_moi_cap...)
var enemies: Dictionary = {}       # id → hàng quai.json
var skills: Dictionary = {}        # id → hàng ky_nang.json
var skill_order: PackedStringArray = PackedStringArray()  # thứ tự trong file (rút thẻ tất định)
var skill_meta: Dictionary = {}    # phần ngoài danh sách của ky_nang.json (ti_le_bac...)
var twins: Dictionary = {}         # id → hàng song_ky.json (Song Kỹ, bậc Thần)
var twin_order: PackedStringArray = PackedStringArray()
var relics: Dictionary = {}        # id → hàng than_khi.json
var relic_order: PackedStringArray = PackedStringArray()
var economy: Dictionary = {}       # kinh_te.json (vỏ sò trong lượt, giá Chợ...) — luồng F
var drum: Dictionary = {}          # id ô → hàng mat_trong.json (luồng F; {} nếu chưa có — MetaEffects dùng số 04 §3)
var drum_meta: Dictionary = {}     # phần ngoài danh sách của mat_trong.json (điều kiện mở vòng...)
var props: Dictionary = {}         # vat_the.json (vò, vò dầu, lưới, nước nông, triều, sò, gai với quái, tự ngắm vật thể, trường dòng)
var bosses: Dictionary = {}        # id → assets/data/trum/<id>.json (nạp lười; {} nếu không có)
var budget: Dictionary = {}        # ngan_sach.json
var chapters: Dictionary = {}      # int id → hàng chuong.json
var rooms: Dictionary = {}         # id → sơ đồ (nạp lười)
var errors: PackedStringArray = PackedStringArray()
var data_dir: String = DATA_DIR

static var _default: RulesData = null
## Đường dẫn "a/b/c" → các phần đã tách (`num` gọi mỗi bước; chỉ đệm phép tách chuỗi, không đệm giá trị — dữ liệu có thể bị test sửa).
static var _path_parts: Dictionary = {}


## Bản dùng chung, nạp một lần.
static func get_default() -> RulesData:
	if _default == null:
		_default = load_dir(DATA_DIR)
	return _default


## Bỏ bản dùng chung (test đổi dữ liệu).
static func reset_default() -> void:
	_default = null
	_path_parts.clear()


static func load_dir(dir: String) -> RulesData:
	var d := new()
	d.data_dir = dir
	d.player = d._read_obj("nguoi_choi.json")
	var vk := d._read_obj("vu_khi.json")
	for row: Dictionary in rows_of(vk, "vu_khi"):
		d.weapons[str(row.get("id", ""))] = row
	for k: String in vk:
		if k != "vu_khi":
			d.weapon_meta[k] = vk[k]
	for row: Dictionary in rows_of(d._read_obj("quai.json"), "quai"):
		d.enemies[str(row.get("id", ""))] = row
	var kn := d._read_obj("ky_nang.json")
	for row: Dictionary in rows_of(kn, "ky_nang"):
		var id := str(row.get("id", ""))
		d.skills[id] = row
		d.skill_order.append(id)
	for k: String in kn:
		if k != "ky_nang":
			d.skill_meta[k] = kn[k]
	for row: Dictionary in rows_of(d._read_optional("song_ky.json"), "song_ky"):
		var id := str(row.get("id", ""))
		d.twins[id] = row
		d.twin_order.append(id)
	for row: Dictionary in rows_of(d._read_optional("than_khi.json"), "than_khi"):
		var id := str(row.get("id", ""))
		d.relics[id] = row
		d.relic_order.append(id)
	d.economy = d._read_optional("kinh_te.json")
	var mt := d._read_optional("mat_trong.json")
	for row: Dictionary in rows_of(mt, "mat_trong"):
		d.drum[str(row.get("id", ""))] = row
	for k: String in mt:
		if k != "mat_trong":
			d.drum_meta[k] = mt[k]
	d.props = d._read_optional("vat_the.json")
	d.budget = d._read_obj("ngan_sach.json")
	for row: Dictionary in rows_of(d._read_obj("chuong.json"), "chuong"):
		d.chapters[int(row.get("id", 0))] = row
	return d


## Hàng của danh sách: mảng gốc hoặc object[key].
static func rows_of(json: Variant, key: String) -> Array:
	if json is Array:
		return json
	if json is Dictionary and (json as Dictionary).get(key) is Array:
		return (json as Dictionary)[key]
	return []


static func read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var text := FileAccess.get_file_as_string(path)
	var j := JSON.new()
	if j.parse(text) != OK:
		push_error("%s: JSON lỗi dòng %d: %s" % [path, j.get_error_line(), j.get_error_message()])
		return null
	return j.data


func _read_obj(file_name: String) -> Dictionary:
	var v: Variant = read_json(data_dir + "/" + file_name)
	if v == null:
		errors.append("thiếu hoặc lỗi %s/%s" % [data_dir, file_name])
		return {}
	if v is Dictionary:
		return v
	if v is Array:
		return {file_name.get_basename(): v}
	errors.append("%s không phải object" % file_name)
	return {}


## File tùy chọn: thiếu thì {} (không ghi lỗi); có mà hỏng thì ghi lỗi.
func _read_optional(file_name: String) -> Dictionary:
	var path := data_dir + "/" + file_name
	if not FileAccess.file_exists(path):
		return {}
	var v: Variant = read_json(path)
	if v is Dictionary:
		return v
	if v is Array:
		return {file_name.get_basename(): v}
	errors.append("lỗi %s" % path)
	return {}


func chapter(n: int) -> Dictionary:
	return chapters.get(n, {})


## Sơ đồ phòng `assets/data/phong/<id>.json` (nạp lười, giữ đệm).
func room(id: String) -> Dictionary:
	if rooms.has(id):
		return rooms[id]
	var v: Variant = read_json("%s/phong/%s.json" % [data_dir, id])
	var d: Dictionary = v if v is Dictionary else {}
	if d.is_empty():
		errors.append("thiếu sơ đồ phòng %s" % id)
	rooms[id] = d
	return d


## Có sơ đồ `id` không (không ghi lỗi — RoomRunner dùng để chọn sơ đồ dự phòng khi luồng G chưa thêm).
func has_room(id: String) -> bool:
	if rooms.has(id):
		return not (rooms[id] as Dictionary).is_empty()
	return id != "" and FileAccess.file_exists("%s/phong/%s.json" % [data_dir, id])


## Dữ liệu trùm `assets/data/trum/<id>.json` (luồng B, docs/07 §5); {} nếu chưa có (không ghi lỗi — phòng trùm chạy tạm như phòng chiến đấu).
func boss(id: String) -> Dictionary:
	if bosses.has(id):
		return bosses[id]
	var d: Dictionary = {}
	var path := "%s/trum/%s.json" % [data_dir, id]
	if id != "" and FileAccess.file_exists(path):
		var v: Variant = read_json(path)
		if v is Dictionary:
			d = v
		else:
			errors.append("lỗi %s" % path)
	bosses[id] = d
	return d


## Đọc số trong kinh_te.json theo đường dẫn.
func econ(path: String, default_value: float) -> float:
	return num(economy, path, default_value)


## Mọi id sơ đồ có trong assets/data/phong/.
func room_ids() -> PackedStringArray:
	var out := PackedStringArray()
	var dir := DirAccess.open(data_dir + "/phong")
	if dir == null:
		return out
	for f in dir.get_files():
		if f.ends_with(".json"):
			out.append(f.get_basename())
	out.sort()
	return out


## Đọc số trong Dictionary lồng nhau theo đường dẫn "a/b/c", không có thì trả mặc định.
static func num(d: Dictionary, path: String, default_value: float) -> float:
	var cur: Variant = d
	var parts: Variant = _path_parts.get(path)
	if parts == null:
		if _path_parts.size() >= 4096:
			_path_parts.clear()
		parts = path.split("/")
		_path_parts[path] = parts
	for part: String in (parts as PackedStringArray):
		if cur is Dictionary and (cur as Dictionary).has(part):
			cur = (cur as Dictionary)[part]
		else:
			return default_value
	if cur is float or cur is int:
		return float(cur)
	return default_value


## Đọc số trong vat_the.json theo đường dẫn (vd. "vo_dau/ban_kinh").
func prop(path: String, default_value: float) -> float:
	return num(props, path, default_value)


func p(path: String, default_value: float) -> float:
	return num(player, path, default_value)


func b(path: String, default_value: float) -> float:
	return num(budget, path, default_value)
