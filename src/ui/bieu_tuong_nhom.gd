class_name BieuTuongNhom
extends Control
## Biểu tượng nhóm thành tựu (docs/05 §4.11; 09: 8 biểu tượng nhóm dùng chung, 06 §5 `ui/bieu_tuong_thanh_tuu.png` chưa vẽ) — vẽ bằng nét
## khắc gỗ: đĩa đồng giấy ố viền mực + hình nhóm bằng mực / màu nhóm. Chưa xong: đĩa tối, nét mờ. Chỉ vẽ, không nhận chạm.
## Nhóm: truyen (cuộn sách), trum (triện vuông chéo), ac_mong (trăng khuyết), ky_nang (năm chấm ngũ hành), hoa_rong (sóng chữ S),
## quai (mắt yêu), mat_trong (mặt trời 14 cánh thu nhỏ), thu_thach (mặt trời mọc trên sóng).

const COLORS := {
	"truyen": UiKit.NGHE, "trum": UiKit.SON, "ac_mong": UiKit.CHAM, "ky_nang": UiKit.LUC, "hoa_rong": UiKit.CHAM_SANG,
	"quai": UiKit.SON, "mat_trong": UiKit.NHU, "thu_thach": UiKit.NGHE,
}

var group: String = ""
var lit: bool = true


func _init(p_group: String = "", p_lit: bool = true, side: float = 28.0) -> void:
	group = p_group
	lit = p_lit
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var s := minf(size.x, size.y)
	var c := Vector2(s, s) / 2.0
	var r := s * 0.46
	var ink := UiKit.MUC if lit else Color(UiKit.MUC, 0.55)
	var col: Color = COLORS.get(group, UiKit.NGHE)
	if not lit:
		col = Color(UiKit.CHU_LAN, 0.8)
	draw_circle(c, r, UiKit.GIAY_TOI if lit else Color(UiKit.CHU_CHAN, 0.9))
	draw_arc(c, r, 0.0, TAU, 32, ink, 2.0, true)
	draw_arc(c, r * 0.82, 0.0, TAU, 32, Color(ink, 0.35), 1.0, true)
	var k := r * 0.55
	match group:
		"truyen":
			draw_rect(Rect2(c + Vector2(-k, -k * 0.7), Vector2(k * 2.0, k * 1.4)), col)
			draw_rect(Rect2(c + Vector2(-k, -k * 0.7), Vector2(k * 2.0, k * 1.4)), ink, false, 1.5)
			draw_line(c + Vector2(0, -k * 0.7), c + Vector2(0, k * 0.7), ink, 1.5)
			for i in 2:
				var y := -k * 0.3 + float(i) * k * 0.5
				draw_line(c + Vector2(-k * 0.75, y), c + Vector2(-k * 0.2, y), ink, 1.0)
				draw_line(c + Vector2(k * 0.2, y), c + Vector2(k * 0.75, y), ink, 1.0)
		"trum":
			var rc := Rect2(c - Vector2(k, k) * 0.9, Vector2(k, k) * 1.8)
			draw_rect(rc, col)
			draw_rect(rc, ink, false, 1.5)
			draw_line(rc.position + Vector2(3, 3), rc.end - Vector2(3, 3), UiKit.GIAY, 2.0)
			draw_line(Vector2(rc.end.x - 3, rc.position.y + 3), Vector2(rc.position.x + 3, rc.end.y - 3), UiKit.GIAY, 2.0)
		"ac_mong":
			draw_circle(c, k, col)
			draw_circle(c + Vector2(k * 0.45, -k * 0.3), k * 0.85, UiKit.GIAY_TOI if lit else Color(UiKit.CHU_CHAN, 0.9))
			draw_arc(c, k, 0.0, TAU, 24, ink, 1.0, true)
		"ky_nang":
			for i in 5:
				var a := -PI / 2.0 + TAU * float(i) / 5.0
				var p := c + Vector2(cos(a), sin(a)) * k * 0.85
				draw_circle(p, k * 0.32, [UiKit.BAC, UiKit.CHAM, UiKit.LUC, UiKit.SON, UiKit.THO][i] if lit else col)
				draw_arc(p, k * 0.32, 0.0, TAU, 12, ink, 1.0, true)
		"hoa_rong":
			var pts := PackedVector2Array()
			for i in 13:
				var x := -k + 2.0 * k * float(i) / 12.0
				pts.append(c + Vector2(x, sin(float(i) / 12.0 * TAU) * k * 0.5))
			draw_polyline(pts, ink, 4.0, true)
			draw_polyline(pts, col, 2.0, true)
		"quai":
			for sx: float in [-1.0, 1.0]:
				var e := c + Vector2(sx * k * 0.5, 0)
				draw_circle(e, k * 0.36, col)
				draw_circle(e, k * 0.14, ink)
				draw_line(e + Vector2(-sx * k * 0.3, -k * 0.55), e + Vector2(sx * k * 0.25, -k * 0.3), ink, 1.5)
		"mat_trong":
			for i in 14:
				var a := TAU * float(i) / 14.0
				draw_line(c + Vector2(cos(a), sin(a)) * k * 0.45, c + Vector2(cos(a), sin(a)) * k, col, 1.5)
			draw_circle(c, k * 0.42, col)
			draw_arc(c, k * 0.42, 0.0, TAU, 16, ink, 1.0, true)
		"thu_thach":
			draw_arc(c + Vector2(0, k * 0.2), k * 0.6, PI, TAU, 12, col, k * 0.5)
			for i in 5:
				var a := PI + PI * float(i + 1) / 6.0
				draw_line(c + Vector2(0, k * 0.2) + Vector2(cos(a), sin(a)) * k * 0.75,
					c + Vector2(0, k * 0.2) + Vector2(cos(a), sin(a)) * k, col, 1.5)
			draw_line(c + Vector2(-k, k * 0.25), c + Vector2(k, k * 0.25), ink, 2.0)
			draw_line(c + Vector2(-k * 0.7, k * 0.6), c + Vector2(k * 0.7, k * 0.6), Color(ink, 0.6), 1.5)
		_:
			draw_circle(c, k * 0.5, col)
