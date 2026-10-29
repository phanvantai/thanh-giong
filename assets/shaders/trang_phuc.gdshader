shader_type canvas_item;
// Trang phục — đổi bảng màu Long Quân và dạng rồng (docs/04 §6, 06 §4; story 007). Không vẽ hình mới: phân 3 nhóm màu của hình gốc theo sắc độ
// (HSV) rồi thay bằng màu đích, giữ độ sáng tương đối (bóng, nét khắc gỗ):
//   ao   — áo lông vũ xanh / thân rồng xanh ngọc (sắc 145–240°, bão hòa > 0,12)
//   nghe — lông mũ, vây, gai vàng nghệ (sắc 22–62°, bão hòa > 0,4, sáng > 0,45)
//   son  — váy, miệng rồng đỏ son (sắc < 20° hoặc > 340°, bão hòa > 0,35)
// Mực (tối) và giấy trắng ngà (bão hòa thấp) không đổi. `doi_<nhóm>` = 0 thì giữ màu gốc nhóm đó. TrangPhuc.material(id) dựng ShaderMaterial.
// Đích: renderer Mobile / Compatibility (Pixel 3). 1 lần đọc texture, không rẽ nhánh (smoothstep / mix), chỉ gắn khi trang phục ≠ mặc định.

uniform vec4 mau_ao : source_color = vec4(0.14, 0.31, 0.42, 1.0);
uniform vec4 mau_nghe : source_color = vec4(0.91, 0.64, 0.13, 1.0);
uniform vec4 mau_son : source_color = vec4(0.75, 0.23, 0.15, 1.0);
uniform float doi_ao = 1.0;
uniform float doi_nghe = 1.0;
uniform float doi_son = 1.0;
// Độ sáng "chuẩn" của từng nhóm trong hình gốc: điểm ảnh sáng đúng mức này ra đúng màu đích; sáng / tối hơn thì nhân theo tỉ lệ.
uniform float chuan_ao = 0.48;
uniform float chuan_nghe = 0.86;
uniform float chuan_son = 0.70;

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

float band(float h, float lo, float hi, float soft) {
	return smoothstep(lo - soft, lo + soft, h) * (1.0 - smoothstep(hi - soft, hi + soft, h));
}

vec3 tint(vec3 target, float v, float chuan) {
	return clamp(target * clamp(v / chuan, 0.0, 1.7), 0.0, 1.0);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 hsv = rgb2hsv(c.rgb);
	float h = hsv.x * 360.0;
	float s = hsv.y;
	float v = hsv.z;
	float m_ao = band(h, 145.0, 240.0, 8.0) * smoothstep(0.08, 0.16, s) * doi_ao;
	float m_nghe = band(h, 22.0, 62.0, 5.0) * smoothstep(0.34, 0.46, s) * smoothstep(0.38, 0.5, v) * doi_nghe;
	float m_son = max(1.0 - smoothstep(14.0, 24.0, h), smoothstep(336.0, 346.0, h)) * smoothstep(0.3, 0.42, s) * doi_son;
	vec3 o = c.rgb;
	o = mix(o, tint(mau_ao.rgb, v, chuan_ao), m_ao);
	o = mix(o, tint(mau_nghe.rgb, v, chuan_nghe), m_nghe);
	o = mix(o, tint(mau_son.rgb, v, chuan_son), m_son);
	COLOR = vec4(o, c.a);
}
