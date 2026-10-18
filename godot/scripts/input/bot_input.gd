class_name BotInput
extends InputSource
## Nguồn điều khiển là bot (docs/07 §7, §9.3). Bộ não ở `scripts/bot/bot_brain.gd` (luồng C), mức ở `bot_profiles.gd`.
## Nghĩ `profile.think_every_steps` bước một lần (20 lần/giây); giữa hai lần nghĩ giữ nguyên hướng, `ultimate` chỉ bật ở bước nghĩ.
## Mọi lựa chọn ngoài trận là RunDecision (`poll_decision`). Dùng:
##   headless:  `BotSim.run(header, "trung_binh", so_buoc)` hoặc `DemoPilot.drive(world, BotInput.for_world(world), so_buoc, recorder)`
##   có hình:   `rc.override_source = BotInput.for_world(rc.world, "trung_binh")` (RunController gọi next_frame / poll_decision)
## (File thuộc thư mục input/ của luồng A nhưng do luồng C viết và giữ — A giao trong bao-cao/giao-viec.md.)

## Muối suy seed bot từ seed lượt (khác mọi luồng RNG của World: 1..6).
const SEED_SALT := 0xB07

var brain: BotBrain
var _frame: InputFrame = InputFrame.new()
var _next_think: int = -1


func _init(level: String = BotProfiles.DEFAULT, seed_v: int = 0) -> void:
	brain = BotBrain.new(BotProfiles.make(level), seed_v)


## Bot cho một World đã start: seed bot suy từ seed lượt → cùng lượt + cùng mức = cùng cách chơi.
static func for_world(world: World, level: String = BotProfiles.DEFAULT) -> BotInput:
	var b: BotInput = new(level, RngStreams.derive_seed(world.state.seed_value, SEED_SALT))
	return b


func next_frame(world: World) -> InputFrame:
	var every := maxi(1, brain.profile.think_every_steps)
	var s := world.step_index
	if s >= _next_think or s < _next_think - every:
		_frame = brain.think(world)
		_next_think = s + every
		return _frame
	var f := InputFrame.new()
	f.move = _frame.move
	return f


func poll_decision(world: World) -> RunDecision:
	_next_think = -1  # sau quyết định (thẻ, hồi sinh) nghĩ lại ngay
	return brain.decide(world)
