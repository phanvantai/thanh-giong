// Ác Mộng — "bảng màu đêm" (docs/02 §6 bảng độ khó: "bảng màu đêm (shader)"; docs/06 §2 dòng 117). Chủ: technical artist.
// Công thức đúng 06 §2 và tools/kiem_mau.py::ac_mong_nhieu (bản CPU dùng để kiểm khoảng cách màu đạn — hai bên PHẢI khớp):
//   c' = (c · (1 − giam_bao_hoa) + Y(c) · giam_bao_hoa) · nhan,   Y = 0,2126 R + 0,7152 G + 0,0722 B (trên giá trị sRGB, như kiem_mau)
//   mặc định giam_bao_hoa = 0,30, nhan = #6E7FB0. Giá trị theo chương: assets/data/chuong.json › ac_mong {giam_bao_hoa, nhan}.
// Chỉ phủ LỚP NỀN của sàn đấu (nền phòng, sàn, vật thể, quái, trùm) — **không** áp lên đạn, báo trước, HUD (06 §2 dòng 117).
// Không thêm lượt vẽ: một ShaderMaterial gắn trên WorldView, các lớp nền dùng lại bằng `use_parent_material` (src/view/ac_mong.gd).
// Chi phí: 1 dot + 1 mix + 1 nhân mỗi pixel ĐÃ vẽ sẵn — không đọc lại màn, không bản sao màn, không làm mờ.
// Thường: material không được gắn (Thường giữ đúng từng pixel như trước).
// Đích: GL Compatibility (project.godot), Pixel 3 / Adreno 630. Tên file theo docs/06 §2, 07 §2 (không theo tiền tố canvas_ chung).
shader_type canvas_item;

group_uniforms bang_mau_dem;
uniform float giam_bao_hoa : hint_range(0.0, 1.0) = 0.30;
uniform vec4 nhan : source_color = vec4(0.43137, 0.49804, 0.69020, 1.0);   // #6E7FB0
group_uniforms;

const vec3 HE_SO_Y = vec3(0.2126, 0.7152, 0.0722);   // độ sáng Rec. 709 — cùng hệ số với kiem_mau.py

void fragment() {
	// COLOR ở fragment = màu đỉnh (modulate) × texture — đúng cả cho Sprite2D lẫn lệnh draw_*.
	float y = dot(COLOR.rgb, HE_SO_Y);
	COLOR.rgb = mix(COLOR.rgb, vec3(y), giam_bao_hoa) * nhan.rgb;
}
