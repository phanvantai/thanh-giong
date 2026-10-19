class_name ScriptInput
extends InputSource
## Kịch bản chạm giả lập (docs/07 §9.4). Đọc file lệnh (mỗi dòng một lệnh, `#` là chú thích; tọa độ px logic màn hình),
## sinh sự kiện chạm thô theo **bước mô phỏng** và đẩy qua một TouchInput thật (bộ lọc vùng nhận chạm: dải HUD 40 px + đệm an toàn,
## nút ≡ — RunController chép từ `rc.touch` mỗi bước) vào JoystickLogic thật → kiểm được cả luật chạm đúp lẫn vùng chạm 02 §2.1.
##
## Lệnh do lớp này tự làm: `cham X Y`, `giu X Y`, `keo DX DY GIAY`, `nha`, `cham_dup X Y`, `cho GIAY`,
## `cho_the`, `cho_mieu`, `cho_phong`, `cho_ket_qua` (hết giờ 120 s mô phỏng thì báo lỗi), `chon N` (N từ 1; khi `handle_decisions`;
## ở Miếu: 1 = Hồi máu, 2 = Thần khí).
## Lệnh cần giao diện (`anh`, `nut`, `kiem`, `thoat`, và `chon` khi `handle_decisions = false`) phát tín hiệu
## `host_command` cho main.gd (luồng F). Không ai nghe (headless): `kiem` tự in giá trị lõi, `thoat` kết thúc, `anh`/`nut` ghi cảnh báo.
##
## API cho giao diện (main.gd): `hold()` / `release()` — giữ kịch bản (chụp ảnh bất đồng bộ, chờ chống chạm nhầm); `idle_advance(n)`
## — World đứng (chọn thẻ, tạm dừng, hết lượt) mà kịch bản đang `cho GIAY`: trôi `n` bước theo thời gian thật; `waiting_steps(world)`.
##
## Thứ tự gọi mỗi bước (RunController): `next_frame(world)` trước `world.step()`; khi World chờ quyết định: `poll_decision(world)`.

signal host_command(cmd: String, args: PackedStringArray, line: int)

const FINGER_ID := 0
const TAP_STEPS := 3            # chạm nhanh: nhấc sau 3 bước (50 ms)
const DOUBLE_GAP_STEPS := 5     # cách giữa hai cú của cham_dup (83 ms < 250 ms)
const WAIT_TIMEOUT_S := 120.0
const HOST_COMMANDS: PackedStringArray = ["anh", "nut", "kiem", "thoat"]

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
var _finger_down: bool = false
var _finger_pos: Vector2 = Vector2.ZERO
var _pending_decision: RunDecision = null
var _held: bool = false


## Giữ kịch bản (không chạy lệnh kế) tới khi `release()`.
func hold() -> void:
	_held = true


func release() -> void:
	_held = false


func is_held() -> bool:
	return _held


## Số bước `cho GIAY` còn phải chờ (0 nếu không chờ theo thời gian).
func waiting_steps(world: World) -> int:
	return maxi(0, _wait_until - world.step_index) if _wait_until >= 0 else 0


## World không tiến bước (đang chọn thẻ / tạm dừng / hết lượt) mà kịch bản đang `cho GIAY`: cho thời gian chờ trôi `n` bước.
func idle_advance(world: World, n: int) -> void:
	if _wait_until >= 0 and n > 0:
		_wait_until = maxi(world.step_index, _wait_until - n)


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
	return finished and _sched.is_empty()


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
		"phong":
			ok = world.room_serial != _wait_room_serial
		"ket_qua":
			ok = world.is_over() or (world.is_awaiting() and world.awaiting_kind == RunDecision.REVIVE)
	if ok:
		_wait_kind = ""
		return false
	if world.is_over():
		_error(_wait_line, "lượt đã kết thúc khi đang chờ %s" % _wait_kind)
		_wait_kind = ""
		return false
	if float(world.step_index - _wait_start) / World.STEPS_PER_SECOND > WAIT_TIMEOUT_S:
		_error(_wait_line, "hết giờ %d s khi chờ %s" % [int(WAIT_TIMEOUT_S), _wait_kind])
		_wait_kind = ""
		return false
	return true


func _exec(c: Dictionary, world: World) -> void:
	var cmd: String = c["cmd"]
	var args: PackedStringArray = c["args"]
	var line: int = c["line"]
	var now := world.step_index
	match cmd:
		"cham":
			if not _need(args, 2, line):
				return
			var p := Vector2(args[0].to_float(), args[1].to_float())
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
			if not _need(args, 2, line):
				return
			var p := Vector2(args[0].to_float(), args[1].to_float())
			var t2 := now + TAP_STEPS + DOUBLE_GAP_STEPS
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
		"cho_the", "cho_mieu", "cho_phong", "cho_ket_qua":
			_wait_kind = {"cho_the": "the", "cho_mieu": "mieu", "cho_phong": "phong", "cho_ket_qua": "ket_qua"}[cmd]
			_wait_start = now
			_wait_line = line
			_wait_room_serial = world.room_serial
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
		"trang_thai":
			return world.player.state_name()
		"than_khi":
			return ",".join(PackedStringArray(world.state.relics))
		"loai_phong":
			return world.room.room_type
		"trum_mau":
			var b := world.get_boss()
			return "%d/%d" % [ceili(b.hp), roundi(b.hp_max)] if b != null else "-"
		"trum_pha":
			var b2 := world.get_boss()
			return str(b2.phase) if b2 != null else "-"
		"vat_pham":
			return str(world.pickups.count)
	return "?"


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
