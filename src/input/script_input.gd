class_name ScriptInput
extends InputSource
## Kịch bản chạm giả lập (docs/07 §9.4). Đọc file lệnh (mỗi dòng một lệnh, `#` là chú thích; tọa độ px logic màn hình),
## sinh sự kiện chạm thô theo **bước mô phỏng** và đẩy qua một TouchInput thật (bộ lọc vùng nhận chạm: dải HUD 40 px + đệm an toàn,
## nút ≡ — RunController chép từ `rc.touch` mỗi bước) vào JoystickLogic thật → kiểm được cả luật chạm đúp lẫn vùng chạm 02 §2.1.
##
## Lệnh do lớp này tự làm: `cham X Y`, `giu X Y`, `keo DX DY GIAY`, `nha`, `cham_dup X Y` (lúc bảng Hồi sinh? mở: vào giao diện, xem
## `gui_touch`; `cham @<chữ nút>` / `cham_dup @<chữ nút>` = giữa nút đó), `cho GIAY`,
## `cho_the`, `cho_mieu`, `cho_cho` (M2: bảng Chợ), `cho_hanh_trang` (M2: chọn kỹ năng đầu lượt), `cho_phong`, `cho_hoi_sinh`, `cho_ket_qua`,
## `cho_vach` (M2: vạch báo trước mới hiện), `cho_huong_dan <bước>` (M2: bước phòng 0)
## (hết giờ 120 s thì báo lỗi — đếm cả lúc World đứng chờ quyết định: mỗi lần hỏi mà bước không tiến tính 1 bước), `chon N` (N từ 1; khi
## `handle_decisions`; ở Miếu: 1 = Hồi máu, 2 = Thần khí; ở Chợ: món thứ N trong `awaiting_options`, món cuối là "Đi tiếp"; Hành Trang: thẻ N),
## `mua <id>` (Chợ: mua món id — `ky_nang_quy`, `hoi_mau`, `doi_the`, `than_khi`), `roi_cho` (Chợ: Đi tiếp), `doi_the` (đổi thẻ miễn phí),
## `chon_hoi_sinh khong|qc|ngoc` (màn Hồi sinh: "no" / "ad" / "gem"). Đang `cho_the` / `cho_mieu` / `cho_phong` mà người chơi chết
## (World chờ Hồi sinh) thì báo lỗi ngay — kịch bản phải tự `cho_hoi_sinh` + `chon_hoi_sinh` nếu muốn đi qua cái chết.
## `mo_lai` (M2): giả lập **tắt app rồi mở lại** — main.gd bỏ lượt đang chạy (không ghi thêm gì, như bị giết), đọc lại hồ sơ + lượt lưu từ
## đĩa và tiếp tục bằng `RunController.resume` như người chơi mở app (kịch bản `luu_giua_luot`, `chet_tat_app`; docs/07 §9.4, §9.6).
## `vuot X1 Y1 X2 Y2 [GIAY]` (màn ngoài lượt, duyệt RC 30/10 S1): kéo ngón thật qua Viewport từ (X1, Y1) tới (X2, Y2) trong GIAY giây
## thật (mặc định 0,4; không nhân `--toc`) rồi chờ danh sách cuộn đứng yên — main.gd `_gui_swipe`; đọc lại bằng `kiem cuon`.
## Lệnh cần giao diện (`anh`, `nut`, `kiem`, `thoat`, `mo_lai`, `vuot`, và `chon` khi `handle_decisions = false`) phát tín hiệu
## `host_command` cho main.gd (luồng F). Không ai nghe (headless): `kiem` tự in giá trị lõi, `thoat` kết thúc, `anh`/`nut` ghi cảnh báo.
##
## API cho giao diện (main.gd): `hold()` / `release()` — giữ kịch bản (chụp ảnh bất đồng bộ, chờ chống chạm nhầm); `idle_advance(n)`
## — World đứng (chọn thẻ, tạm dừng, hết lượt) mà kịch bản đang `cho GIAY`: trôi `n` bước theo thời gian thật; `waiting_steps(world)`.
##
## Thứ tự gọi mỗi bước (RunController): `next_frame(world)` trước `world.step()`; khi World chờ quyết định: `poll_decision(world)`.

signal host_command(cmd: String, args: PackedStringArray, line: int)
## `cham` / `cham_dup` lúc World đứng chờ Hồi sinh (bảng Hồi sinh? đang mở, trận không bước): chạm không vào cần mà vào GIAO DIỆN —
## main.gd đẩy thành sự kiện chuột/chạm thật qua Viewport (lọc TapGuard của bảng thấy như ngón thật; chơi thử B 29/10 lỗi 1, kịch bản
## `hoi_sinh_cham_dup`). Thời gian theo đồng hồ chờ (`idle_advance`, thời gian thật × `--toc`). Không ai nghe → chạm vào cần như cũ.
## `cham @<chữ nút>` / `cham_dup @<chữ nút>`: chạm vào giữa nút đó (main.gd tìm nút lúc phát — bố cục bảng khác nhau giữa Mac headless và
## điện thoại); chỉ dùng được lúc bảng Hồi sinh? mở.
signal gui_touch(down: bool, pos: Vector2, target: String)

const FINGER_ID := 0
const TAP_STEPS := 3            # chạm nhanh: nhấc sau 3 bước (50 ms)
const DOUBLE_GAP_STEPS := 5     # cách giữa hai cú của cham_dup (83 ms < 250 ms)
const WAIT_TIMEOUT_S := 120.0
const HOST_COMMANDS: PackedStringArray = ["anh", "nut", "kiem", "thoat", "mo_lai", "vuot"]

var touch: TouchInput                  # bộ lọc vùng chạm + cần (joystick = touch.joystick)
var joystick: JoystickLogic
var commands: Array[Dictionary] = []   # {cmd: String, args: PackedStringArray, line: int}
var pc: int = 0
var errors: PackedStringArray = PackedStringArray()
var log_lines: PackedStringArray = PackedStringArray()
var handle_decisions: bool = true
var finished: bool = false
var source_path: String = ""

var _sched: Array[Dictionary] = []     # {step: int, type: "down"|"move"|"up", pos: Vector2}
var _wait_until: int = -1
var _wait_kind: String = ""
var _wait_start: int = 0
var _wait_line: int = 0
var _wait_room_serial: int = 0
var _wait_idle: int = 0                 # số lần hỏi mà World không tiến bước (đang chờ quyết định / tạm dừng) — cộng vào hết giờ
var _wait_last_step: int = -1
var _wait_arg: String = ""              # cho_huong_dan: tên bước chờ
var _wait_tg_uid: int = 0               # cho_vach: uid vạch báo trước lớn nhất lúc bắt đầu chờ
var _finger_down: bool = false
var _finger_pos: Vector2 = Vector2.ZERO
var _pending_decision: RunDecision = null
var _held: bool = false
var _gui_sched: Array[Dictionary] = []  # {at: int (bước đồng hồ chờ), down: bool, pos: Vector2} — chạm vào giao diện (gui_touch)
var _gui_clock: int = 0


## Giữ kịch bản (không chạy lệnh kế) tới khi `release()`.
func hold() -> void:
	_held = true


func release() -> void:
	_held = false


func is_held() -> bool:
	return _held


## Sau `mo_lai` (main.gd dựng lượt mới từ bản lưu): ngón đang giữ / sự kiện chạm chưa phát / lệnh chờ bị bỏ như khi app bị tắt.
## Ví dụ (main.gd): `script_input.reset_after_reopen()` rồi `_start_run(true)`, `script_input.release()`.
func reset_after_reopen() -> void:
	_sched.clear()
	_gui_sched.clear()
	_finger_down = false
	_wait_until = -1
	_wait_kind = ""
	_pending_decision = null
	joystick.cancel()


## Số bước `cho GIAY` còn phải chờ (0 nếu không chờ theo thời gian).
func waiting_steps(world: World) -> int:
	return maxi(0, _wait_until - world.step_index) if _wait_until >= 0 else 0


## World không tiến bước (đang chọn thẻ / tạm dừng / hết lượt) mà kịch bản đang `cho GIAY`: cho thời gian chờ trôi `n` bước.
func idle_advance(world: World, n: int) -> void:
	if _wait_until >= 0 and n > 0:
		_wait_until = maxi(world.step_index, _wait_until - n)
	if n > 0:
		_gui_clock += n
		while not _gui_sched.is_empty() and int(_gui_sched[0]["at"]) <= _gui_clock:
			var ev: Dictionary = _gui_sched.pop_front()
			gui_touch.emit(bool(ev["down"]), ev["pos"], str(ev.get("target", "")))


## Chạm lúc này vào giao diện (bảng Hồi sinh?) thay vì vào cần — xem `gui_touch`.
func _gui_mode(world: World) -> bool:
	return world.is_awaiting() and world.awaiting_kind == RunDecision.REVIVE and gui_touch.get_connections().size() > 0


func _gui_tap(offsets: Array, p: Vector2, target: String = "") -> void:
	for k in offsets.size():
		_gui_sched.append({"at": _gui_clock + int(offsets[k]), "down": k % 2 == 0, "pos": p, "target": target})


## `cham @Thôi`: true nếu lệnh nhắm nút (đã lên lịch, hoặc đã báo lỗi khi không có bảng Hồi sinh? mở).
func _gui_target(args: PackedStringArray, world: World, line: int, offsets: Array) -> bool:
	if args.is_empty() or not args[0].begins_with("@"):
		return false
	if not _gui_mode(world):
		_error(line, "cham @nút chỉ dùng được lúc bảng Hồi sinh? đang mở")
		return true
	_gui_tap(offsets, Vector2.ZERO, " ".join(args).substr(1))
	return true


func _init(text: String = "", cfg: Dictionary = {}) -> void:
	touch = TouchInput.new(cfg)
	joystick = touch.joystick
	if text != "":
		parse(text)


static func from_file(path: String, cfg: Dictionary = {}) -> ScriptInput:
	var si: ScriptInput = new("", cfg)
	si.source_path = path
	if not FileAccess.file_exists(path):
		si.errors.append("không thấy kịch bản %s" % path)
		si.finished = true
		return si
	si.parse(FileAccess.get_file_as_string(path))
	return si


func parse(text: String) -> void:
	commands.clear()
	pc = 0
	var lines := text.split("\n")
	for i in lines.size():
		var raw := lines[i]
		var hash_at := raw.find("#")
		if hash_at >= 0:
			raw = raw.substr(0, hash_at)
		raw = raw.strip_edges()
		if raw == "":
			continue
		var parts := raw.split(" ", false)
		var cmd := parts[0]
		var args := PackedStringArray()
		if cmd == "nut":
			args.append(raw.substr(3).strip_edges())
		else:
			for k in range(1, parts.size()):
				args.append(parts[k])
		commands.append({"cmd": cmd, "args": args, "line": i + 1})


func next_frame(world: World) -> InputFrame:
	update(world)
	var now := world.step_index
	while not _sched.is_empty() and int(_sched[0]["step"]) <= now:
		var ev: Dictionary = _sched.pop_front()
		_feed(str(ev["type"]), ev["pos"], now)
	return joystick.make_frame()


## Một sự kiện chạm thô → InputEventScreenTouch/Drag → TouchInput.handle_event (lọc vùng loại trừ như chạm thật).
func _feed(type: String, p: Vector2, now: int) -> void:
	touch.current_step = now
	if type == "move":
		var dr := InputEventScreenDrag.new()
		dr.index = FINGER_ID
		dr.position = p
		touch.handle_event(dr)
		return
	var t := InputEventScreenTouch.new()
	t.index = FINGER_ID
	t.position = p
	t.pressed = type == "down"
	if t.pressed and touch.is_excluded(p):
		log_lines.append("bước %d: chạm (%d, %d) nằm ngoài vùng nhận chạm — bị bỏ như chạm thật" % [now, roundi(p.x), roundi(p.y)])
	touch.handle_event(t)


func poll_decision(world: World) -> RunDecision:
	update(world)
	var d := _pending_decision
	_pending_decision = null
	return d


func is_finished() -> bool:
	return finished and _sched.is_empty() and _gui_sched.is_empty()


## Chạy lệnh tới khi gặp lệnh phải chờ.
func update(world: World) -> void:
	for _guard in 10000:
		if finished or _blocked(world):
			return
		if pc >= commands.size():
			finished = true
			return
		var c: Dictionary = commands[pc]
		pc += 1
		_exec(c, world)


## Kịch bản ở màn ngoài lượt (main.gd: Làng, Chọn chương — story 004) — không có World. `step` = đồng hồ bước của main.gd (thời gian thật
## × `--toc`, 60 bước/giây). Chỉ nhận `cho GIAY` và lệnh giao diện (`nut`, `kiem`, `anh`, `thoat`, `mo_lai`); lệnh cần lượt (chạm, `cho_the`,
## `chon`...) ở đây là lỗi kịch bản. Lệnh giao diện đổi màn thì main.gd `hold()` tới khi màn mới dựng xong → vòng dừng, khung sau chạy tiếp
## ở màn mới (lượt: RunController / main.gd gọi `update(world)` như cũ).
## Ví dụ (main.gd `_process`): `script_input.update_menu(floori(_menu_acc * World.STEPS_PER_SECOND))`.
func update_menu(step: int) -> void:
	for _guard in 10000:
		if finished or _held:
			return
		if _wait_until >= 0:
			if step < _wait_until:
				return
			_wait_until = -1
		if pc >= commands.size():
			finished = true
			return
		var c: Dictionary = commands[pc]
		pc += 1
		var cmd: String = c["cmd"]
		var args: PackedStringArray = c["args"]
		var line: int = c["line"]
		if cmd == "cho":
			if _need(args, 1, line):
				_wait_until = step + World.steps(args[0].to_float())
		elif cmd in HOST_COMMANDS:
			if host_command.get_connections().size() > 0:
				host_command.emit(cmd, args, line)
			elif cmd == "thoat":
				finished = true
		else:
			_error(line, "lệnh '%s' cần lượt đang chạy (đang ở màn ngoài lượt: Làng / Chọn chương)" % cmd)


func _blocked(world: World) -> bool:
	if _held or _pending_decision != null:
		return true
	if _wait_until >= 0:
		if world.step_index < _wait_until:
			return true
		_wait_until = -1
	if _wait_kind == "":
		return false
	var ok := false
	match _wait_kind:
		"the":
			ok = world.is_awaiting() and world.awaiting_kind == RunDecision.CARD
		"mieu":
			ok = world.is_awaiting() and world.awaiting_kind == RunDecision.SHRINE
		"cho":
			ok = world.is_awaiting() and world.awaiting_kind == RunDecision.MARKET
		"hanh_trang":
			ok = world.is_awaiting() and world.awaiting_kind == RunDecision.START_BONUS
		"phong":
			ok = world.room_serial != _wait_room_serial
		"hoi_sinh":
			ok = world.is_awaiting() and world.awaiting_kind == RunDecision.REVIVE
		"ket_qua":
			ok = world.is_over() or (world.is_awaiting() and world.awaiting_kind == RunDecision.REVIVE)
		"vach":
			ok = _max_telegraph_uid(world) > _wait_tg_uid
		"huong_dan":
			var tu: Tutorial = world.room.tutorial if world.room != null else null
			ok = (tu.step_name() if tu != null and world.room.is_tutorial_room() else "-") == _wait_arg
	if ok:
		_wait_kind = ""
		return false
	if world.is_over():
		_error(_wait_line, "lượt đã kết thúc khi đang chờ %s" % _wait_kind)
		_wait_kind = ""
		return false
	if world.is_awaiting() and world.awaiting_kind == RunDecision.REVIVE:
		_error(_wait_line, "người chơi chết (màn Hồi sinh) khi đang chờ %s — dùng cho_hoi_sinh / chon_hoi_sinh" % _wait_kind)
		_wait_kind = ""
		return false
	if world.step_index == _wait_last_step:
		_wait_idle += 1
	_wait_last_step = world.step_index
	if float(world.step_index - _wait_start + _wait_idle) / World.STEPS_PER_SECOND > WAIT_TIMEOUT_S:
		_error(_wait_line, "hết giờ %d s khi chờ %s" % [int(WAIT_TIMEOUT_S), _wait_kind])
		_wait_kind = ""
		return false
	return true


static func _max_telegraph_uid(world: World) -> int:
	var m := 0
	for tg in world.telegraphs:
		m = maxi(m, tg.uid)
	return m


func _exec(c: Dictionary, world: World) -> void:
	var cmd: String = c["cmd"]
	var args: PackedStringArray = c["args"]
	var line: int = c["line"]
	var now := world.step_index
	match cmd:
		"cham":
			if _gui_target(args, world, line, [0, TAP_STEPS]):
				_wait_until = now + TAP_STEPS
				return
			if not _need(args, 2, line):
				return
			var p := Vector2(args[0].to_float(), args[1].to_float())
			if _gui_mode(world):
				_gui_tap([0, TAP_STEPS], p)
				_wait_until = now + TAP_STEPS
				return
			_schedule(now, "down", p)
			_schedule(now + TAP_STEPS, "up", p)
			_finger_pos = p
			_wait_until = now + TAP_STEPS
		"giu":
			if not _need(args, 2, line):
				return
			var p := Vector2(args[0].to_float(), args[1].to_float())
			_schedule(now, "down", p)
			_finger_down = true
			_finger_pos = p
		"keo":
			if not _need(args, 3, line):
				return
			if not _finger_down:
				_error(line, "keo khi chưa giu")
				return
			var d := Vector2(args[0].to_float(), args[1].to_float())
			var n := maxi(1, World.steps(args[2].to_float()))
			var from := _finger_pos
			for k in range(1, n + 1):
				_schedule(now + k, "move", from + d * (float(k) / float(n)))
			_finger_pos = from + d
			_wait_until = now + n
		"nha":
			if not _finger_down:
				_error(line, "nha khi chưa giu")
				return
			_schedule(now, "up", _finger_pos)
			_finger_down = false
		"cham_dup":
			var t2 := now + TAP_STEPS + DOUBLE_GAP_STEPS
			var dup := [0, TAP_STEPS, TAP_STEPS + DOUBLE_GAP_STEPS, 2 * TAP_STEPS + DOUBLE_GAP_STEPS]
			if _gui_target(args, world, line, dup):
				_wait_until = t2 + TAP_STEPS
				return
			if not _need(args, 2, line):
				return
			var p := Vector2(args[0].to_float(), args[1].to_float())
			if _gui_mode(world):
				_gui_tap(dup, p)
				_wait_until = t2 + TAP_STEPS
				return
			_schedule(now, "down", p)
			_schedule(now + TAP_STEPS, "up", p)
			_schedule(t2, "down", p)
			_schedule(t2 + TAP_STEPS, "up", p)
			_finger_pos = p
			_wait_until = t2 + TAP_STEPS
		"cho":
			if not _need(args, 1, line):
				return
			_wait_until = now + World.steps(args[0].to_float())
		"cho_the", "cho_mieu", "cho_cho", "cho_hanh_trang", "cho_phong", "cho_hoi_sinh", "cho_ket_qua":
			_wait_kind = {"cho_the": "the", "cho_mieu": "mieu", "cho_cho": "cho", "cho_hanh_trang": "hanh_trang", "cho_phong": "phong",
				"cho_hoi_sinh": "hoi_sinh", "cho_ket_qua": "ket_qua"}[cmd]
			_wait_start = now
			_wait_line = line
			_wait_room_serial = world.room_serial
			_wait_idle = 0
			_wait_last_step = now
		"cho_vach", "cho_huong_dan":
			# M2 (phòng 0, 05 §7.1): `cho_vach` — tới khi một vạch báo trước MỚI hiện (uid lớn hơn mọi vạch đang có);
			# `cho_huong_dan <bước>` — tới khi bước phòng 0 là <bước> (di | ban | vach_do | hoa_rong | ra_cua; "-" = đã rời phòng 0).
			if cmd == "cho_huong_dan" and not _need(args, 1, line):
				return
			_wait_kind = "vach" if cmd == "cho_vach" else "huong_dan"
			_wait_arg = args[0] if cmd == "cho_huong_dan" else ""
			_wait_tg_uid = _max_telegraph_uid(world)
			_wait_start = now
			_wait_line = line
			_wait_room_serial = world.room_serial
			_wait_idle = 0
			_wait_last_step = now
		"chon_hoi_sinh":
			if not _need(args, 1, line):
				return
			var v: String = {"khong": "no", "no": "no", "qc": "ad", "ad": "ad", "ngoc": "gem", "gem": "gem"}.get(args[0], "")
			if v == "":
				_error(line, "chon_hoi_sinh chỉ nhận khong | qc | ngoc")
				return
			if not handle_decisions:
				host_command.emit(cmd, PackedStringArray([v]), line)
				return
			if not (world.is_awaiting() and world.awaiting_kind == RunDecision.REVIVE):
				_error(line, "chon_hoi_sinh khi không có màn Hồi sinh")
				return
			_pending_decision = RunDecision.new(now, RunDecision.REVIVE, v)
		"mua", "roi_cho":
			var item := Market.LEAVE if cmd == "roi_cho" else (args[0] if args.size() > 0 else "")
			if not handle_decisions:
				host_command.emit(cmd, args, line)
				return
			if not (world.is_awaiting() and world.awaiting_kind == RunDecision.MARKET):
				_error(line, "%s khi không có bảng Chợ" % cmd)
				return
			if not (world.awaiting_options as PackedStringArray).has(item):
				_error(line, "Chợ không có món '%s' (còn: %s)" % [item, ", ".join(world.awaiting_options as PackedStringArray)])
				return
			_pending_decision = RunDecision.new(now, RunDecision.MARKET, item)
		"doi_the":
			if not handle_decisions:
				host_command.emit(cmd, args, line)
				return
			if not (world.is_awaiting() and world.awaiting_kind == RunDecision.CARD):
				_error(line, "doi_the khi không có màn chọn thẻ")
				return
			_pending_decision = RunDecision.new(now, RunDecision.REROLL, "free")
		"chon":
			if not _need(args, 1, line):
				return
			if not handle_decisions:
				host_command.emit(cmd, args, line)
				return
			if world.is_awaiting() and world.awaiting_kind == RunDecision.SHRINE:
				var k := args[0].to_int()
				if k != 1 and k != 2:
					_error(line, "Miếu chỉ có chon 1 (hồi máu) / chon 2 (Thần khí)")
					return
				if k == 2 and (world.awaiting_options as PackedStringArray).size() < 2:
					_error(line, "Miếu hết Thần khí: chỉ còn chon 1 (hồi máu)")
					return
				_pending_decision = RunDecision.new(now, RunDecision.SHRINE, "heal" if k == 1 else "relic")
				return
			if world.is_awaiting() and world.awaiting_kind == RunDecision.MARKET:
				var mo: PackedStringArray = world.awaiting_options
				var mk := args[0].to_int()
				if mk < 1 or mk > mo.size():
					_error(line, "Chợ chỉ có chon 1..%d (%s)" % [mo.size(), ", ".join(mo)])
					return
				_pending_decision = RunDecision.new(now, RunDecision.MARKET, mo[mk - 1])
				return
			if world.is_awaiting() and world.awaiting_kind == RunDecision.START_BONUS:
				_pending_decision = RunDecision.new(now, RunDecision.START_BONUS, args[0].to_int() - 1)
				return
			if not (world.is_awaiting() and world.awaiting_kind == RunDecision.CARD):
				_error(line, "chon khi không có màn chọn thẻ")
				return
			_pending_decision = RunDecision.new(now, RunDecision.CARD, args[0].to_int() - 1)
		_:
			if cmd in HOST_COMMANDS:
				_host(cmd, args, line, world)
			else:
				_error(line, "lệnh lạ '%s'" % cmd)


func _host(cmd: String, args: PackedStringArray, line: int, world: World) -> void:
	if host_command.get_connections().size() > 0:
		host_command.emit(cmd, args, line)
		return
	match cmd:
		"kiem":
			var muc := args[0] if args.size() > 0 else ""
			var msg := "KIỂM dòng %d: %s = %s" % [line, muc, check_value(world, muc)]
			log_lines.append(msg)
			print(msg)
		"thoat":
			finished = true
		_:
			log_lines.append("dòng %d: bỏ qua '%s' (không có giao diện)" % [line, cmd])


## Giá trị lõi cho lệnh `kiem` (main.gd dùng lại; mục giao diện như man_hinh, tien do main.gd tự trả).
static func check_value(world: World, muc: String) -> String:
	match muc:
		"mau":
			return "%d/%d" % [world.player.hp, world.player.hp_max]
		"long_khi":
			return str(floori(world.player.long_khi))
		"phong":
			return str(world.state.room_index)
		"vo_so":
			return str(world.state.shells)
		"vu_khi":
			# Vũ khí của lượt và cấp (từ hồ sơ của tiêu đề, Lò Đúc): "lao_dong:2".
			return "%s:%d" % [world.state.weapon_id, world.state.weapon_level()]
		"ky_nang":
			var parts := PackedStringArray()
			for k: String in world.skills.stacks:
				parts.append("%s:%d" % [k, int(world.skills.stacks[k])])
			return ",".join(parts)
		"vi_tri":
			return "%d,%d" % [roundi(world.player.pos.x), roundi(world.player.pos.y)]
		"so_quai":
			return str(world.alive_enemy_count(true))
		"so_dan":
			return str(world.enemy_bullets.count)
		"so_ne":
			# Số lần "Né!" (sự kiện NEAR_MISS) từ đầu lượt — kịch bản ne_sat.txt (đề xuất lượt 3 T2).
			return str(world.near_miss_count)
		"trang_thai":
			return world.player.state_name()
		"than_khi":
			return ",".join(PackedStringArray(world.state.relics))
		"loai_phong":
			return world.room.room_type
		"so_do":
			# id sơ đồ phòng đang đứng (vd. c1_03) — kịch bản headless biết đang ở phòng nào khi bể sơ đồ đổi (chơi thử 19/10 N3).
			return world.room.map_id if world.room.map_id != "" else "-"
		"trum_mau":
			var b := world.get_boss()
			return "%d/%d" % [ceili(b.hp), roundi(b.hp_max)] if b != null else "-"
		"trum_pha":
			var b2 := world.get_boss()
			return str(b2.phase) if b2 != null else "-"
		"vat_pham":
			return str(world.pickups.count)
		"sat_nung":
			return _iron_summary(world)
		"ho_tinh":
			return _fox_summary(world)
		"moc_tinh":
			return _tree_summary(world)
		"trum_gia":
			# Số bản giả đang sống của trùm cáo chương 2 (Cáo Ba Đuôi C, Hồ Tinh D); "-" khi trùm không có cơ chế này.
			var bg := world.get_boss()
			if bg == null or bg.ai.is_empty() or bg.ai[0].get("decoys") == null:
				return "-"
			var nlive := 0
			for u: int in PackedInt32Array(bg.ai[0].get("decoys")):
				var de := world.find_enemy(u)
				if de != null and de.alive:
					nlive += 1
			return str(nlive)
		"vat_the":
			return _props_summary(world)
		"vo_dau":
			return _oil_jars(world)
		"cong":
			return _sluice_summary(world)
		"huong_dan":
			# Bước phòng 0 (05 §7.1): di | ban | vach_do | hoa_rong | ra_cua; "-" ngoài phòng 0.
			return world.room.tutorial.step_name() if world.room.tutorial != null else "-"
		"huong_dan_ca":
			# Phòng 0 bước 3b (05 §7.1): "trung:N,qua:co|chua" — số cú húc của Cá Kiếm đã trúng, đã được qua (né thành công hoặc trúng 3 lần); "-" ngoài phòng 0.
			var tu: Tutorial = world.room.tutorial
			return "trung:%d,qua:%s" % [tu.hits, "co" if tu.dodged else "chua"] if tu != null else "-"
		"cho":
			# Chợ: "mo" (đang mở bảng) | "da_roi" | "chua_ghe"; món đã mua sau dấu ":" — vd. "mo:hoi_mau,doi_the"; "-" ngoài Chợ.
			if not world.room.is_market_room():
				return "-"
			var st := "mo" if world.is_awaiting() and world.awaiting_kind == RunDecision.MARKET else (
				"da_roi" if world.room.market_done else "chua_ghe")
			return "%s:%s" % [st, ",".join(PackedStringArray(world.state.market_bought))]
		"doi_the":
			# Lượt đổi thẻ: "mien_phi:N du_tru:N tra_phi:có|chưa da_dung:N".
			var s2 := world.state
			return "mien_phi:%d du_tru:%d tra_phi:%s da_dung:%d" % [s2.rerolls_free, s2.rerolls_reserve,
				"co" if s2.reroll_paid_used else "chua", s2.rerolls_used]
		"hoi_sinh":
			# Quyền hồi sinh đã dùng: "tra_phi:có|chưa long_mach:có|chưa".
			return "tra_phi:%s long_mach:%s" % ["co" if world.state.revive_paid_used else "chua",
				"co" if world.state.revive_free_used else "chua"]
	return "?"


## `kiem vat_the`: "vo:N vo_dau:N chay:N" — vò sành còn nguyên, vò dầu còn nguyên, vò dầu đang cháy âm ỉ (sắp nổ).
static func _props_summary(world: World) -> String:
	var g := world.grid
	var crates := 0
	var oil := 0
	for c in g.prop_cells:
		if not world.props.is_aim_target(g, c):
			continue
		match g.tile(c):
			Grid.CRATE:
				crates += 1
			Grid.OIL_JAR:
				oil += 1
	return "vo:%d vo_dau:%d chay:%d" % [crates, oil, world.props.fuse_order.size()]


## `kiem cong` (chương 2, cống làng — THIET_KE_MAN §4.3, src/core/props.gd): "cong:H nuoc:kho|bao_truoc|dang cham:N/M toc_danh:K" — H máu
## cửa cống còn (đòn; "vo" khi đã vỡ; "-" khi phòng không có cống), trạng thái ruộng `t`, N quái đi bộ đang đứng ruộng ngập bị chậm / M quái
## đứng trên ô `t`, K hệ số tốc đánh của người chơi ở chỗ đang đứng (1.20 trong nước nông). Ví dụ sau khi bắn vỡ: `cong:vo nuoc:dang cham:1/1 toc_danh:1.20`.
static func _sluice_summary(world: World) -> String:
	var g := world.grid
	var pr := world.props
	var gate := "-"
	for c in g.prop_cells:
		var i := c.y * Grid.W + c.x
		if g.tile(c) == Grid.SLUICE:
			gate = str(int(pr.hp[i]))
		elif gate == "-" and pr.ext_on and g.tile(c) == Grid.SHALLOW and pr.hp[i] == 0:
			gate = "vo"
	if gate == "-" and pr.tide_gate and pr.tide_state != Props.Tide.DRY:
		gate = "vo"
	var on_t := 0
	var slowed := 0
	for e in world.enemies:
		if not e.is_active() or e.flying or e.boss:
			continue
		if g.tile(Grid.cell_of(e.pos)) == Grid.TIDE:
			on_t += 1
			if e.terrain_mult < 0.999:
				slowed += 1
	return "cong:%s nuoc:%s cham:%d/%d toc_danh:%.2f" % [gate, Props.TIDE_NAMES[pr.tide_state], slowed, on_t,
		pr.attack_speed_mult(g, world.player.pos)]


## `kiem sat_nung` (M2, Ngư Tinh pha 3 — 03 §3.3, `src/core/boss/ngu_tinh.gd`): "lo:S/N mang:co|khong bay:co|khong trung:K" — S lò đang lửa
## và hết hồi (nhặt được) / N lò, người chơi đang mang khối, khối đang bay, số lần ném trúng miệng. "-" khi không có trùm mang cơ chế này.
## Ví dụ: `kiem sat_nung` → `lo:2/2 mang:khong bay:khong trung:0` lúc vừa vào pha 3.
static func _iron_summary(world: World) -> String:
	var b := world.get_boss()
	if b == null:
		return "-"
	for a in b.ai:
		if a.get("carry_iron") == null:
			continue
		var ready := 0
		var cds: PackedInt32Array = PackedInt32Array(a.get("forge_cd"))
		if a.get("forge_lit") == true:
			for cd in cds:
				ready += 1 if cd == 0 else 0
		return "lo:%d/%d mang:%s bay:%s trung:%d" % [ready, world.grid.forge_cells.size(), "co" if a.get("carry_iron") == true else "khong",
			"co" if a.get("iron_flying") == true else "khong", int(a.get("iron_hits"))]
	return "-"


## `kiem ho_tinh` (story 005, Hồ Tinh — 03 §4.3, `src/core/boss/ho_tinh.gd`): "duoi:N nguoi:co|khong ban:B that:x,y lua:co|khong nuoc:C"
## — N đuôi còn (= đốt máu còn), đang hóa người (pha 2 D), B bản đang có (thật + giả), tâm bản thật (px logic), bản thật có lửa cáo,
## C cột nước nông mỗi mép (pha 3). "-" khi trùm không phải Hồ Tinh. Ví dụ lúc vừa hóa người: `duoi:6 nguoi:co ban:3 that:200,120 lua:co nuoc:0`.
static func _fox_summary(world: World) -> String:
	var b := world.get_boss()
	if b == null or b.ai.is_empty() or not (b.ai[0] is HoTinhAI):
		return "-"
	var ai: HoTinhAI = b.ai[0]
	return "duoi:%d nguoi:%s ban:%d that:%d,%d lua:%s nuoc:%d" % [ai.tails_left, "co" if ai.human else "khong", ai.copies(b, world).size(),
		roundi(b.pos.x), roundi(b.pos.y), "co" if ai.tail_fire else "khong", ai.flood_cols]


## `kiem moc_tinh` (story 006, Mộc Tinh — 03 §5.3, `src/core/boss/moc_tinh.gd`): "trong:N/4 giap:co|vo pha_giap:K choang:co|khong
## duoi:co|khong gai:G" — N trống đang sáng, còn giáp / đang phá giáp, K lần phá giáp từ đầu trận, đang Choáng, đang đuổi (pha 3), G ô vệt rễ
## gai. "-" khi trùm không phải Mộc Tinh. Ví dụ ngay sau khi đánh đủ 4 trống: `trong:0/4 giap:vo pha_giap:1 choang:co duoi:khong gai:0`.
static func _tree_summary(world: World) -> String:
	var b := world.get_boss()
	if b == null or b.ai.is_empty() or not (b.ai[0] is MocTinhAI):
		return "-"
	var ai: MocTinhAI = b.ai[0]
	return "trong:%d/%d giap:%s pha_giap:%d choang:%s duoi:%s gai:%d" % [ai.drums_lit_count(world), ai.drum_cells.size(),
		"vo" if ai.armour_broken(world) else "co", ai.breaks, "co" if b.is_stunned() else "khong", "co" if ai.chasing else "khong",
		ai.root_cells.size()]


## `kiem vo_dau`: từng vò dầu theo thứ tự đọc lưới, "cột,hàng:máu" (còn nguyên) hoặc "cột,hàng:chay" (đang cháy); "-" nếu không có.
static func _oil_jars(world: World) -> String:
	var g := world.grid
	var parts := PackedStringArray()
	for c in g.prop_cells:
		var i := c.y * Grid.W + c.x
		if g.tile(c) == Grid.OIL_JAR and world.props.hp[i] > 0:
			parts.append("%d,%d:%d" % [c.x, c.y, int(world.props.hp[i])])
		elif world.props.fuse[i] > 0:
			parts.append("%d,%d:chay" % [c.x, c.y])
	return " ".join(parts) if not parts.is_empty() else "-"


func _schedule(at: int, type: String, p: Vector2) -> void:
	var ev := {"step": at, "type": type, "pos": p}
	# Giữ thứ tự theo bước (ổn định với sự kiện cùng bước).
	var idx := _sched.size()
	while idx > 0 and int(_sched[idx - 1]["step"]) > at:
		idx -= 1
	_sched.insert(idx, ev)


func _need(args: PackedStringArray, n: int, line: int) -> bool:
	if args.size() < n:
		_error(line, "thiếu tham số (cần %d)" % n)
		return false
	return true


func _error(line: int, msg: String) -> void:
	var m := "LỖI kịch bản %s dòng %d: %s" % [source_path, line, msg]
	errors.append(m)
	printerr(m)
