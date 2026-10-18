class_name BotProfiles
extends RefCounted
## Mức bot (docs/07 §9.3). Mỗi đối tượng là một mức: tham số cảm nhận (trễ phản xạ, tầm nhìn trước, nhiễu hướng) theo bảng 07 §9.3,
## cộng các trọng số chấm điểm của BotBrain. Đây là số của **bot** (mô hình người chơi), không phải số cân bằng game → nằm ở đây,
## không ở data/ (07 §13.1 chỉ áp cho luật).
##
## Dùng: `var prof := BotProfiles.make("trung_binh")`; `BotProfiles.NAMES` = mọi mức.
## M0b: `trung_binh` là mức chuẩn cân bằng (02 §13) đã chỉnh; `de`, `gioi`, `hoan_hao` dùng cùng bộ não với tham số của bảng 07 §9.3
## (khung — chỉnh ở M1 khi có đủ quái/trùm).
## `foresee` ("biết trước đạn sắp bắn", 07 §9.3) — Ở M0b CHƯA có nghĩa riêng: chỉ bỏ cổng trễ phản xạ (tương đương `reaction_s = 0`, mà
## `hoan_hao` đã có) và `hoan_hao` đặt trọng số vạch ngắm mờ 1,0 (`trung_binh` cũng đọc vạch mờ, trọng số 0,6). Bot chưa biết gì về đòn
## KHÔNG có báo trước. M1: thêm móc AI/trùm cho bot đọc trước đòn sắp ra (kèm test: `hoan_hao` né được đòn không báo trước, `trung_binh` thì không).

const DEFAULT := "trung_binh"
const NAMES: PackedStringArray = ["de", "trung_binh", "gioi", "hoan_hao"]

## Bảng 07 §9.3: [trễ phản xạ (s), tầm nhìn trước T (s), nhiễu hướng (± độ), biết trước đạn sắp bắn].
const TABLE := {
	"de": [0.35, 0.3, 25.0, false],
	"trung_binh": [0.20, 0.5, 12.0, false],
	"gioi": [0.10, 0.7, 5.0, false],
	"hoan_hao": [0.0, 1.0, 0.0, true],
}

var name: String = DEFAULT

# --- Cảm nhận (07 §9.3) ---
var reaction_s: float = 0.20      # đạn / vạch báo trước chỉ được "thấy" sau khi tồn tại ngần này giây
var lookahead_s: float = 0.5      # tầm nhìn trước T: dự đoán vị trí đạn, vùng báo trước trong T giây tới
var noise_deg: float = 12.0       # nhiễu hướng mỗi lần quyết định (đều trong ±)
var foresee: bool = false         # biết trước đạn sắp bắn (hoan_hao) — M0b: chỉ = bỏ trễ phản xạ, xem đầu file

# --- Nhịp quyết định ---
var think_every_steps: int = 3    # 20 lần/giây (07 §9.3)
var sample_s: float = 0.1         # bước lấy mẫu quỹ đạo khi chấm điểm một hướng
var directions: int = 16          # 16 hướng + đứng yên

# --- Trọng số chấm điểm (điểm cao = tốt) ---
var safety_margin: float = 6.0    # px: khoảng hở dưới mức này là "nguy hiểm" (thêm vào hitbox + bán kính đạn)
var w_hit: float = 100.0          # phạt mỗi mẫu dự đoán trúng đòn
var w_near: float = 12.0          # phạt (tối đa) mỗi mẫu đi sát trong `safety_margin`
var w_wall: float = 4.0           # phạt đứng sát tường (để còn đường né)
var wall_clearance: float = 10.0  # px khoảng hở với tường mong muốn
var w_stuck: float = 6.0          # phạt hướng bị tường chặn (đi không được bao nhiêu)
var w_spike: float = 30.0         # phạt bước lên gai
var keep_min: float = 70.0        # giữ cách quái gần nhất 70–120 px (07 §9.3)
var keep_max: float = 120.0
var w_close: float = 8.0          # phạt khi gần hơn keep_min (tỉ lệ)
var w_far: float = 3.0            # phạt khi xa hơn keep_max (tỉ lệ)
var w_los: float = 5.0            # thưởng đứng ở chỗ có đường bắn tới mục tiêu
var w_stand: float = 9.0          # thưởng đứng yên khi có mục tiêu (để tự đánh)
var w_windup: float = 6.0         # thưởng thêm đứng yên khi đang ra tay (đừng hủy đòn)
var w_keep_dir: float = 1.0       # thưởng giữ hướng cũ (bớt rung)
var w_path: float = 6.0           # thưởng đi theo đường BFS khi không có đường bắn tới mục tiêu
var w_telegraph: float = 1.0      # nhân phạt vùng báo trước cứng
var w_telegraph_soft: float = 0.6 # nhân phạt vạch ngắm mờ (đạn sắp bay theo vạch)
var telegraph_linger_s: float = 0.3  # vùng báo trước còn nguy hiểm sau khi hết giờ báo (đòn đánh xuống)

# --- Quyết định ngoài trận (07 §9.3) ---
var heal_below: float = 0.5       # máu < 50%: chọn thẻ Hồi / Miếu hồi / Chợ mua hồi
var synergy_bonus: float = 0.2    # +20% trọng số mỗi kỹ năng cùng hành đã có (M1 thay bằng tương sinh 02 §7.4)
var dragon_min_enemies: int = 3   # Hóa Rồng khi ≥ 3 quái trong 96 px hoặc đang đánh trùm
var dragon_radius: float = 96.0
var revive: String = "no"         # "no" | "ad" | "gem" — chính sách bảng Hồi sinh? (mô phỏng cân bằng: "no")


## Tạo mức theo tên. Tên lạ → mức mặc định (`trung_binh`) và `push_warning`.
static func make(level: String = DEFAULT) -> BotProfiles:
	var p: BotProfiles = new()  # không viết BotProfiles.new() trong hàm tĩnh của chính lớp (rò khi thoát, xem API.md)
	var key := level
	if not TABLE.has(key):
		push_warning("BotProfiles: mức lạ '%s' → dùng '%s'" % [level, DEFAULT])
		key = DEFAULT
	var row: Array = TABLE[key]
	p.name = key
	p.reaction_s = float(row[0])
	p.lookahead_s = float(row[1])
	p.noise_deg = float(row[2])
	p.foresee = bool(row[3])
	match key:
		"de":
			p.safety_margin = 3.0
			p.w_near = 6.0
		"gioi":
			p.safety_margin = 8.0
		"hoan_hao":
			p.safety_margin = 8.0
			p.w_telegraph_soft = 1.0
	return p


static func has_level(level: String) -> bool:
	return TABLE.has(level)
