class_name InputSource
extends RefCounted
## Lớp gốc nguồn điều khiển (docs/07 §7). RunController (hoặc công cụ headless) gọi mỗi bước mô phỏng:
##   1. `next_frame(world)` đúng một lần trước `world.step()` khi World đang chạy;
##   2. `poll_decision(world)` mỗi khung khi World đang chờ quyết định (bot, kịch bản, phím 1/2/3; UI dùng
##      RunController.submit_decision thay vì lớp này).
## Bản cài: TouchInput, KeyboardInput, ScriptInput (kịch bản chạm), BotInput (luồng C), RecordedInput (phát lại).


func next_frame(_world: World) -> InputFrame:
	return InputFrame.new()


func poll_decision(_world: World) -> RunDecision:
	return null


## Nguồn đã hết (kịch bản chạy xong, bản ghi hết) — RunController có thể dừng.
func is_finished() -> bool:
	return false


## Gộp hai khung: lấy di chuyển của `a` nếu có, không thì của `b`; Hóa Rồng nếu một trong hai.
static func merge(a: InputFrame, b: InputFrame) -> InputFrame:
	var f := InputFrame.new()
	f.move = a.move if a.move != Vector2.ZERO else b.move
	f.ultimate = a.ultimate or b.ultimate
	return f
