extends Node
## Autoload `Monetization` (docs/07 §11) — KHUNG TỐI THIỂU do luồng A tạo ở M0b để project.godot nạp được.
## Chủ file: luồng M. Luồng M thay bằng bản có `ads: AdsProvider`, `store: StoreProvider`, `analytics: Analytics`
## (chọn provider theo features.cfg).


## Khung: chưa có quảng cáo → giao diện ẩn nút quảng cáo.
func ads_available(_placement: String) -> bool:
	return false
