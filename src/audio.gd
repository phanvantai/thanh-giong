class_name AudioDirector
extends Node
## Autoload "AmThanh" (07 §3.2, 06 §7.4): phát nhạc và hiệu ứng theo id, tự nối sự kiện mô phỏng → âm thanh.
##
## Mọi âm và siêu dữ liệu (bus, số tiếng tối đa, khoảng tối thiểu, đổi cao độ, ưu tiên, nhạc nhường, lớp nhạc, luật sự
## kiện, nhạc theo phòng, thẻ theo bậc, cận chết) đọc từ res://assets/am/danh_sach.json — file SINH RA bởi
## tools/sinh_am/tat_ca.py. Thêm âm / đổi luật = sửa script Python, không sửa file này.
##
## **Nối sự kiện**: mọi `RunController` vào cây cảnh được tự gắn (`SceneTree.node_added`) — AmThanh nghe
## `events_emitted`, bổ sung trường đọc từ `rc.world` (kind/boss/elite của quái, `soft`/chủ của báo trước, `bac` của kỹ
## năng, máu tối đa...) rồi tra bảng `su_kien`; tự đổi nhạc theo loại phòng (`nh_trum` ở trùm phụ/trùm), bật lớp 2 khi trùm
## < 30% máu, Ác Mộng theo `state.difficulty`, nhạc giảm khi sạch phòng, tim đập khi cận chết, suy "đòn vừa ra" khi báo
## trước của trùm hết giờ, suy tiếng lội nước nông (SYNTHETIC_EVENTS). Quái húc đâm cọc/đá/mép nước sâu: AI tự phát
## `enemy_action` "dam" + `tile` (huc.gd) — luật nằm trong danh sách. Vật tương tác
## (`prop_*`, `tide_changed`, `clam_*`) là sự kiện thường của lõi — luật nằm trong danh sách. Tiếng kèm (`kem`, vd. nhũ vàng
## của Hóa Rồng / kỹ năng Thần) phát cùng khung, CÙNG BUS với tiếng chính (theo thanh âm lượng của tiếng chính). Lớp view KHÔNG cần chuyển sự kiện hay điều khiển nhạc: khi đã gắn RunController, gọi từ ngoài
## `play_sim_event`, `play_music`, `set_boss_layer` đều bị bỏ (đếm ở `stats.bo_goi_tay`) — AmThanh là nơi DUY NHẤT điều
## khiển nhạc trong lượt (không phát đôi, view không ép nhạc phòng ngược lại AmThanh).
##
## Gọi từ lớp ui: AmThanh.play("sfx_ui_cham"), AmThanh.play_card_flip(bac), AmThanh.set_music_volume(x),
## AmThanh.set_sfx_volume(x), AmThanh.shutdown() (trước quit()). Khi KHÔNG có RunController (vd. Làng ở M2, test):
## play_music, set_boss_layer, duck_music, set_nightmare. Làng / Chọn chương / Khởi động: AmThanh.play_village_music()
## (bản `nhac_lang` của danh sách = nh_lang). Tranh truyện / lời kết: AmThanh.play_ending_music() (`nhac_ket` = nh_ket,
## lặp). Hết lượt (`run_ended`): AmThanh tự phát đoạn ngắn theo `nhac_ket_qua`
## (thang / het_lat_cat → st_thang, thua → st_thua; bỏ lượt → nhạc tắt dần) — màn Kết quả không cần gọi gì.
## Code chạy được cả khi không có autoload (test headless -s): dùng AudioDirector.sfx(id) / AudioDirector.sim_event(e).
## core/ KHÔNG gọi file này (07 §13.2) — mô phỏng phát sự kiện, âm thanh chỉ đọc sự kiện + trạng thái World.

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
const DEFAULT_PRIORITY := 1
const PRIORITY_ALWAYS := 2      # tiếng ưu tiên ≥ 2 không bị trần số tiếng mới mỗi khung
const MAX_STARTS_PER_FRAME := 8 # 12 quái chết cùng khung → không nổ 12 tiếng chồng pha (tiếng quan trọng vẫn qua)
const SILENT_DB := -60.0
const MUSIC_FADE := 0.8         # giây trộn chéo khi đổi bản
const STINGER_FADE_OUT := 0.6   # hết lượt: nhạc phòng lùi trong 0,6 s nhường đoạn ngắn st_thang / st_thua
const ENDING_FADE := 2.0       # nhạc lời kết vào chậm (trộn chéo với đuôi st_thang)
const RUN_END_FADE := 2.0       # hết lượt không có đoạn ngắn (bỏ lượt): nhạc tắt dần 2 s
const DUCK_DB := -6.0           # sạch phòng: nhạc giảm 6 dB trong 2 s (02 §1.2, 06 §7.4)
const DUCK_TIME := 2.0
const LAYER_FADE := 0.6         # bật/tắt lớp 2 nhạc trùm
const BOSS_LAYER_RATIO := 0.3   # lớp 2 nhạc trùm khi trùm < 30% máu (06 §7.2)
const YIELD_ATTACK := 0.05      # nhạc nhường chỗ: lùi xuống trong 50 ms
const YIELD_RELEASE := 0.6      # rồi trả lại trong 0,6 s
const NIGHTMARE_PITCH := 0.9438743  # 2^(-1/12): Ác Mộng hạ 1 nửa cung (06 §7.2)
const NIGHTMARE_CUTOFF_HZ := 3200.0
const LIMITER_CEILING_DB := -0.5
## Sự kiện AmThanh tự suy (không phải Events.*), đọc trạng thái World mỗi khung:
## - `telegraph_ended`: báo trước hết giờ mà chủ còn sống = đòn vừa ra;
## - `player_waded` (vao, tile): Long Quân đi trong ô nước nông / bãi triều đang dâng — mỗi `loi_nuoc.buoc_px` px một bước.
const SYNTH_TELEGRAPH_ENDED := "telegraph_ended"
const SYNTH_PLAYER_WADED := "player_waded"
const SYNTHETIC_EVENTS: Array[String] = ["telegraph_ended", "player_waded"]
const WADE_STEP_PX := 20.0      # mặc định khi danh sách không có `loi_nuoc.buoc_px`
const WADE_JUMP_PX := 24.0      # dời quá chừng này trong một khung (đổi phòng, hồi sinh) → không tính là bước lội
const WADE_MIN_MOVE_PX := 0.5   # bước đầu xuống nước chỉ kêu khi đang đi (triều dâng dưới chân đứng yên: im)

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
var _events: Dictionary = {}       # tên sự kiện -> mảng luật {id, khi, db?, cao_do?}
var _music_map: Dictionary = {}    # loại phòng -> id nhạc
var _music_default: String = "nh_c5"
var _quiet_rooms: Array = []       # loại phòng yên (Miếu, Chợ) khi chưa có nhạc riêng → nhạc chương giảm 6 dB
var _village_music: String = ""    # `nhac_lang`: bản của Làng / Chọn chương / Khởi động (play_village_music)
var _ending_music: String = ""     # `nhac_ket`: bản của tranh truyện / lời kết (play_ending_music)
var _run_over: bool = false        # RunController đang gắn đã phát run_ended (lượt đã hết — cho phép nhạc lời kết)
var _result_music: Dictionary = {} # `nhac_ket_qua`: kết quả lượt ("thang"...) → đoạn ngắn không lặp
var _card_tiers: Dictionary = {}   # bậc -> [[id, dB, cao độ], ...]
var _low_hp_cfg: Dictionary = {}
var _bus_trim: Dictionary = {}     # bus -> dB cộng thêm (trộn giữa các bus)
var _cache: Dictionary = {}        # đường dẫn -> AudioStream (hoặc null nếu thiếu)
var _warned: Dictionary = {}

var _pools: Dictionary = {}        # bus -> Array[AudioStreamPlayer]
var _voice_ids: Dictionary = {}    # bus -> PackedStringArray (id đang phát ở từng kênh)
var _voice_started: Dictionary = {}  # bus -> PackedInt64Array (thời điểm bắt đầu, ms)
var _voice_prio: Dictionary = {}   # bus -> PackedInt32Array (ưu tiên của tiếng đang phát)
var _last_played_ms: Dictionary = {}  # id -> ms
var _last_jitter: Dictionary = {}  # id -> độ lệch cao độ lần trước (không lặp lại gần đúng)
var _chain_state: Dictionary = {}  # id -> [số lần liên tiếp, ms lần cuối] (cao độ leo dần, vd. vỏ sò)
var _frame_id: int = -1
var _starts_in_frame: int = 0

var _slots: Array[MusicSlot] = []
var _cur_slot: int = 0
var _boss_layer_on: bool = false
var _nightmare: bool = false
var _duck_db: float = 0.0
var _duck_tween: Tween
var _yield_db: float = 0.0         # nhạc nhường chỗ cho tiếng lớn (trùm chết, Hóa Rồng...)
var _yield_tween: Tween
var _yield_target: float = 0.0     # mức đang giữ của lần nhường hiện tại
var _yield_hold_end: float = 0.0   # mốc hết giữ (giây, theo get_total_elapsed_time của _yield_tween)
var _low_hp_db: float = 0.0        # cận chết: nhạc lùi thêm
var _low_hp_tween: Tween
var _low_hp_on: bool = false
var _low_hp_handle: int = 0
var _bus_linear: Dictionary = {&"Nhac": 0.7, &"HieuUng": 0.9, &"GiaoDien": 0.9}  # mặc định 05 §5
var _loops: Dictionary = {}        # handle -> AudioStreamPlayer
var _next_loop_handle: int = 1
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

# --- nối RunController ---
# Kiểu Node / Object, không ghi tên lớp RunController / World / Enemy / Player: autoload này biên dịch lúc khởi động — ghi tên lớp là kéo
# cả lõi mô phỏng vào khởi động lạnh (07 §10 ≤ 3 s tới Làng; story 007 vòng 2). Khi có lượt thì các lớp đó đã nạp sẵn.
var _rc: Node = null               # RunController
var _room_music: String = ""       # bản của phòng hiện tại (phát lại sau hồi sinh)
var _pending_tele: Dictionary = {} # uid báo trước -> sự kiện telegraph_ended dựng sẵn (chờ hết giờ)
var _action_owners: Dictionary = {}  # uid quái đã tự phát enemy_action → không suy đòn từ báo trước nữa (không phát đôi)
var _wade_on: bool = false         # Long Quân đang đứng trong nước nông (khung trước)
var _wade_acc: float = 0.0         # px đã đi trong nước kể từ bước lội trước
var _wade_last: Vector2 = Vector2.INF
var _wade_step_px: float = WADE_STEP_PX
var _in_kem: bool = false          # đang phát tiếng kèm (tiếng kèm không kéo kèm tiếp)

## Đếm cho test / gỡ lỗi: sự kiện đã xử lý, tiếng đã phát, tiếng bị bỏ vì trần mỗi khung / hết kênh ưu tiên.
var stats: Dictionary = {"su_kien": 0, "phat": 0, "bo_tran_khung": 0, "bo_uu_tien": 0, "bo_goi_tay": 0, "bo_dang_thoat": 0}
## Đã `shutdown(true)` (sắp quit): mọi lệnh phát sau đó bị bỏ (đếm `bo_dang_thoat`). Tween/hẹn giờ của giao diện (lật thẻ của màn
## chọn thẻ, rung nút...) vẫn chạy trong 0,2 s chờ quit — một tiếng phát ở đây thì playback không kịp nhả → rò rỉ lúc thoát.
var _quitting: bool = false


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
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func reload_manifest() -> void:
	_manifest = load_manifest(MANIFEST_PATH)
	_sfx = _manifest.get("hieu_ung", {}) as Dictionary
	_music_meta = _manifest.get("nhac", {}) as Dictionary
	_events = _manifest.get("su_kien", {}) as Dictionary
	_music_map = _manifest.get("nhac_theo_phong", {}) as Dictionary
	_music_default = str(_manifest.get("nhac_mac_dinh", "nh_c5"))
	_quiet_rooms = _manifest.get("phong_yen", []) as Array
	_village_music = str(_manifest.get("nhac_lang", ""))
	_ending_music = str(_manifest.get("nhac_ket", ""))
	_result_music = _manifest.get("nhac_ket_qua", {}) as Dictionary
	_card_tiers = _manifest.get("the_theo_bac", {}) as Dictionary
	_low_hp_cfg = _manifest.get("can_chet", {}) as Dictionary
	_wade_step_px = maxf(1.0, float((_manifest.get("loi_nuoc", {}) as Dictionary).get("buoc_px", WADE_STEP_PX)))
	var bus_cfg: Dictionary = _manifest.get("bus", {}) as Dictionary
	for b: StringName in BUSES:
		var cfg: Dictionary = bus_cfg.get(String(b), {}) as Dictionary
		if cfg.has("mac_dinh"):
			_bus_linear[b] = float(cfg["mac_dinh"])
		_bus_trim[b] = float(cfg.get("tron_db", 0.0))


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
		var prio: int = int(e.get("uu_tien", DEFAULT_PRIORITY))
		if prio < 0 or prio > 3:
			errs.append("%s: uu_tien %d ngoài 0..3" % [id, prio])
		if e.has("nhuong_nhac"):
			var y: Dictionary = e["nhuong_nhac"] as Dictionary
			if float(y.get("db", 0.0)) >= 0.0 or float(y.get("giay", 0.0)) <= 0.0:
				errs.append("%s: nhuong_nhac cần db < 0, giay > 0" % id)
		if not ResourceLoader.exists(ASSET_ROOT + str(e.get("tep", ""))):
			errs.append("%s: thiếu %s" % [id, e.get("tep", "")])
		for k: Variant in e.get("kem", []) as Array:
			var kid: String = str((k as Array)[0]) if k is Array and not (k as Array).is_empty() else ""
			if not sfx_meta.has(kid) or kid == id:
				errs.append("%s: tiếng kèm '%s' không có (hoặc kèm chính nó)" % [id, kid])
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
			var rule: Dictionary = r as Dictionary
			var sid: String = str(rule.get("id", ""))
			# id rỗng = luật im lặng (khớp thì không phát gì)
			if not sid.is_empty() and not sfx_meta.has(sid):
				errs.append("sự kiện %s trỏ tới id không có: %s" % [ev, sid])
			if not rule.get("khi", {}) is Dictionary:
				errs.append("sự kiện %s: 'khi' phải là từ điển" % ev)
			if rule.has("cao_do") and float(rule["cao_do"]) <= 0.0:
				errs.append("sự kiện %s → %s: cao_do phải > 0" % [ev, sid])
	var tiers: Dictionary = m.get("the_theo_bac", {}) as Dictionary
	for bac: String in tiers:
		for x: Variant in tiers[bac] as Array:
			var sid: String = str((x as Array)[0]) if x is Array and not (x as Array).is_empty() else ""
			if not sfx_meta.has(sid):
				errs.append("the_theo_bac.%s trỏ tới id không có: %s" % [bac, sid])
	var lh: Dictionary = m.get("can_chet", {}) as Dictionary
	if not lh.is_empty():
		var lid: String = str(lh.get("id", ""))
		if not sfx_meta.has(lid) or not bool((sfx_meta.get(lid, {}) as Dictionary).get("lap", false)):
			errs.append("can_chet: '%s' phải là hiệu ứng lặp (lap = true)" % lid)
		if float(lh.get("vao", 0.0)) >= float(lh.get("ra", 0.0)):
			errs.append("can_chet: ngưỡng vào phải < ngưỡng ra (trễ chống bật tắt)")
	var dflt: String = str(m.get("nhac_mac_dinh", ""))
	if not dflt.is_empty() and not music_meta.has(dflt):
		errs.append("nhac_mac_dinh '%s' không có" % dflt)
	var village: String = str(m.get("nhac_lang", ""))
	if not village.is_empty():
		if not music_meta.has(village):
			errs.append("nhac_lang '%s' không có" % village)
		elif not bool((music_meta[village] as Dictionary).get("lap", true)):
			errs.append("nhac_lang '%s' phải là bản lặp" % village)
	var ending: String = str(m.get("nhac_ket", ""))
	if not ending.is_empty():
		if not music_meta.has(ending):
			errs.append("nhac_ket '%s' không có" % ending)
		elif not bool((music_meta[ending] as Dictionary).get("lap", true)):
			errs.append("nhac_ket '%s' phải là bản lặp (06 §7.2)" % ending)
	var res_map: Dictionary = m.get("nhac_ket_qua", {}) as Dictionary
	for r: String in res_map:
		var sid: String = str(res_map[r])
		if not music_meta.has(sid):
			errs.append("nhac_ket_qua.%s trỏ tới bản không có: %s" % [r, sid])
		elif bool((music_meta[sid] as Dictionary).get("lap", true)):
			errs.append("nhac_ket_qua.%s: '%s' phải là đoạn ngắn không lặp (lap = false)" % [r, sid])
	return errs


## Loại sự kiện hợp lệ cho bảng luật: hằng của Events (luồng A) + sự kiện AmThanh tự suy + sự kiện đã đề nghị luồng A
## (`su_kien_de_nghi` — luật nằm sẵn, phát khi sự kiện thật tới).
static func known_event_types(m: Dictionary) -> Dictionary:
	var known: Dictionary = {}
	var consts: Dictionary = (Events as Script).get_script_constant_map()
	for k: String in consts:
		if consts[k] is String:
			known[consts[k]] = "events"
	for s: String in SYNTHETIC_EVENTS:
		known[s] = "tu_suy"
	for s: String in (m.get("su_kien_de_nghi", {}) as Dictionary):
		if not known.has(s):
			known[s] = "de_nghi"
	return known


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
		var prios: PackedInt32Array = []
		for i: int in count:
			pool.append(_new_player(bus))
			ids.append("")
			started.append(0)
			prios.append(0)
		_pools[bus] = pool
		_voice_ids[bus] = ids
		_voice_started[bus] = started
		_voice_prio[bus] = prios


func _new_player(bus: StringName) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _load(rel: String) -> AudioStream:
	var path: String = ASSET_ROOT + rel
	var pi: int = _music_pre_req.find(path)
	if pi >= 0 and not _cache.has(path):
		# Đang nạp nền: chờ xong (không bơm vòng lặp chính — load_threaded_get lúc đang chờ thì bơm, hỏng khi gọi trong _ready), rồi lấy
		# đúng lượt đó. Gọi load() chen vào lượt nạp nền cùng tệp thì rò LoadToken.
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			OS.delay_usec(500)
		_music_pre_req.remove_at(pi)
		_cache[path] = ResourceLoader.load_threaded_get(path) as AudioStream
	if not _cache.has(path):
		_cache[path] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _cache[path] as AudioStream


func _warn_once(key: String, msg: String) -> void:
	if not _warned.has(key):
		_warned[key] = true
		push_warning(msg)


# ---------------------------------------------------------------------------
# Nối RunController (nghe sự kiện mô phỏng)
# ---------------------------------------------------------------------------
func _on_node_added(n: Node) -> void:
	if n != _rc and _is_run_controller(n):
		attach_run(n)


static func _is_run_controller(n: Node) -> bool:
	var scr := n.get_script() as Script
	return scr != null and scr.get_global_name() == &"RunController"


## Gắn một RunController: nghe `events_emitted`, đọc `rc.world` để bổ sung trường. Tự gọi khi RC vào cây cảnh;
## gọi tay được (test, RC ngoài cây). Gắn RC mới thì nhả RC cũ.
func attach_run(rc: Node) -> void:   # RunController
	if rc == _rc:
		return
	detach_run()
	_rc = rc
	_run_over = false
	if not rc.events_emitted.is_connected(_on_rc_events):
		rc.events_emitted.connect(SpikeTrace.wrap("ev_audio", _on_rc_events))
	if not rc.tree_exiting.is_connected(_on_rc_exiting):
		rc.tree_exiting.connect(_on_rc_exiting)
	if rc.world != null:
		_sync_from_world(rc.world)


func detach_run() -> void:
	if _rc != null and is_instance_valid(_rc):
		if _rc.events_emitted.is_connected(_on_rc_events):
			_rc.events_emitted.disconnect(_on_rc_events)
		if _rc.tree_exiting.is_connected(_on_rc_exiting):
			_rc.tree_exiting.disconnect(_on_rc_exiting)
	_rc = null
	_pending_tele.clear()
	_action_owners.clear()
	_reset_wade()
	_set_low_hp(false)


func is_attached() -> bool:
	return _rc != null and is_instance_valid(_rc)


func _on_rc_exiting() -> void:
	detach_run()


func _world() -> Object:   # World
	return _rc.world if is_attached() else null


func _on_rc_events(events: Array[Dictionary]) -> void:
	var w: Object = _world()
	for e: Dictionary in events:
		handle_run_event(e, w)


## Gắn vào giữa lượt (RC đã có World): nhạc phòng hiện tại, Ác Mộng, cận chết.
func _sync_from_world(w: Object) -> void:
	set_nightmare(w.state.difficulty == "ac_mong")
	if w.room != null:
		_enter_room_music(w.room.room_type, w)
	if w.player != null and w.player.hp_max > 0:
		_update_low_hp(float(w.player.hp) / float(w.player.hp_max))


# ---------------------------------------------------------------------------
# Hiệu ứng
# ---------------------------------------------------------------------------
func has_sound(id: String) -> bool:
	return _sfx.has(id) or _music_meta.has(id)


## Phát hiệu ứng theo id. `volume_db` cộng thêm; `pitch` nhân thêm (đã có đổi cao độ ngẫu nhiên theo danh sách).
## `bus_override` (khác rỗng): phát ở bus này thay bus của danh sách — tiếng kèm theo bus tiếng chính, lật thẻ ở GiaoDien.
## Trả false nếu id không có / bị chặn bởi khoảng tối thiểu / trần số tiếng mới mỗi khung / hết kênh ưu tiên thấp hơn.
func play(id: String, volume_db: float = 0.0, pitch: float = 1.0, bus_override: StringName = &"") -> bool:
	if _quitting:
		stats["bo_dang_thoat"] = int(stats["bo_dang_thoat"]) + 1
		return false
	if not _sfx.has(id):
		_warn_once(id, "AmThanh: không có hiệu ứng '%s'" % id)
		return false
	var meta: Dictionary = _sfx[id] as Dictionary
	var now: int = Time.get_ticks_msec()
	var gap: int = int(meta.get("cach_ms", 0))
	if gap > 0 and _last_played_ms.has(id) and now - int(_last_played_ms[id]) < gap:
		return false
	var prio: int = int(meta.get("uu_tien", DEFAULT_PRIORITY))
	var frame: int = Engine.get_process_frames()
	if frame != _frame_id:
		_frame_id = frame
		_starts_in_frame = 0
	if _starts_in_frame >= MAX_STARTS_PER_FRAME and prio < PRIORITY_ALWAYS:
		stats["bo_tran_khung"] = int(stats["bo_tran_khung"]) + 1
		return false
	var stream: AudioStream = _load(str(meta.get("tep", "")))
	if stream == null:
		_warn_once("tep:" + id, "AmThanh: thiếu file của '%s'" % id)
		return false
	var bus: StringName = bus_override if bus_override != &"" else StringName(str(meta.get("bus", BUS_SFX)))
	if not _pools.has(bus):
		bus = BUS_SFX
	var pool: Array[AudioStreamPlayer] = []
	pool.assign(_pools[bus] as Array)
	var ids: PackedStringArray = _voice_ids[bus]
	var started: PackedInt64Array = _voice_started[bus]
	var prios: PackedInt32Array = _voice_prio[bus]
	var busy: Array[bool] = []
	for p: AudioStreamPlayer in pool:
		busy.append(p.playing)
	var v: int = pick_voice(ids, busy, started, id, int(meta.get("toi_da", DEFAULT_MAX_SAME)), prios, prio)
	if v < 0:
		stats["bo_uu_tien"] = int(stats["bo_uu_tien"]) + 1
		return false
	# cao độ: chuỗi leo dần (vỏ sò) × đổi ngẫu nhiên không lặp lại gần đúng lần trước
	var chain_mul: float = 1.0
	if meta.has("chuoi"):
		var cfg: Dictionary = meta["chuoi"] as Dictionary
		var st: Array = _chain_state.get(id, [-1, -1000000]) as Array
		var n: int = chain_count(int(st[0]), int(st[1]), now, int(cfg.get("ngat_ms", 350)))
		_chain_state[id] = [n, now]
		chain_mul = chain_pitch(n, float(cfg.get("buoc", 0.0)), int(cfg.get("toi_da", 0)))
	var jitter: float = float(meta.get("cao_do", DEFAULT_PITCH_JITTER))
	var r: float = pick_jitter(_rng, jitter, float(_last_jitter.get(id, 0.0)))
	_last_jitter[id] = r
	var player: AudioStreamPlayer = pool[v]
	player.stop()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = maxf(0.05, pitch * chain_mul * (1.0 + r))
	player.play()
	ids[v] = id
	started[v] = now
	prios[v] = prio
	_voice_ids[bus] = ids
	_voice_started[bus] = started
	_voice_prio[bus] = prios
	_last_played_ms[id] = now
	_starts_in_frame += 1
	stats["phat"] = int(stats["phat"]) + 1
	_log_am(id)
	if meta.has("nhuong_nhac"):
		var y: Dictionary = meta["nhuong_nhac"] as Dictionary
		yield_music(float(y.get("db", 0.0)), float(y.get("giay", 0.0)))
	if meta.has("kem") and not _in_kem:
		# tiếng kèm (vd. nhũ vàng của Hóa Rồng): cùng khung, CÙNG BUS với tiếng chính (một thanh âm lượng điều khiển cả
		# hai lớp), âm lượng theo tiếng chính + dB riêng, cao độ riêng
		_in_kem = true
		for k: Variant in meta["kem"] as Array:
			var a: Array = k as Array
			if not a.is_empty():
				play(str(a[0]), volume_db + (float(a[1]) if a.size() > 1 else 0.0), float(a[2]) if a.size() > 2 else 1.0, bus)
		_in_kem = false
	return true


## Nhật ký âm thanh (T4b, chỉ bản dev): mỗi tiếng phát thật in một dòng `AM <id> t=<giây mô phỏng>` — người chấm quay
## màn hình Pixel 3 bằng adb (không có tiếng) đọc qua `tools/pixel3.sh log` (print → logcat `I/godot`). Giây mô phỏng =
## `World.step_index × World.DT` của trận đang gắn; ngoài trận (menu, chưa gắn) in `t=-`. Bản phát hành không in gì.
func _log_am(id: String) -> void:
	if not OS.is_debug_build():
		return
	var w: Object = _world()
	print("AM %s t=%s" % [id, ("%.2f" % (w.step_index * w.DT)) if w != null else "-"])


## Lật một thẻ kỹ năng theo bậc ("thuong" | "quy" | "than"; 02 §12): lật + chuông ngọc nhỏ (Quý) / trống đồng (Thần).
## Mọi lớp (kể cả nhũ vàng của thẻ Thần, vốn ở bus HieuUng) phát ở bus GiaoDien — theo thanh âm lượng Giao diện.
func play_card_flip(bac: String) -> void:
	var lst: Array = _card_tiers.get(bac, _card_tiers.get("thuong", [["sfx_the_lat", 0.0, 1.0]])) as Array
	for x: Variant in lst:
		var a: Array = x as Array
		play(str(a[0]), float(a[1]) if a.size() > 1 else 0.0, float(a[2]) if a.size() > 2 else 1.0, BUS_UI)


## Nhận một sự kiện mô phỏng gọi tay (view cũ, test). Khi đã gắn RunController, AmThanh tự nghe sự kiện → gọi tay bị
## bỏ (trả false) để không phát đôi.
func play_sim_event(e: Dictionary) -> bool:
	if is_attached():
		stats["bo_goi_tay"] = int(stats["bo_goi_tay"]) + 1
		return false
	return handle_run_event(e, null)


## Phát âm theo tên loại sự kiện (không có trường điều kiện).
func play_event(event_type: String) -> bool:
	return play_sim_event({"type": event_type})


## Xử lý một sự kiện (Dictionary của Events.make): bổ sung trường từ World (nếu có), cập nhật trạng thái nhạc / cận chết /
## báo trước đang chờ, rồi phát âm theo luật đầu tiên khớp trong bảng `su_kien`. Trả true nếu có tiếng phát.
func handle_run_event(e: Dictionary, w: Object) -> bool:   # w: World
	stats["su_kien"] = int(stats["su_kien"]) + 1
	var ev: Dictionary = enrich_event(e, w)
	_track_state(ev, w)
	return _play_rule(ev)


func _play_rule(ev: Dictionary) -> bool:
	var rule: Dictionary = match_rule(_events, ev)
	var id: String = str(rule.get("id", ""))
	if id.is_empty():
		return false
	return play(id, float(rule.get("db", 0.0)), float(rule.get("cao_do", 1.0)))


## Trạng thái theo sự kiện: nhạc theo phòng, giảm nhạc sạch phòng, lớp 2 trùm, cận chết, báo trước đang chờ.
func _track_state(ev: Dictionary, w: Object) -> void:
	match str(ev.get("type", "")):
		"room_started":
			_run_over = false   # cùng RunController bắt đầu lượt mới
			_pending_tele.clear()
			_action_owners.clear()
			_reset_wade()
			if w != null:
				set_nightmare(w.state.difficulty == "ac_mong")
			var rt: String = str(ev.get("room_type", ""))
			if rt.is_empty():
				duck_music(false, 0.5)
			else:
				_enter_room_music(rt, w)
			if w != null and w.player != null and w.player.hp_max > 0:
				_update_low_hp(float(w.player.hp) / float(w.player.hp_max))
		"room_cleared":
			duck_music(true)
		"telegraph_started":
			if w != null and not bool(ev.get("soft", false)):
				var syn: Dictionary = {"type": SYNTH_TELEGRAPH_ENDED, "uid": ev.get("uid", 0), "kind": ev.get("kind", ""),
					"owner": ev.get("owner", 0), "owner_kind": ev.get("owner_kind", ""), "owner_boss": ev.get("owner_boss", false)}
				# chỉ theo dõi báo trước có luật âm cho lúc ra đòn (vd. Thuồng Luồng quẫy đuôi) — còn lại không tốn gì
				if not str(match_rule(_events, syn).get("id", "")).is_empty():
					_pending_tele[int(ev.get("uid", 0))] = syn
		"enemy_action":
			_action_owners[int(ev.get("uid", 0))] = true
		"phase_changed":
			# World xóa báo trước của trùm khi chuyển pha (chủ vẫn sống) — không phải đòn vừa ra → bỏ, không suy tiếng đòn
			drop_owner_telegraphs(_pending_tele, int(ev.get("uid", 0)))
		"enemy_hit":
			if bool(ev.get("boss", false)) and ev.has("hp_ratio"):
				var ratio: float = float(ev["hp_ratio"])
				_set_boss_layer(ratio > 0.0 and ratio < BOSS_LAYER_RATIO)
		"enemy_killed":
			if bool(ev.get("boss", false)):
				_set_boss_layer(false)
		"player_hit", "player_healed", "player_revived":
			var hp_max: float = float(ev.get("hp_max", 0))
			if ev.has("hp") and hp_max > 0.0:
				_update_low_hp(float(ev["hp"]) / hp_max)
			if str(ev["type"]) == "player_revived" and not _room_music.is_empty():
				_play_music(_room_music)
		"player_died":
			_set_low_hp(false)
			_reset_wade()
			stop_music(1.5)
		"run_ended":
			_set_low_hp(false)
			_room_music = ""
			_run_over = true
			var sting: String = music_for_result(_result_music, _music_meta, str(ev.get("result", "")))
			if sting.is_empty():
				stop_music(RUN_END_FADE)
			else:
				_set_boss_layer(false)
				duck_music(false, 0.05)
				_play_music(sting, 0.01, STINGER_FADE_OUT)


## Nạp nền nhạc của lượt (perf/giat-khung, Pixel 3 16/11): đổi nhạc vào Miếu / Chợ / phòng trùm nạp OGG đồng bộ lúc dựng phòng — vào
## phòng trùm khựng 74 ms (nh_trum + nh_trum_lop2 ~1,1 MB). Lượt mới: xin nạp ở luồng nền mọi bản phòng của chương có thể đổi sang (nhạc
## chương, `nhac_theo_phong`, nhạc kết quả, kèm lớp); `_collect_music` đưa vào `_cache` khi xong — `_load` về sau lấy ngay.
var _music_pre_world: Object = null
var _music_pre_req: PackedStringArray = PackedStringArray()


func _prefetch_run_music(w: Object, chapter_music: String) -> void:
	if w == _music_pre_world or _quitting:
		return
	_music_pre_world = w
	var ids: Array = [chapter_music]
	ids.append_array(_music_map.values())
	ids.append_array(_result_music.values())
	for id: Variant in ids:
		var meta: Variant = _music_meta.get(str(id), null)
		if not meta is Dictionary:
			continue
		var files: Array = [str((meta as Dictionary).get("tep", ""))]
		files.append_array(((meta as Dictionary).get("lop", {}) as Dictionary).values())
		for rel: Variant in files:
			var path: String = ASSET_ROOT + str(rel)
			if str(rel) == "" or _cache.has(path) or _music_pre_req.has(path) or not ResourceLoader.exists(path):
				continue
			if ResourceLoader.load_threaded_request(path) == OK:
				_music_pre_req.append(path)


func _collect_music() -> void:
	var i: int = _music_pre_req.size() - 1
	while i >= 0:
		var path: String = _music_pre_req[i]
		var st: int = ResourceLoader.load_threaded_get_status(path)
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if st == ResourceLoader.THREAD_LOAD_LOADED and not _cache.has(path):
				_cache[path] = ResourceLoader.load_threaded_get(path) as AudioStream
			_music_pre_req.remove_at(i)
		i -= 1


func _enter_room_music(room_type: String, w: Object) -> void:
	var chapter_music: String = _music_default
	if w != null and w.rules != null:
		chapter_music = str(w.rules.chapter(w.state.chapter).get("nhac", _music_default))
	var pick: Array = music_for_room(_music_map, _music_meta, room_type, chapter_music, _quiet_rooms)
	_room_music = str(pick[0])
	_set_boss_layer(false)
	_play_music(_room_music)
	if bool(pick[1]):
		duck_music(true, 1.0)
	else:
		duck_music(false, 0.5)
	_prefetch_run_music(w, chapter_music)   # sau _play_music: bản đang phát đã nạp đồng bộ (load() chen lượt nạp nền cùng tệp rò LoadToken)


## Nhạc cho một loại phòng (thuần, test được): [id, yên]. Loại phòng có bản riêng (trùm phụ/trùm → nh_trum, Miếu/Chợ →
## nh_lang) và bản đó có trong danh sách thì dùng; không thì nhạc chương, và phòng "yên" (Miếu, Chợ khi thiếu nh_lang) báo
## yên = true → giảm 6 dB.
## Đoạn ngắn cho kết quả lượt (thuần, test được): `result` của run_ended → id trong `nhac_ket_qua` nếu bản đó có trong
## danh sách; "" (không có / bỏ lượt) → người gọi tắt nhạc dần.
static func music_for_result(map: Dictionary, music_meta: Dictionary, result: String) -> String:
	var id: String = str(map.get(result, ""))
	return id if not id.is_empty() and music_meta.has(id) else ""


static func music_for_room(map: Dictionary, music_meta: Dictionary, room_type: String, chapter_music: String,
		quiet: Array) -> Array:
	var id: String = str(map.get(room_type, ""))
	if not id.is_empty() and music_meta.has(id):
		return [id, false]
	return [chapter_music, quiet.has(room_type)]


## Bổ sung trường đọc từ World cho bảng luật (thuần, test được; không sửa `e`):
## quái (enemy_hit, enemy_spawn_started, enemy_dash, enemy_action, boss_roar, phase_changed, status_applied):
##   kind, boss, elite (nếu sự kiện chưa có) + hp_ratio khi là trùm;
## telegraph_started: soft, owner_kind, owner_boss; skill_taken: bac, than_khi; player_hit/healed/revived: hp, hp_max;
## dragon_started/wave/ended: nhan_vat (chỉ khi không phải Long Quân — 1.2 Ngựa Sắt của Thánh Gióng).
static func enrich_event(e: Dictionary, w: Object) -> Dictionary:   # w: World
	if w == null:
		return e
	var add: Dictionary = {}
	match str(e.get("type", "")):
		"enemy_hit", "enemy_spawn_started", "enemy_dash", "enemy_action", "boss_roar", "phase_changed", "status_applied":
			var en: Object = w.find_enemy(int(e.get("uid", -1)))   # Enemy
			if en != null:
				if not e.has("kind"):
					add["kind"] = en.kind
				if not e.has("boss"):
					add["boss"] = en.boss
				if not e.has("elite"):
					add["elite"] = en.elite
				if en.boss and en.hp_max > 0.0:
					add["hp_ratio"] = en.hp / en.hp_max
				# trùm ghép mảnh: chỉ số mảnh trúng (`part`) → vai của mảnh ("chinh" | "dot" | "duoi"...) cho luật âm
				if e.has("part") and not e.has("manh"):
					var roles: Variant = _chain_roles(en)
					var part_i: int = int(e["part"])
					if roles is PackedStringArray and part_i >= 0 and part_i < (roles as PackedStringArray).size():
						add["manh"] = (roles as PackedStringArray)[part_i]
		"telegraph_started":
			var uid: int = int(e.get("uid", -1))
			for tg: Telegraph in w.telegraphs:
				if tg.uid == uid:
					add["soft"] = tg.soft
					break
			var owner: Object = w.find_enemy(int(e.get("owner", -1)))
			if owner != null:
				add["owner_kind"] = owner.kind
				add["owner_boss"] = owner.boss
		"skill_taken":
			var id: String = str(e.get("id", ""))
			var row: Dictionary = w.rules.skills.get(id, {}) as Dictionary if w.rules != null else {}
			if id.begins_with("tk_"):
				add["than_khi"] = true
				add["bac"] = "than"
			elif not str(e.get("tier", "")).is_empty():
				add["bac"] = str(e["tier"])   # lõi M1 gửi sẵn bậc (Skills.tier_of; Song Kỹ = "than")
			elif id.begins_with("sk_"):
				add["bac"] = "than"   # Song Kỹ bậc Thần (02 §7.4)
			elif row.has("bac"):
				add["bac"] = str(row["bac"])
		"player_hit", "player_healed", "player_revived":
			if w.player != null:
				add["hp_max"] = w.player.hp_max
				if not e.has("hp"):
					add["hp"] = w.player.hp
		"dragon_started", "dragon_wave", "dragon_ended":
			# 1.2 (docs/11 §2 #3): Ngựa Sắt của Thánh Gióng dùng đúng lõi Hóa Rồng (`kieu` "rong") nên sự kiện không phân
			# biệt được — thêm `nhan_vat` để luật `{"nhan_vat": "thanh_giong"}` (vó ngựa sắt, lửa) thắng tiếng gầm rồng.
			# Long Quân không thêm gì (sự kiện giữ nguyên như bản 1.0).
			if w.player != null and str(w.player.nhan_vat) != RunState.LAC_LONG_QUAN:
				add["nhan_vat"] = str(w.player.nhan_vat)
	if add.is_empty():
		return e
	var out: Dictionary = e.duplicate()
	for k: String in add:
		if not out.has(k):
			out[k] = add[k]
	return out


## Vai các mảnh của trùm ghép mảnh (`enemy.chain.role`), null nếu quái không có chuỗi. Đọc động để file âm không
## phụ thuộc chặt vào lớp Chain (luồng A).
static func _chain_roles(en: Object) -> Variant:
	var ch: Variant = en.get("chain")
	if ch is Object and ch != null:
		return (ch as Object).get("role")
	return null


## Bỏ khỏi `pending` mọi báo trước của chủ `owner` (thuần, test được) — dùng khi trùm chuyển pha: World xóa báo trước
## của trùm còn sống, nếu không bỏ thì _process tưởng đòn vừa ra và phát nhầm tiếng đòn.
static func drop_owner_telegraphs(pending: Dictionary, owner: int) -> void:
	for uid: Variant in pending.keys():
		if int((pending[uid] as Dictionary).get("owner", 0)) == owner:
			pending.erase(uid)


## Báo trước đã hết (thuần, test được): lấy khỏi `pending` mọi uid không còn trong `live`; trả sự kiện telegraph_ended
## cho những cái mà chủ còn sống (đòn ra thật) và chủ chưa tự phát enemy_action (tránh phát đôi).
static func ended_telegraphs(pending: Dictionary, live: Dictionary, alive_owners: Dictionary,
		action_owners: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for uid: Variant in pending.keys():
		if live.has(uid):
			continue
		var syn: Dictionary = pending[uid] as Dictionary
		pending.erase(uid)
		var owner: int = int(syn.get("owner", 0))
		if alive_owners.has(owner) and not action_owners.has(owner):
			out.append(syn)
	return out


## Bước lội nước (thuần, test được): [loại, px tích lũy mới]. Loại 0 = im, 1 = bước lội, 2 = bước đầu xuống nước.
## `was_in` / `in_water`: khung trước / khung này trong ô nước nông; `moved`: px dời trong khung; `step_px`: px mỗi bước.
static func wade_step(was_in: bool, in_water: bool, acc: float, moved: float, step_px: float) -> Array:
	if not in_water:
		return [0, 0.0]
	if not was_in:
		return [2 if moved >= WADE_MIN_MOVE_PX else 0, 0.0]
	var a: float = acc + maxf(moved, 0.0)
	if a >= step_px:
		return [1, minf(a - step_px, step_px * 0.5)]
	return [0, a]


func _reset_wade() -> void:
	_wade_on = false
	_wade_acc = 0.0
	_wade_last = Vector2.INF


## Lội nước nông (`,`, `t` đang dâng): đọc ô dưới chân Long Quân mỗi khung → `player_waded`. Hóa Rồng (rồng lướt) / chết: im.
func _tick_wading(w: Object) -> void:   # w: World
	var p: Object = w.player   # Player
	if p == null or w.grid == null or int(p.state) == _player_state(p, "DEAD") or int(p.state) == _player_state(p, "DRAGON"):
		_reset_wade()
		return
	var moved: float = 0.0
	if _wade_last != Vector2.INF:
		moved = p.pos.distance_to(_wade_last)
		if moved > WADE_JUMP_PX:
			moved = 0.0
	_wade_last = p.pos
	var c: Vector2i = Grid.cell_of(p.pos)
	var in_water: bool = w.grid.is_shallow(c)
	var r: Array = wade_step(_wade_on, in_water, _wade_acc, moved, _wade_step_px)
	_wade_on = in_water
	_wade_acc = float(r[1])
	if int(r[0]) != 0:
		stats["su_kien"] = int(stats["su_kien"]) + 1
		_play_rule({"type": SYNTH_PLAYER_WADED, "vao": int(r[0]) == 2, "tile": Grid.TILE_NAMES[w.grid.tile(c)]})


static var _p_states: Dictionary = {}


## Giá trị Player.State.<ten> đọc từ script của `p` (không ghi tên lớp Player — xem `_rc`).
static func _player_state(p: Object, ten: String) -> int:
	if _p_states.is_empty():
		_p_states = (p.get_script() as Script).get_script_constant_map().get("State", {}) as Dictionary
	return int(_p_states.get(ten, -1))


func _process(_delta: float) -> void:
	if not _music_pre_req.is_empty():
		_collect_music()
	var w: Object = _world()
	if w == null:
		_pending_tele.clear()
		_reset_wade()
		return
	_tick_wading(w)
	if _pending_tele.is_empty():
		return
	var live: Dictionary = {}
	for tg: Telegraph in w.telegraphs:
		live[tg.uid] = true
	var alive: Dictionary = {}
	for en: Object in w.enemies:
		if en.alive:
			alive[en.uid] = true
	for syn: Dictionary in ended_telegraphs(_pending_tele, live, alive, _action_owners):
		stats["su_kien"] = int(stats["su_kien"]) + 1
		_play_rule(syn)


## Tra bảng sự kiện (thuần, test được): trả id hiệu ứng hoặc "" nếu không luật nào khớp (hoặc khớp luật im lặng).
static func match_event(table: Dictionary, e: Dictionary) -> String:
	return str(match_rule(table, e).get("id", ""))


## Như match_event nhưng trả cả luật ({id, khi, db?, cao_do?}); {} nếu không khớp.
static func match_rule(table: Dictionary, e: Dictionary) -> Dictionary:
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
			return rule
	return {}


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


## Chọn kênh (thuần, test được): đủ `max_same` tiếng cùng id → cướp kênh cũ nhất của id đó; không thì kênh rảnh đầu
## tiên; hết kênh rảnh → cướp kênh có ưu tiên thấp nhất (≤ `prio`), cũ nhất trong số đó; mọi kênh đều ưu tiên cao hơn →
## −1 (bỏ tiếng mới — trúng đòn/trùm chết không bao giờ bị píu đạn cướp). `prios` rỗng: cướp kênh cũ nhất bất kỳ.
static func pick_voice(ids: PackedStringArray, busy: Array[bool], started: PackedInt64Array, id: String,
		max_same: int, prios: PackedInt32Array = PackedInt32Array(), prio: int = DEFAULT_PRIORITY) -> int:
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
	if prios.size() != ids.size():
		return oldest_any
	var best: int = -1
	for i: int in ids.size():
		if prios[i] > prio:
			continue
		if best < 0 or prios[i] < prios[best] or (prios[i] == prios[best] and started[i] < started[best]):
			best = i
	return best


## Chuỗi cao độ (thuần): số lần liên tiếp mới — phát trong `ngat_ms` kể từ lần trước thì +1, không thì về 0.
static func chain_count(prev_count: int, last_ms: int, now_ms: int, ngat_ms: int) -> int:
	if prev_count >= 0 and now_ms - last_ms <= ngat_ms:
		return prev_count + 1
	return 0


## Hệ số cao độ của lần thứ `count` trong chuỗi (thuần): 1 + bước × min(count, tối đa).
static func chain_pitch(count: int, step: float, max_steps: int) -> float:
	return 1.0 + step * float(clampi(count, 0, maxi(max_steps, 0)))


## Đổi cao độ ngẫu nhiên trong ±`jitter` mà không rơi sát lần trước (thuần với rng truyền vào): cách lần trước
## ≥ 30% biên độ để hai tiếng liền nhau nghe khác nhau.
static func pick_jitter(rng: RandomNumberGenerator, jitter: float, last: float) -> float:
	if jitter <= 0.0:
		return 0.0
	var r: float = rng.randf_range(-jitter, jitter)
	for i: int in 3:
		if absf(r - last) >= jitter * 0.3:
			return r
		r = rng.randf_range(-jitter, jitter)
	return clampf(-last if absf(last) >= jitter * 0.15 else last + jitter * 0.5, -jitter, jitter)


## Phát lặp (cận chết; mốc sau: rìu xoay, ong, nước dâng). Trả handle để dừng.
func play_loop(id: String, volume_db: float = 0.0) -> int:
	if _quitting:
		stats["bo_dang_thoat"] = int(stats["bo_dang_thoat"]) + 1
		return 0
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
	_log_am(id)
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


func is_loop_playing(handle: int) -> bool:
	return _loops.has(handle) and (_loops[handle] as AudioStreamPlayer).playing


func stop_all_sfx() -> void:
	for bus: StringName in _pools:
		for p: AudioStreamPlayer in _pools[bus] as Array:
			p.stop()
	for h: int in _loops.keys():
		stop_loop(h, 0.01)
	_low_hp_handle = 0
	_low_hp_on = false
	# trả mức lùi nhạc của cận chết ngay (nếu không, bus Nhạc kẹt −3 dB: lần _set_low_hp(false) sau thoát sớm)
	if _low_hp_tween != null:
		_low_hp_tween.kill()
		_low_hp_tween = null
	_set_low_hp_db(0.0)


# ---------------------------------------------------------------------------
# Cận chết (máu ≤ 25%: tim đập lặp, nhạc lùi; ra khi > 32% — trễ để không bật tắt quanh ngưỡng)
# ---------------------------------------------------------------------------
## Trạng thái cận chết mới (thuần, test được). Máu ≤ 0 (chết) → tắt.
static func low_hp_state(on: bool, ratio: float, enter: float, leave: float) -> bool:
	if ratio <= 0.0:
		return false
	return ratio <= leave if on else ratio <= enter


func _update_low_hp(ratio: float) -> void:
	if _low_hp_cfg.is_empty():
		return
	_set_low_hp(low_hp_state(_low_hp_on, ratio, float(_low_hp_cfg.get("vao", 0.25)), float(_low_hp_cfg.get("ra", 0.32))))


func _set_low_hp(on: bool) -> void:
	if on == _low_hp_on:
		return
	_low_hp_on = on
	if on:
		_low_hp_handle = play_loop(str(_low_hp_cfg.get("id", "sfx_can_chet")), float(_low_hp_cfg.get("db", -5.0)))
	elif _low_hp_handle != 0:
		stop_loop(_low_hp_handle, 0.4)
		_low_hp_handle = 0
	if not is_inside_tree():
		return
	if _low_hp_tween != null:
		_low_hp_tween.kill()
	_low_hp_tween = create_tween()
	_low_hp_tween.tween_method(_set_low_hp_db, _low_hp_db, float(_low_hp_cfg.get("nhac_db", -3.0)) if on else 0.0, 0.5)


func _set_low_hp_db(v: float) -> void:
	_low_hp_db = v
	_apply_bus_volume(BUS_MUSIC)


func is_low_hp() -> bool:
	return _low_hp_on


# ---------------------------------------------------------------------------
# Nhạc
# ---------------------------------------------------------------------------
func current_music() -> String:
	if _slots.is_empty():
		return ""
	return _slots[_cur_slot].id


## Phát bản nhạc lặp theo id (trộn chéo `fade` giây). Cùng bản đang phát thì để nguyên.
## Lớp phụ (nh_trum: "lop2") bắt đầu cùng khung với lớp chính, ở mức câm, bật bằng set_boss_layer(true).
## Gọi từ ngoài khi đã gắn RunController → bỏ (AmThanh tự chọn nhạc theo phòng; xem đầu file).
func play_music(id: String, fade: float = MUSIC_FADE) -> void:
	if _skip_external_music():
		return
	_play_music(id, fade)


## Đã gắn RunController thì nhạc trong lượt do AmThanh điều khiển: lệnh nhạc gọi từ ngoài bị bỏ (đếm `bo_goi_tay`).
## Nhạc Làng (Khởi động, Làng, Chọn chương — 06 §7.2): bản `nhac_lang` của danh sách (nh_lang), lặp, trộn chéo `fade` s.
## Đang phát rồi thì để nguyên (Làng ↔ Chọn chương không phát lại từ đầu). Gọi SAU khi lượt cũ rời cây cảnh (đang gắn
## RunController thì bị bỏ như play_music). Trả true nếu bản Làng đang/được phát.
func play_village_music(fade: float = MUSIC_FADE) -> bool:
	if _village_music.is_empty():
		return false
	play_music(_village_music, fade)
	return current_music() == _village_music


## Nhạc lời kết / tranh truyện (06 §7.2 "Rồng Tiên"): bản `nhac_ket` của danh sách (nh_ket), LẶP, trộn chéo `fade` s
## (mặc định 2 s — nhường đuôi st_thang). Đang phát rồi thì để nguyên. Gọi được khi không gắn RunController, hoặc khi
## RunController đang gắn đã phát `run_ended` (màn lời kết mở ngay sau trận trùm cuối, lượt chưa rời cây cảnh); giữa
## lượt thì bị bỏ như play_music (đếm `bo_goi_tay`). Trả true nếu bản lời kết đang/được phát.
func play_ending_music(fade: float = ENDING_FADE) -> bool:
	if _ending_music.is_empty():
		return false
	if is_attached() and not _run_over:
		stats["bo_goi_tay"] = int(stats["bo_goi_tay"]) + 1
		return false
	_play_music(_ending_music, fade)
	return current_music() == _ending_music


func _skip_external_music() -> bool:
	if not is_attached():
		return false
	stats["bo_goi_tay"] = int(stats["bo_goi_tay"]) + 1
	return true


## `fade`: thời gian bản mới vào; `fade_out` (< 0 = như `fade`): thời gian bản cũ lùi (đoạn ngắn: vào ngay, bản cũ lùi 0,6 s).
## Bản `lap = false` (st_thang, st_thua) phát một lần rồi thôi.
func _play_music(id: String, fade: float = MUSIC_FADE, fade_out: float = -1.0) -> void:
	if _slots.is_empty() or _quitting:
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
	_fade_out_slot(cur, fade if fade_out < 0.0 else fade_out)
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
	_log_am(id)   # nhạc lặp: chỉ một dòng lúc bắt đầu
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


## Lớp 2 của nhạc trùm (trống dồn gấp đôi) — bật khi trùm < 30% máu (06 §7.2). Tự gọi theo enemy_hit của trùm.
## Gọi từ ngoài khi đã gắn RunController → bỏ (như play_music).
func set_boss_layer(on: bool, fade: float = LAYER_FADE) -> void:
	if _skip_external_music():
		return
	_set_boss_layer(on, fade)


func _set_boss_layer(on: bool, fade: float = LAYER_FADE) -> void:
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


## Nhạc nhường chỗ (trộn bus): lùi `db` (< 0) trong 50 ms, giữ `hold` giây, trả lại trong 0,6 s. Hai tiếng lớn chồng
## nhau thì giữ mức sâu hơn và đến mốc hết giữ muộn hơn (yield_plan). Tự gọi khi phát hiệu ứng có `nhuong_nhac` (trùm
## chết, Hóa Rồng, trúng đòn...).
func yield_music(db: float, hold: float) -> void:
	if db >= 0.0 or hold <= 0.0 or not is_inside_tree():
		return
	# đang giữ (chưa tới đoạn trả lại): mức đang giữ + phần giữ còn lại, đo theo thời gian của chính tween
	var cur_db: float = _yield_db
	var remain: float = 0.0
	if _yield_tween != null and _yield_tween.is_valid() and _yield_tween.is_running():
		var left: float = _yield_hold_end - _yield_tween.get_total_elapsed_time()
		if left > 0.0:
			cur_db = _yield_target
			remain = left
	var plan: Array = yield_plan(cur_db, remain, db, hold)
	if plan.is_empty():
		return
	var target: float = float(plan[0])
	var hold_s: float = float(plan[1])
	if _yield_tween != null:
		_yield_tween.kill()
	_yield_target = target
	_yield_hold_end = YIELD_ATTACK + hold_s
	_yield_tween = create_tween()
	_yield_tween.tween_method(_set_yield_db, _yield_db, target, YIELD_ATTACK)
	_yield_tween.tween_interval(hold_s)
	_yield_tween.tween_method(_set_yield_db, target, 0.0, YIELD_RELEASE)


## Kế hoạch nhường nhạc khi có tiếng lớn mới (thuần, test được). `cur_db` = mức đang giữ (hoặc mức hiện tại nếu đang
## trả lại / không nhường), `remain` = giây giữ còn lại (0 nếu không giữ). Trả [] = bỏ qua (tiếng mới nông hơn hoặc bằng
## và hết giữ không muộn hơn) — giữ nguyên; còn lại [mức = min(cũ, mới), giữ = max(còn lại, mới)].
static func yield_plan(cur_db: float, remain: float, db: float, hold: float) -> Array:
	if db >= cur_db and hold <= remain:
		return []
	return [minf(cur_db, db), maxf(remain, hold)]


func _set_yield_db(v: float) -> void:
	_yield_db = v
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


## dB thực của một bus = thanh âm lượng + trộn giữa các bus (`tron_db`) + (nhạc) giảm sạch phòng + nhường + cận chết.
func bus_target_db(bus: StringName) -> float:
	var lin: float = float(_bus_linear.get(bus, 1.0))
	var v: float = linear_to_db(maxf(lin, 0.001)) + float(_bus_trim.get(bus, 0.0))
	if bus == BUS_MUSIC:
		v += _duck_db + _yield_db + _low_hp_db
	return v


func _apply_bus_volume(bus: StringName) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var lin: float = float(_bus_linear.get(bus, 1.0))
	AudioServer.set_bus_mute(i, lin <= 0.001)
	AudioServer.set_bus_volume_db(i, bus_target_db(bus))


## Dừng mọi âm và nhả mọi stream — gọi ngay trước `get_tree().quit()` (main.gd, nút Thoát, run_tests/--tu-dong) thì
## Godot không in "ObjectDB instances were leaked" / "resources still in use" vì OGG/WAV đang phát (đã kiểm với
## CoreAudio và driver Dummy của `--headless`). Đóng cửa sổ (NOTIFICATION_WM_CLOSE_REQUEST) tự gọi.
## Luồng trộn âm cần vài khối trộn để nhả playback — chờ ≥ 0,1 s THẬT sau `shutdown()` rồi mới `quit()` (main.gd đã làm vậy).
## Đếm khung là không đủ: `--headless` không chờ vsync, 2 khung < 1 ms. Quit cùng khung khi WAV đang phát vẫn in hai dòng trên.
## `for_quit = false`: gọi xong vẫn dùng lại được (play/play_music nạp lại stream; RunController vẫn gắn).
## `for_quit = true` (main.gd ngay trước quit): còn chặn MỌI lệnh phát sau đó — tween lật thẻ / tiếng nút còn chạy trong lúc chờ
## quit không mở playback mới (bot lượt 3: `chon_the_som --toc=4` rò `sfx_the_lat` / `sfx_the_quy` 3/4 lần). Không mở lại được.
func shutdown(for_quit: bool = false) -> void:
	if for_quit:
		_quitting = true
	_release_all(false)


## Đã `shutdown(true)` — sắp thoát, không phát gì nữa (test).
func is_quitting() -> bool:
	return _quitting


func _exit_tree() -> void:
	_release_all(true)


func _notification(what: int) -> void:
	# Đóng cửa sổ (Mac/PC) hoặc hệ điều hành báo thoát: nhả âm ngay, trước khi SceneTree dọn dẹp.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_release_all(false)


## Dừng mọi âm, nhả stream, hủy tween. `final`: còn cắt luôn các khe nhạc (vòng tham chiếu khe ↔ tween ↔ lambda)
## và nhả RunController — chỉ dùng khi node rời cây.
func _release_all(final: bool) -> void:
	for path: String in _music_pre_req:
		ResourceLoader.load_threaded_get(path)   # thả lượt nạp nền nhạc còn treo (khỏi rò LoadToken lúc thoát)
	_music_pre_req.clear()
	for tw: Variant in [_duck_tween, _yield_tween, _low_hp_tween]:
		if tw != null:
			(tw as Tween).kill()
	_duck_tween = null
	_yield_tween = null
	_low_hp_tween = null
	_yield_db = 0.0
	_low_hp_db = 0.0
	_low_hp_on = false
	_low_hp_handle = 0
	_pending_tele.clear()
	_chain_state.clear()
	_reset_wade()
	_in_kem = false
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
		detach_run()
		var tree: SceneTree = get_tree()
		if tree != null and tree.node_added.is_connected(_on_node_added):
			tree.node_added.disconnect(_on_node_added)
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
