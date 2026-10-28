class_name PaperOverlay
extends CanvasLayer
## Một lượt "nhân giấy" toàn màn (docs/06 §0.3, HUONG §2 bản 0 + §11): giấy dó lốm đốm tầng thấp, hạt mịn, xơ dó và tối mép giấy, in
## kiểu NHÂN (`blend_mul`) lên toàn cảnh trận — nhân vật, đạn, hiệu ứng cùng nằm "trên một tờ giấy". Không đọc lại màn hình (không cần
## bản sao màn), không bloom, không gradient mịn trên nhân vật. Mức tối nhất: giữa màn 1 − (1 − 0,035 − 0,022 − 0,03) ≈ 8,7%, góc màn
## thêm tối mép 10% → 1 − 0,913 × 0,9 ≈ **18%** (`MIN_MUL`). Vì vậy đạn địch KHÔNG nằm dưới giấy: WorldView đặt chúng ở CanvasLayer
## LAYER + 1 (đạn là bản in riêng — giữ đúng màu lõi/vành và ngưỡng 06 §2; test_giao_dien_m1 kiểm). Báo trước nằm dưới giấy: son
## nhân ≥ 0,82 vẫn đọc là son.
## Giấy theo chương (06 §0.2): 1 = dó ngà, 2 = nhuộm chàm (đêm, tối nhất 0,5 — chỉ nhân vào nền), 3 = giấy lục. M1 chỉ dùng chương 1.
## Nằm giữa thế giới (canvas 0) và HUD (lớp 5). Tắt được bằng Cài đặt `giay` (chế độ tiết kiệm pin, HUONG §11).

const LAYER := 3
## Hệ số nhân nhỏ nhất của giấy (góc màn, mọi nhiễu ở đỉnh) = (1 − do_dom − do_hat − do_xo) × (1 − toi_mep) — khớp SHADER_CODE.
const MIN_MUL := (1.0 - 0.035 - 0.022 - 0.03) * (1.0 - 0.10)

const SHADER_CODE := """
shader_type canvas_item;
render_mode blend_mul, unshaded;

// Nhiễu đọc từ MỘT texture 64 × 64 lặp (4 kênh ngẫu nhiên độc lập, lọc tuyến tính = value noise) thay cho hàm băm sin() tính tại chỗ:
// bản cũ gọi ~29 sin() mỗi pixel máy — đo trên Pixel 3 (1080 × 2160) ≈ 12 ms/khung (bao-cao/2026-10-19-pixel3-lan0.md §4).
// Nay 5 lần đọc texture + 1 texelFetch mỗi pixel. Cùng thang đo, cùng biên độ → cùng MIN_MUL.
uniform sampler2D nhieu_tex : filter_linear, repeat_enable;
uniform vec3 to_mau : source_color = vec3(1.0);   // sắc giấy theo chương (nhân), chương 1 gần trắng ấm
uniform float do_dom = 0.035;                       // lốm đốm tầng thấp ±
uniform float do_hat = 0.022;                       // hạt mịn
uniform float do_xo = 0.03;                         // xơ dó
uniform float toi_mep = 0.10;                       // tối mép giấy (HUONG §2: 10%)
uniform vec2 co_man = vec2(270.0, 480.0);           // cỡ màn px logic
uniform float mat_do = 4.0;                         // px máy / px logic (giữ cho tương thích; hạt đọc theo FRAGCOORD = px máy)

const float N = 64.0;                               // cạnh texture nhiễu (texel = một mắt lưới value noise)

varying vec2 p;

void vertex() {
	p = VERTEX;
}

void fragment() {
	vec2 q = p;
	float dom = texture(nhieu_tex, q / (46.0 * N)).r * 0.6 + texture(nhieu_tex, (q / 13.0 + 7.3) / N).g * 0.4;
	float hat = texelFetch(nhieu_tex, ivec2(mod(FRAGCOORD.xy, N)), 0).a;
	// xơ dó: nhiễu kéo dài theo một hướng uốn — nét ngắn cong, thưa
	vec2 r = vec2(q.x * 0.85 + q.y * 0.53, -q.x * 0.53 + q.y * 0.85);
	float uon = texture(nhieu_tex, q / (31.0 * N)).b * 6.0;
	float xo = smoothstep(0.78, 0.97, texture(nhieu_tex, vec2(r.x / 9.0 + uon, r.y * 0.9) / N).a);
	float m = 1.0 - do_dom * dom - do_hat * hat - do_xo * xo;
	vec2 uv = p / co_man - 0.5;
	float d = length(uv * vec2(1.0, co_man.y / co_man.x * 0.62));
	m *= 1.0 - toi_mep * smoothstep(0.42, 0.78, d);
	COLOR = vec4(to_mau * m, 1.0);
}
"""

## Sắc giấy theo chương (nhân): chương 1 dó ngà rất nhạt (đa số sắc đã nướng trong nền), 2 nhuộm chàm, 3 lục.
const TINTS := {1: Color(1.0, 0.985, 0.955), 2: Color(0.62, 0.62, 0.74), 3: Color(0.97, 0.99, 0.93)}

const NOISE_SIZE := 64
const NOISE_SEED := 20261019

var rect: ColorRect
var chapter: int = 1
var _noise: ImageTexture


func _ready() -> void:
	if rect != null:
		return
	layer = LAYER
	rect = ColorRect.new()
	rect.name = "Giay"
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = SHADER_CODE
	var m := ShaderMaterial.new()
	m.shader = sh
	_noise = noise_texture()
	m.set_shader_parameter("nhieu_tex", _noise)
	rect.material = m
	add_child(rect)
	set_chapter(chapter)


## Texture nhiễu 64 × 64 RGBA8, mỗi kênh ngẫu nhiên đều độc lập (tất định theo NOISE_SEED). Lặp + lọc tuyến tính trong shader nên
## mỗi lần đọc là một ô value noise; kênh a đọc từng texel (texelFetch) làm hạt giấy theo px máy. 16 KB, sinh < 5 ms.
static func noise_texture() -> ImageTexture:
	var rng := RandomNumberGenerator.new()
	rng.seed = NOISE_SEED
	var data := PackedByteArray()
	data.resize(NOISE_SIZE * NOISE_SIZE * 4)
	for i in data.size():
		data[i] = rng.randi() & 0xFF
	var img := Image.create_from_data(NOISE_SIZE, NOISE_SIZE, false, Image.FORMAT_RGBA8, data)
	return ImageTexture.create_from_image(img)


## `baked` = nền phòng đã nhân sẵn sắc giấy chương (`nen_phong/<id>/phong.json › giay_da_nuong`, kgd_phong.py): khi đó lượt giấy chỉ dùng sắc
## ngà nhạt của chương 1 — sắc chương (chương 2 chàm 0,62) đã nằm trong nền, nhân thêm lên toàn màn sẽ làm tối quái, trùm, báo trước, lửa cáo
## (06 §0.2 "ánh sáng chỉ nhân vào nền"; THIET_KE_MAN §3.5) và nền bị nhân hai lần. Ví dụ: `paper.set_chapter(2, true)`.
func set_chapter(n: int, baked: bool = false) -> void:
	chapter = n
	if rect == null:
		return
	var m := rect.material as ShaderMaterial
	var c: Color = TINTS[1] if baked else TINTS.get(n, TINTS[1])
	m.set_shader_parameter("to_mau", Vector3(c.r, c.g, c.b))


func _process(_delta: float) -> void:
	if rect == null:
		return
	var vp := rect.get_viewport_rect().size if rect.is_inside_tree() else Vector2(270, 480)
	var m := rect.material as ShaderMaterial
	m.set_shader_parameter("co_man", vp)
	var win := rect.get_window() if rect.is_inside_tree() else null
	if win != null and vp.x > 0.0:
		m.set_shader_parameter("mat_do", float(win.size.x) / vp.x)
