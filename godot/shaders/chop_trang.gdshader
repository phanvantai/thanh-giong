// Chớp trắng khi trúng đòn (docs/02 §12: quái chớp trắng 2 khung hình; 06 §2). Chủ: luồng D.
// Gán `sprite.material` = một ShaderMaterial dùng chung trong 2 khung hình rồi trả về null (như FLASH_SHADER của world_view).
// Giữ alpha của texture và alpha modulate (quái đang hiện mờ dần). Quái Tinh Anh: dùng instance uniform `chop`
// của tinh_anh.gdshader thay vì đổi material (để không mất viền vàng lúc chớp).
shader_type canvas_item;

uniform float muc = 0.9;   // trộn 90% trắng
uniform vec4 mau : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying vec4 dieu_bien;   // modulate của sprite (COLOR ở vertex), giữ riêng để không nhân alpha texture hai lần

void vertex() {
	dieu_bien = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb, mau.rgb, muc), c.a) * vec4(1.0, 1.0, 1.0, dieu_bien.a);
}
