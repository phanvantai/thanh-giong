// Chớp khi trúng đòn — phong cách Khắc gỗ & Mực HD (docs/06 §0, 02 §12: quái chớp 2 khung hình). Chủ: luồng D.
// "In bản trắng": phần sáng của hình (giấy, màu) chuyển sang trắng điệp TRANG, NÉT MỰC GIỮ NGUYÊN — hình bóng và nét khắc vẫn đọc được
// (không phải khối trắng phẳng; không phát sáng). Giữ alpha texture và alpha modulate (quái đang hiện).
// Gán `sprite.material` = một ShaderMaterial dùng chung trong 2 khung hình rồi trả về null. Quái Tinh Anh: dùng instance uniform `chop`
// của tinh_anh.gdshader (không đổi material, để không mất viền son).
shader_type canvas_item;

uniform float muc = 0.9;   // mức chuyển sang trắng của phần sáng
uniform vec4 mau : source_color = vec4(0.98039, 0.95686, 0.89412, 1.0);   // TRANG #FAF4E4
uniform float nguong_muc = 0.22;   // độ sáng dưới ngưỡng này = mực, giữ nguyên

varying vec4 dieu_bien;

void vertex() {
	dieu_bien = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float sang = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float k = muc * smoothstep(nguong_muc, nguong_muc + 0.12, sang);
	COLOR = vec4(mix(c.rgb, mau.rgb, k), c.a) * vec4(1.0, 1.0, 1.0, dieu_bien.a);
}
