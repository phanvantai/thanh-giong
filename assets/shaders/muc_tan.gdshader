// Tan thành mực (1.2 Thánh Gióng, docs/11 §2 #5 — luồng B): Gióng thua thì KHÔNG ngã, không cảnh chết — hình sẫm dần về mực MUC
// rồi tan ra thành lỗ mực theo nhiễu khối (ván khắc không in được mực mờ dần: mực bị ĂN MÒN thành lỗ, phần còn lại vẫn đặc — 06 §0.1),
// từ chân lên. `tan` 0 → 1 (WorldView đặt theo giây từ lúc thua). Giữ alpha modulate (nhấp nháy, ẩn).
shader_type canvas_item;

uniform float tan : hint_range(0.0, 1.0) = 0.0;
uniform vec4 muc : source_color = vec4(0.10980, 0.09412, 0.07843, 1.0);   // MUC #1C1814
uniform float o_nhieu = 7.0;   // cỡ ô nhiễu (px texture)

varying vec4 dieu_bien;

void vertex() {
	dieu_bien = COLOR;
}

float bam(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float sam = smoothstep(0.0, 0.55, tan);
	vec3 rgb = mix(c.rgb, muc.rgb, sam);
	// ăn mòn theo nhiễu ô: ô nào có nhiễu < phần đã tan thì thủng (lỗ thật, không mờ)
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float n = bam(floor(px / o_nhieu));
	float an = clamp((tan - 0.35) / 0.65, 0.0, 1.0);
	float giu = step(an, n);
	COLOR = vec4(rgb, c.a * giu) * vec4(1.0, 1.0, 1.0, dieu_bien.a);
}
