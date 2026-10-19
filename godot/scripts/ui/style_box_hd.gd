class_name StyleBoxHD
extends StyleBox
## Khung 9-slice cho tờ giao diện HD ×4 (docs/06 §0.3, `godot/assets/README.md` mục D2): lề cắt tính bằng px TEXTURE (`margin_px`),
## nhưng vẽ ở cỡ px LOGIC = `margin_px × ti_le` (0,25). StyleBoxTexture / NinePatchRect của Godot vẽ lề đúng bằng số px texture —
## với tờ ×4 thì viền to gấp 4. Lớp này vẽ 9 mảnh bằng `RenderingServer.canvas_item_add_texture_rect_region` (một texture → gộp lô).
## Giữa giãn (STRETCH) hoặc lặp theo chiều ngang (`tile_h`, cho dải có hoa văn chu kỳ).

@export var texture: Texture2D
@export var region: Rect2 = Rect2()          # vùng của tờ (px texture); rỗng = cả tờ
@export var margin_px: Vector4 = Vector4(32, 32, 32, 32)   # trái, trên, phải, dưới (px texture)
@export var ti_le: float = 0.25
@export var draw_center: bool = true
@export var modulate_color: Color = Color.WHITE
@export var tile_h: bool = false             # lặp mảnh giữa theo chiều ngang thay vì giãn
@export var fill: Color = Color(0, 0, 0, 0)   # lấp lòng bằng màu phẳng (giấy) thay vì giãn mảnh giữa 32 px (giãn to thì vỡ ô mờ)


static func make(tex: Texture2D, src: Rect2, margins: Vector4, k: float = 0.25, content: Vector4 = Vector4(-1, -1, -1, -1)) -> StyleBoxHD:
	var sb := StyleBoxHD.new()
	sb.texture = tex
	sb.region = src
	sb.margin_px = margins
	sb.ti_le = k
	var c := content if content.x >= 0.0 else margins * k
	sb.content_margin_left = c.x
	sb.content_margin_top = c.y
	sb.content_margin_right = c.z
	sb.content_margin_bottom = c.w
	return sb


func _src() -> Rect2:
	if region.size.x > 0.0 and region.size.y > 0.0:
		return region
	if texture == null:
		return Rect2()
	return Rect2(Vector2.ZERO, texture.get_size())


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if texture == null:
		return
	if fill.a > 0.0:
		var inset := Vector4(margin_px.x, margin_px.y, margin_px.z, margin_px.w) * ti_le * 0.5
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect.grow_individual(-inset.x, -inset.y, -inset.z, -inset.w), fill)
	draw_nine(to_canvas_item, texture, _src(), rect, margin_px, ti_le, modulate_color, draw_center and fill.a <= 0.0, tile_h)


## Vẽ 9 mảnh của `src` (px texture) vào `rect` (px logic); lề đích = lề nguồn × k, co lại nếu rect nhỏ hơn hai lề.
static func draw_nine(ci: RID, tex: Texture2D, src: Rect2, rect: Rect2, m: Vector4, k: float, mod: Color = Color.WHITE,
		center: bool = true, tile_h_mid: bool = false) -> void:
	var dl := m.x * k
	var dt := m.y * k
	var dr := m.z * k
	var db := m.w * k
	var fx := minf(1.0, rect.size.x / maxf(0.001, dl + dr))
	var fy := minf(1.0, rect.size.y / maxf(0.001, dt + db))
	dl *= fx
	dr *= fx
	dt *= fy
	db *= fy
	var sx: Array[float] = [src.position.x, src.position.x + m.x, src.end.x - m.z, src.end.x]
	var sy: Array[float] = [src.position.y, src.position.y + m.y, src.end.y - m.w, src.end.y]
	var dx: Array[float] = [rect.position.x, rect.position.x + dl, rect.end.x - dr, rect.end.x]
	var dy: Array[float] = [rect.position.y, rect.position.y + dt, rect.end.y - db, rect.end.y]
	var rid := tex.get_rid()
	for j in 3:
		for i in 3:
			if i == 1 and j == 1 and not center:
				continue
			var s := Rect2(sx[i], sy[j], sx[i + 1] - sx[i], sy[j + 1] - sy[j])
			var d := Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j])
			if s.size.x <= 0.0 or s.size.y <= 0.0 or d.size.x <= 0.0 or d.size.y <= 0.0:
				continue
			if i == 1 and tile_h_mid:
				# lặp theo chu kỳ mảnh giữa (cỡ đích = cỡ nguồn × k), mảnh cuối cắt bớt
				var step := s.size.x * k * (d.size.y / maxf(0.001, s.size.y * k))
				var x := d.position.x
				while x < d.end.x - 0.01:
					var w := minf(step, d.end.x - x)
					var sw := s.size.x * (w / maxf(0.001, step))
					RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(x, d.position.y, w, d.size.y),
						rid, Rect2(s.position, Vector2(sw, s.size.y)), mod)
					x += w
				continue
			RenderingServer.canvas_item_add_texture_rect_region(ci, d, rid, s, mod)


## Bản cho `CanvasItem.draw_*` (Control._draw / Node2D._draw).
static func draw_nine_on(c: CanvasItem, tex: Texture2D, src: Rect2, rect: Rect2, m: Vector4, k: float = 0.25,
		mod: Color = Color.WHITE, center: bool = true) -> void:
	if tex == null:
		return
	draw_nine(c.get_canvas_item(), tex, src, rect, m, k, mod, center)
