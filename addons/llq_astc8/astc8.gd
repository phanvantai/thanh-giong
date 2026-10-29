@tool
extends RefCounted
## ASTC 8×8 + vá khối (story 007 vòng 2). Dùng chung cho trình nhập `llq.astc8` (importer.gd) và công cụ tools/sinh_hinh/giai_vram.gd
## (`astc8` — nén thử + giải cho kgd_astc8.py): cùng một hàm nén nên khối thử = khối trong .ctex. Khối ASTC nén ĐỘC LẬP từng khối 8 × 8 →
## thay 16 byte của một khối bằng khối nén của biến thể khác không đụng khối bên cạnh.

const KHOI := 8          # cạnh khối (px)
const BYTE_KHOI := 16    # byte mỗi khối ASTC (mọi cỡ khối)


## Ảnh `img` → Image FORMAT_ASTC_8x8 (không mipmap; như trình nhập: có alpha thì RGBA8 + fix_alpha_edges, không thì RGB8), rồi áp `va`
## (mục 20 byte: u32 LE chỉ số khối + 16 byte khối). null nếu nén lỗi.
static func nen(img: Image, va: PackedByteArray = PackedByteArray()) -> Image:
	var b := img.duplicate() as Image
	if b.is_compressed():
		b.decompress()
	if b.has_mipmaps():
		b.clear_mipmaps()
	var co_alpha := b.detect_alpha() != Image.ALPHA_NONE
	b.convert(Image.FORMAT_RGBA8 if co_alpha else Image.FORMAT_RGB8)
	if co_alpha:
		b.fix_alpha_edges()
	if b.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_SRGB, Image.ASTC_FORMAT_8x8) != OK or b.get_format() != Image.FORMAT_ASTC_8x8:
		return null
	if va.is_empty():
		return b
	var data := b.get_data()
	var so_khoi := data.size() / BYTE_KHOI
	var i := 0
	while i + 4 + BYTE_KHOI <= va.size():
		var k := va.decode_u32(i)
		if k < so_khoi:
			for j in BYTE_KHOI:
				data[k * BYTE_KHOI + j] = va[i + 4 + j]
		i += 4 + BYTE_KHOI
	return Image.create_from_data(b.get_width(), b.get_height(), false, Image.FORMAT_ASTC_8x8, data)


## Ghi `img` (đã nén) thành .ctex GST2 dữ liệu ảnh thô — cùng bố cục ResourceImporterTexture ghi cho kiểu VRAM (CompressedTexture2D đọc,
## giai_vram.gd::giai_ctex giải).
static func ghi_ctex(img: Image, path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer("GST2".to_ascii_buffer())
	f.store_32(1)                    # CompressedTexture2D::FORMAT_VERSION
	f.store_32(img.get_width())
	f.store_32(img.get_height())
	f.store_32(0)                    # cờ: không mipmap, không stream, không detect 3D
	f.store_32(0xFFFFFFFF)           # mipmap limit −1
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)                    # DATA_FORMAT_IMAGE
	f.store_16(img.get_width())
	f.store_16(img.get_height())
	f.store_32(img.get_mipmap_count())
	f.store_32(img.get_format())
	f.store_buffer(img.get_data())
	f.close()
	return OK
