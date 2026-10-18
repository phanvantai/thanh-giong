class_name AudioDirector
extends Node
## Autoload "AmThanh" (07 §3.2, 06 §7.4): phát nhạc và hiệu ứng theo id.
##
## Mọi âm và siêu dữ liệu (bus, số tiếng tối đa, khoảng tối thiểu, đổi cao độ, lớp nhạc, sự kiện gợi ý) đọc từ
## res://assets/am/danh_sach.json — file SINH RA bởi tools/sinh_am/tat_ca.py. Thêm âm = thêm vào script Python,
## không sửa file này.
##
## Ba bus: Nhac / HieuUng / GiaoDien (tạo lúc chạy nếu project chưa khai trong default_bus_layout.tres).
## Gọi từ lớp view/ui: AmThanh.play("sfx_trung_quai"), AmThanh.play_sim_event(e) (e = sự kiện từ World.step()),
## AmThanh.play_music("nh_c1"), AmThanh.set_boss_layer(true), AmThanh.duck_music(true), AmThanh.set_nightmare(true),
## AmThanh.shutdown() (trước quit()).
## Code chạy được cả khi không có autoload (test headless -s): dùng AudioDirector.sfx(id) / AudioDirector.sim_event(e).
## core/ KHÔNG gọi file này (07 §13.2) — mô phỏng phát sự kiện, view nghe sự kiện rồi gọi âm.

const MANIFEST_PATH := "res://assets/am/danh_sach.json"
const ASSET_ROOT := "res://assets/am/"
const AUTOLOAD_NAME := "AmThanh"

const BUS_MUSIC := &"Nhac"
const BUS_SFX := &"HieuUng"
const BUS_UI := &"GiaoDien"
const BUSES: Array[StringName] = [&"Nhac", &"HieuUng", &"GiaoDien"]

const SFX_VOICES := 16          # kênh cho bus HieuUng
const UI_VOICES := 6            # kênh cho bus GiaoDien
const DEFAULT_MAX_SAME := 4     # 06 §7.4: mặc định 4 tiếng cùng id
const DEFAULT_PITCH_JITTER := 0.05
const SILENT_DB := -60.0
const MUSIC_FADE := 0.8         # giây trộn chéo khi đổi bản
const DUCK_DB := -6.0           # sạch phòng: nhạc giảm 6 dB trong 2 s (02 §1.2, 06 §7.4)
const DUCK_TIME := 2.0
const LAYER_FADE := 0.6         # bật/tắt lớp 2 nhạc trùm
const NIGHTMARE_PITCH := 0.9438743  # 2^(-1/12): Ác Mộng hạ 1 nửa cung (06 §7.2)
const NIGHTMARE_CUTOFF_HZ := 3200.0
const LIMITER_CEILING_DB := -0.5

## Một "khe" nhạc: lớp chính + các lớp phụ phát đồng bộ (cùng độ dài, bắt đầu cùng khung).
class MusicSlot:
	extends RefCounted
	var id: String = ""
	var base: AudioStreamPlayer
	var layers: Dictionary = {}   # tên lớp -> AudioStreamPlayer
	var tween: Tween

	func players() -> Array[AudioStreamPlayer]:
		var out: Array[AudioStreamPlayer] = [base]
		for k: String in layers:
			out.append(layers[k] as AudioStreamPlayer)
		return out

var _manifest: Dictionary = {}
var _sfx: Dictionary = {}          # id -> siêu dữ liệu
var _music_meta: Dictionary = {}   # id -> siêu dữ liệu
var _events: Dictionary = {}       # tên sự kiện -> id hiệu ứng
var _cache: Dictionary = {}        # đường dẫn -> AudioStream (hoặc null nếu thiếu)
var _warned: Dictionary = {}

var _pools: Dictionary = {}        # bus -> Array[AudioStreamPlayer]
var _voice_ids: Dictionary = {}    # bus -> PackedStringArray (id đang phát ở từng kênh)
var _voice_started: Dictionary = {}  # bus -> PackedInt64Array (thời điểm bắt đầu, ms)
var _last_played_ms: Dictionary = {}  # id -> ms

var _slots: Array[MusicSlot] = []
var _cur_slot: int = 0
var _boss_layer_on: bool = false
var _nightmare: bool = false
var _duck_db: float = 0.0
var _duck_tween: Tween
var _bus_linear: Dictionary = {&"Nhac": 0.7, &"HieuUng": 0.9, &"GiaoDien": 0.9}  # mặc định 05 §5
var _loops: Dictionary = {}        # handle -> AudioStreamPlayer
var _next_loop_handle: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


# ---------------------------------------------------------------------------
# Truy cập an toàn khi không có autoload
# ---------------------------------------------------------------------------
static func get_instance() -> AudioDirector:
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		var root: Window = (loop as SceneTree).root
		if root != null:
			return root.get_node_or_null(AUTOLOAD_NAME) as AudioDirector
	return null


## Phát hiệu ứng nếu có autoload; không có (test headless) thì bỏ qua.
static func sfx(id: String) -> void:
	var a: AudioDirector = get_instance()
	if a != null:
		a.play(id)


## Chuyển một sự kiện mô phỏng cho autoload nếu có.
static func sim_event(e: Dictionary) -> void:
	var a: AudioDirector = get_instance()
	if a != null:
		a.play_sim_event(e)


# ---------------------------------------------------------------------------
# Khởi tạo
# ---------------------------------------------------------------------------
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # âm vẫn chạy khi tạm dừng (tween nhạc, tiếng nút)
	_rng.seed = 0x4C4C51   # chỉ cho hiển thị/âm, không ảnh hưởng luật
	_ensure_buses()
	reload_manifest()
	_build_pools()
	for i: int in 2:
		var slot: MusicSlot = MusicSlot.new()
		slot.base = _new_player(BUS_MUSIC)
		_slots.append(slot)
	for b: StringName in BUSES:
		_apply_bus_volume(b)


func reload_manifest() -> void:
	_manifest = load_manifest(MANIFEST_PATH)
	_sfx = _manifest.get("hieu_ung", {}) as Dictionary
	_music_meta = _manifest.get("nhac", {}) as Dictionary
	_events = _manifest.get("su_kien", {}) as Dictionary
	var bus_cfg: Dictionary = _manifest.get("bus", {}) as Dictionary
	for b: StringName in BUSES:
		var cfg: Dictionary = bus_cfg.get(String(b), {}) as Dictionary
		if cfg.has("mac_dinh"):
			_bus_linear[b] = float(cfg["mac_dinh"])


static func load_manifest(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("AmThanh: không thấy %s — chạy tools/sinh_am/tat_ca.py" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	push_error("AmThanh: %s không phải JSON hợp lệ" % path)
	return {}


## Kiểm siêu dữ liệu (dùng trong test): trả danh sách lỗi.
static func validate_manifest(m: Dictionary) -> PackedStringArray:
	var errs: PackedStringArray = []
	var sfx_meta: Dictionary = m.get("hieu_ung", {}) as Dictionary
	var music_meta: Dictionary = m.get("nhac", {}) as Dictionary
	if sfx_meta.is_empty():
		errs.append("không có hiệu ứng nào")
	for id: String in sfx_meta:
		var e: Dictionary = sfx_meta[id] as Dictionary
		if not id.begins_with("sfx_"):
			errs.append("%s: id hiệu ứng phải bắt đầu bằng sfx_" % id)
		if not BUSES.has(StringName(str(e.get("bus", "")))) or str(e.get("bus", "")) == String(BUS_MUSIC):
			errs.append("%s: bus '%s' không hợp lệ" % [id, e.get("bus", "")])
		if int(e.get("toi_da", 0)) < 1:
			errs.append("%s: toi_da < 1" % id)
		if not ResourceLoader.exists(ASSET_ROOT + str(e.get("tep", ""))):
			errs.append("%s: thiếu %s" % [id, e.get("tep", "")])
	for id: String in music_meta:
		var e: Dictionary = music_meta[id] as Dictionary
		var files: Array[String] = [str(e.get("tep", ""))]
		var layers: Dictionary = e.get("lop", {}) as Dictionary
		for k: String in layers:
			files.append(str(layers[k]))
		for f: String in files:
			if not ResourceLoader.exists(ASSET_ROOT + f):
				errs.append("%s: thiếu %s" % [id, f])
	var events: Dictionary = m.get("su_kien", {}) as Dictionary
	for ev: String in events:
		for r: Variant in events[ev] as Array:
			var sid: String = str((r as Dictionary).get("id", ""))
			if not sfx_meta.has(sid):
				errs.append("sự kiện %s trỏ tới id không có: %s" % [ev, sid])
	return errs


func _ensure_buses() -> void:
	for b: StringName in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, &"Master")
	# Ác Mộng: lọc thông thấp trên bus nhạc (tắt sẵn)
	var mi: int = AudioServer.get_bus_index(BUS_MUSIC)
	if _find_effect(mi, "AudioEffectLowPassFilter") < 0:
		var lp: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
		lp.cutoff_hz = NIGHTMARE_CUTOFF_HZ
		AudioServer.add_bus_effect(mi, lp)
		AudioServer.set_bus_effect_enabled(mi, AudioServer.get_bus_effect_count(mi) - 1, false)
	# Chặn đỉnh ở Master: nhạc + lớp trùm + nhiều hiệu ứng cùng lúc không bao giờ vỡ tiếng
	var master: int = AudioServer.get_bus_index(&"Master")
	if _find_effect(master, "AudioEffectHardLimiter") < 0:
		var lim: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		lim.ceiling_db = LIMITER_CEILING_DB
		AudioServer.add_bus_effect(master, lim)


func _find_effect(bus_idx: int, cls: String) -> int:
	for i: int in AudioServer.get_bus_effect_count(bus_idx):
		if AudioServer.get_bus_effect(bus_idx, i).is_class(cls):
			return i
	return -1


func _build_pools() -> void:
	for pair: Array in [[BUS_SFX, SFX_VOICES], [BUS_UI, UI_VOICES]]:
		var bus: StringName = pair[0]
		var count: int = pair[1]
		var pool: Array[AudioStreamPlayer] = []
		var ids: PackedStringArray = []
		var started: PackedInt64Array = []
		for i: int in count:
			pool.append(_new_player(bus))
			ids.append("")
			started.append(0)
		_pools[bus] = pool
		_voice_ids[bus] = ids
		_voice_started[bus] = started


func _new_player(bus: StringName) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _load(rel: String) -> AudioStream:
	var path: String = ASSET_ROOT + rel
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _cache[path] as AudioStream


func _warn_once(key: String, msg: String) -> void:
	if not _warned.has(key):
		_warned[key] = true
		push_warning(msg)


# ---------------------------------------------------------------------------
# Hiệu ứng
# ---------------------------------------------------------------------------
func has_sound(id: String) -> bool:
	return _sfx.has(id) or _music_meta.has(id)


## Phát hiệu ứng theo id. `volume_db` cộng thêm; `pitch` nhân thêm (đã có đổi cao độ ngẫu nhiên theo danh sách).
## Trả false nếu id không có / bị chặn bởi khoảng tối thiểu.
func play(id: String, volume_db: float = 0.0, pitch: float = 1.0) -> bool:
	if not _sfx.has(id):
		_warn_once(id, "AmThanh: không có hiệu ứng '%s'" % id)
		return false
	var meta: Dictionary = _sfx[id] as Dictionary
	var now: int = Time.get_ticks_msec()
	var gap: int = int(meta.get("cach_ms", 0))
	if gap > 0 and _last_played_ms.has(id) and now - int(_last_played_ms[id]) < gap:
		return false
	var stream: AudioStream = _load(str(meta.get("tep", "")))
	if stream == null:
		_warn_once("tep:" + id, "AmThanh: thiếu file của '%s'" % id)
		return false
	var bus: StringName = StringName(str(meta.get("bus", BUS_SFX)))
	if not _pools.has(bus):
		bus = BUS_SFX
	var pool: Array[AudioStreamPlayer] = []
	pool.assign(_pools[bus] as Array)
	var ids: PackedStringArray = _voice_ids[bus]
	var started: PackedInt64Array = _voice_started[bus]
	var busy: Array[bool] = []
	for p: AudioStreamPlayer in pool:
		busy.append(p.playing)
	var v: int = pick_voice(ids, busy, started, id, int(meta.get("toi_da", DEFAULT_MAX_SAME)))
	var player: AudioStreamPlayer = pool[v]
	var jitter: float = float(meta.get("cao_do", DEFAULT_PITCH_JITTER))
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = maxf(0.05, pitch * (1.0 + _rng.randf_range(-jitter, jitter)))
	player.play()
	ids[v] = id
	started[v] = now
	_voice_ids[bus] = ids
	_voice_started[bus] = started
	_last_played_ms[id] = now
	return true


## Nhận một sự kiện mô phỏng (Dictionary của Events.make: {"type": ..., trường...}) và phát âm tương ứng theo bảng
## "su_kien" của danh_sach.json (luật đầu tiên có mọi trường điều kiện khớp thắng). Thêm: sạch phòng → nhạc giảm 6 dB,
## vào phòng mới → nhạc trả lại. Lớp view gọi hàm này cho mọi sự kiện World.step() trả về.
func play_sim_event(e: Dictionary) -> bool:
	var type: String = str(e.get("type", ""))
	if type == "room_cleared":
		duck_music(true)
	elif type == "room_started":
		duck_music(false, 0.5)
	var id: String = match_event(_events, e)
	if id.is_empty():
		return false
	return play(id)


## Phát âm theo tên loại sự kiện (không có trường điều kiện).
func play_event(event_type: String) -> bool:
	return play_sim_event({"type": event_type})


## Tra bảng sự kiện (thuần, test được): trả id hiệu ứng hoặc "" nếu không luật nào khớp.
static func match_event(table: Dictionary, e: Dictionary) -> String:
	var rules: Array = table.get(str(e.get("type", "")), []) as Array
	for r: Variant in rules:
		var rule: Dictionary = r as Dictionary
		var cond: Dictionary = rule.get("khi", {}) as Dictionary
		var ok: bool = true
		for k: String in cond:
			if not e.has(k) or not values_equal(e[k], cond[k]):
				ok = false
				break
		if ok:
			return str(rule.get("id", ""))
	return ""


## So giá trị điều kiện của luật với trường sự kiện (thuần, test được). JSON đọc mọi số thành float còn sự kiện
## dùng int → số so theo giá trị (2 == 2.0); bool chỉ khớp bool (true ≠ 1); còn lại so theo chuỗi
## (String/StringName/enum dạng chuỗi).
static func values_equal(a: Variant, b: Variant) -> bool:
	var ta: int = typeof(a)
	var tb: int = typeof(b)
	var a_num: bool = ta == TYPE_INT or ta == TYPE_FLOAT
	var b_num: bool = tb == TYPE_INT or tb == TYPE_FLOAT
	if a_num or b_num:
		return a_num and b_num and is_equal_approx(float(a), float(b))
	if ta == TYPE_BOOL or tb == TYPE_BOOL:
		return ta == tb and bool(a) == bool(b)
	return str(a) == str(b)


## Chọn kênh (thuần, test được): đủ `max_same` tiếng cùng id → cướp kênh cũ nhất của id đó;
## không thì kênh rảnh đầu tiên; hết kênh rảnh → cướp kênh cũ nhất.
static func pick_voice(ids: PackedStringArray, busy: Array[bool], started: PackedInt64Array, id: String,
		max_same: int) -> int:
	var same: int = 0
	var oldest_same: int = -1
	var oldest_any: int = 0
	var free: int = -1
	for i: int in ids.size():
		if busy[i]:
			if ids[i] == id:
				same += 1
				if oldest_same < 0 or started[i] < started[oldest_same]:
					oldest_same = i
			if started[i] < started[oldest_any] or not busy[oldest_any]:
				oldest_any = i
		elif free < 0:
			free = i
	if same >= maxi(1, max_same) and oldest_same >= 0:
		return oldest_same
	if free >= 0:
		return free
	return oldest_any


## Phát lặp (cho âm "lặp" của mốc sau: rìu xoay, ong, nước dâng). Trả handle để dừng.
func play_loop(id: String, volume_db: float = 0.0) -> int:
	if not _sfx.has(id):
		_warn_once(id, "AmThanh: không có hiệu ứng '%s'" % id)
		return 0
	var meta: Dictionary = _sfx[id] as Dictionary
	var stream: AudioStream = _load(str(meta.get("tep", "")))
	if stream == null:
		return 0
	if stream is AudioStreamWAV:
		var w: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
		stream = w
	var p: AudioStreamPlayer = _new_player(StringName(str(meta.get("bus", BUS_SFX))))
	p.stream = stream
	p.volume_db = volume_db
	p.play()
	var h: int = _next_loop_handle
	_next_loop_handle += 1
	_loops[h] = p
	return h


func stop_loop(handle: int, fade: float = 0.1) -> void:
	if not _loops.has(handle):
		return
	var p: AudioStreamPlayer = _loops[handle] as AudioStreamPlayer
	_loops.erase(handle)
	var tw: Tween = create_tween()
	tw.tween_property(p, "volume_db", SILENT_DB, maxf(fade, 0.01))
	tw.tween_callback(p.queue_free)


func stop_all_sfx() -> void:
	for bus: StringName in _pools:
		for p: AudioStreamPlayer in _pools[bus] as Array:
			p.stop()
	for h: int in _loops.keys():
		stop_loop(h, 0.01)


# ---------------------------------------------------------------------------
# Nhạc
# ---------------------------------------------------------------------------
func current_music() -> String:
	if _slots.is_empty():
		return ""
	return _slots[_cur_slot].id


## Phát bản nhạc lặp theo id (trộn chéo `fade` giây). Cùng bản đang phát thì để nguyên.
## Lớp phụ (nh_trum: "lop2") bắt đầu cùng khung với lớp chính, ở mức câm, bật bằng set_boss_layer(true).
func play_music(id: String, fade: float = MUSIC_FADE) -> void:
	if _slots.is_empty():
		return
	var cur: MusicSlot = _slots[_cur_slot]
	if cur.id == id and cur.base.playing:
		return
	if not _music_meta.has(id):
		_warn_once(id, "AmThanh: không có bản nhạc '%s'" % id)
		return
	var meta: Dictionary = _music_meta[id] as Dictionary
	var base_stream: AudioStream = _load_music(str(meta.get("tep", "")), bool(meta.get("lap", true)))
	if base_stream == null:
		_warn_once("tep:" + id, "AmThanh: thiếu file nhạc '%s'" % id)
		return
	_fade_out_slot(cur, fade)
	_cur_slot = 1 - _cur_slot
	var slot: MusicSlot = _slots[_cur_slot]
	if slot.tween != null:
		slot.tween.kill()
	for p: AudioStreamPlayer in slot.players():
		p.stop()
	slot.id = id
	slot.base.stream = base_stream
	slot.base.volume_db = SILENT_DB
	var layer_meta: Dictionary = meta.get("lop", {}) as Dictionary
	for k: String in slot.layers.keys():
		if not layer_meta.has(k):
			(slot.layers[k] as AudioStreamPlayer).stream = null
	for k: String in layer_meta:
		var ls: AudioStream = _load_music(str(layer_meta[k]), bool(meta.get("lap", true)))
		if ls == null:
			continue
		if not slot.layers.has(k):
			slot.layers[k] = _new_player(BUS_MUSIC)
		var lp: AudioStreamPlayer = slot.layers[k] as AudioStreamPlayer
		lp.stream = ls
		lp.volume_db = SILENT_DB
	_boss_layer_on = false
	var pitch: float = NIGHTMARE_PITCH if _nightmare else 1.0
	for p: AudioStreamPlayer in slot.players():
		if p.stream != null:
			p.pitch_scale = pitch
			p.play()   # cùng khung → bắt đầu cùng khối trộn → đồng bộ mẫu
	slot.tween = create_tween()
	slot.tween.tween_property(slot.base, "volume_db", 0.0, maxf(fade, 0.01))


func stop_music(fade: float = MUSIC_FADE) -> void:
	if _slots.is_empty():
		return
	_fade_out_slot(_slots[_cur_slot], fade)
	_slots[_cur_slot].id = ""
	_boss_layer_on = false


func _fade_out_slot(slot: MusicSlot, fade: float) -> void:
	if slot.tween != null:
		slot.tween.kill()
	var any_playing: bool = false
	for p: AudioStreamPlayer in slot.players():
		any_playing = any_playing or p.playing
	if not any_playing:
		return
	slot.tween = create_tween().set_parallel()
	for p: AudioStreamPlayer in slot.players():
		if p.playing:
			slot.tween.tween_property(p, "volume_db", SILENT_DB, maxf(fade, 0.01))
	slot.tween.chain().tween_callback(func() -> void:
		for p: AudioStreamPlayer in slot.players():
			p.stop())


func _load_music(rel: String, loop: bool) -> AudioStream:
	var s: AudioStream = _load(rel)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = loop
		(s as AudioStreamOggVorbis).loop_offset = 0.0
	elif s is AudioStreamWAV and loop:
		var w: AudioStreamWAV = s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	return s


## Lớp 2 của nhạc trùm (trống dồn gấp đôi) — bật khi trùm < 30% máu (06 §7.2).
func set_boss_layer(on: bool, fade: float = LAYER_FADE) -> void:
	if _slots.is_empty() or _boss_layer_on == on:
		return
	_boss_layer_on = on
	var slot: MusicSlot = _slots[_cur_slot]
	var tw: Tween = create_tween().set_parallel()
	var has_any: bool = false
	for k: String in slot.layers:
		var p: AudioStreamPlayer = slot.layers[k] as AudioStreamPlayer
		if p.stream != null:
			has_any = true
			tw.tween_property(p, "volume_db", 0.0 if on else SILENT_DB, maxf(fade, 0.01))
	if not has_any:
		tw.kill()


func is_boss_layer_on() -> bool:
	return _boss_layer_on


## Sạch phòng: nhạc giảm 6 dB trong 2 s; false → trả lại trong 2 s.
func duck_music(on: bool, time: float = DUCK_TIME) -> void:
	if _duck_tween != null:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck_db, _duck_db, DUCK_DB if on else 0.0, maxf(time, 0.01))


func _set_duck_db(v: float) -> void:
	_duck_db = v
	_apply_bus_volume(BUS_MUSIC)


## Ác Mộng (06 §7.2): cùng bản, hạ 1 nửa cung + lọc thông thấp nhẹ.
## Hạ cao độ bằng `pitch_scale` (đổi tốc độ phát) nên nhịp cũng chậm 5,6% (110 → 103,8 BPM, 132 → 124,6 BPM); lớp 2
## vẫn đồng bộ vì mọi lớp cùng tỉ lệ. Cố ý: không dùng AudioEffectPitchShift (FFT, tốn CPU trên điện thoại).
func set_nightmare(on: bool) -> void:
	_nightmare = on
	var mi: int = AudioServer.get_bus_index(BUS_MUSIC)
	var fx: int = _find_effect(mi, "AudioEffectLowPassFilter")
	if fx >= 0:
		AudioServer.set_bus_effect_enabled(mi, fx, on)
	for slot: MusicSlot in _slots:
		for p: AudioStreamPlayer in slot.players():
			p.pitch_scale = NIGHTMARE_PITCH if on else 1.0


func is_nightmare() -> bool:
	return _nightmare


# ---------------------------------------------------------------------------
# Âm lượng (Cài đặt 05 §5: Nhạc 0–100% mặc định 70%, Hiệu ứng 0–100% mặc định 90%)
# ---------------------------------------------------------------------------
func set_bus_volume(bus: StringName, linear: float) -> void:
	_bus_linear[bus] = clampf(linear, 0.0, 1.0)
	_apply_bus_volume(bus)


func get_bus_volume(bus: StringName) -> float:
	return float(_bus_linear.get(bus, 1.0))


func set_music_volume(linear: float) -> void:
	set_bus_volume(BUS_MUSIC, linear)


## Thanh "Hiệu ứng" của Cài đặt điều khiển cả HieuUng và GiaoDien.
func set_sfx_volume(linear: float) -> void:
	set_bus_volume(BUS_SFX, linear)
	set_bus_volume(BUS_UI, linear)


func _apply_bus_volume(bus: StringName) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var lin: float = float(_bus_linear.get(bus, 1.0))
	AudioServer.set_bus_mute(i, lin <= 0.001)
	var v: float = linear_to_db(maxf(lin, 0.001))
	if bus == BUS_MUSIC:
		v += _duck_db
	AudioServer.set_bus_volume_db(i, v)


## Dừng mọi âm và nhả mọi stream — gọi ngay trước `get_tree().quit()` (main.gd, nút Thoát, run_tests/--tu-dong) thì
## Godot không in "ObjectDB instances were leaked" / "resources still in use" vì OGG/WAV đang phát (đã kiểm với
## CoreAudio). Đóng cửa sổ (NOTIFICATION_WM_CLOSE_REQUEST) tự gọi. Riêng driver âm Dummy (`--headless`) không trộn
## âm nên playback đã phát không bao giờ được thu hồi: hai dòng đó vẫn in, vô hại (hành vi engine).
## Gọi xong vẫn dùng lại được (play/play_music nạp lại stream).
func shutdown() -> void:
	_release_all(false)


func _exit_tree() -> void:
	_release_all(true)


func _notification(what: int) -> void:
	# Đóng cửa sổ (Mac/PC) hoặc hệ điều hành báo thoát: nhả âm ngay, trước khi SceneTree dọn dẹp.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_release_all(false)


## Dừng mọi âm, nhả stream, hủy tween. `final`: còn cắt luôn các khe nhạc (vòng tham chiếu khe ↔ tween ↔ lambda)
## — chỉ dùng khi node rời cây.
func _release_all(final: bool) -> void:
	if _duck_tween != null:
		_duck_tween.kill()
		_duck_tween = null
	for slot: MusicSlot in _slots:
		if slot.tween != null:
			slot.tween.kill()
			slot.tween = null
		for p: AudioStreamPlayer in slot.players():
			p.stop()
			p.stream = null
		slot.id = ""
		if final:
			slot.layers.clear()
	if final:
		_slots.clear()
	_boss_layer_on = false
	for bus: StringName in _pools:
		for p: AudioStreamPlayer in _pools[bus] as Array:
			p.stop()
			p.stream = null
	var ids_reset: Array = _voice_ids.keys()
	for bus: Variant in ids_reset:
		var ids: PackedStringArray = _voice_ids[bus]
		ids.fill("")
		_voice_ids[bus] = ids
	for h: int in _loops:
		var lp: AudioStreamPlayer = _loops[h] as AudioStreamPlayer
		lp.stop()
		lp.stream = null
		if not final:
			lp.queue_free()
	_loops.clear()
	_cache.clear()
