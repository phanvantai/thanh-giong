// Tinh Anh — phong cách Khắc gỗ & Mực HD (docs/06 §0, HUONG.md §2, §6.1, 02 §8). Chủ: luồng D.
// Quái Tinh Anh được "in thêm ba bản" quanh hình bóng ĐÃ LÀM MỊN, thứ tự từ trong ra (như đĩa đạn 3 vòng tách nền):
//   hình → KHE TRẮNG ĐIỆP (tách thân son của quái khỏi viền son) → VIỀN SON lệch bản (2, 1) px, mép sần → NÉT MỰC ngoài cùng
//   (tách viền son khỏi gạch son báo trước / cát / nước).
// Hình bóng làm mịn = vùng alpha của mip mức LOD_MO (khối 8 × 8 px) > NGUONG_MO: nét mảnh (râu tôm, chân, mỏ kiếm, xúc tu)
// KHÔNG có viền — chúng nằm đè lên các vòng, nên hình bóng loài giữ nguyên (06 §0.1: tô đen nhận ra loài ở 33%).
// Bề dày viền son nhấp 2 Hz (không đổi màu, không phát sáng — 06 §0.1 cấm quầng sáng kỹ thuật số). Son = nguy hiểm (HUONG §4).
// Màu viền đúng SON #BE3A26 (tools/kiem_mau.py đo khoảng cách tới đạn). Mô phỏng CPU khớp: tools/sinh_hinh/kg_xem.py::_tinh_anh.
//
//   var mat := ShaderMaterial.new(); mat.shader = preload("res://assets/shaders/tinh_anh.gdshader")
//   sprite.material = mat                                    # một material dùng chung cho mọi Tinh Anh
//   sprite.set_instance_shader_parameter("khung_px", Vector2(w, h))   # cỡ MỘT khung, px texture (khung_hinh.json › khung_px)
//   sprite.set_instance_shader_parameter("chop", 1.0)        # đang chớp khi trúng đòn (0 = không) — thay chop_trang
//   sprite.set_instance_shader_parameter("pha", float(uid % 7) * 0.13)  # lệch pha nhấp (tuỳ chọn)
//
// Điều kiện:
//  - texture_filter của sprite phải có MIPMAP (mặc định dự án = Linear Mipmap; .import của tờ HD đã bật mipmaps/generate).
//    Không có mipmap thì hình bóng làm mịn = hình bóng thật (nét mảnh cũng có viền) — vẫn chạy, chỉ kém đẹp.
//  - Quad được NỚI NOI px texture mỗi phía ở vertex() để viền không bị cắt ở mép khung (texture HD có lề 10 px).
//  - Gốc Sprite2D (position) nằm TRONG khung — đúng với centered = true hoặc centered = false + offset = −tam_px.
//  - Dùng được với flip_h / flip_v, hframes / vframes, scale (ti_le 0,25). Không dùng cho region_enabled tuỳ ý / AtlasTexture.
// Chi phí: khoảng cách lấy mẫu 16 hướng × 10 bán kính (bước 1,5 px), dừng sớm, 2 lần (bản mực/khe và bản son lệch) — chỉ vài
// quái Tinh Anh mỗi phòng. modulate của sprite: alpha nhân cả viền (lúc hiện), màu chỉ nhân lên phần hình (trạng thái Cháy/Độc...).
shader_type canvas_item;

uniform vec4 mau_vien : source_color = vec4(0.74510, 0.22745, 0.14902, 1.0);   // SON #BE3A26
uniform vec4 mau_muc : source_color = vec4(0.10980, 0.09412, 0.07843, 1.0);    // MUC #1C1814
uniform vec4 mau_khe : source_color = vec4(0.98039, 0.95686, 0.89412, 1.0);    // TRANG #FAF4E4 (khe trắng điệp)
uniform vec4 mau_chop : source_color = vec4(0.98039, 0.95686, 0.89412, 1.0);   // TRANG #FAF4E4 (chớp = bản in trắng)
uniform float tan_so = 2.0;            // Hz (02 §8: nhấp)
uniform float day_khe = 6.5;           // px texture từ hình bóng làm mịn (nằm ~2 px trong mép thật) → khe lộ ~2–4 px
uniform float day_vien = 5.0;          // px texture: bề dày viền son lúc dày nhất (≈ 1,25 px logic)
uniform float day_toi_thieu = 0.6;     // lúc mỏng nhất viền son còn 60%
uniform float day_muc = 2.5;           // px texture: nét mực ngoài cùng
uniform vec2 lech = vec2(2.0, 1.0);    // px texture: lệch bản của bản son (HUONG §2)
uniform float lod_mo = 3.0;            // mức mip làm mịn hình bóng (3 = khối 8 px: bỏ nét mảnh < ~6 px)
uniform float nguong_mo = 0.62;        // alpha mip > ngưỡng = thuộc hình bóng làm mịn
uniform float muc_chop = 0.85;         // chớp: phần sáng của hình chuyển trắng điệp, nét mực giữ nguyên
// Ác Mộng (ac_mong.gdshader, src/view/ac_mong.gd): bảng màu đêm chỉ nhuộm PHẦN HÌNH của quái; viền son / khe trắng / nét mực giữ nguyên
// (06 §2: viền Tinh Anh "giữ nguyên"). Mặc định = không đổi gì (Thường).
uniform float ac_mong_giam = 0.0;                                            // giảm bão hòa (Ác Mộng 0,30)
uniform vec4 ac_mong_nhan : source_color = vec4(1.0, 1.0, 1.0, 1.0);        // nhân (Ác Mộng #6E7FB0)

instance uniform vec2 khung_px = vec2(0.0, 0.0);   // 0 = cả texture là một khung
instance uniform float chop = 0.0;
instance uniform float pha = 0.0;

varying vec4 dieu_bien;   // modulate của sprite
varying vec2 goc_khung;   // góc trên-trái (px trong tờ) của khung đang vẽ

const float NOI = 18.0;   // px nới quad mỗi phía (≥ day_khe + day_vien + day_muc + |lech| − ~2)
const int SO_HUONG = 16;
const int SO_BAN_KINH = 10;
const float BUOC = 1.5;   // px — SO_BAN_KINH × BUOC = 15 ≥ day_khe + day_vien + day_muc

void vertex() {
	dieu_bien = COLOR;
	vec2 tps = TEXTURE_PIXEL_SIZE;
	vec2 co = khung_px;
	if (co.x <= 0.0 || co.y <= 0.0) {
		co = 1.0 / tps;
	}
	// Đỉnh 0..5 của quad canvas Godot 4 = góc UV (0,0) (0,1) (1,1) (1,0) (0,0) (1,1); lật chỉ đảo VERTEX, không đảo UV.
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
	vec2 huong_dinh = vec2(VERTEX.x < 0.0 ? -1.0 : (VERTEX.x > 0.0 ? 1.0 : huong_uv.x),
			VERTEX.y < 0.0 ? -1.0 : (VERTEX.y > 0.0 ? 1.0 : huong_uv.y));
	UV += huong_uv * NOI * tps;
	VERTEX += huong_dinh * NOI;
}

// Điểm q (px trong tờ) thuộc hình bóng làm mịn? 0 nếu ngoài khung [goc, cuoi). Macro (không truyền sampler vào hàm — GL Compatibility).
#define MO_TAI(q) (((q).x < goc.x || (q).y < goc.y || (q).x >= cuoi.x || (q).y >= cuoi.y) ? false : (textureLod(TEXTURE, (floor(q) + 0.5) * tps, lod_mo).a > nguong_mo))

float bam(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 tps = TEXTURE_PIXEL_SIZE;
	vec2 px = floor(UV / tps);
	vec2 co = khung_px;
	if (co.x <= 0.0 || co.y <= 0.0) {
		co = 1.0 / tps;
	}
	vec2 goc = goc_khung;
	vec2 cuoi = goc + co;
	vec4 hinh = vec4(0.0);
	if (px.x >= goc.x && px.y >= goc.y && px.x < cuoi.x && px.y < cuoi.y) {
		hinh = texture(TEXTURE, UV);
	}
	vec4 c = vec4(0.0);
	if (hinh.a < 0.999) {
		float nhip = 0.5 + 0.5 * sin((TIME + pha) * 6.2831853 * tan_so);
		// mép sần: bề dày son dao động theo vị trí (cố định theo pixel → không rung)
		float san = 0.8 + 0.4 * bam(floor((px - goc) / 6.0));
		float r_son = day_khe + day_vien * mix(day_toi_thieu, 1.0, nhip) * san;
		float r_muc = r_son + day_muc;
		// d: khoảng cách (lượng tử BUOC) tới hình bóng làm mịn; ds: như vậy cho bản son lệch. 99 = xa hơn tầm tìm.
		float d = 99.0;
		float ds = 99.0;
		if (MO_TAI(px)) {
			d = 0.0;
		}
		if (MO_TAI(px - lech)) {
			ds = 0.0;
		}
		for (int j = 1; j <= SO_BAN_KINH; j++) {
			float r = float(j) * BUOC;
			if ((d < 98.0 || r > r_muc) && (ds < 98.0 || r > r_muc)) {
				break;
			}
			for (int i = 0; i < SO_HUONG; i++) {
				float a = float(i) * 0.39269908;
				vec2 h = vec2(cos(a), sin(a)) * r;
				if (d > 98.0 && MO_TAI(px + h)) {
					d = r;
				}
				if (ds > 98.0 && MO_TAI(px - lech + h)) {
					ds = r;
				}
			}
		}
		if (min(d, ds) < r_muc) {
			c = vec4(mau_muc.rgb, 1.0);
		}
		if (ds < r_son) {
			c = vec4(mau_vien.rgb, 1.0);
		}
		if (d < day_khe) {
			c = vec4(mau_khe.rgb, 1.0);
		}
	}
	// hình gốc đè lên các vòng (vòng chỉ lộ ra ngoài hình bóng; nét mảnh đè lên vòng)
	vec3 mau_hinh = hinh.rgb * dieu_bien.rgb;
	mau_hinh = mix(mau_hinh, vec3(dot(mau_hinh, vec3(0.2126, 0.7152, 0.0722))), ac_mong_giam) * ac_mong_nhan.rgb;
	// chớp trúng đòn: phần sáng → trắng điệp, nét mực giữ (như in bản trắng)
	float sang = dot(hinh.rgb, vec3(0.299, 0.587, 0.114));
	float k = muc_chop * chop * step(0.5, hinh.a) * smoothstep(0.18, 0.32, sang);
	mau_hinh = mix(mau_hinh, mau_chop.rgb, k);
	c.rgb = mix(c.rgb, mau_hinh, hinh.a);
	c.a = max(c.a, hinh.a);
	COLOR = vec4(c.rgb, c.a * dieu_bien.a);
}
