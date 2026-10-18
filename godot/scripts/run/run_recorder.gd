class_name RunRecorder
extends RefCounted
## Ghi và phát lại một lượt (docs/07 §7, §9.2). Định dạng JSON:
##   { "phien_ban_luat": 1, "seed": "<int64 chuỗi>", "chuong": 1, "do_kho": "thuong", "thu_thach": null,
##     "cai_dat_luat": {...}, "ho_so": {...}, "vu_khi_chon": "lao_dong", "go_loi": {...},
##     "dau_phong": "<var_to_str trạng thái đầu phòng>",   # chỉ khi lượt được tiếp tục từ bản lưu (RunController.resume)
##     "tao_boi": {"cong_cu": "DemoPilot", "seed": .., "giay": .., "bat_tu": ..},  # chỉ bản ghi sinh bằng phat_lai.gd --tao
##     "input": [[step, mx, my, ult], ...],     # chỉ ghi bước có giá trị đổi; mx, my = move × 256 (số nguyên)
##     "decisions": [[step, "card", 1], ...],   # step tuyệt đối; kể cả "quit" lúc đang chơi
##     "so_buoc": <bước cuối>, "bam_cuoi": "<sha256 trạng thái cuối>" }
## Phát lại: `RunRecorder.replay(rec)` → {"hash", "world", "ok", "errors"}. Bản ghi khác `RunState.RULES_VERSION` là lỗi.

## Khóa không thuộc tiêu đề lượt (World.start không đọc).
const NON_HEADER_KEYS: PackedStringArray = ["input", "decisions", "so_buoc", "bam_cuoi", "dau_phong", "tao_boi"]

var header: Dictionary = {}
var inputs: Array = []
var decisions: Array = []
var _last: Array = [0, 0, 0]
var final_step: int = 0
var final_hash: String = ""


## Bắt đầu ghi. `start_snapshot` (World.room_snapshot đã nạp) khi lượt được tiếp tục từ bản lưu: bản ghi mang trạng thái
## đầu phòng đó (`dau_phong`, var_to_str giữ int 64 bit) để phát lại bắt đầu từ đúng chỗ thay vì phòng 1.
func begin(p_header: Dictionary, start_snapshot: Dictionary = {}) -> void:
	header = p_header.duplicate(true)
	if not start_snapshot.is_empty():
		header["dau_phong"] = var_to_str(start_snapshot)
	inputs.clear()
	decisions.clear()
	_last = [0, 0, 0]
	final_step = 0
	final_hash = ""


## Ghi InputFrame dùng cho bước `step` (gọi ngay trước world.step()).
func record_input(step: int, f: InputFrame) -> void:
	var v := f.to_ints()
	if v == _last:
		return
	_last = v
	inputs.append([step, v[0], v[1], v[2]])


## Ghi một quyết định đã được World nhận.
func record_decision(d: RunDecision) -> void:
	decisions.append(d.to_array())


func finish(world: World) -> Dictionary:
	final_step = world.step_index
	final_hash = world.state_hash()
	return to_dict()


func to_dict() -> Dictionary:
	var d := header.duplicate(true)
	d["input"] = inputs.duplicate(true)
	d["decisions"] = decisions.duplicate(true)
	d["so_buoc"] = final_step
	d["bam_cuoi"] = final_hash
	return d


static func save_json(rec: Dictionary, path: String) -> Error:
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(rec, "  ", false))
	f.close()
	return OK


static func load_json(path: String) -> Dictionary:
	var v: Variant = RulesData.read_json(path)
	return v if v is Dictionary else {}


## Tiêu đề lượt (bỏ input/decisions/kết quả/đầu phòng/tham số sinh).
static func header_of(rec: Dictionary) -> Dictionary:
	var h := rec.duplicate(true)
	for k: String in NON_HEADER_KEYS:
		h.erase(k)
	return h


## Chạy lại trọn bản ghi. `max_step` < 0: tới `so_buoc`. Lỗi: khác phiên bản luật, quyết định không áp được / bị lỡ bước,
## thiếu quyết định khi World chờ, còn quyết định chưa dùng. Trước mỗi `step()` áp **mọi** quyết định ghi ở đúng bước đó —
## kể cả khi World không chờ (bỏ lượt `quit` lúc đang chơi).
static func replay(rec: Dictionary, rules: RulesData = null, max_step: int = -1) -> Dictionary:
	var errors := PackedStringArray()
	var ver := int(rec.get("phien_ban_luat", -1))
	if ver != RunState.RULES_VERSION:
		errors.append("bản ghi phiên bản luật %d, luật hiện tại %d — sinh lại bằng tools/phat_lai.gd -- --ghi-lai" % [
			ver, RunState.RULES_VERSION])
	var w := World.new()
	var snap: Variant = str_to_var(str(rec["dau_phong"])) if rec.has("dau_phong") else null
	if snap is Dictionary and not (snap as Dictionary).is_empty():
		w.restore(snap, rules)
	else:
		if rec.has("dau_phong"):
			errors.append("dau_phong hỏng — phát lại từ đầu lượt")
		w.start(header_of(rec), rules)
	var src := RecordedInput.new(rec.get("input", []))
	var decs: Array = rec.get("decisions", [])
	var di := 0
	var end_step := int(rec.get("so_buoc", 0)) if max_step < 0 else max_step
	for _guard in 100000000:
		if w.is_over():
			break
		if di < decs.size():
			var at := int((decs[di] as Array)[0])
			if at == w.step_index:
				var d := RunDecision.from_array(decs[di])
				di += 1
				if not w.apply_decision(d):
					errors.append("bước %d: quyết định %s bị từ chối (%s)" % [w.step_index, str(d), w.last_error])
				continue
			if at < w.step_index:
				errors.append("bước %d: lỡ quyết định %s ghi ở bước %d" % [w.step_index, str(decs[di]), at])
				di += 1
				continue
		if w.is_awaiting():
			if w.step_index >= end_step:
				break
			errors.append("bước %d: World chờ '%s' mà bản ghi không có quyết định" % [w.step_index, w.awaiting_kind])
			break
		if w.step_index >= end_step:
			break
		w.step(src.next_frame(w))
	if di < decs.size() and max_step < 0:
		errors.append("còn %d quyết định chưa dùng" % (decs.size() - di))
	var h := w.state_hash()
	var expect := str(rec.get("bam_cuoi", ""))
	return {"hash": h, "world": w, "errors": errors, "ok": errors.is_empty() and (expect == "" or expect == h)}


## Nguồn điều khiển đọc từ mảng `input` nén của bản ghi.
class RecordedInput:
	extends InputSource
	var entries: Array = []
	var idx: int = 0
	var cur: InputFrame = InputFrame.new()

	func _init(p_entries: Array) -> void:
		entries = p_entries

	func next_frame(world: World) -> InputFrame:
		var s := world.step_index
		while idx < entries.size() and int((entries[idx] as Array)[0]) <= s:
			var e: Array = entries[idx]
			cur = InputFrame.from_ints(int(e[1]), int(e[2]), int(e[3]) != 0)
			idx += 1
		return cur
