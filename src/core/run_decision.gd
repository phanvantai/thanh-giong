class_name RunDecision
extends RefCounted
## Quyết định của người chơi ngoài điều khiển trận (docs/07 §3.1, §7). UI, bot, kịch bản đều tạo RunDecision;
## đưa vào mô phỏng bằng `World.apply_decision()` ở đúng bước World đang chờ.

const CARD := "card"                # 0 / 1 / 2 (/ 3 với Bốn Phương)
const REROLL := "reroll"            # "free" / "ad" / "gem"
const SHRINE := "shrine"            # "heal" / "relic"  (World.awaiting_options = ["heal"] hoặc ["heal", id Thần khí])
const MARKET := "market"            # id món / "leave"            (M2)
const REVIVE := "revive"            # "ad" / "gem" / "no"
const START_BONUS := "start_bonus"  # 0 / 1 / 2                   (M2)
const QUIT := "quit"                # "abandon"

const INT_KINDS: PackedStringArray = [CARD, START_BONUS]

var step: int = 0
var kind: String = ""
var value: Variant = null


func _init(p_step: int = 0, p_kind: String = "", p_value: Variant = null) -> void:
	step = p_step
	kind = p_kind
	value = p_value
	_normalize()


## [step, kind, value] — dạng ghi trong bản phát lại.
func to_array() -> Array:
	return [step, kind, value]


static func from_array(a: Array) -> RunDecision:
	return new(int(a[0]), str(a[1]), a[2] if a.size() > 2 else null)


func _to_string() -> String:
	return "RunDecision(%d, %s, %s)" % [step, kind, str(value)]


## JSON đọc số thành float → ép về int với các loại dùng chỉ số.
func _normalize() -> void:
	if kind in INT_KINDS and (value is float or value is int):
		value = int(value)
