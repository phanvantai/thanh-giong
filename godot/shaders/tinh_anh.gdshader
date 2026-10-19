// Tinh Anh (docs/06 §2, 02 §8): viền 1 px vàng hoa hòe nhấp 2 Hz + hào quang mờ quanh hình bóng.
// Chủ: luồng D. Dùng cho Sprite2D quái (tờ nhiều khung: hframes/vframes) và mảnh trùm.
//
//   var mat := ShaderMaterial.new(); mat.shader = preload("res://shaders/tinh_anh.gdshader")
//   sprite.material = mat                                   # một material dùng chung cho mọi Tinh Anh
//   sprite.set_instance_shader_parameter("khung_px", Vector2(16, 16))    # cỡ MỘT khung trong tờ (khung_hinh.json › khung)
//   sprite.set_instance_shader_parameter("chop", 1.0)       # đang chớp trắng khi trúng đòn (0 = không) — thay chop_trang
//   sprite.set_instance_shader_parameter("pha", float(uid % 7) * 0.13)   # lệch pha nhấp (tuỳ chọn)
//
// Cách làm: pixel ĐẶC ở mép hình bóng (có láng giềng 4 hướng trong suốt hoặc nằm ở mép khung) là viền tối den_than
// luồng D vẽ sẵn → tô lại vàng hoa hòe, sáng/tối theo nhịp 2 Hz (không tắt hẳn: lúc nào cũng nhận ra là Tinh Anh).
// Pixel TRONG SUỐT cách hình bóng 1–2 px (cùng khung) → hào quang vàng mờ. Không lấy mẫu sang khung bên cạnh.
// Quad được NỚI thêm NOI = 2 px mỗi phía ở vertex() (quái M1 chạm mép trái/phải khung, Cá Kiếm chạm cả 4 mép — không nới thì
// hào quang hai bên bị cắt). Phần nới ngoài khung coi là trong suốt (chỉ vẽ hào quang). Điều kiện: gốc toạ độ của Sprite2D
// (điểm `position`) nằm TRONG khung — đúng với centered = true, hoặc centered = false + offset = −tam (tam trong khung,
// như WorldView); dùng được với flip_h / flip_v, hframes / vframes. Không dùng cho region_enabled tuỳ ý hay AtlasTexture.
// Màu viền đúng #E0A93A (kiem_mau.py đo khoảng cách tới màu đạn địch, 06 §2) — đừng đổi màu ở đây.
// Instance uniform chạy được cả trên GL Compatibility của Godot 4.7.2 (đã thử bằng ảnh chụp viewport).
shader_type canvas_item;

uniform vec4 mau_vien : source_color = vec4(0.87843, 0.66275, 0.22745, 1.0);   // vàng hoa hòe #E0A93A
uniform vec4 mau_toi : source_color = vec4(0.11765, 0.10196, 0.08627, 1.0);    // đen than #1E1A16 (pha tối của nhịp)
uniform float tan_so = 2.0;            // Hz (06 §2)
uniform float vien_toi_thieu = 0.55;   // lúc tối nhất viền vẫn 55% vàng
uniform float hao_quang = 0.6;         // alpha tối đa của hào quang
uniform float muc_chop = 0.9;          // chớp trắng trộn 90% trắng (như chop_trang)

instance uniform vec2 khung_px = vec2(0.0, 0.0);   // 0 = cả texture là một khung
instance uniform float chop = 0.0;
instance uniform float pha = 0.0;

varying vec4 dieu_bien;   // modulate của sprite (COLOR ở vertex): giữ alpha lúc quái đang hiện mờ dần

const float NOI = 2.0;      // px nới quad mỗi phía (= tầm hào quang)

varying vec2 goc_khung;    // góc trên-trái (px trong tờ) của khung đang vẽ — như nhau ở mọi đỉnh

void vertex() {
	dieu_bien = COLOR;
	vec2 tps = TEXTURE_PIXEL_SIZE;
	vec2 co = khung_px;
	if (co.x <= 0.0 || co.y <= 0.0) {
		co = 1.0 / tps;
	}
	// Góc của đỉnh trong hình chữ nhật UV (renderer canvas Godot 4: đỉnh 0..5 = (0,0) (0,1) (1,1) (1,0) (0,0) (1,1);
	// UV = src.xy + |src.zw| × góc — lật ngang/dọc chỉ đảo VERTEX, không đảo UV).
	int id = VERTEX_ID % 6;
	vec2 g = vec2(0.0, 0.0);
	if (id == 1) {
		g = vec2(0.0, 1.0);
	} else if (id == 2 || id == 5) {
		g = vec2(1.0, 1.0);
	} else if (id == 3) {
		g = vec2(1.0, 0.0);
	}
	goc_khung = floor(UV / tps - g * co + 0.5);
	vec2 huong_uv = g * 2.0 - 1.0;
	// Hướng ra ngoài trong toạ độ đỉnh: gốc (0, 0) nằm trong khung nên dấu của VERTEX là phía của đỉnh
	// (lật → ngược hướng UV). VERTEX = 0 đúng mép (tam ở mép khung): coi như không lật.
	vec2 huong_dinh = vec2(VERTEX.x < 0.0 ? -1.0 : (VERTEX.x > 0.0 ? 1.0 : huong_uv.x),
			VERTEX.y < 0.0 ? -1.0 : (VERTEX.y > 0.0 ? 1.0 : huong_uv.y));
	UV += huong_uv * NOI * tps;
	VERTEX += huong_dinh * NOI;
}

// Alpha của pixel q (px trong tờ) — 0 nếu q ngoài khung [goc, cuoi). Viết bằng macro (dùng biến cục bộ goc, cuoi, tps của
// fragment) thay vì hàm nhận sampler2D: truyền TEXTURE làm tham số hàm làm ShaderCompiler báo lỗi custom_samplers.
#define A_TAI(q) (((q).x < goc.x || (q).y < goc.y || (q).x >= cuoi.x || (q).y >= cuoi.y) ? 0.0 : texture(TEXTURE, (floor(q) + 0.5) * tps).a)

void fragment() {
	vec2 tps = TEXTURE_PIXEL_SIZE;
	vec2 px = UV / tps;
	vec2 co = khung_px;
	if (co.x <= 0.0 || co.y <= 0.0) {
		co = 1.0 / tps;
	}
	vec2 goc = goc_khung;
	vec2 cuoi = goc + co;
	vec4 goc_mau = vec4(0.0);
	if (px.x >= goc.x && px.y >= goc.y && px.x < cuoi.x && px.y < cuoi.y) {
		goc_mau = texture(TEXTURE, UV);   // phần nới ngoài khung: trong suốt
	}
	vec4 c = goc_mau;
	float nhip = 0.5 + 0.5 * sin((TIME + pha) * 6.2831853 * tan_so);
	vec3 vang = mix(mix(mau_toi.rgb, mau_vien.rgb, vien_toi_thieu), mau_vien.rgb, nhip);
	if (c.a > 0.5) {
		float p = A_TAI(px + vec2(1.0, 0.0));
		float t = A_TAI(px - vec2(1.0, 0.0));
		float n = A_TAI(px + vec2(0.0, 1.0));
		float b = A_TAI(px - vec2(0.0, 1.0));
		if (min(min(p, t), min(n, b)) < 0.5) {
			c.rgb = vang;
		}
	} else {
		// hào quang: khoảng cách Chebyshev tới pixel đặc gần nhất trong khung (1 px: đậm, 2 px: nhạt)
		float gan = 0.0;
		for (int dy = -2; dy <= 2; dy++) {
			for (int dx = -2; dx <= 2; dx++) {
				float a = A_TAI(px + vec2(float(dx), float(dy)));
				if (a > 0.5) {
					float k = max(abs(float(dx)), abs(float(dy)));
					gan = max(gan, k <= 1.0 ? 1.0 : 0.45);
				}
			}
		}
		c = vec4(mau_vien.rgb, hao_quang * gan * (0.55 + 0.45 * nhip));
	}
	c.rgb = mix(c.rgb, vec3(1.0), muc_chop * chop * step(0.5, goc_mau.a));
	COLOR = c * vec4(1.0, 1.0, 1.0, dieu_bien.a);
}
