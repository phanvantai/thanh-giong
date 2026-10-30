class_name StubAdsProvider
extends Node
## AdsProvider giả lập (docs/07 §11, 04 §7.1) — bản debug: `show_rewarded` hiện hộp "[Quảng cáo giả lập]" `duration` giây (thời gian thật)
## rồi phát `rewarded(placement, true)`. Bản release 1.0 (KiemTien): `enabled = false` → `is_available` false → giao diện ẩn nút quảng cáo.
## Trần 8 quảng cáo / ngày (theo ngày giờ máy) đếm trong hồ sơ `quang_cao_hom_nay`; có Ấn Thủy Phủ → thưởng ngay, không hộp, không đếm
## (04 §7.2: bỏ trần, giới hạn mỗi lượt vẫn do nơi gọi giữ). Không quảng cáo thật, không mạng, không thu thập dữ liệu.
##
## Ví dụ:
##   ads.rewarded.connect(func(pl, ok): ...); if ads.is_available("hoi_sinh"): ads.show_rewarded("hoi_sinh")

signal rewarded(placement: String, ok: bool)
## Hộp giả lập đóng (sau `rewarded`). Kịch bản chạm giữ dòng tới tín hiệu này (main.gd).
signal finished(placement: String)

const DAILY_CAP := 8

var enabled: bool = KiemTien.gia_lap()   # một chỗ quyết định: src/monetization/kiem_tien.gd (release 1.0: false)
var duration: float = 1.0
var daily_cap: int = DAILY_CAP
## Hồ sơ dùng để đếm trần / kiểm Ấn Thủy Phủ (test thay bằng Dictionary riêng). null = Profile.data().
var profile_override: Variant = null
## Có lưu hồ sơ sau khi đếm (test tắt).
var save_profile: bool = true

var _showing: String = ""
var _box: CanvasLayer


func _profile() -> Dictionary:
	return profile_override if profile_override is Dictionary else Profile.data()


static func today() -> String:
	return Lich.hom_nay()   # ngày máy; `--ngay=` ghim (Lich.ngay_gia) — trần 8/ngày cùng ngày với rương / thử thách


## Số quảng cáo đã xem hôm nay (0 nếu ngày lưu khác hôm nay).
func watched_today() -> int:
	var q: Variant = _profile().get("quang_cao_hom_nay", {})
	if not (q is Dictionary) or str((q as Dictionary).get("ngay", "")) != today():
		return 0
	return int((q as Dictionary).get("so", 0))


## Bật thật: `enabled` VÀ bản debug (KiemTien.gia_lap) — bản phát hành không bao giờ vào đường giả lập, kể cả khi ai đó đặt `enabled`.
func is_on() -> bool:
	return enabled and KiemTien.gia_lap()


func is_available(_placement: String) -> bool:
	if not is_on() or _showing != "":
		return false
	if CuaHang.owns_an_thuy_phu(_profile()):
		return true
	return watched_today() < daily_cap


func is_showing() -> bool:
	return _showing != ""


func show_rewarded(placement: String) -> void:
	if not is_on() or _showing != "":
		rewarded.emit(placement, false)
		return
	if CuaHang.owns_an_thuy_phu(_profile()):
		rewarded.emit(placement, true)    # Ấn Thủy Phủ: nhận ngay, không xem, không đếm trần
		finished.emit(placement)
		return
	if watched_today() >= daily_cap:
		rewarded.emit(placement, false)
		return
	_showing = placement
	if duration <= 0.0 or not is_inside_tree():
		_finish(placement)
		return
	_open_box()
	await get_tree().create_timer(duration, true, false, true).timeout
	_finish(placement)


func _finish(placement: String) -> void:
	_close_box()
	var p := _profile()
	var n := watched_today() + 1
	p["quang_cao_hom_nay"] = {"ngay": today(), "so": n}
	if save_profile and profile_override == null:
		Profile.save()
	_showing = ""
	rewarded.emit(placement, true)
	finished.emit(placement)


func _open_box() -> void:
	_box = CanvasLayer.new()
	_box.name = "HopQuangCaoGia"
	_box.layer = 60
	add_child(_box)
	var dim := ColorRect.new()
	dim.color = Color(UiKit.MUC, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_box.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.theme = UiKit.theme()
	dim.add_child(cc)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	cc.add_child(box)
	for pair: Array in [[UiKit.tr_or("ui.quang_cao.gia_lap", "[Quảng cáo giả lập]"), 16, UiKit.NGHE],
			[UiKit.tr_or("ui.quang_cao.gia_lap_phu", "Bản thử: không có quảng cáo thật"), 10, UiKit.GIAY]]:
		var l := UiKit.label(str(pair[0]), int(pair[1]), pair[2] as Color, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)


func _close_box() -> void:
	if _box != null and is_instance_valid(_box):
		_box.queue_free()
	_box = null


# --- 07 §11: đồng ý quyền riêng tư (UMP) — Stub không có gì để hỏi ---------------------------------------
func request_consent() -> void:
	pass


func can_show_privacy_options() -> bool:
	return false


func show_privacy_options() -> void:
	pass
