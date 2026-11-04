class_name TinhNangBeta
extends RefCounted
## Công tắc **tính năng beta** — hiện là bản mở rộng 1.1 "Bọc trăm trứng" (chương 4 Phong Châu, Âu Cơ, tranh t9–t12, 11 trang Thư Tịch,
## thành tựu tt26–tt28; docs/10 §11). **Mặc định TẮT**: game chạy như 1.0 (3 chương, 30 trang, 25 thành tựu, 8 tranh).
##
## Mục dữ liệu thuộc beta mang khóa `"beta": "1.1"` (chuong.json › chuong[], thu_tich.json › trang[], thanh_tuu.json › thanh_tuu[],
## truyen.json › tranh[]). Nơi nạp dữ liệu (Unlocks, ThuTich, ThanhTuu, TranhTruyen) lọc qua `cho_phep()`.
##
## Thứ tự quyết định `bat()`:
##   1. `ep()` — test / tool ép bật hoặc tắt (tests/run_tests.gd, tools/mo_phong.gd).
##   2. Cờ dòng lệnh `--beta` (bật) / `--beta=0` (tắt); `--chuong=N` với N > 3 cũng bật (vào thẳng chương beta). Bản debug trên điện thoại
##      đọc thêm user://co_thu.txt (src/co_thu.gd) nên `tools/pixel3.sh chay --beta …` dùng được.
##   3. Hồ sơ `cai_dat.beta` — người chơi bật/tắt bằng cách chạm 7 lần vào dòng "Phiên bản" ở Cài đặt (src/ui/settings.gd).
##   4. ProjectSettings `llq/tinh_nang_beta` (project.godot, mặc định false) — đặt true để mọi bản build bật sẵn.
##
## Ví dụ:
##   if TinhNangBeta.bat(): ...
##   TinhNangBeta.cho_phep(muc)        # false nếu `muc` có khóa "beta" mà công tắc đang tắt
##   TinhNangBeta.ep(true)             # test; TinhNangBeta.ep_bo() để trả về như thường

const KHOA_DU_LIEU := "beta"
const KHOA_CAI_DAT := "beta"
const CAI_DAT_DU_AN := "llq/tinh_nang_beta"
## Số chương của bản không beta (1.0).
const SO_CHUONG_GOC := 3

static var _ep: int = -1   # -1 không ép · 0 ép tắt · 1 ép bật
static var _co_lenh: int = -2   # -2 chưa đọc · -1 không có cờ · 0 / 1


## Công tắc đang bật?
static func bat() -> bool:
	if _ep >= 0:
		return _ep == 1
	var c := _doc_co_lenh()
	if c >= 0:
		return c == 1
	var p: Dictionary = Profile.data()
	var cd: Variant = p.get("cai_dat", {})
	if cd is Dictionary and (cd as Dictionary).has(KHOA_CAI_DAT):
		return bool((cd as Dictionary)[KHOA_CAI_DAT])
	return bool(ProjectSettings.get_setting(CAI_DAT_DU_AN, false))


## Mục dữ liệu `muc` có dùng được không (mục không có khóa "beta" luôn dùng được).
static func cho_phep(muc: Variant) -> bool:
	if not (muc is Dictionary) or not (muc as Dictionary).has(KHOA_DU_LIEU):
		return true
	return bat()


## Lọc một mảng mục dữ liệu theo `cho_phep`.
static func loc(ds: Array) -> Array:
	if bat():
		return ds
	var out: Array = []
	for m: Variant in ds:
		if cho_phep(m):
			out.append(m)
	return out


## Người chơi bật/tắt (Cài đặt). Ghi hồ sơ + xóa bộ nhớ đệm của nơi nạp dữ liệu. Trả trạng thái mới.
static func dat(gia_tri: bool) -> bool:
	Profile.set_setting(KHOA_CAI_DAT, gia_tri)
	xoa_dem()
	return bat()


static func dao() -> bool:
	return dat(not bat())


## Test / tool: ép bật (true) hoặc tắt (false), bỏ qua cờ lệnh và hồ sơ.
static func ep(gia_tri: bool) -> void:
	_ep = 1 if gia_tri else 0
	xoa_dem()


static func ep_bo() -> void:
	_ep = -1
	xoa_dem()


## Xóa bộ nhớ đệm phụ thuộc công tắc (chương đã có nội dung).
static func xoa_dem() -> void:
	Unlocks.clear_cache()


## main.gd gọi một lần với cờ đã gộp (dòng lệnh + user://co_thu.txt của bản debug trên điện thoại).
static func nap_co(args: PackedStringArray) -> void:
	_co_lenh = doc_co(args)
	xoa_dem()


static func _doc_co_lenh() -> int:
	if _co_lenh == -2:
		_co_lenh = doc_co(OS.get_cmdline_user_args())   # tool / test chạy không qua main.gd
	return _co_lenh


## Đọc cờ trong danh sách tham số (tách riêng để test). -1 không có cờ.
static func doc_co(args: PackedStringArray) -> int:
	var kq := -1
	for a in args:
		if a == "--beta" or a == "--beta=1":
			kq = 1
		elif a == "--beta=0":
			return 0
		elif a.begins_with("--chuong=") and a.trim_prefix("--chuong=").to_int() > SO_CHUONG_GOC and kq < 0:
			kq = 1
	return kq
