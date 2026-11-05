class_name TinhNangBeta
extends RefCounted
## Công tắc **tính năng beta**, mỗi bản mở rộng một công tắc (docs/10 §11). **Mặc định TẮT hết**: game chạy như 1.0.
##   "1.1" — "Bọc trăm trứng": chương 4 Phong Châu, Âu Cơ, tranh t9–t12, 11 trang Thư Tịch, tt26–tt28 (docs/10).
##   "1.2" — "Ngựa sắt": chương 5 Vũ Ninh, Thánh Gióng chơi được (docs/11).
##
## Mục dữ liệu thuộc một bản mang khóa `"beta": "<id>"` (chuong.json › chuong[], thu_tich.json › trang[], thanh_tuu.json › thanh_tuu[],
## truyen.json › tranh[]). Nơi nạp dữ liệu (Unlocks, ThuTich, ThanhTuu, TranhTruyen) lọc qua `cho_phep()`.
##
## Thứ tự quyết định `bat(id)` (bước đầu tiên có ý kiến về `id` thắng):
##   1. `ep()` / `ep_mot()` — test / tool ép.
##   2. Cờ dòng lệnh: `--beta` (bật hết) · `--beta=0` (tắt hết) · `--beta=1.1,1.2` (bật đúng các bản này, còn lại tắt) ·
##      `--chuong=N` bật bản chứa chương N (vd `--chuong=5` → "1.2"). Bản debug trên điện thoại đọc thêm user://co_thu.txt (src/co_thu.gd)
##      — main.gd truyền cờ đã gộp qua `nap_co()`.
##   3. Hồ sơ `cai_dat.beta` = {"1.1": true, …} (bản cũ ghi bool = công tắc "1.1"). Người chơi: Cài đặt → chạm 7 lần vào dòng
##      "Phiên bản" để hiện nhóm "Tính năng beta" có một công tắc cho mỗi bản (src/ui/settings.gd).
##   4. ProjectSettings `llq/tinh_nang_beta` (project.godot): "" = tắt hết, "1.1,1.2" = bật sẵn các bản này, true = bật hết.
##
## Ví dụ:
##   TinhNangBeta.bat("1.2")
##   TinhNangBeta.cho_phep(muc)        # false nếu `muc` có khóa "beta" mà công tắc của bản đó đang tắt
##   TinhNangBeta.ep(true); TinhNangBeta.ep_mot("1.2", false); TinhNangBeta.ep_bo()

const KHOA_DU_LIEU := "beta"
const KHOA_CAI_DAT := "beta"
const KHOA_HIEN_MENU := "beta_hien"
const CAI_DAT_DU_AN := "llq/tinh_nang_beta"
## Các bản beta theo thứ tự hiện ở Cài đặt; tên ở localization `ui.cai_dat.beta.<id thay "." bằng "_">`.
const BAN: PackedStringArray = ["1.1", "1.2"]
## Số chương của bản không beta (1.0).
const SO_CHUONG_GOC := 3
const CHUONG_PATH := "res://assets/data/chuong.json"

static var _ep: Dictionary = {}          # id → bool (ép từng bản); khóa "*" = ép mọi bản
static var _co_lenh: Variant = null      # null chưa đọc · {} không có cờ · {id: bool, "*": bool}
static var _chuong_ban: Dictionary = {}  # số chương → id bản beta (đọc chuong.json)


## Công tắc của bản `id` đang bật?
static func bat(id: String = "1.1") -> bool:
	var v: Variant = _y_kien(_ep, id)
	if v != null:
		return bool(v)
	v = _y_kien(_doc_co_lenh(), id)
	if v != null:
		return bool(v)
	v = _y_kien(_ho_so(), id)
	if v != null:
		return bool(v)
	return bool(_y_kien(_du_an(), id, false))


## Có bản beta nào đang bật không.
static func bat_bat_ky() -> bool:
	for id in BAN:
		if bat(id):
			return true
	return false


## Mục dữ liệu `muc` có dùng được không (mục không có khóa "beta" luôn dùng được).
static func cho_phep(muc: Variant) -> bool:
	if not (muc is Dictionary) or not (muc as Dictionary).has(KHOA_DU_LIEU):
		return true
	return bat(str((muc as Dictionary)[KHOA_DU_LIEU]))


## Lọc một mảng mục dữ liệu theo `cho_phep`.
static func loc(ds: Array) -> Array:
	var out: Array = []
	for m: Variant in ds:
		if cho_phep(m):
			out.append(m)
	return out


## Người chơi bật/tắt bản `id` (Cài đặt). Ghi hồ sơ (không lưu đĩa — người gọi Profile.save()) + xóa bộ đệm. Trả trạng thái mới.
static func dat(id: String, gia_tri: bool) -> bool:
	var m := _ho_so().duplicate()
	m[id] = gia_tri
	Profile.set_setting(KHOA_CAI_DAT, m)
	xoa_dem()
	return bat(id)


static func dao(id: String) -> bool:
	return dat(id, not bat(id))


## Nhóm "Tính năng beta" ở Cài đặt đã được mở (7 lần chạm) chưa.
static func menu_hien() -> bool:
	return bool(Profile.setting(KHOA_HIEN_MENU, false)) or bat_bat_ky()


static func dat_menu_hien(gia_tri: bool) -> void:
	Profile.set_setting(KHOA_HIEN_MENU, gia_tri)


## Test / tool: ép mọi bản bật (true) hoặc tắt (false).
static func ep(gia_tri: bool) -> void:
	_ep = {"*": gia_tri}
	xoa_dem()


## Test / tool: ép riêng bản `id` (giữ ép của bản khác).
static func ep_mot(id: String, gia_tri: bool) -> void:
	_ep[id] = gia_tri
	xoa_dem()


static func ep_bo() -> void:
	_ep = {}
	xoa_dem()


## Xóa bộ nhớ đệm phụ thuộc công tắc (chương đã có nội dung).
static func xoa_dem() -> void:
	Unlocks.clear_cache()


## Bản beta chứa chương `n` ("" nếu chương không thuộc bản beta nào).
static func ban_cua_chuong(n: int) -> String:
	if _chuong_ban.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CHUONG_PATH)) if FileAccess.file_exists(CHUONG_PATH) else null
		_chuong_ban[0] = ""
		if parsed is Dictionary:
			for c: Variant in (parsed as Dictionary).get("chuong", []):
				if c is Dictionary and (c as Dictionary).has(KHOA_DU_LIEU):
					_chuong_ban[int((c as Dictionary).get("id", 0))] = str((c as Dictionary)[KHOA_DU_LIEU])
	return str(_chuong_ban.get(n, ""))


## main.gd gọi một lần với cờ đã gộp (dòng lệnh + user://co_thu.txt của bản debug trên điện thoại).
static func nap_co(args: PackedStringArray) -> void:
	_co_lenh = doc_co(args)
	xoa_dem()


## Đọc cờ trong danh sách tham số (tách riêng để test). {} = không có cờ; {"*": bool} = mọi bản; {id: true} = từng bản.
static func doc_co(args: PackedStringArray) -> Dictionary:
	var kq := {}
	var theo_chuong := {}
	for a in args:
		if a == "--beta" or a == "--beta=1":
			kq = {"*": true}
		elif a == "--beta=0":
			kq = {"*": false}
		elif a.begins_with("--beta="):
			kq = {"*": false}
			for id in a.trim_prefix("--beta=").split(",", false):
				kq[id.strip_edges()] = true
		elif a.begins_with("--chuong="):
			var id := ban_cua_chuong(a.trim_prefix("--chuong=").to_int())
			if id != "":
				theo_chuong[id] = true
	if kq.is_empty():
		return theo_chuong
	return kq


static func _doc_co_lenh() -> Dictionary:
	if _co_lenh == null:
		_co_lenh = doc_co(OS.get_cmdline_user_args())   # tool / test chạy không qua main.gd
	return _co_lenh


static func _ho_so() -> Dictionary:
	var cd: Variant = Profile.data().get("cai_dat", {})
	if not (cd is Dictionary) or not (cd as Dictionary).has(KHOA_CAI_DAT):
		return {}
	var v: Variant = (cd as Dictionary)[KHOA_CAI_DAT]
	if v is Dictionary:
		return v
	if v is bool:
		return {"1.1": v}   # bản 04/11 (một công tắc) ghi bool
	return {}


static func _du_an() -> Dictionary:
	var v: Variant = ProjectSettings.get_setting(CAI_DAT_DU_AN, "")
	if v is bool:
		return {"*": v}
	var out := {"*": false}
	for id in str(v).split(",", false):
		out[id.strip_edges()] = true
	return out


## Ý kiến của một bảng về bản `id`: khóa riêng thắng khóa "*"; không có thì `mac_dinh`.
static func _y_kien(bang: Dictionary, id: String, mac_dinh: Variant = null) -> Variant:
	if bang.has(id):
		return bang[id]
	if bang.has("*"):
		return bang["*"]
	return mac_dinh
