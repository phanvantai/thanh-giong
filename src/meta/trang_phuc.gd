class_name TrangPhuc
extends RefCounted
## Trang phục — chỉ đổi bảng màu, kể cả dạng rồng (docs/04 §6, 05 §4.11; dữ liệu `assets/data/trang_phuc.json`, shader
## `assets/shaders/trang_phuc.gdshader`). Story 007. Hồ sơ: `trang_phuc_co` (id đã có, không gồm mặc định), `trang_phuc_dung` (id đang mặc;
## "" = mặc định). Mua bằng ngọc (`buy`), Ấn Thủy Phủ (CuaHang.grant cấp `tp_long_vuong`), thắng Ác Mộng chương 3 (KetThucLuot cấp
## `tp_hac_long`).
## Hình: `material(id)` → ShaderMaterial (null cho mặc định) — gắn lên Sprite / TextureRect / CanvasItem vẽ Long Quân hoặc rồng. Làng, màn
## Trang phục dùng ở đây; WorldView (luồng hình) đọc `material(TrangPhuc.equipped(Profile.data()))` cho người chơi + rồng trong lượt.
##
## Ví dụ:
##   TrangPhuc.state(Profile.data(), "tp_dong_son")   # "mua" | "dang_dung" | "co" | "an_thuy_phu" | "ac_mong" | "thieu_ngoc"
##   TrangPhuc.buy(Profile.data(), "tp_dong_son")     # true: trừ 300 ngọc, thêm vào trang_phuc_co
##   sprite.material = TrangPhuc.material(TrangPhuc.equipped(Profile.data()))

const PATH := "res://assets/data/trang_phuc.json"
const SHADER := "res://assets/shaders/trang_phuc.gdshader"
const DEFAULT := "tp_mac_dinh"

const EQUIPPED := "dang_dung"
const OWNED := "co"
const CAN_BUY := "mua"
const NO_GEMS := "thieu_ngoc"
const SEAL_ONLY := "an_thuy_phu"   # chỉ có trong gói Ấn Thủy Phủ
const NIGHTMARE := "ac_mong"       # (không dùng riêng: Hắc Long bán được bằng ngọc — dòng phụ nói thêm cách miễn phí)

static var _data: Dictionary = {}
static var _mats: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH)) if FileAccess.file_exists(PATH) else null
		_data = parsed if parsed is Dictionary else {"trang_phuc": []}
	return _data


static func clear_cache() -> void:
	_data = {}
	_mats = {}


static func ids() -> PackedStringArray:
	var out := PackedStringArray()
	for t: Variant in data().get("trang_phuc", []):
		out.append(str((t as Dictionary).get("id", "")))
	return out


static func def(id: String) -> Dictionary:
	for t: Variant in data().get("trang_phuc", []):
		if str((t as Dictionary).get("id", "")) == id:
			return t
	return {}


static func title(id: String) -> String:
	return UiKit.tr_or("trang_phuc.%s.ten" % id, id)


static func flavour(id: String) -> String:
	return UiKit.tr_or("trang_phuc.%s.loi" % id, "")


static func price(id: String) -> int:
	return int(def(id).get("gia_ngoc", 0)) if (def(id).get("cach_co", []) as Array).has("ngoc") else 0


static func ways(id: String) -> Array:
	return def(id).get("cach_co", [])


static func owns(profile: Dictionary, id: String) -> bool:
	if id == DEFAULT or ways(id).has("co_san"):
		return true
	return (profile.get("trang_phuc_co", []) as Array).has(id)


## Đang mặc (id hợp lệ, đã có); "" / lạ / không còn có → mặc định.
static func equipped(profile: Dictionary) -> String:
	var id := str(profile.get("trang_phuc_dung", ""))
	if id == "" or def(id).is_empty() or not owns(profile, id):
		return DEFAULT
	return id


static func state(profile: Dictionary, id: String) -> String:
	if equipped(profile) == id:
		return EQUIPPED
	if owns(profile, id):
		return OWNED
	if price(id) > 0:
		return CAN_BUY if int(profile.get("ngoc_trai", 0)) >= price(id) else NO_GEMS
	if ways(id).has("an_thuy_phu"):
		return SEAL_ONLY
	return NIGHTMARE


## Thêm vào trang_phuc_co (Ấn Thủy Phủ, thắng Ác Mộng chương 3). Trả true nếu mới có. Không ghi đĩa.
static func grant(profile: Dictionary, id: String) -> bool:
	if def(id).is_empty() or owns(profile, id):
		return false
	if not (profile.get("trang_phuc_co") is Array):
		profile["trang_phuc_co"] = []
	(profile["trang_phuc_co"] as Array).append(id)
	return true


## Mua bằng ngọc (04 §6). Trả true khi mua được. Không ghi đĩa — người gọi `Profile.save()`.
static func buy(profile: Dictionary, id: String) -> bool:
	if state(profile, id) != CAN_BUY:
		return false
	profile["ngoc_trai"] = int(profile.get("ngoc_trai", 0)) - price(id)
	return grant(profile, id)


## Mặc trang phục đã có. Trả true khi đổi.
static func equip(profile: Dictionary, id: String) -> bool:
	if not owns(profile, id) or equipped(profile) == id:
		return false
	profile["trang_phuc_dung"] = "" if id == DEFAULT else id
	return true


## ShaderMaterial đổi bảng màu (dùng chung theo id); null cho mặc định / id lạ / thiếu shader.
static func material(id: String) -> ShaderMaterial:
	var bm: Variant = def(id).get("bang_mau")
	if not (bm is Dictionary) or not ResourceLoader.exists(SHADER):
		return null
	if _mats.has(id):
		return _mats[id]
	var m := ShaderMaterial.new()
	m.shader = load(SHADER) as Shader
	for k: String in ["ao", "nghe", "son"]:
		var c: Variant = (bm as Dictionary).get(k)
		m.set_shader_parameter("doi_" + k, 1.0 if c != null else 0.0)
		if c != null:
			m.set_shader_parameter("mau_" + k, Color(str(c)))
	_mats[id] = m
	return m


## `kiem trang_phuc`: "dung=<id>,co=<id+id>" (mặc định luôn có, không liệt kê).
static func summary(profile: Dictionary) -> String:
	var co: Array = profile.get("trang_phuc_co", [])
	return "dung=%s,co=%s" % [equipped(profile), "+".join(PackedStringArray(co)) if not co.is_empty() else "-"]
