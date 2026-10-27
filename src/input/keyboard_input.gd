class_name KeyboardInput
extends InputSource
## Bàn phím kiểm thử trên máy tính (docs/02 §2.4): WASD/mũi tên đi 8 hướng tốc tối đa, Space Hóa Rồng, 1/2/3 chọn thẻ
## (Miếu: 1 = Hồi máu, 2 = Thần khí; Chợ: 1/2/3 = món thứ 1/2/3 còn bày — món cuối luôn là "Đi tiếp"; Hành Trang: thẻ 1/2/3).
## Esc (tạm dừng) và F12 (chụp ảnh) do RunController/main xử lý. Phím nhấn được chốt lại trong `handle_event()`
## để không lỡ khi một khung chạy 0 hoặc nhiều bước mô phỏng.

var _ultimate_latch: bool = false
var _card_latch: int = -1


func handle_event(ev: InputEvent) -> void:
	if ev.is_echo():
		return
	if ev.is_action_pressed("ultimate"):
		_ultimate_latch = true
	for i in 3:
		if ev.is_action_pressed("card_%d" % (i + 1)):
			_card_latch = i


func next_frame(_world: World) -> InputFrame:
	var v := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up"))
	if v != Vector2.ZERO:
		v = v.normalized()
	var f := InputFrame.new(v, _ultimate_latch)
	_ultimate_latch = false
	return f


func poll_decision(world: World) -> RunDecision:
	if _card_latch < 0:
		return null
	var c := _card_latch
	_card_latch = -1
	if not world.is_awaiting():
		return null
	match world.awaiting_kind:
		RunDecision.CARD:
			return RunDecision.new(world.step_index, RunDecision.CARD, c)
		RunDecision.SHRINE:
			# Miếu: 1 = Hồi máu, 2 = Thần khí (nếu còn).
			var opts: PackedStringArray = world.awaiting_options
			if c == 0:
				return RunDecision.new(world.step_index, RunDecision.SHRINE, "heal")
			if c == 1 and opts.size() > 1:
				return RunDecision.new(world.step_index, RunDecision.SHRINE, "relic")
		RunDecision.MARKET:
			var mo: PackedStringArray = world.awaiting_options
			if c < mo.size():
				return RunDecision.new(world.step_index, RunDecision.MARKET, mo[c])
		RunDecision.START_BONUS:
			return RunDecision.new(world.step_index, RunDecision.START_BONUS, c)
	return null
