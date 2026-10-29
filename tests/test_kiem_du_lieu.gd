extends RefCounted
## Test tools/kiem_du_lieu.gd (docs/07 §9.1, 03 §1.2; story 006 AC8) trên mẫu tests/kiem_du_lieu/ (dat / truot / thieu — README ở đó).
## Quy ước tests/run_tests.gd. Mã: 0 ĐẠT · 1 có LỖI · 2 KHÔNG ĐÁNH GIÁ mà không LỖI; phần thiếu đầu vào không bao giờ in ĐẠT.

const KDL := preload("res://tools/kiem_du_lieu.gd")
const B := "res://tests/kiem_du_lieu/"


func _cfg(mau: String, release: bool) -> Dictionary:
	return {"release": release, "du_lieu": B + mau + "/du_lieu", "chuoi": B + mau + "/chuoi.txt",
		"mo_ta_store": PackedStringArray([B + mau + "/mo_ta_store.md"])}


func _lines_with(r: Dictionary, tag: String) -> PackedStringArray:
	var out := PackedStringArray()
	for l: String in r["dong"]:
		if l.strip_edges().begins_with(tag):
			out.append(l)
	return out


func test_mau_dat_release_ma_0(t: Object) -> bool:
	var r := KDL.kiem(_cfg("dat", true))
	t.eq(int(r["ma"]), 0, "mẫu đạt: mã 0")
	t.eq(int(r["loi"]), 0, "0 lỗi")
	t.eq(int(r["khong_danh_gia"]), 0, "0 không đánh giá")
	# truyen (2 tranh + ket) + thu_tich (1; mo_dau null không tính) + trum/mau (1); chuong.json (nhan = hệ số / màu) không phải tệp nhãn.
	t.eq(int(r["nhan_dem"]), 5, "đếm 5 nhãn, bỏ chuong.json và trang mở đầu null")
	t.check(str(r["dong"][-1]).begins_with("KẾT QUẢ: ĐẠT"), "dòng cuối: KẾT QUẢ: ĐẠT")
	return true


func test_mau_truot_release_loi_tung_muc(t: Object) -> bool:
	var r := KDL.kiem(_cfg("truot", true))
	t.eq(int(r["ma"]), 1, "mẫu trượt: mã 1")
	var loi := _lines_with(r, "LỖI")
	t.eq(loi.size(), 6, "6 lỗi: 2 chua_doi_chieu, 1 nhãn sai, Archero trong dữ liệu, chuoi + store có chuỗi cấm")
	var all := "\n".join(loi)
	t.check(all.find("tranh[1] (t5_mau) › nhan = chua_doi_chieu") >= 0, "chỉ rõ mục t5_mau")
	t.check(all.find("ket › nhan = chua_doi_chieu") >= 0, "lời kết ket chua_doi_chieu là lỗi")
	t.check(all.find("tuong-truyen") >= 0, "nhãn sai chính tả là lỗi")
	t.check(all.find("chuoi.txt dòng 2") >= 0 and all.find("South China Sea") >= 0, "chuoi: dòng 2 South China Sea")
	t.check(all.find("mo_ta_store.md dòng 3") >= 0, "store: ARCHERO (không phân biệt hoa thường)")
	t.check(str(r["dong"][-1]).begins_with("KẾT QUẢ: TRƯỢT"), "dòng cuối: TRƯỢT")
	return true


func test_mau_truot_ban_dev_chua_doi_chieu_chi_canh_bao(t: Object) -> bool:
	var r := KDL.kiem(_cfg("truot", false))
	t.eq(int(r["canh_bao"]), 2, "bản dev: 2 chua_doi_chieu là cảnh báo")
	t.eq(int(r["loi"]), 4, "nhãn sai + chuỗi cấm vẫn là lỗi ở bản dev")
	t.eq(int(r["ma"]), 1, "mã 1")
	return true


func test_thieu_dau_vao_khong_danh_gia_ma_2(t: Object) -> bool:
	var cfg := _cfg("thieu", true)
	var r := KDL.kiem(cfg)
	t.eq(int(r["ma"]), 2, "thiếu đầu vào, không lỗi: mã 2")
	t.eq(int(r["loi"]), 0, "0 lỗi")
	t.eq(int(r["khong_danh_gia"]), 3, "thiếu thu_tich.json + chuoi + mô tả store")
	var dat := "\n".join(_lines_with(r, "ĐẠT"))
	t.check(dat.find("chuoi") < 0 and dat.find("store") < 0 and dat.find("thu_tich") < 0, "phần không chạy được không in ĐẠT")
	t.check(str(r["dong"][-1]).begins_with("KẾT QUẢ: KHÔNG ĐÁNH GIÁ"), "dòng cuối: KHÔNG ĐÁNH GIÁ")
	# Có lỗi thì lỗi thắng: thiếu store + dữ liệu trượt → mã 1.
	var mix := _cfg("truot", true)
	mix["mo_ta_store"] = PackedStringArray([B + "khong_co.md"])
	t.eq(int(KDL.kiem(mix)["ma"]), 1, "lỗi + không đánh giá → mã 1")
	return true
