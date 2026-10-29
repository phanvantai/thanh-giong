# Mẫu cho tests/test_kiem_du_lieu.gd (tools/kiem_du_lieu.gd, docs/07 §9.1)

- `dat/` — mọi phần ĐẠT ở `--release`: nhãn hợp lệ, không `chua_doi_chieu`, không chuỗi cấm; `chuong.json` dùng `nhan` cho hệ số / màu
  (không phải tệp mang nhãn → bỏ qua); khóa ghi chú `_ghi_chu` có "Archero" nhưng bị bỏ qua.
- `truot/` — `chua_doi_chieu` (tranh + lời kết), một nhãn sai chính tả, "Archero" trong chữ dữ liệu, chuoi.txt và mô tả store có chuỗi cấm.
- `thieu/` — thiếu `thu_tich.json`, không có chuoi / mô tả store (test truyền đường dẫn không tồn tại) → KHÔNG ĐÁNH GIÁ.

`chuoi.txt` thay `chuoi.csv` để Godot không nhập mẫu thành bản dịch.
