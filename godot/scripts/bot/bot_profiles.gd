class_name BotProfiles
extends RefCounted
## Mức bot (docs/07 §9.3). Mỗi đối tượng là một mức: tham số cảm nhận (trễ phản xạ, tầm nhìn trước, nhiễu hướng) theo bảng 07 §9.3,
## cộng các trọng số chấm điểm của BotBrain. Đây là số của **bot** (mô hình người chơi), không phải số cân bằng game → nằm ở đây,
## không ở data/ (07 §13.1 chỉ áp cho luật).
##
## Dùng: `var prof := BotProfiles.make("trung_binh")`; `BotProfiles.NAMES` = mọi mức.
## `trung_binh` là mức chuẩn cân bằng (02 §13); `de`, `gioi`, `hoan_hao` dùng cùng bộ não với tham số của bảng 07 §9.3.
## M1: "gom quái" (`w_surround`: phạt đứng chỗ bị quái kẹp hai bên → giữ quái về một phía), chọn thẻ theo giá trị build (`card_greed`),
## đổi thẻ khi cả ba thẻ kém (`reroll_below`).
## `foresee` ("biết trước đạn sắp bắn", 07 §9.3): bỏ cổng trễ phản xạ, trọng số vạch ngắm mờ 1,0, và đọc móc tùy chọn của AI
## `forecast(enemy, world, horizon) -> [{pos, vel, radius, t}]` (luồng B) — đạn sẽ sinh trong `horizon` giây tới (bot_brain.gd `_collect_forecast`).

## Ghi đè tham số cho mọi mức tạo sau đó (công cụ chỉnh bot: `mo_phong.gd --bot-tham-so=k=v,...`). Chỉ để thử nghiệm cân bằng —
## bản ghi phát lại không mang theo (phát lại trong cùng tiến trình vẫn khớp).
static var tuning: Dictionary = {}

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
var body_horizon: float = 0.3     # s: dự đoán thân quái (sát thương chạm) chỉ chừng này — đủ để bước tránh, không thả diều mãi
var body_margin: float = 2.0      # px: lề "đi sát" với thân quái (nhỏ hơn đạn: thân chậm, đoán được)
var body_fire_pad: float = 0.1   # s: đệm thêm sau lúc đạn rời tay khi co tầm dự đoán thân quái
var dragon_exit_s: float = 0.5   # s cuối của Hóa Rồng: lái ra khỏi đám quái (0 = luôn thả cần cho lõi tự lao)

# --- Mô hình lỗi người chơi (M1, C thêm — bảng 07 §9.3 chỉ có trễ/tầm nhìn/nhiễu) ---
# "Lơ đãng": trung bình `lapse_rate` lần mỗi giây đang đánh, mỗi lần `lapse_s` giây không thấy mối nguy mới (người chơi nhìn quái/
# thẻ/thanh máu, không theo dõi hết đạn). Chỉnh để bot `trung_binh` hồ sơ trống qua phòng 10 trong 45–65% lượt (08 §1 M1 (3)).
var lapse_rate: float = 0.0
var lapse_s: float = 0.0
var lapse_freeze: bool = false    # true: trong lúc lơ đãng giữ nguyên thao tác cũ (không nghĩ lại), như người đang nhìn chỗ khác

# --- Quyết định ngoài trận (07 §9.3) ---
var heal_below: float = 0.5       # máu < 50%: chọn thẻ Hồi / Miếu hồi / Chợ mua hồi
var synergy_bonus: float = 0.2    # +20% trọng số mỗi kỹ năng cùng hành đã có (M1 thay bằng tương sinh 02 §7.4)
var dragon_min_enemies: int = 3   # Hóa Rồng khi ≥ 3 quái trong 96 px hoặc đang đánh trùm
var dragon_radius: float = 96.0
var revive: String = "no"         # "no" | "ad" | "gem" — chính sách bảng Hồi sinh? (mô phỏng cân bằng: "no")
var card_greed: float = 2.0       # chọn thẻ: xác suất ∝ giá_trị^card_greed (1 = theo trọng số; lớn = gần như luôn lấy thẻ tốt nhất)
var reroll_below: float = 0.7     # đổi thẻ miễn phí khi thẻ tốt nhất < hệ số này × giá trị TB của bể (0 = chỉ đổi khi toàn thẻ Hồi)

# --- Gom quái (M1) ---
var w_surround: float = 3.0       # phạt (tối đa) đứng chỗ quái tỏa quanh người (1 − |Σ hướng tới quái| / n)
var crowd_radius: float = 140.0   # px: quái trong bán kính này mới tính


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
		"trung_binh":
			p.lapse_rate = 0.9
			p.lapse_s = 0.8
			p.lapse_freeze = true
		"de":
			p.lapse_rate = 1.2
			p.lapse_s = 1.0
			p.lapse_freeze = true
			p.safety_margin = 3.0
			p.w_near = 6.0
			p.w_surround = 0.0
			p.card_greed = 1.0
			p.reroll_below = 0.0
		"gioi":
			p.lapse_rate = 0.4
			p.lapse_s = 0.5
			p.lapse_freeze = true
			p.safety_margin = 8.0
		"hoan_hao":
			p.safety_margin = 8.0
			p.w_telegraph_soft = 1.0
	for k: String in tuning:
		if p.get(k) != null:
			p.set(k, tuning[k])
		else:
			push_warning("BotProfiles.tuning: không có tham số '%s'" % k)
	return p


static func has_level(level: String) -> bool:
	return TABLE.has(level)
