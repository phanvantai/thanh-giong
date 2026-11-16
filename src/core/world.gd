class_name World
extends RefCounted
## Mô phỏng thuần của một lượt chơi (docs/07 §3.1, §8). Không Node, không Time/OS, không RNG toàn cục.
## `step(InputFrame)` tiến đúng 1 bước = 1/60 s và trả danh sách sự kiện (Events). Khi đang chờ quyết định
## (`is_awaiting()`), `step()` không tiến đồng hồ; đưa quyết định vào bằng `apply_decision(RunDecision)`.
## Tất định: cùng tiêu đề lượt + cùng chuỗi InputFrame + cùng chuỗi RunDecision → cùng `state_hash()`.
##
## Dùng:
##   var w := World.new(); w.start(header)            # header: RunState.to_header() / bản phát lại
##   while ...: var ev := w.step(frame)
##   if w.is_awaiting(): w.apply_decision(RunDecision.new(w.step_index, "card", 0))
##   Lưu đầu phòng: w.room_snapshot (Dictionary, var_to_str) → World.new().restore(snapshot)
##
## M1: Long Khí + Hóa Rồng (LongKhi, Chain), trùm ghép mảnh (Enemy.chain, một trùm = một mục tiêu), pha trùm, trạng thái (Status),
## Thần khí (Relics, Miếu), vỏ sò rơi/nhặt (Pickups), rút thẻ theo bậc (Skills), đẩy lùi khi trúng đạn, vật tương tác (Props) + tự ngắm
## vật thể (`select_aim`), trường dòng cho quái (NavField). M2: chương 20 phòng (Chợ — Market, phòng tinh anh 19, trùm chương), Mặt Trống 28 ô
## + Lò Đúc vào chỉ số (MetaEffects), Hành Trang (`start_bonus`), Long Mạch, chỗ đáp Hóa Rồng an toàn mọi phòng, phòng 0 hướng dẫn (Tutorial).
## API: docs/API.md.

const DT: float = 1.0 / 60.0
const STEPS_PER_SECOND: int = 60
const PLAYER_BULLET_CAP: int = 160
const ENEMY_BULLET_CAP: int = 256
const SKILL_EFFECTS_PATH := "res://src/core/skill_effects.gd"

enum Phase { PLAYING, AWAITING_DECISION, OVER }

var rules: RulesData
var state: RunState
var rng: RngStreams
var grid: Grid
var player: Player
var skills: Skills
var enemies: Array[Enemy] = []
var player_bullets: BulletManager
var enemy_bullets: BulletManager
var telegraphs: Array[Telegraph] = []
var pickups: Pickups                  # vỏ sò trên sàn / đang bay về (02 §1.2)
var props: Props                      # vật tương tác của phòng: vò, vò dầu, triều, sò, gai với quái (THIET_KE_MAN §3.4)
var nav: NavField                     # trường dòng cho quái đi bộ (dẫn xuất từ lưới — không vào băm)
var room: RoomRunner
## Móc hiệu ứng kỹ năng + Thần khí (luồng C, src/core/skill_effects.gd). null nếu chưa có. Hàm (đều tùy chọn, tham số đầu là World):
## on_pick(w, id), on_relic(w, id), modify_stats(w, stats: Dictionary), on_fire(w, volley: Array[Dictionary]), on_hit(w, hit: Damage.Hit, enemy),
## on_kill(w, enemy), on_damaged(w, hit) (đặt hit.blocked / hit.dodged), on_room_start(w), on_room_clear(w), tick(w),
## target_bonus(w, enemy, source) -> float (Σ% của M, 02 §11), dot_mult(w, enemy, source) -> float (T: Đuốc Rừng),
## hash_parts(w) -> Array (trạng thái riêng của SkillEffects đưa vào băm). Danh sách đầy đủ: docs/API.md §1.
var skill_effects: Object = null
var boss_uid: int = 0                 # trùm / trùm phụ của phòng hiện tại (0 = không có) — HUD thanh máu trùm đọc `get_boss()`
## id đòn của đạn địch (BulletManager.tag → chuỗi), 0 = "". Đặt lại mỗi phòng.
var attack_ids: PackedStringArray = PackedStringArray([""])

## Kết quả "hết lát cắt" (`is_slice_end_room`): sạch / hạ trùm phụ ở phòng cuối lát cắt M1 (phòng 10) — UI hiện "QUA PHÒNG N".
const RESULT_SLICE := "het_lat_cat"

var step_index: int = 0
var phase: int = Phase.PLAYING
var awaiting_kind: String = ""
var awaiting_options: Variant = null
var result: String = ""               # "thang" | "thua" | "bo" | "het_lat_cat" (RESULT_SLICE) khi phase == OVER
var room_serial: int = 0              # tăng mỗi lần vào phòng (kịch bản `cho_phong`)
var near_miss_count: int = 0          # số sự kiện NEAR_MISS cả lượt (kịch bản `kiem so_ne`; chỉ đếm — không vào băm/lưu)
var enemy_bullet_cap: int = 30        # trần đạn địch của chương (02 §5.4)
var strict: bool = false              # test: quyết định sai thì push_error
var last_error: String = ""
var room_snapshot: Dictionary = {}    # trạng thái đầu phòng gần nhất (SaveIO ghi)

var _events: Array[Dictionary] = []
var _next_uid: int = 1
var _next_telegraph_uid: int = 1
var _pending_room_build: bool = false  # nạp từ lưu khi đang chờ hồi sinh: dựng phòng sau khi hồi sinh
var _pending_start_bonus: bool = false # đầu lượt đang chờ Hành Trang: dựng phòng đầu sau khi chọn
var _kind_by_uid: Dictionary = {}      # uid → kind (để "Bị hạ bởi" khi quái bắn đã chết); đặt lại mỗi phòng


## Đổi giây → số bước (làm tròn).
static func steps(seconds: float) -> int:
	return maxi(0, roundi(seconds * STEPS_PER_SECOND))


static var _skill_effects_pending: bool = false


## Đang có lượt nạp nền `skill_effects.gd` (World.prefetch) chờ `World.start` / `restore` kế tiếp nhận (test, đo khởi động).
static func is_skill_effects_prefetched() -> bool:
	return _skill_effects_pending


## Biên dịch nền (luồng phụ) các script lõi nạp lúc chạy: `skill_effects.gd` + mọi AI quái / trùm của `rules` (EnemyAI.prefetch).
## Muốn `World.start` đầu tiên không biên dịch `skill_effects.gd` trên luồng chính (Mac ~20 ms, Pixel 3 ×5–8) thì phải gọi TRƯỚC lượt
## — khi Làng / màn khởi động hiện (`RunController.prefetch_core`, có chốt headless), không gọi ngay trước `start` trong cùng khung: lúc đó
## `World.start` phải CHỜ lượt nạp nền trên luồng chính (xả hàng đợi lệnh hoãn giữa `_ready` — lỗi Pixel 3 21:55). RunController gọi lại sau
## `start` chỉ để biên dịch nền AI phòng sau (skill_effects khi đó đã nạp). Không đổi kết quả mô phỏng: nạp nền lỗi thì `_init_common` nạp
## đồng bộ. Headless (test, bot) không cần gọi. Trả số lượt nạp nền vừa xin. `force` (test): xin cả khi script đã trong bộ đệm.
static func prefetch(p_rules: RulesData, force: bool = false) -> int:
	var n := EnemyAI.prefetch(p_rules)
	if not _skill_effects_pending and ResourceLoader.exists(SKILL_EFFECTS_PATH) \
			and (force or not ResourceLoader.has_cached(SKILL_EFFECTS_PATH)):
		if ResourceLoader.load_threaded_request(SKILL_EFFECTS_PATH, "GDScript") == OK:
			_skill_effects_pending = true
			n += 1
	return n


# =====================================================================================================
# Khởi tạo
# =====================================================================================================

## Bắt đầu lượt mới từ tiêu đề (RunState.to_header() hoặc tiêu đề bản phát lại).
func start(header: Dictionary, p_rules: RulesData = null) -> void:
	rules = p_rules if p_rules != null else RulesData.get_default()
	state = RunState.from_header(header)
	if not header.has("nhan_vat"):
		state.nhan_vat = RunState.nhan_vat_cho_chuong(state.chapter, rules)   # 1.1: suy từ chương theo bộ luật của lượt
	rng = RngStreams.new(state.seed_value)
	_init_common()
	# Mặt Trống (04 §3): Gieo Quẻ, Thân Rồng / Núi Thân, Rồng Thức; lượt đổi dự trữ của rương thứ Năm (`ho_so.doi_the_du_tru`, 04 §7.1).
	state.rerolls_free = int(RulesData.num(rules.player, "doi_the/mien_phi_goc", 1.0)) + MetaEffects.extra_free_rerolls(rules, state)
	state.rerolls_reserve = maxi(0, int(state.profile.get("doi_the_du_tru", 0)))
	player.hp_max = MetaEffects.start_hp_max(rules, state, int(char_p("mau_toi_da", 100.0)))
	var hp_k := float(state.challenge_mod("mau_toi_da", 1.0))   # "Liều mạng" (thử thách ngày): máu tối đa −30%
	if hp_k != 1.0:
		player.hp_max = maxi(1, roundi(float(player.hp_max) * hp_k))
	player.hp = player.hp_max
	player.long_khi = 0.0
	if state.has_tutorial():
		state.room_index = 0           # phòng 0 hướng dẫn (05 §7.1); Rồng Thức áp khi vào phòng 1
	else:
		state.tutorial_done = true
		player.long_khi = MetaEffects.start_long_khi(rules, state)
	step_index = 0
	_apply_debug_start()
	if MetaEffects.start_bonus_tier(rules, state) != "" and not state.start_bonus_done:
		_begin_start_bonus()
	else:
		state.start_bonus_done = true
		_enter_room(0)


## Cờ kiểm thử trong tiêu đề (`go_loi`, nằm trong bản phát lại): `phong_dau` (bắt đầu ở phòng N), `ky_nang` (mảng id hoặc "a,b"),
## `than_khi` (mảng id hoặc "a,b"), `long_khi` (số), `vo_so` (số nguyên — vỏ sò trong lượt lúc bắt đầu, vd. `--vo-so=150` để thử Chợ).
## `bat_tu` xử lý ở damage_player.
func _apply_debug_start() -> void:
	var dbg := state.debug
	if dbg.has("phong_dau"):
		state.room_index = clampi(int(dbg["phong_dau"]), 1, int(rules.b("so_phong", 20.0)))
		_preroll_maps()
	for id in _id_list(dbg.get("ky_nang", [])):
		if rules.skills.has(id) or rules.twins.has(id):
			skills.add(id)
			if skill_effects != null and skill_effects.has_method("on_pick"):
				skill_effects.call("on_pick", self, id)
	state.skills = skills.to_dict()
	_recompute_stats()
	for id in _id_list(dbg.get("than_khi", [])):
		gain_relic(id)
	if dbg.has("long_khi"):
		player.long_khi = clampf(float(dbg["long_khi"]), 0.0, float(player.stats.get("lk_max", 100.0)))
	if dbg.has("vo_so"):
		state.shells_milli = maxi(0, int(dbg["vo_so"])) * 1000
		state.shells = floori(float(state.shells_milli) / 1000.0)
	player.hp = player.hp_max


## `--phong=N` từ chương 2 (chơi thử 29/10 lỗi 10: cùng seed thì mọi N ≥ 3 ra cùng một sơ đồ — bể sơ đồ chương 2 giống nhau từ phòng 3,
## lượt rút `map` đầu tiên luôn là một): rút trước sơ đồ cho các phòng 2..N−1 như lượt thật đã đi qua (cùng `pick_map`, cùng luồng `map`,
## cùng `recent_maps`) — sơ đồ phòng N phụ thuộc N và không lặp các phòng vừa qua. **Chương 1 giữ nguyên** (bản phát lại / kịch bản chương 1
## khớp như cũ). Phòng không chiến đấu (Miếu, Chợ, trùm) cũng rút — chỉ là cờ kiểm thử, không cần khớp lượt thật từng bước.
func _preroll_maps() -> void:
	if state.chapter <= 1 or state.room_index <= 2:
		return
	var keep := state.room_index
	for r in range(2, keep):
		state.room_index = r
		state.recent_maps.append(RoomRunner.pick_map(rules, state, rng.map))
		while state.recent_maps.size() > RoomRunner.RECENT_LIMIT:
			state.recent_maps.remove_at(0)
	state.room_index = keep


## Hành Trang (Mặt Trống `mt_khoi_dau`, 04 §3): trước khi dựng phòng đầu, chọn 1 trong 3 kỹ năng bậc Thường (cấp 1) / Quý (cấp 2) — quyết định
## `start_bonus` (0..n-1). Rút bằng luồng `cards`. Lưới trống tới khi chọn (`is_room_pending`).
## `room_snapshot` = trạng thái NGAY TRƯỚC lượt rút (`hanh_trang_xong = false`, luồng rng chưa rút): lưu lúc đang chọn ("Lưu và về Làng",
## app xuống nền / bị tắt) thì `restore` hỏi lại đúng bộ thẻ đó — không mất lượt, không rút lại được bằng cách tắt app (chơi thử 29/10).
## Chỉ chép ra bản lưu, không đổi `state` (băm / bản phát lại không đổi).
func _begin_start_bonus() -> void:
	_pending_start_bonus = true
	grid = Grid.new()
	var snap := state.to_dict()
	snap["mau"] = player.hp
	snap["mau_toi_da"] = player.hp_max
	snap["long_khi"] = player.long_khi
	snap["long_khi_bit"] = RunState.float_bits(player.long_khi)
	snap["so_don"] = player.shots_fired
	snap["ky_nang"] = skills.to_dict()
	snap["rng"] = rng.get_state()
	snap["buoc"] = step_index
	snap["cho_hoi_sinh"] = false
	snap["hanh_trang_xong"] = false
	room_snapshot = snap
	var tier := MetaEffects.start_bonus_tier(rules, state)
	var n := maxi(1, MetaEffects.start_bonus_cards(rules, state))
	var opts := {"tier_only": tier, "hanh": state.challenge_element()}
	var offer := Skills.draw_offer(rules, skills.stacks, state.unlocked_skills(), rng.cards, n, opts)
	var tiers := PackedStringArray()
	for id in offer:
		tiers.append(Skills.tier_of(rules, id))
	_begin_decision(RunDecision.START_BONUS, offer, {"tiers": tiers, "tier": tier})


static func _id_list(v: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if v is String:
		for x in (v as String).split(",", false):
			out.append(x.strip_edges())
	elif v is Array or v is PackedStringArray:
		for x: Variant in v:
			out.append(str(x))
	return out


## Tiếp tục từ trạng thái đầu phòng đã lưu (`room_snapshot`). Nếu `cho_hoi_sinh` thì vào thẳng chờ quyết định hồi sinh.
func restore(snapshot: Dictionary, p_rules: RulesData = null) -> void:
	rules = p_rules if p_rules != null else RulesData.get_default()
	state = RunState.from_dict(snapshot)
	rng = RngStreams.new(state.seed_value)
	rng.set_state(state.rng_state)
	_init_common()
	skills.from_dict(state.skills)
	player.hp_max = state.hp_max
	player.hp = state.hp
	player.long_khi = state.long_khi
	player.shots_fired = state.shots_fired
	_recompute_stats()
	step_index = state.step_index
	room_snapshot = snapshot.duplicate(true)
	room_serial = 1
	if not state.start_bonus_done and not state.awaiting_revive and MetaEffects.start_bonus_tier(rules, state) != "":
		# Lưu lúc đang chọn Hành Trang (đầu lượt, chưa vào phòng nào): hỏi lại cùng bộ thẻ (rng của bản lưu = ngay trước lượt rút).
		room_serial = 0
		_begin_start_bonus()
	elif state.awaiting_revive:
		_pending_room_build = true
		grid = Grid.new()
		player.state = Player.State.DEAD
		player.hp = 0
		if _can_revive():
			_begin_decision(RunDecision.REVIVE, _revive_options())
		else:
			_end_run("thua")
	else:
		_build_room()


func _init_common() -> void:
	grid = Grid.new()
	player = Player.new()
	player.nhan_vat = state.nhan_vat
	skills = Skills.new()
	enemies.clear()
	player_bullets = BulletManager.new(PLAYER_BULLET_CAP)
	enemy_bullets = BulletManager.new(ENEMY_BULLET_CAP)
	telegraphs.clear()
	pickups = Pickups.new()
	props = Props.new()
	nav = NavField.new()
	nav.configure(rules)
	room = RoomRunner.new()
	boss_uid = 0
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null
	result = ""
	_events.clear()
	_pending_start_bonus = false
	enemy_bullet_cap = int(rules.chapter(state.chapter).get("tran_dan", 30))
	skill_effects = null
	if ResourceLoader.exists(SKILL_EFFECTS_PATH):
		var scr: GDScript = null
		if _skill_effects_pending:
			_skill_effects_pending = false
			var st := ResourceLoader.load_threaded_get_status(SKILL_EFFECTS_PATH)
			if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				scr = ResourceLoader.load_threaded_get(SKILL_EFFECTS_PATH) as GDScript   # nạp nền (World.prefetch) — chờ nếu chưa xong
		if scr == null or not scr.can_instantiate():
			# Không prefetch, hoặc nạp nền lỗi / chưa xin: nạp đồng bộ — KHÔNG được chạy thiếu kỹ năng (lệch phát lại headless).
			scr = load(SKILL_EFFECTS_PATH) as GDScript
		if scr != null and scr.can_instantiate():
			skill_effects = scr.new()
		else:
			push_error("World: không nạp được %s — lượt chạy thiếu kỹ năng / Thần khí / vũ khí cấp 3–5" % SKILL_EFFECTS_PATH)
	_recompute_stats()


## Số gốc của nhân vật đang chơi (1.1): bảng `nguoi_choi.json › nhan_vat.<id>` ghi đè khóa cùng đường dẫn của Long Quân (vd. "toc_chay",
## "mau_toi_da"); Long Quân / khóa không có trong bảng → `rules.p(path, default_value)` (y hệt 1.0).
## Ví dụ: lượt Âu Cơ `w.char_p("mau_toi_da", 100.0)` → 85.0; lượt Long Quân → 100.0.
## 1.2: Thánh Gióng đọc `nhan_vat.thanh_giong` (`w.char_p("mau_toi_da", 100.0)` → 80.0; "long_khi/moi_ne" không có → của Long Quân).
func char_p(path: String, default_value: float) -> float:
	if state != null and state.nhan_vat != RunState.LAC_LONG_QUAN:
		var v := RulesData.num(char_table(rules, state.nhan_vat), path, NAN)
		if not is_nan(v):
			return v
	return rules.p(path, default_value)


## Bảng số của nhân vật `id` (`nguoi_choi.json › nhan_vat.<id>`); {} nếu thiếu / Long Quân.
## Ví dụ: `World.char_table(RulesData.get_default(), "thanh_giong")["mau_toi_da"]` → 80.
static func char_table(p_rules: RulesData, id: String) -> Dictionary:
	var nv: Variant = p_rules.player.get("nhan_vat", {})
	var t: Variant = (nv as Dictionary).get(id, {}) if nv is Dictionary else {}
	return t if t is Dictionary else {}


## Tính lại chỉ số người chơi từ data + vũ khí (+ kỹ năng/Thần khí qua SkillEffects.modify_stats).
func _recompute_stats() -> void:
	var w: Dictionary = rules.weapons.get(state.weapon_id, {})
	if w.is_empty():
		# Vũ khí chưa có trong vu_khi.json (luồng C thêm dần — Nỏ M2): dùng vũ khí mặc định, cấp vẫn theo hồ sơ.
		w = rules.weapons.get(str(rules.player.get("vu_khi_mac_dinh", "lao_dong")), {})
	var dan: Dictionary = w.get("dan", {})
	var s := {
		"atk_base": rules.p("cong", 10.0),
		"atk_flat": 0.0,
		"atk_pct": float(state.challenge_mod("cong", 1.0)) - 1.0,   # "Liều mạng" (thử thách ngày): công +30% vào Σ%công
		"weapon_level": state.weapon_level(),
		"level_coef": float(rules.weapon_meta.get("he_so_moi_cap", 0.08)),
		"w_dmg": float(w.get("he_so_st", 1.0)),
		"attack_speed": rules.p("toc_danh", 1.2) * float(w.get("he_so_toc", 1.0)),
		"move_speed": char_p("toc_chay", 72.0),
		"crit_chance": rules.p("chi_mang", 0.05),
		"crit_mult": rules.p("st_chi_mang", 2.0),
		"crit_bonus": 0.0,
		"crit_bonus_weapon": 0.0,      # chỉ đòn vũ khí (Lao Đồng cấp 5 "+50% chí mạng", 02 §6) — `_bullet_hits_enemy`, không áp hộ vệ
		"reduce_pct": 0.0,
		"reduce_cap": rules.p("tran_giam_st", 0.6),
		"lk_mult": 1.0,
		"hb_bullet": char_p("hb_dan", 4.0),
		"hb_wall": rules.p("hb_tuong", 5.0),
		"invuln_after_hit": rules.p("bat_tu_sau_trung", 0.6),
		# Trúng đòn nặng (≥ 15 sau giảm): bất tử dài hơn để thoát vòng đạn vừa tỏa ra cùng chỗ (chơi thử M1 lượt 2: trồi −20 rồi vòng đạn −8 < 1 s).
		"invuln_after_heavy": rules.p("bat_tu_sau_trung_nang", 1.0),
		"heavy_hit": rules.p("nguong_trung_nang", 15.0),
		"near_pad": char_p("dem_ne", 6.0),
		"lk_per_near": rules.p("long_khi/moi_ne", 2.0),   # Long Khí mỗi "Né!" (Nước Lách: 3 / 4)
		"bullet_speed": float(dan.get("toc", 220)),
		"bullet_radius": float(dan.get("ban_kinh", 3)),
		"bullet_pierce": int(dan.get("xuyen", 0)),
		"bullet_kind": int(dan.get("hinh", 0)),
		# Nhịp điều khiển (02 §2.2, §3) — đệm sẵn ở đây để Player không tra data mỗi bước.
		"accel_time": rules.p("tang_toc", 0.06),
		"stop_time": rules.p("dung", 0.04),
		"stand_steps": steps(rules.p("dung_yen_de_danh", 0.08)),
		"windup_steps": maxi(1, steps(rules.p("ra_tay", 0.10))),
		"lk_max": rules.p("long_khi/toi_da", 100.0),
		"lk_per_s": rules.p("long_khi/moi_giay_danh", 3.0),
		"dragon_steps": steps(rules.p("long_khi/hoa_rong_thoi_gian", 2.0)),
		"dragon_speed": rules.p("long_khi/hoa_rong_toc", 170.0),
		"dragon_invuln_steps": steps(rules.p("long_khi/bat_tu_sau_hoa_rong", 1.0)),
		"dragon_land_clear": rules.p("long_khi/dap_cach_trum", 48.0),
		# Chỗ đáp an toàn mọi phòng (M2, chơi thử M1 lượt 4): cách quái, cách đầu trùm, ô thoáng, bất tử thêm sau khi đáp.
		"dragon_land_clear_enemy": rules.p("long_khi/dap_cach_quai", 40.0),
		"dragon_land_clear_head": rules.p("long_khi/dap_cach_dau_trum", 96.0),
		# Dư cho đầu trùm đi tiếp trong chính bước đáp (_tick_enemies sau player.tick; nhanh nhất 900 px/s ÷ 60 = 15 px): luật cứng ≥ 96 px đo SAU bước.
		"dragon_land_clear_head_margin": rules.p("long_khi/dap_cach_dau_du", 16.0),
		"dragon_land_open": int(rules.p("long_khi/dap_o_thoang", 16.0)),
		# Hốc / góc phòng (story 001 chơi thử B: đáp (56, 40), (40, 56), (40, 360) ở phòng trùm phụ): ô bị chặn ở ≥ 2 phía trong 48 px là góc.
		"dragon_land_pocket": rules.p("long_khi/dap_goc_ban_kinh", 48.0),
		"dragon_land_pocket_sides": int(rules.p("long_khi/dap_goc_so_phia", 2.0)),
		"dragon_land_invuln_steps": steps(rules.p("long_khi/bat_tu_sau_dap", 0.5)),
		# Hóa Rồng đầy đủ (02 §3) — LongKhi đọc; kỹ năng/meta sửa được (Hơi Rồng, Rồng Lâu: dragon_steps).
		"dragon_segments": int(rules.p("long_khi/hoa_rong_so_dot", 4.0)),
		"dragon_gap": rules.p("long_khi/hoa_rong_khoang_dot", 10.0),
		"dragon_radius": rules.p("long_khi/hoa_rong_ban_kinh", 14.0),
		"dragon_coef": rules.p("long_khi/hoa_rong_he_so", 1.5),
		"dragon_tick_steps": maxi(1, steps(rules.p("long_khi/hoa_rong_nhip", 0.25))),
		"dragon_wave_radius": rules.p("long_khi/song_ban_kinh", 64.0),
		"dragon_wave_radius_boss": rules.p("long_khi/song_ban_kinh_trum", 120.0),
		"dragon_wave_knockback": rules.p("long_khi/song_day_lui", 24.0),
		"dragon_wave_coef": rules.p("long_khi/song_he_so", 4.0),
		"dragon_clear_radius": rules.p("long_khi/xoa_dan_ban_kinh", 16.0),
		"dragon_retarget": rules.p("long_khi/tu_lai_nhip", 0.3),
		# Story 007: giây cuối của rồng tự lái thì lao về trùm (LongKhi.final_rush_boss) — Cú Đáp Rồng tới được trùm.
		"dragon_final_rush": rules.p("long_khi/lao_cuoi_trum", 0.5),
		"dragon_cluster_radius": rules.p("long_khi/tu_lai_cum", 48.0),
		"dragon_auto_radius": rules.p("long_khi/tu_dong_ban_kinh", 96.0),
		"dragon_auto_count": int(rules.p("long_khi/tu_dong_so_quai", 3.0)),
		# Cảm giác đánh (02 §12) + kinh tế trong lượt (04 §2.1).
		"knockback": rules.p("day_lui", 3.0),
		"shell_pct": 0.0,
		# Mặt Trống (MetaEffects): Trảm Tinh, Ngũ Hành (Song Kỹ — luồng C đọc), Rùa Che, Long Huyết.
		"boss_dmg_pct": 0.0,
		"twin_mult": 1.0,
		"first_hit_reduce": 0.0,
		"low_hp_ratio": 0.0,
		"low_hp_atk_pct": 0.0,
		"low_hp_move_pct": 0.0,
	}
	# Rìu Xéo (02 §6): `dan.loai = "riu"` → bay ra `dan.tam` px rồi về tay (World._steer_axes); cấp 3 tầm +`cap3.tam_them`, cấp 5 nảy sang
	# quái khác trong `cap5.nay_ban_kinh` px. Chỉ có khóa `axe_*` khi cầm Rìu (vũ khí khác không đổi gì).
	if str(dan.get("loai", "")) == "riu":
		var lv := state.weapon_level()
		var c3: Dictionary = w.get("cap3", {}) if w.get("cap3") is Dictionary else {}
		var c5: Dictionary = w.get("cap5", {}) if w.get("cap5") is Dictionary else {}
		s["axe_range"] = float(dan.get("tam", 96)) + (float(c3.get("tam_them", 0)) if lv >= 3 else 0.0)
		s["axe_hop"] = float(c5.get("nay_ban_kinh", 0)) if lv >= 5 else 0.0
		s["axe_range_per_bounce_stack"] = float(w.get("nay_tuong_tam_moi_chong", 16))
		s["axe_pierce_bonus"] = float(w.get("xuyen_giap_them_st", 0.15))
		s["axe_catch"] = float(dan.get("ban_kinh_bat", 8))
		s["axe_life"] = float(dan.get("song_toi_da", 6.0))
		s["bullet_pierce"] = 0
	# Long Châu (02 §6): `dan.loai = "long_chau"` → cầu nước tự tìm mục tiêu (World._steer_pearls, quay tối đa `dan.quay` °/s), trúng thì
	# Chậm `dan.cham` (cấp 3: `cap3.cham`) trong `dan.cham_giay` s; cấp 5 nảy sang `cap5.nay` mục tiêu nữa (mỗi lần ×`cap5.nay_he_so`,
	# trong `cap5.nay_ban_kinh` px). Chỉ có khóa `pearl_*` khi cầm Long Châu.
	if str(dan.get("loai", "")) == "long_chau":
		var lvp := state.weapon_level()
		var p3: Dictionary = w.get("cap3", {}) if w.get("cap3") is Dictionary else {}
		var p5: Dictionary = w.get("cap5", {}) if w.get("cap5") is Dictionary else {}
		s["pearl_turn"] = deg_to_rad(float(dan.get("quay", 180)))
		s["pearl_slow"] = float(p3.get("cham", dan.get("cham", 0.15))) if lvp >= 3 else float(dan.get("cham", 0.15))
		s["pearl_slow_s"] = float(dan.get("cham_giay", 1.0))
		s["pearl_hops"] = int(p5.get("nay", 0)) if lvp >= 5 else 0
		s["pearl_hop_k"] = float(p5.get("nay_he_so", 0.8))
		s["pearl_seek"] = float(dan.get("tam_tim", 160))
		s["pearl_hop_r"] = float(p5.get("nay_ban_kinh", 96))
		s["pearl_life"] = float(dan.get("song_toi_da", 4.0))
		s["pearl_pierce_bonus"] = float(w.get("xuyen_giap_them_st", 0.15))
		s["bullet_pierce"] = 0
	if player.is_au_co():
		LongKhi.apply_tien_stats(self, s)   # 1.1: Tiên Khí + Áo Lông Tiên + Lông Vũ (trước Mặt Trống / kỹ năng — chúng sửa được)
	MetaEffects.modify_stats(self, s)
	if skill_effects != null and skill_effects.has_method("modify_stats"):
		skill_effects.call("modify_stats", self, s)
	player.stats = s


# =====================================================================================================
# Phòng
# =====================================================================================================

## Vào phòng `state.room_index`: chụp trạng thái đầu phòng (để lưu) rồi dựng phòng.
## `next_step` = bước mô phỏng sẽ chạy tiếp theo (bản lưu nạp lại bắt đầu từ đây).
func _enter_room(next_step: int) -> void:
	state.hp = player.hp
	state.hp_max = player.hp_max
	state.long_khi = player.long_khi
	state.shots_fired = player.shots_fired
	state.skills = skills.to_dict()
	state.rng_state = rng.get_state()
	state.step_index = next_step
	state.awaiting_revive = false
	room_snapshot = state.to_dict()
	room_serial += 1
	_build_room()


func _build_room() -> void:
	if player.state == Player.State.DRAGON:
		LongKhi.end_ultimate(self, player, false)
	enemies.clear()
	player_bullets.clear()
	player_bullets.next_id = 1
	enemy_bullets.clear()
	enemy_bullets.next_id = 1
	telegraphs.clear()
	pickups.clear()
	pickups.next_id = 1
	boss_uid = 0
	attack_ids = PackedStringArray([""])
	_kind_by_uid.clear()
	_next_uid = 1
	_next_telegraph_uid = 1
	_pending_room_build = false
	_pending_start_bonus = false
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null
	room = RoomRunner.new()
	room.enter(self)
	if skill_effects != null and skill_effects.has_method("on_room_start"):
		skill_effects.call("on_room_start", self)


func _exit_room() -> void:
	if is_slice_end_room():
		# Hết lát cắt (chơi thử M1 lượt 3, C2): KHÔNG dựng phòng kế (nền Kết quả là phòng vừa xong), không hồi máu giữa phòng.
		_end_run(RESULT_SLICE)
		return
	push_event(Events.ROOM_EXITED, {"room": state.room_index})
	if state.room_index == 0:
		# Hết phòng 0 (02 §14): kỹ năng mang sang, Long Khí đặt lại (0 + Rồng Thức), máu đầy khi vào phòng 1.
		state.tutorial_done = true
		player.long_khi = MetaEffects.start_long_khi(rules, state)
		player.hp = player.hp_max
	state.room_index += 1
	if state.room_index > int(rules.b("so_phong", 20.0)):
		state.room_index -= 1
		_end_run("thang")
		return
	_enter_room(step_index)


## Thắng lượt ngay (RoomRunner gọi sau khi hạ trùm chương) — hoặc hết lát cắt nếu đây là phòng cuối của lát cắt (`het_lat_cat`).
func win_run() -> void:
	if phase != Phase.OVER:
		_end_run(RESULT_SLICE if is_slice_end_room() else "thang")


## Phòng hiện tại là phòng cuối của lát cắt (`state.slice_end_room()`, M1 = 10; < `so_phong`): sạch phòng / hạ trùm phụ ở đây là hết
## lượt với kết quả `het_lat_cat` — không thẻ, không hồi máu trùm phụ, không mở cửa, không dựng phòng kế (RoomRunner, `_exit_room`).
func is_slice_end_room() -> bool:
	var n := state.slice_end_room()
	return n > 0 and n < int(rules.b("so_phong", 20.0)) and state.room_index >= n


func _end_run(p_result: String) -> void:
	phase = Phase.OVER
	result = p_result
	awaiting_kind = ""
	awaiting_options = null
	push_event(Events.RUN_ENDED, {"result": p_result, "room": state.room_index})


# =====================================================================================================
# Bước mô phỏng
# =====================================================================================================

func is_awaiting() -> bool:
	return phase == Phase.AWAITING_DECISION


func is_over() -> bool:
	return phase == Phase.OVER


## Chưa dựng phòng (lưới trống): lượt nạp từ bản lưu lúc chờ hồi sinh (view vẽ "nước dâng") hoặc đầu lượt đang chọn Hành Trang.
func is_room_pending() -> bool:
	return _pending_room_build or _pending_start_bonus


## Sự kiện đã sinh trong bước này (chưa trả ra) — chỉ đọc (Tutorial, kỹ năng muốn biết chuyện vừa xảy ra trong bước).
func pending_events() -> Array[Dictionary]:
	return _events


## Đẩy người chơi một đoạn có va tường (Ngư Tinh há miệng hút 30 / 40 px/s — AI trùm gọi mỗi bước với `motion` = v × DT).
## Không tác dụng khi đang Hóa Rồng / đã chết.
func pull_player(motion: Vector2) -> void:
	if player.state == Player.State.DRAGON or player.state == Player.State.DEAD or motion == Vector2.ZERO:
		return
	player.pos = grid.move_circle(player.pos, motion, float(player.stats.get("hb_wall", 5.0)), false)


## Trùm / trùm phụ đang ở phòng (còn trong mảng quái), null nếu không có.
func get_boss() -> Enemy:
	return find_enemy(boss_uid) if boss_uid != 0 else null


func has_relic(id: String) -> bool:
	return state.relics.has(id)


## Nhận Thần khí (Miếu, cờ kiểm thử). Không chồng: đã có thì false.
func gain_relic(id: String) -> bool:
	if id == "" or state.relics.has(id):
		return false
	state.relics.append(id)
	push_event(Events.RELIC_GAINED, {"id": id})
	if skill_effects != null and skill_effects.has_method("on_relic"):
		skill_effects.call("on_relic", self, id)
	_recompute_stats()
	return true


## Tiến 1 bước. Đang chờ quyết định hoặc đã hết lượt thì không làm gì (chỉ trả sự kiện còn đọng).
func step(f: InputFrame) -> Array[Dictionary]:
	if phase != Phase.PLAYING:
		return _flush()
	player.tick(self, f)
	_tick_enemies()
	_separate_enemies()
	_tick_telegraphs()
	if player.stats.has("axe_range"):
		_steer_axes()
	elif player.stats.has("pearl_turn"):
		_steer_pearls()
	if player.is_au_co():
		LongKhi.steer_feathers(self)   # 1.1: lông tự tìm (Lông Vũ / Áo Lông Tiên)
	player_bullets.advance(DT)
	enemy_bullets.advance(DT)
	_collide_player_bullets()
	_collide_enemy_bullets()
	_contact_damage()
	_spikes()
	props.tick(self)
	_remove_dead()
	_tick_pickups()
	if skill_effects != null and skill_effects.has_method("tick"):
		skill_effects.call("tick", self)
	var exit := false
	if phase == Phase.PLAYING:
		exit = room.tick(self)
	step_index += 1
	if exit and phase == Phase.PLAYING:
		_exit_room()
	return _flush()


func push_event(type: String, fields: Dictionary = {}) -> void:
	_events.append(Events.make(type, fields))
	if type == Events.ROOM_CLEARED and player != null and player.is_thanh_giong():
		player.lon_bong(self, str(fields.get("room_type", "")))   # 1.2 Lớn Bổng (RoomRunner không đổi — móc ở sự kiện sạch phòng)


## Lấy (và xóa) sự kiện đang đọng — sinh bởi start/restore/apply_decision ngoài step().
func take_events() -> Array[Dictionary]:
	return _flush()


func _flush() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


func alloc_uid() -> int:
	var u := _next_uid
	_next_uid += 1
	return u


func add_enemy(e: Enemy) -> void:
	enemies.append(e)
	_kind_by_uid[e.uid] = e.kind
	for a in e.ai:
		a.setup(e, self)
	push_event(Events.ENEMY_SPAWN_STARTED, {"uid": e.uid, "kind": e.kind, "pos": e.pos, "elite": e.elite, "boss": e.boss})


## AI quái: quái đang hiện chỉ đếm lùi; Choáng thì bỏ AI; trạng thái (Status) và bất tử đếm trước AI; chuỗi đốt kéo theo pos sau AI.
func _tick_enemies() -> void:
	var n := enemies.size()  # quái AI thêm trong bước này bắt đầu từ bước sau
	for i in n:
		var e := enemies[i]
		if not e.alive:
			continue
		if e.hit_flash_steps > 0:
			e.hit_flash_steps -= 1
		if e.spawn_steps > 0:
			e.spawn_steps -= 1
			if e.spawn_steps == 0:
				push_event(Events.ENEMY_SPAWNED, {"uid": e.uid})
			continue
		if e.invuln_steps > 0:
			e.invuln_steps -= 1
		if props.slow_terrain:
			e.terrain_mult = props.enemy_speed_mult(grid, e)
		var stunned := e.stun_steps > 0
		Status.tick(self, e)
		if not e.alive:
			continue
		if stunned:
			e.anim = "stun"
			e.vel = Vector2.ZERO
			e.contact_attack = "cham"   # đứng choáng thì chạm thân chỉ là "chạm" (Cá Kiếm choáng giữa húc — giao-viec B → A.2)
		else:
			for a in e.ai:
				a.tick(e, self)
		if e.first_attack_steps > 0:
			e.first_attack_steps -= 1   # sau AI: trễ N bước = đúng N bước hồi đứng yên (Enemy.tempo_mult)
		if e.chain != null and e.chain.auto_follow:
			e.chain.move_head(e.pos)


## Quái đẩy nhau nhẹ (tách tâm), không qua tường. Trùm và quái ghép mảnh không bị đẩy.
func _separate_enemies() -> void:
	var n := enemies.size()
	# Cờ "được đẩy" của từng quái tính một lần (vòng dưới chỉ đổi `pos` — không đổi alive / spawn_steps / boss / chain).
	var movable := PackedByteArray()
	movable.resize(n)
	for i in n:
		var e := enemies[i]
		movable[i] = 1 if e.is_active() and not e.boss and e.chain == null else 0
	for i in n:
		if movable[i] == 0:
			continue
		var a := enemies[i]
		for j in range(i + 1, n):
			if movable[j] == 0:
				continue
			var b := enemies[j]
			if a.flying != b.flying:
				continue
			var d := b.pos - a.pos
			var min_d := a.radius + b.radius
			var dist2 := d.length_squared()
			if dist2 >= min_d * min_d:
				continue
			var dist := sqrt(dist2)
			var dirv := d / dist if dist > 0.0001 else Vector2.RIGHT
			var push := (min_d - dist) * 0.25
			a.pos = grid.move_circle(a.pos, -dirv * push, a.radius, a.flying)
			b.pos = grid.move_circle(b.pos, dirv * push, b.radius, b.flying)


func _tick_telegraphs() -> void:
	var keep: Array[Telegraph] = []
	for t in telegraphs:
		t.time_left -= DT
		if t.time_left <= 0.0:
			continue
		if t.owner_uid != 0:
			var o := find_enemy(t.owner_uid)
			if o == null or not o.alive:
				continue
		keep.append(t)
	telegraphs = keep


func _remove_dead() -> void:
	var any_dead := false
	for e in enemies:
		if not e.alive:
			any_dead = true
			break
	if not any_dead:
		return
	var keep: Array[Enemy] = []
	for e in enemies:
		if e.alive:
			keep.append(e)
	enemies = keep


# =====================================================================================================
# Đánh
# =====================================================================================================

func has_live_enemies() -> bool:
	for e in enemies:
		if e.alive:
			return true
	return false


## Số quái còn sống (kể cả đang hiện). include_minions=false: không tính quái phụ (trần 12, 02 §5.7).
func alive_enemy_count(include_minions: bool) -> int:
	var n := 0
	for e in enemies:
		if e.alive and (include_minions or not e.minion):
			n += 1
	return n


func find_enemy(uid: int) -> Enemy:
	for e in enemies:
		if e.uid == uid:
			return e
	return null


## Mục tiêu tự ngắm (02 §2.2): quái gần nhất có đường bắn thẳng; không có thì quái gần nhất. Không tính quái đang hiện / đang ẩn.
## Trùm ghép mảnh là một mục tiêu, điểm ngắm theo `Enemy.aim_point_from` (mảnh chính có đường bắn → đốt gần nhất có đường bắn → mảnh chính).
func select_target(from: Vector2) -> Enemy:
	var best_los: Enemy = null
	var best_los_d := INF
	var best_any: Enemy = null
	var best_any_d := INF
	for e in enemies:
		if not e.is_targetable():
			continue
		var ap := e.aim_point_from(grid, from)
		var d := from.distance_squared_to(ap)
		if d < best_any_d:
			best_any_d = d
			best_any = e
		if d < best_los_d and grid.line_of_sight(from, ap):
			best_los_d = d
			best_los = e
	return best_los if best_los != null else best_any


## Mục tiêu tự ngắm của người chơi: một quái hoặc một ô vật thể (vò, vò dầu, sò mở). `point` = điểm ngắm.
class Aim:
	var enemy: Enemy = null
	var cell: Vector2i = Vector2i(-1, -1)
	var point: Vector2 = Vector2.ZERO

	func is_prop() -> bool:
		return cell.x >= 0


## Tự ngắm có vật thể (02 §2.2 + THIET_KE_MAN §3.4), theo thứ tự:
## 1. **Vò dầu rái** được chọn trước quái khi ≥ `tu_ngam.vo_dau_so_quai` (1) quái đã hiện xong (không trùm) chạm vòng nổ (28 px),
##    người chơi cách vò > `tu_ngam.vo_dau_cach_nguoi_choi` (40 px) và có đường bắn (vò gần nhất thắng). **Giữ mục tiêu**: vò dầu vừa bị
##    chính người chơi bắn dở (`player.target_cell`, còn < 2 đòn) thắng mọi vò khác khi vẫn đủ điều kiện → bắn đủ 2 đòn tới khi vỡ,
##    không bỏ dở vò còn 1 máu vì chọn lại mục tiêu sau mỗi đòn (báo cáo bot 19/10 §3 lỗi 3). Vò bắn dở đếm quái trong vòng nổ
##    **+ `tu_ngam.vo_dau_giu_them` (16 px)**: 2 đòn cách nhau ≈ 1 s, quái kịp bước ra mép vòng — trước đây vò bị bỏ dở còn 1 máu, chơi tay
##    25 s cạnh vò mà 0 lần nổ (chơi thử 19/10 T6). Ngòi 0,6 s + vòng đỏ vẫn đúng 28 px.
## 1b. Chương 2: **cửa cống** còn nguyên trong `tu_ngam.cong_cach` (48 px) có đường bắn (người chơi đứng sát cống để mở nước).
## 2. Quái gần nhất có đường bắn (như `select_target`).
## 3. Không quái nào có đường bắn (phòng còn quái): vật gần nhất trong `tu_ngam.vat_the_tam` (120 px) có đường bắn — vò, sò đang mở, vò dầu
##    (vò dầu chỉ khi người chơi ngoài 40 px, để khỏi tự nổ mình — A đặt).
## 4. Quái gần nhất (không có đường bắn). Không có gì → null.
func select_aim(from: Vector2) -> Aim:
	var g := grid
	var jar_n := maxi(1, int(rules.prop("tu_ngam/vo_dau_so_quai", 1.0)))
	var jar_safe := rules.prop("tu_ngam/vo_dau_cach_nguoi_choi", 40.0)
	var jar_r := props.oil_radius
	var jar_hold := rules.prop("tu_ngam/vo_dau_giu_them", 16.0)
	var best_jar := Vector2i(-1, -1)
	var best_jar_d := INF
	for c in g.prop_cells:
		if g.tile(c) != Grid.OIL_JAR or not props.is_aim_target(g, c):
			continue
		var at := Grid.cell_center(c)
		var dj := from.distance_squared_to(at)
		if dj <= jar_safe * jar_safe:
			continue
		var count_r := jar_r
		if c == player.target_cell and props.hp[c.y * Grid.W + c.x] < props.oil_hp:
			dj = -1.0   # vò đang bắn dở: giữ mục tiêu
			count_r = jar_r + jar_hold   # quái vừa bước ra mép vòng nổ vẫn tính → bắn nốt đòn 2 (chơi thử 19/10 T6)
		if dj >= best_jar_d:
			continue
		var n := 0
		for e in enemies:
			if e.is_targetable() and not e.boss and e.overlap(at, count_r) >= 0:
				n += 1
		if n >= jar_n and g.line_of_sight(from, at, true):
			best_jar = c
			best_jar_d = dj
	if best_jar.x >= 0:
		return _aim_cell(best_jar)
	# 1b. Cửa cống `=` (chương 2): đứng sát cống (≤ `tu_ngam.cong_cach` 48 px, có đường bắn) = muốn mở cống → bắn cống trước quái.
	if props.ext_on:
		var gate_r := rules.prop("tu_ngam/cong_cach", 48.0)
		var best_gate := Vector2i(-1, -1)
		var best_gate_d := gate_r * gate_r
		for c in g.prop_cells:
			if g.tile(c) != Grid.SLUICE or not props.is_aim_target(g, c):
				continue
			var dg := from.distance_squared_to(Grid.cell_center(c))
			if dg <= best_gate_d and g.line_of_sight(from, Grid.cell_center(c), true):
				best_gate_d = dg
				best_gate = c
		if best_gate.x >= 0:
			return _aim_cell(best_gate)
	var best_los: Enemy = null
	var best_los_d := INF
	var best_any: Enemy = null
	var best_any_d := INF
	for e in enemies:
		if not e.is_targetable():
			continue
		var ap := e.aim_point_from(g, from)
		var d := from.distance_squared_to(ap)
		if d < best_any_d:
			best_any_d = d
			best_any = e
		if d < best_los_d and g.line_of_sight(from, ap):
			best_los_d = d
			best_los = e
	if best_los != null:
		return _aim_enemy(best_los, from)
	if has_live_enemies() and not g.prop_cells.is_empty():
		var reach := rules.prop("tu_ngam/vat_the_tam", 120.0)
		var best := Vector2i(-1, -1)
		var best_d := reach * reach
		for c in g.prop_cells:
			if not props.is_aim_target(g, c):
				continue
			var at := Grid.cell_center(c)
			var d := from.distance_squared_to(at)
			if d > best_d:
				continue
			if g.tile(c) == Grid.OIL_JAR and d <= jar_safe * jar_safe:
				continue
			if g.line_of_sight(from, at, true):
				best_d = d
				best = c
		if best.x >= 0:
			return _aim_cell(best)
	if best_any != null:
		return _aim_enemy(best_any, from)
	return null


func _aim_enemy(e: Enemy, from: Vector2) -> Aim:
	var a := Aim.new()
	a.enemy = e
	a.point = e.aim_point_from(grid, from)
	return a


func _aim_cell(c: Vector2i) -> Aim:
	var a := Aim.new()
	a.cell = c
	a.point = Grid.cell_center(c)
	return a


## Bắn một đòn chính về mục tiêu đang ra tay (Player gọi khi hết 0,10 s ra tay). Mục tiêu chết (vật vỡ) trong lúc ra tay thì
## chọn lại; không còn gì chọn được thì **hủy đòn** (không bắn vào khoảng trống, không tính đòn) và trả false.
func fire_player_volley() -> bool:
	var point := Vector2.INF
	if player.target_cell.x >= 0:
		if props.is_aim_target(grid, player.target_cell):
			point = Grid.cell_center(player.target_cell)
	else:
		var t := find_enemy(player.target_uid)
		if t != null and t.is_targetable():
			point = t.aim_point_from(grid, player.pos)
	if not point.is_finite():
		var a := select_aim(player.pos)
		if a != null:
			point = a.point
			player.target_uid = a.enemy.uid if a.enemy != null else 0
			player.target_cell = a.cell
	if not point.is_finite():
		push_event(Events.ATTACK_CANCELLED, {"reason": "no_target"})
		return false
	var dir := player.facing
	var d := point - player.pos
	if d.length_squared() > 0.0001:
		dir = d.normalized()
	player.facing = dir
	var volley: Array[Dictionary] = [{"dir": dir, "k": 1.0, "offset": Vector2.ZERO}]
	if skill_effects != null and skill_effects.has_method("on_fire"):
		skill_effects.call("on_fire", self, volley)
	var s := player.stats
	var spd: float = s["bullet_speed"]
	var n := 0
	for shot in volley:
		var sdir: Vector2 = shot["dir"]
		var off: Vector2 = shot.get("offset", Vector2.ZERO)
		var k: float = shot.get("k", 1.0)
		var i := player_bullets.spawn(player.pos + off, sdir * float(shot.get("speed", spd)), float(shot.get("radius", s["bullet_radius"])),
			float(s["w_dmg"]) * k, int(shot.get("kind", s["bullet_kind"])), int(shot.get("pierce", s["bullet_pierce"])), int(shot.get("flags", 0)))
		if i >= 0:
			n += 1
			_apply_shot_extras(player_bullets, i, shot)
			if s.has("axe_range"):
				_make_axe(player_bullets, i)
			elif s.has("pearl_turn"):
				_make_pearl(player_bullets, i)
	push_event(Events.ATTACK_FIRED, {"count": n, "dir": dir})
	if n > 0:
		push_event(Events.BULLET_SPAWNED, {"side": "player", "count": n})
	return true


## Khóa tùy chọn của một tia (SkillEffects.on_fire): `speed`, `radius`, `kind`, `pierce`, `flags`, `bounce` (số lần nảy tường),
## `bounce_k` (×0,9 mỗi lần nảy), `pierce_k` (× mỗi lần xuyên, Xuyên Giáp 0,7), `pierce_min` (sàn so với lúc bắn, 0,4).
func _apply_shot_extras(bm: BulletManager, i: int, shot: Dictionary) -> void:
	var nb := int(shot.get("bounce", 0))
	if nb > 0:
		bm.bounces[i] = nb
		bm.flags[i] = bm.flags[i] | BulletManager.F_BOUNCE
	bm.bounce_k[i] = float(shot.get("bounce_k", 1.0))
	bm.pierce_k[i] = float(shot.get("pierce_k", 1.0))
	bm.pierce_min[i] = float(shot.get("pierce_min", 0.0))


# ------------------------------------------------------------------ Rìu Xéo (02 §6, §14; 07 §8)

## Còn được ra đòn vũ khí không: Rìu Xéo chỉ một loạt bay cùng lúc — ném lại khi **mọi rìu đã về tay** (và hồi xong, Player kiểm).
## Vũ khí khác: luôn true.
func can_fire_weapon() -> bool:
	if not player.stats.has("axe_range"):
		return true
	return axes_in_flight() == 0


## Số rìu đang bay.
func axes_in_flight() -> int:
	var pb := player_bullets
	var n := 0
	for i in pb.count:
		if (pb.flags[i] & BulletManager.F_AXE) != 0:
			n += 1
	return n


## Tầm bay ra của rìu (px): `axe_range` (cấp 3 đã cộng) + Nảy Tường đổi thành +16 px mỗi chồng (02 §6).
func axe_range() -> float:
	var s := player.stats
	return float(s.get("axe_range", 96.0)) + float(skills.count("thuy_nay_tuong")) * float(s.get("axe_range_per_bounce_stack", 16.0))


## Đổi viên vừa bắn thành rìu: bỏ xuyên / nảy của kỹ năng (rìu xuyên mọi quái theo luật riêng); Xuyên Giáp đổi thành +15% sát thương.
func _make_axe(pb: BulletManager, i: int) -> void:
	var fl := pb.flags[i] | BulletManager.F_AXE
	fl &= ~(BulletManager.F_BOUNCE | BulletManager.F_AXE_BACK | BulletManager.F_AXE_HOP | BulletManager.F_AXE_HOPPED)
	pb.flags[i] = fl
	pb.pierce[i] = 0
	pb.bounces[i] = 0
	pb.bounce_k[i] = 1.0
	pb.pierce_k[i] = 1.0
	pb.pierce_min[i] = 0.0
	pb.owner[i] = 0
	if skills.count("kim_xuyen_giap") > 0:
		pb.damage[i] *= 1.0 + float(player.stats.get("axe_pierce_bonus", 0.15))
	pb.base_damage[i] = pb.damage[i]


## Rìu quay đầu (hết tầm / chạm tường): sang lượt về, tập trúng mới (mỗi quái thêm tối đa 1 lần). Cấp 5: thử nảy sang quái khác trước.
func _axe_turn(pb: BulletManager, i: int) -> void:
	var fl := pb.flags[i]
	var hop_r := float(player.stats.get("axe_hop", 0.0))
	var out_hits := pb.hit_lists[i]
	pb.hit_lists[i] = PackedInt32Array()
	fl |= BulletManager.F_AXE_BACK
	if hop_r > 0.0 and (fl & BulletManager.F_AXE_HOPPED) == 0:
		var best: Enemy = null
		var best_d := hop_r
		for e in enemies:
			if not e.is_targetable() or out_hits.has(e.uid):
				continue
			var d := e.aim_point().distance_to(pb.pos[i])
			if d <= best_d:
				best_d = d
				best = e
		if best != null:
			fl |= BulletManager.F_AXE_HOP | BulletManager.F_AXE_HOPPED
			pb.owner[i] = best.uid
			pb.age[i] = 0.0
	pb.flags[i] = fl


## Mỗi bước trước khi đạn đi: rìu bay ra hết tầm thì quay đầu; đang nảy thì lái tới quái đích; đang về thì lái về tay, tới tay thì mất.
func _steer_axes() -> void:
	var pb := player_bullets
	var range_px := axe_range()
	var catch_r := float(player.stats.get("axe_catch", 8.0))
	var life := float(player.stats.get("axe_life", 6.0))
	var i := pb.count - 1
	while i >= 0:
		var fl := pb.flags[i]
		if (fl & BulletManager.F_AXE) == 0:
			i -= 1
			continue
		var spd := pb.vel[i].length()
		if (fl & BulletManager.F_AXE_BACK) == 0:
			if pb.age[i] * spd >= range_px:
				_axe_turn(pb, i)
				fl = pb.flags[i]
			else:
				i -= 1
				continue
		if (fl & BulletManager.F_AXE_HOP) != 0:
			var t := find_enemy(pb.owner[i])
			if t == null or not t.is_targetable() or pb.has_hit(i, t.uid) or pb.age[i] * spd > 3.0 * float(player.stats.get("axe_hop", 48.0)):
				fl &= ~BulletManager.F_AXE_HOP
				pb.flags[i] = fl
			else:
				var dt := t.aim_point() - pb.pos[i]
				if dt.length_squared() > 0.0001:
					pb.vel[i] = dt.normalized() * spd
				i -= 1
				continue
		var to := player.pos - pb.pos[i]
		if to.length() <= maxf(catch_r, spd * DT) or pb.age[i] > life:
			pb.remove_at(i)
		elif to.length_squared() > 0.0001:
			pb.vel[i] = to.normalized() * spd
		i -= 1


# ------------------------------------------------------------------ Long Châu (02 §6; 07 §8 "đạn lái")

## Đổi viên vừa bắn thành ngọc Long Châu: cờ F_HOMING (khiên Yêu Binh không chặn; view vẽ tờ dan/long_chau.png), mục tiêu lái = quái
## đang ngắm (`owner`); bỏ nảy tường / xuyên của kỹ năng; cấp 5 = `pierce` lượt nảy với ×`pearl_hop_k` mỗi lần; Xuyên Giáp đổi thành +15%.
func _make_pearl(pb: BulletManager, i: int) -> void:
	var fl := (pb.flags[i] | BulletManager.F_HOMING) & ~BulletManager.F_BOUNCE
	pb.flags[i] = fl
	pb.bounces[i] = 0
	pb.bounce_k[i] = 1.0
	pb.pierce[i] = int(player.stats.get("pearl_hops", 0))
	pb.pierce_k[i] = float(player.stats.get("pearl_hop_k", 0.8))
	pb.pierce_min[i] = 0.0
	pb.owner[i] = player.target_uid if player.target_cell.x < 0 else 0
	if skills.count("kim_xuyen_giap") > 0:
		pb.damage[i] *= 1.0 + float(player.stats.get("pearl_pierce_bonus", 0.15))
	pb.base_damage[i] = pb.damage[i]


## Mỗi bước trước khi đạn đi: ngọc lái về mục tiêu (`owner`; mất / đã trúng → quái gần nhất chưa trúng trong `pearl_seek` px, sau lần nảy
## đầu trong `pearl_hop_r` px), quay tối đa `pearl_turn` rad/s; không có mục tiêu thì bay thẳng; sống quá `pearl_life` s thì tan.
func _steer_pearls() -> void:
	var pb := player_bullets
	var turn := float(player.stats.get("pearl_turn", PI)) * DT
	var life := float(player.stats.get("pearl_life", 4.0))
	var i := pb.count - 1
	while i >= 0:
		if (pb.flags[i] & BulletManager.F_HOMING) == 0:
			i -= 1
			continue
		if pb.age[i] > life:
			pb.remove_at(i)
			i -= 1
			continue
		var t := find_enemy(pb.owner[i])
		if t == null or not t.is_targetable() or pb.has_hit(i, t.uid):
			t = _pearl_target(pb, i)
			pb.owner[i] = t.uid if t != null else 0
		if t != null:
			var v := pb.vel[i]
			var want := t.aim_point_from(grid, pb.pos[i]) - pb.pos[i]
			if want.length_squared() > 0.0001 and v.length_squared() > 0.0001:
				# Mục tiêu nằm trong vòng quay tối thiểu (v / ω ≈ 51 px) thì ngọc quay ×3 — không bay vòng quanh mục tiêu mãi.
				var lim := turn * (3.0 if want.length() < v.length() * DT / maxf(turn, 0.0001) * 1.2 else 1.0)
				var ang := clampf(v.angle_to(want), -lim, lim)
				pb.vel[i] = v.rotated(ang)
		i -= 1


func _pearl_target(pb: BulletManager, i: int) -> Enemy:
	var r := float(player.stats.get("pearl_hop_r", 96.0)) if pb.hit_lists[i].size() > 0 else float(player.stats.get("pearl_seek", 160.0))
	var best: Enemy = null
	var best_d := r
	for e in enemies:
		if not e.is_targetable() or pb.has_hit(i, e.uid):
			continue
		var d := e.aim_point().distance_to(pb.pos[i])
		if d <= best_d and grid.line_of_sight(pb.pos[i], e.aim_point()):
			best_d = d
			best = e
	return best


## Bắn thêm đạn ta ngoài đòn chính (Liên Xạ, mảnh Giáp Đồng...): mỗi phần tử như `volley` của on_fire, thêm `pos` (gốc,
## mặc định vị trí người chơi). Không gọi on_fire, không tính `shots_fired`. Trả số viên đã bắn.
func fire_extra_bullets(shots: Array[Dictionary]) -> int:
	var s := player.stats
	var n := 0
	for shot in shots:
		var sdir: Vector2 = shot.get("dir", player.facing)
		var origin: Vector2 = shot.get("pos", player.pos)
		var off: Vector2 = shot.get("offset", Vector2.ZERO)
		var i := player_bullets.spawn(origin + off, sdir * float(shot.get("speed", s["bullet_speed"])),
			float(shot.get("radius", s["bullet_radius"])), float(s["w_dmg"]) * float(shot.get("k", 1.0)),
			int(shot.get("kind", s["bullet_kind"])), int(shot.get("pierce", s["bullet_pierce"])), int(shot.get("flags", 0)))
		if i >= 0:
			n += 1
			_apply_shot_extras(player_bullets, i, shot)
	if n > 0:
		push_event(Events.BULLET_SPAWNED, {"side": "player", "count": n})
	return n


func _collide_player_bullets() -> void:
	var pb := player_bullets
	var i := pb.count - 1
	while i >= 0:
		var p := pb.pos[i]
		var pc := Grid.cell_of(p)
		var is_axe := (pb.flags[i] & BulletManager.F_AXE) != 0
		if is_axe:
			_collide_axe(pb, i, p, pc)
			i -= 1
			continue
		if grid.blocks_bullet(pc):
			if grid.is_prop(pc):
				props.on_bullet(self, pc, "player")
			if pb.bounces[i] > 0:
				_bounce_bullet(pb, i)
				push_event(Events.BULLET_BLOCKED, {"side": "player", "pos": p, "bounced": true, "cell": pc, "tile": grid.tile(pc)})
			else:
				push_event(Events.BULLET_BLOCKED, {"side": "player", "pos": p, "cell": pc, "tile": grid.tile(pc)})
				pb.remove_at(i)
			i -= 1
			continue
		var r := pb.radius[i]
		for e in enemies:
			# Chồng hình trước (= `e.overlap(p, r)` viết thẳng cho quái thường; thuần như is_targetable / has_hit → đổi thứ tự lọc
			# không đổi kết quả): phần lớn cặp đạn–quái bị loại ở phép so khoảng cách rẻ nhất.
			var part := -1
			if e.chain != null:
				part = e.chain.overlap(p, r)
			else:
				var rr := r + e.radius
				part = 0 if p.distance_squared_to(e.pos) <= rr * rr else -1
			if part < 0:
				continue
			if not e.is_targetable() or pb.has_hit(i, e.uid):
				continue
			e.last_hit_part = part
			var blocked := false
			for a in e.ai:
				if a.blocks_bullet(e, self, p, pb.vel[i], pb.flags[i]):
					blocked = true
			if blocked:
				pb.remove_at(i)
				break
			if (pb.flags[i] & BulletManager.F_LONG_VU) != 0:
				damage_enemy_other(e, pb.damage[i], false, LongKhi.SRC_FEATHER, p, part)   # lông Âu Cơ: hệ số × ATK
			else:
				_bullet_hits_enemy(e, pb.damage[i], p, part, pb.vel[i], pb.flags[i])
			pb.add_hit(i, e.uid)
			var pearl := (pb.flags[i] & BulletManager.F_HOMING) != 0
			if pearl and e.alive:
				Status.apply_slow(self, e, float(player.stats.get("pearl_slow", 0.15)), float(player.stats.get("pearl_slow_s", 1.0)))
			if pearl and pb.pierce[i] > 0:
				# Long Châu cấp 5 "nảy sang": đổi hướng ngay về mục tiêu kế (trong pearl_hop_r px); không có thì tan.
				var nxt := _pearl_target(pb, i)
				if nxt == null:
					pb.remove_at(i)
					break
				pb.owner[i] = nxt.uid
				var dv := nxt.aim_point() - pb.pos[i]
				if dv.length_squared() > 0.0001:
					pb.vel[i] = dv.normalized() * pb.vel[i].length()
			if pb.pierce[i] > 0:
				pb.pierce[i] -= 1
				pb.damage[i] = maxf(pb.base_damage[i] * pb.pierce_min[i], pb.damage[i] * pb.pierce_k[i])
			else:
				pb.remove_at(i)
				break
		i -= 1


## Rìu: lượt đi chạm ô chặn đạn (tường, vò…) → vật nhận 1 đòn, rìu lùi về chỗ trước và quay về ngay. Lượt về bay xuyên tường (luôn về tới
## tay, không kẹt sau góc đá). Xuyên mọi quái; mỗi quái một lần mỗi lượt (`hit_lists`); khiên Yêu Binh không chặn (cờ F_AXE).
func _collide_axe(pb: BulletManager, i: int, p: Vector2, pc: Vector2i) -> void:
	var back := (pb.flags[i] & BulletManager.F_AXE_BACK) != 0
	if not back and grid.blocks_bullet(pc):
		if grid.is_prop(pc):
			props.on_bullet(self, pc, "player")
		push_event(Events.BULLET_BLOCKED, {"side": "player", "pos": p, "cell": pc, "tile": grid.tile(pc), "riu": true})
		pb.pos[i] = p - pb.vel[i] * DT
		_axe_turn(pb, i)
		return
	var r := pb.radius[i]
	for e in enemies:
		var part := -1   # chồng hình trước, như `_collide_player_bullets`
		if e.chain != null:
			part = e.chain.overlap(p, r)
		else:
			var rr := r + e.radius
			part = 0 if p.distance_squared_to(e.pos) <= rr * rr else -1
		if part < 0:
			continue
		if not e.is_targetable() or pb.has_hit(i, e.uid):
			continue
		e.last_hit_part = part
		var blocked := false
		for a in e.ai:
			if a.blocks_bullet(e, self, p, pb.vel[i], pb.flags[i]):
				blocked = true
		pb.add_hit(i, e.uid)
		if blocked:
			continue
		_bullet_hits_enemy(e, pb.damage[i], p, part, pb.vel[i], pb.flags[i])


## Đạn ta chạm tường còn lượt nảy: lùi về vị trí trước, lật vận tốc theo trục vừa vào tường (góc: lật cả hai), ×bounce_k.
func _bounce_bullet(pb: BulletManager, i: int) -> void:
	var p := pb.pos[i]
	var v := pb.vel[i]
	var prev := p - v * DT
	var bx := grid.blocks_bullet(Grid.cell_of(Vector2(p.x, prev.y)))
	var by := grid.blocks_bullet(Grid.cell_of(Vector2(prev.x, p.y)))
	if bx:
		v.x = -v.x
	if by:
		v.y = -v.y
	if not bx and not by:
		v = -v
	pb.pos[i] = prev
	pb.vel[i] = v
	pb.bounces[i] -= 1
	pb.damage[i] *= pb.bounce_k[i]
	if pb.bounces[i] <= 0:
		pb.flags[i] = pb.flags[i] & ~BulletManager.F_BOUNCE


## Tia đạn ta trúng quái: ST = ATK × (W×K) × C × M × V. Quái thường bị đẩy lùi `stats.knockback` px theo hướng đạn (trùm 0, 02 §12).
func _bullet_hits_enemy(e: Enemy, wk: float, at: Vector2, part: int = 0, bullet_vel: Vector2 = Vector2.ZERO, bullet_flags: int = 0) -> void:
	var s := player.stats
	var crit := Damage.roll_crit(rng.combat, float(s["crit_chance"]))
	var c := Damage.crit_factor(crit, float(s["crit_mult"]), float(s["crit_bonus"]) + float(s.get("crit_bonus_weapon", 0.0)))
	var v := _target_factor(e, at, part)
	var m := _target_bonus(e, "dan")
	var raw := Damage.weapon_hit_raw(player.attack_value(), 1.0, wk, c, m, v)
	var knock := Vector2.ZERO
	var kb := float(s.get("knockback", 0.0))
	if kb > 0.0 and not e.boss and e.chain == null and e.invuln_steps <= 0 and bullet_vel.length_squared() > 0.0001:
		var old := e.pos
		e.pos = grid.move_circle(e.pos, bullet_vel.normalized() * kb, e.radius, e.flying)
		knock = e.pos - old
	damage_enemy(e, raw, crit, "dan", at, part, knock, bullet_flags)


## Đòn không phải vũ khí (02 §11 bảng): `ATK × hệ_số × C × T × M × V`. `can_crit`: hộ vệ, mũi Mưa Bạc, sóng Trống Đồng... (true);
## Hóa Rồng, Cháy, Độc, vùng (false). T (Cháy/Độc) lấy từ SkillEffects.dot_mult; M từ target_bonus; V theo mảnh + AI.
## `part` = mảnh trúng (Enemy.overlap), -1 = không rõ (V mảnh = 1). Dùng cho kỹ năng (luồng C), Status, LongKhi.
func damage_enemy_other(e: Enemy, coef: float, can_crit: bool, source: String, at: Vector2, part: int = -1) -> Damage.Hit:
	if not e.is_active():
		return null
	var crit := false
	var c := 1.0
	if can_crit:
		var s := player.stats
		crit = Damage.roll_crit(rng.combat, float(s["crit_chance"]))
		c = Damage.crit_factor(crit, float(s["crit_mult"]), float(s["crit_bonus"]))
	var t := 1.0
	if Status.is_dot(source) and skill_effects != null and skill_effects.has_method("dot_mult"):
		t = float(skill_effects.call("dot_mult", self, e, source))
	e.last_hit_part = part
	var v := _target_factor(e, at, part)
	var m := _target_bonus(e, source)
	return damage_enemy(e, Damage.other_hit_raw(player.attack_value(), coef, c, t, m, v), crit, source, at, part)


## V = hệ số mảnh × Π AI.damage_factor (02 §11).
func _target_factor(e: Enemy, at: Vector2, part: int) -> float:
	var v := e.part_factor(part)
	for a in e.ai:
		v *= a.damage_factor(e, self, at)
	return v


## Σ% của M (theo mục tiêu): SkillEffects.target_bonus (Trảm Yêu, Rừng Ngập Mặn, Mặt Trống Trảm Tinh...). Không có móc → 0.
func _target_bonus(e: Enemy, source: String) -> float:
	var m := 0.0
	if e.boss:
		m += float(player.stats.get("boss_dmg_pct", 0.0))   # Trảm Tinh (Mặt Trống) — trùm phụ và trùm
	if skill_effects != null and skill_effects.has_method("target_bonus"):
		m += float(skill_effects.call("target_bonus", self, e, source))
	return m


## Gây sát thương cho quái (mọi nguồn; `raw` đã đủ hệ số). Trả Hit (null nếu quái không nhận: đang hiện, bất tử chuyển pha).
## Trùm: máu qua ngưỡng pha thì dừng ở ngưỡng và đổi pha (bất tử 1,5 s, xóa đạn, PHASE_CHANGED).
## `bullet_flags` = cờ viên đạn ta (BulletManager.flags; 0 nếu không phải đạn) → `Damage.Hit.flags` cho SkillEffects / AI.
func damage_enemy(e: Enemy, raw: float, crit: bool, source: String, at: Vector2, part: int = -1, knock: Vector2 = Vector2.ZERO,
		bullet_flags: int = 0) -> Damage.Hit:
	if not e.is_active() or e.invuln_steps > 0:
		return null
	var hit := Damage.Hit.new()
	hit.raw = raw
	hit.amount = Damage.finalize(raw)
	hit.crit = crit
	hit.source = source
	hit.target_uid = e.uid
	hit.pos = at
	hit.part = part
	hit.flags = bullet_flags
	var hp_before := e.hp
	e.hp -= hit.amount
	if not Status.is_dot(source):
		e.hit_flash_steps = 2
	var crossed := false
	if e.boss and e.alive and e.phase - 1 < e.phase_thresholds.size():
		var th := roundf(e.phase_thresholds[e.phase - 1] * e.hp_max)
		if e.hp <= th:
			e.hp = maxf(1.0, th)
			crossed = true
	if e.hp_floor > 0.0 and e.hp < e.hp_floor:
		e.hp = e.hp_floor   # phòng 0: Cá Kiếm chưa chết khi người chơi chưa né được cú húc (Tutorial)
	# Máu thật sự mất: sau khi kẹp ở ngưỡng pha, không tính phần thừa quá máu còn lại (đo DPS trùm, 02 §13).
	hit.dealt = roundi(maxf(0.0, hp_before - maxf(0.0, e.hp)))
	push_event(Events.ENEMY_HIT, {"uid": e.uid, "amount": hit.amount, "dealt": hit.dealt, "crit": crit, "pos": at, "source": source,
		"part": part, "boss": e.boss, "knockback": knock})
	for a in e.ai:
		a.on_damaged(e, self, hit)
	if skill_effects != null and skill_effects.has_method("on_hit"):
		skill_effects.call("on_hit", self, hit, e)
	if crossed and e.alive:
		change_boss_phase(e)
	if e.hp <= 0.0 and e.alive:
		kill_enemy(e)
	return hit


## Trùm sang pha kế (02 §12): bất tử `bat_tu_chuyen_pha` (1,5 s), xóa đạn địch + báo trước của trùm, PHASE_CHANGED, AI.on_phase_changed.
## World gọi khi máu qua `nguong_pha`; luồng B gọi thẳng được nếu pha đổi theo cơ chế riêng.
func change_boss_phase(e: Enemy) -> void:
	e.phase += 1
	var inv := float(e.row.get("bat_tu_chuyen_pha", rules.b("trum/bat_tu_chuyen_pha", 1.5)))
	e.invuln_steps = steps(inv)
	var names: Array = e.row.get("ten_pha", [])
	var nm := ""
	if e.phase - 1 < names.size() and names[e.phase - 1] != null:
		nm = str(names[e.phase - 1])
	clear_enemy_bullets("pha")
	var keep: Array[Telegraph] = []
	for t in telegraphs:
		if t.owner_uid != e.uid:
			keep.append(t)
	telegraphs = keep
	push_event(Events.PHASE_CHANGED, {"uid": e.uid, "kind": e.kind, "phase": e.phase, "name": nm, "invuln": inv})
	for a in e.ai:
		a.on_phase_changed(e, self, e.phase)


func kill_enemy(e: Enemy) -> void:
	e.alive = false
	e.hp = 0.0
	for a in e.ai:
		a.on_death(e, self)
	push_event(Events.ENEMY_KILLED, {"uid": e.uid, "kind": e.kind, "pos": e.pos, "elite": e.elite, "boss": e.boss,
		"sub_boss": e.sub_boss, "minion": e.minion})
	if room != null:
		room.last_kill_pos = e.pos
	if e.elite:
		player.add_long_khi(self, float(player.stats.get("lk_per_elite", rules.p("long_khi/moi_tinh_anh", 4.0))))
	_death_burst(e)
	drop_shells(e.pos, shell_base_for(e))
	if e.boss:
		push_event(Events.BOSS_DEFEATED, {"uid": e.uid, "kind": e.kind, "sub_boss": e.sub_boss, "pos": e.pos})
	if skill_effects != null and skill_effects.has_method("on_kill"):
		skill_effects.call("on_kill", self, e)


## "Yêu nổ" (thử thách ngày, `he_so.no_chet` = {so_dan, toc}): quái thường chết (không trùm) bắn vòng `so_dan` viên đạn chậm `toc` px/s,
## viên đầu nhắm người chơi. Sát thương = đạn của quái (quái không có đạn: chạm thân).
func _death_burst(e: Enemy) -> void:
	var nc: Variant = state.challenge_mod("no_chet", null)
	if not (nc is Dictionary) or e.boss:
		return
	var n := int((nc as Dictionary).get("so_dan", 4))
	var spd := float((nc as Dictionary).get("toc", 60.0))
	var aim := (player.pos - e.pos).angle() if player.pos.distance_squared_to(e.pos) > 0.01 else PI / 2.0
	var dmg := e.bullet_damage if e.bullet_damage > 0.0 else e.contact_damage
	for i in n:
		var a := aim + TAU * float(i) / float(maxi(1, n))
		spawn_enemy_bullet(e.pos, Vector2.RIGHT.rotated(a) * spd, 3.0, dmg, 0, 0, e.uid, "no_chet")


## Quái tan, không tính là hạ (quái phụ khi trùm chết, 02 §14): không rơi, không Long Khí, không on_kill.
func vanish_enemy(e: Enemy) -> void:
	if not e.alive:
		return
	e.alive = false
	push_event(Events.ENEMY_VANISHED, {"uid": e.uid, "kind": e.kind, "pos": e.pos})


# =====================================================================================================
# Vỏ sò (04 §2.1)
# =====================================================================================================

## Số vỏ sò gốc khi hạ `e` (trước hệ số): quái `gia` ≤ 2 → 1, ≥ 3 → 2; Tinh Anh +5; trùm phụ 25, trùm 60; quái phụ 0.
## Bầy: chỉ con cuối cùng của bầy rơi (cho cả bầy). Số ở `kinh_te.json › vo_so_trong_luot` (luồng F), mặc định = 04 §2.1.
func shell_base_for(e: Enemy) -> int:
	var key := "vo_so_trong_luot/"
	if e.boss:
		if e.sub_boss:
			return int(rules.econ(key + "trum_phu", 25.0))
		return int(rules.econ(key + "trum", 60.0))
	if e.minion:
		return 0
	if e.group != 0:
		for o in enemies:
			if o != e and o.alive and o.group == e.group:
				return 0
	var gia_v: Variant = e.row.get("gia", 1)
	var gia := int(gia_v) if gia_v != null else 1
	var n := 0
	if gia >= int(rules.econ(key + "nguong_gia_cao", 3.0)):
		n = int(rules.econ(key + "quai_gia_cao", 2.0))
	else:
		n = int(rules.econ(key + "quai", 1.0))
	if e.elite:
		n += int(rules.econ(key + "tinh_anh_them", 5.0))
		n = roundi(float(n) * MetaEffects.elite_shell_mult(rules, state))   # Săn Yêu: Tinh Anh rơi gấp đôi (04 §3)
	return n


## Rơi `base` vỏ sò (số gốc) tại `at` — một vật phẩm, lệch nhẹ tất định theo id để các đống không chồng khít.
func drop_shells(at: Vector2, base: int) -> void:
	if base <= 0:
		return
	var id := pickups.next_id
	var p := at + Vector2.RIGHT.rotated(float(id) * 2.39996) * 4.0
	p = Vector2(clampf(p.x, 20.0, Grid.W * Grid.TILE - 20.0), clampf(p.y, 20.0, Grid.H * Grid.TILE - 20.0))
	pickups.spawn(Pickups.VO_SO, p, base)
	push_event(Events.PICKUP_SPAWNED, {"id": id, "kind": Pickups.VO_SO, "pos": p, "amount": base})


## Hệ số vỏ sò lúc nhặt: hệ số chương (`chuong.he_so_so`) × độ khó (`do_kho.<độ khó>.vo_so`, Ác Mộng ×1,25 — 29/10, trước ×1,5) × (1 + stats.shell_pct).
func shell_mult() -> float:
	var ch := float(rules.chapter(state.chapter).get("he_so_so", 1.0))
	var dk: Dictionary = (rules.budget.get("do_kho", {}) as Dictionary).get(state.difficulty, {})
	var diff := float(dk.get("vo_so", 1.25 if state.difficulty == "ac_mong" else 1.0))
	return ch * diff * (1.0 + float(player.stats.get("shell_pct", 0.0)))


## Mọi vỏ sò trên sàn bay về người chơi (sạch phòng / hạ trùm, 0,6 s).
func attract_pickups() -> void:
	var secs := rules.econ("vo_so_trong_luot/hut_giay", 0.6)
	var n := pickups.attract_all(steps(secs))
	if n > 0:
		push_event(Events.PICKUPS_ATTRACTED, {"count": n, "seconds": secs})


func _tick_pickups() -> void:
	if pickups.count == 0 or player.state == Player.State.DEAD:
		return
	var done := pickups.tick(player.pos, rules.econ("vo_so_trong_luot/ban_kinh_nhat", 12.0))
	if done.is_empty():
		return
	var before := state.shells
	var mult := shell_mult()
	var last_pos := player.pos
	for k in range(done.size() - 1, -1, -1):
		var i := done[k]
		last_pos = pickups.pos[i]
		state.shells_milli += roundi(float(pickups.amount[i]) * mult * 1000.0)
		pickups.remove_at(i)
	state.shells = floori(float(state.shells_milli) / 1000.0)
	push_event(Events.PICKUP_COLLECTED, {"kind": Pickups.VO_SO, "amount": state.shells - before, "count": done.size(),
		"pos": last_pos, "total": state.shells})


# =====================================================================================================
# Đạn địch, người chơi nhận đòn
# =====================================================================================================

## Chỉ số id đòn cho BulletManager.tag (0 = "").
func attack_tag(attack_id: String) -> int:
	if attack_id == "":
		return 0
	var i := attack_ids.find(attack_id)
	if i < 0:
		attack_ids.append(attack_id)
		i = attack_ids.size() - 1
	return i


## AI bắn một viên đạn địch. `dmg` = enemy.bullet_damage (đã nhân phòng/độ khó/Tinh Anh; trùm: `don.st` × Spawner.boss_damage_scale).
## `owner_uid` + `attack_id` (tùy chọn) cho "Bị hạ bởi: <quái> (<đòn>)" (05 §4.8). Trả -1 nếu chạm trần đạn.
func spawn_enemy_bullet(p: Vector2, v: Vector2, r: float, dmg: float, kind_id: int = 0, flag_bits: int = 0, owner_uid: int = 0,
		attack_id: String = "") -> int:
	if enemy_bullets.count >= enemy_bullet_cap:
		return -1
	var i := enemy_bullets.spawn(p, v, r, dmg, kind_id, 0, flag_bits, owner_uid, attack_tag(attack_id))
	if i >= 0:
		push_event(Events.BULLET_SPAWNED, {"side": "enemy", "count": 1})
	return i


## Tốc đạn địch theo độ khó, có trần (02 §5.3, §9).
func enemy_bullet_speed(base: float, is_boss: bool = false) -> float:
	var dk: Dictionary = (rules.budget.get("do_kho", {}) as Dictionary).get(state.difficulty, {})
	var spd := base * float(dk.get("toc_dan", 1.0)) * float(state.challenge_mod("toc_dan", 1.0))   # "Sóng dữ" (thử thách ngày)
	if bool(state.challenge_mod("bo_tran_dan", false)):
		return spd
	var caps: Dictionary = rules.budget.get("tran_toc_dan", {})
	var key := "trum" if is_boss else "quai"
	if state.difficulty == "ac_mong":
		key += "_ac_mong"
	if caps.has(key):
		spd = minf(spd, float(caps[key]))
	return spd


func add_telegraph(t: Telegraph) -> Telegraph:
	t.uid = _next_telegraph_uid
	_next_telegraph_uid += 1
	telegraphs.append(t)
	push_event(Events.TELEGRAPH_STARTED, {"uid": t.uid, "kind": t.kind, "owner": t.owner_uid})
	return t


func clear_enemy_bullets(reason: String = "") -> void:
	if enemy_bullets.count > 0:
		push_event(Events.BULLETS_CLEARED, {"side": "enemy", "count": enemy_bullets.count, "reason": reason})
	enemy_bullets.clear()


func _collide_enemy_bullets() -> void:
	var eb := enemy_bullets
	var s := player.stats
	var hb: float = s["hb_bullet"]
	var pad: float = s["near_pad"]
	# Bản đọc cục bộ cho vòng nóng (256 viên mỗi bước). Mọi lời gọi có thể đổi lưới / cửa / vị trí người chơi (props.on_bullet: vò vỡ;
	# damage_player, _near_miss: kỹ năng) → đọc lại ngay sau đó (`_refresh` bên dưới), nên mỗi viên thấy đúng trạng thái như bản cũ.
	var cells := grid.cells
	var door := grid.door_open
	var ppos := player.pos
	var i := eb.count - 1
	while i >= 0:
		var p := eb.pos[i]
		var fl := eb.flags[i]
		# = `Grid.cell_of(p)` + `grid.blocks_bullet(pc)` viết thẳng.
		var pc := Vector2i(floori(p.x / Grid.TILE), floori(p.y / Grid.TILE))
		var blocked := true
		if pc.x >= 0 and pc.y >= 0 and pc.x < Grid.W and pc.y < Grid.H:
			var k: int = Grid.BULLET_BLOCK[cells[pc.y * Grid.W + pc.x]]
			blocked = k != 0 and (k == 1 or not door)
		if blocked:
			if grid.is_prop(pc):
				props.on_bullet(self, pc, "enemy")
			if (fl & BulletManager.F_NEAR) != 0 and (fl & BulletManager.F_NEAR_DONE) == 0:
				_near_miss(i)
			push_event(Events.BULLET_BLOCKED, {"side": "enemy", "pos": p, "cell": pc, "tile": grid.tile(pc)})
			eb.remove_at(i)
			cells = grid.cells
			door = grid.door_open
			ppos = player.pos
			i -= 1
			continue
		var hit_r := hb + eb.radius[i]
		var d2 := p.distance_squared_to(ppos)
		if d2 <= hit_r * hit_r:
			var atk_id := attack_ids[eb.tag[i]] if eb.tag[i] < attack_ids.size() else ""
			var took := player.is_vulnerable() and damage_player(eb.damage[i], "dan", p, eb.owner[i], atk_id)
			cells = grid.cells
			door = grid.door_open
			ppos = player.pos
			if took:
				eb.remove_at(i)
				i -= 1
				continue
			eb.flags[i] = fl | BulletManager.F_NEAR_DONE
		elif d2 <= (hit_r + pad) * (hit_r + pad):
			if (fl & BulletManager.F_NEAR_DONE) == 0:
				eb.flags[i] = fl | BulletManager.F_NEAR
		elif (fl & BulletManager.F_NEAR) != 0 and (fl & BulletManager.F_NEAR_DONE) == 0:
			_near_miss(i)
			cells = grid.cells
			door = grid.door_open
			ppos = player.pos
		i -= 1


## Viên đạn i vừa lướt qua vùng "Né!" mà không trúng (02 §4.3).
func _near_miss(i: int) -> void:
	enemy_bullets.flags[i] = enemy_bullets.flags[i] | BulletManager.F_NEAR_DONE
	if not player.is_vulnerable() or player.near_miss_cd_steps > 0:
		return
	player.near_miss_cd_steps = steps(rules.p("ne_noi_nghi", 0.5))
	push_event(Events.NEAR_MISS, {"pos": enemy_bullets.pos[i]})
	near_miss_count += 1
	player.add_long_khi(self, float(player.stats.get("lk_per_near", rules.p("long_khi/moi_ne", 2.0))))
	LongKhi.on_near_miss(self, player)   # 1.1: Lông Vũ của Âu Cơ (Long Quân: không làm gì)


func _contact_damage() -> void:
	if not player.is_vulnerable():
		return
	var hb: float = player.stats["hb_bullet"]
	for e in enemies:
		if not e.is_active() or not e.contact_enabled:
			continue
		if e.chain != null:
			var ch := e.chain
			for j in ch.size():
				if ch.enabled[j] == 0 or ch.contact[j] <= 0.0:
					continue
				var rj := ch.radius[j] + hb
				if ch.pos[j].distance_squared_to(player.pos) <= rj * rj:
					if damage_player(ch.contact[j], "cham:" + e.kind, ch.pos[j], e.uid, e.contact_attack):
						_on_contact_hit(e)
						return
			continue
		if e.contact_damage <= 0.0:
			continue
		var rr := e.radius + hb
		if e.pos.distance_squared_to(player.pos) <= rr * rr:
			if damage_player(e.contact_damage, "cham:" + e.kind, e.pos, e.uid, e.contact_attack):
				_on_contact_hit(e)
				return


## Chạm thân vừa trúng người chơi → báo AI của quái (`EnemyAI.on_contact_hit`): hồi chạm + lùi lại (luồng B, lượt thử 3 19/10).
func _on_contact_hit(e: Enemy) -> void:
	for a in e.ai:
		a.on_contact_hit(e, self)


## Gai `^` (02 §4.2): bước lên là trúng ngay, rồi mỗi `gai_chu_ky` (0,5 s) một lần. Gai **tôn trọng bất tử 0,6 s sau trúng**
## (một đòn gai cũng cho bất tử như mọi đòn khác, 02 §4.1): nhịp tới hạn lúc còn bất tử thì hoãn tới bước đầu tiên hết bất tử
## (không bỏ hẳn) → đứng yên trên gai thực tế trúng mỗi 0,6 s. Cách hiểu này chờ trưởng thiết kế chốt (bao-cao/giao-viec.md).
## `player.spike_steps` = số bước còn lại tới nhịp gai kế (0 = tới hạn); rời gai thì về 0.
func _spikes() -> void:
	if player.state == Player.State.DRAGON or player.state == Player.State.DEAD:
		return
	var pc := Grid.cell_of(player.pos)
	if grid.tile(pc) != Grid.SPIKE or (props.ext_on and props.is_burning(pc)):
		player.spike_steps = 0   # ô lau đang cháy: Props tính sát thương lửa thay cho gai (THIET_KE_MAN §4.1)
		return
	if player.spike_steps > 0:
		player.spike_steps -= 1
	if player.spike_steps > 0 or not player.is_vulnerable():
		return
	var ch := rules.chapter(state.chapter)
	player.spike_steps = maxi(1, steps(float(ch.get("gai_chu_ky", 0.5))))
	damage_player(float(ch.get("gai_st", 8)), "gai", player.pos)


## Người chơi nhận đòn (`raw` đã nhân phòng/độ khó/Tinh Anh). Trả true nếu thật sự mất máu.
## `owner_uid`, `attack_id`: quái/trùm và id đòn (AI ghi) → `player_hit.owner_kind`, `.attack` cho "Bị hạ bởi" (05 §4.8).
func damage_player(raw: float, source: String, at: Vector2, owner_uid: int = 0, attack_id: String = "") -> bool:
	if not player.is_vulnerable():
		return false
	if bool(state.debug.get("bat_tu", false)):
		# `go_loi.chet_o_phong = N` (chỉ kiểm thử, cùng `bat_tu`): đòn đầu tiên ở phòng N vẫn hạ người chơi một lần (khi chưa dùng quyền hồi sinh
		# nào) — bản ghi trọn chương phủ được bảng Hồi sinh? (07 §9.2) mà vẫn bất tử phần còn lại.
		if int(state.debug.get("chet_o_phong", -1)) != state.room_index or state.revive_paid_used or state.revive_free_used:
			return false
		raw = float(player.hp) * 10.0 + 1000.0
	if room != null and room.is_tutorial_room() and room.tutorial != null and room.tutorial.protects_player():
		return false   # phòng 0 bước Hóa Rồng: đang chờ người chơi chạm đúp, quái không gây sát thương (duyệt RC 30/10 N2)
	var hit := Damage.Hit.new()
	hit.raw = raw
	hit.source = source
	hit.pos = at
	hit.target_uid = 0
	if skill_effects != null and skill_effects.has_method("on_damaged"):
		skill_effects.call("on_damaged", self, hit)
	if hit.blocked or hit.dodged:
		push_event(Events.PLAYER_DODGED, {"source": source, "how": "block" if hit.blocked else "dodge", "pos": at})
		return false
	if player.shield_hits > 0:
		# Trống Hộ Mệnh (04 §3): khiên chặn trọn N đòn đầu trong phòng trùm phụ / trùm.
		player.shield_hits -= 1
		player.invuln_steps = steps(float(player.stats["invuln_after_hit"]))
		push_event(Events.PLAYER_DODGED, {"source": source, "how": "shield", "pos": at, "left": player.shield_hits})
		return false
	var s := player.stats
	var raw_eff := raw
	var first_cut := float(s.get("first_hit_reduce", 0.0))
	if not player.room_hit_taken and first_cut > 0.0:
		# Rùa Che: đòn đầu tiên trúng mỗi phòng giảm 50% (cấp 2: chặn trọn).
		player.room_hit_taken = true
		if first_cut >= 1.0:
			player.invuln_steps = steps(float(s["invuln_after_hit"]))
			push_event(Events.PLAYER_DODGED, {"source": source, "how": "rua_che", "pos": at})
			return false
		raw_eff = raw * (1.0 - first_cut)
	player.room_hit_taken = true
	hit.amount = Damage.to_player(raw_eff, 1.0, 1.0, float(s["reduce_pct"]), float(s["reduce_cap"]))
	player.hp = maxi(0, player.hp - hit.amount)
	if room != null and room.is_tutorial_room():
		player.hp = maxi(1, player.hp)   # phòng 0 không thua (05 §7.1)
	var iframe := float(s["invuln_after_hit"])
	if float(hit.amount) >= float(s["heavy_hit"]):
		iframe = maxf(iframe, float(s["invuln_after_heavy"]))
	player.invuln_steps = steps(iframe)
	push_event(Events.PLAYER_HIT, {"amount": hit.amount, "source": source, "pos": at, "hp": player.hp,
		"owner_kind": _owner_kind(owner_uid), "attack": attack_id})
	if player.hp <= 0:
		_on_player_died(source)
	return true


func _owner_kind(uid: int) -> String:
	if uid == 0:
		return ""
	if _kind_by_uid.has(uid):
		return str(_kind_by_uid[uid])
	var e := find_enemy(uid)
	return e.kind if e != null else ""


## Hồi máu từ KỸ NĂNG (SkillEffects): luật thử thách "Hạn hán" (`khong_hoi`) chặn — Miếu, Chợ, thẻ hồi, tổ ong vẫn hồi (02 §9).
func heal_from_skill(amount: int) -> void:
	if bool(state.challenge_mod("khong_hoi", false)):
		return
	heal_player(amount)


func heal_player(amount: int) -> void:
	var before := player.hp
	player.hp = mini(player.hp_max, player.hp + maxi(0, amount))
	if player.hp != before:
		push_event(Events.PLAYER_HEALED, {"amount": player.hp - before, "hp": player.hp})


func _on_player_died(source: String) -> void:
	player.state = Player.State.DEAD
	player.vel = Vector2.ZERO
	state.awaiting_revive = true
	room_snapshot["cho_hoi_sinh"] = true
	push_event(Events.PLAYER_DIED, {"source": source})
	# Long Mạch Hộ Mệnh (Mặt Trống ô vòng 4, 02 §10.1): tự hồi sinh 1 lần mỗi lượt (cả thử thách ngày) với 40% máu, bất tử 1,5 s, sóng xóa mọi đạn địch.
	var lm := MetaEffects.long_mach(rules, state)
	if not lm.is_empty() and not state.revive_free_used:
		_long_mach_revive(lm)
		return
	if _can_revive():
		_begin_decision(RunDecision.REVIVE, _revive_options())
	else:
		_end_run("thua")


func _long_mach_revive(lm: Dictionary) -> void:
	state.revive_free_used = true
	state.awaiting_revive = false
	room_snapshot["cho_hoi_sinh"] = false
	room_snapshot["hoi_sinh_long_mach_da_dung"] = true
	player.state = Player.State.STANDING
	player.hp = maxi(1, roundi(float(player.hp_max) * float(lm.get("mau", 0.4))))
	player.invuln_steps = steps(float(lm.get("bat_tu", 1.5)))
	_cap_saved_hp()
	clear_enemy_bullets("long_mach")
	push_event(Events.PLAYER_REVIVED, {"how": "long_mach"})


## Hồi sinh giữa phòng (Long Mạch 40%, quảng cáo / ngọc 50%): bản lưu đầu phòng giữ máu = min(máu đầu phòng, máu sau hồi sinh) — tắt app
## ngay sau hồi sinh rồi mở lại không được về đầu phòng với máu đầu phòng (04 §8: tắt app lúc chết không phải hồi sinh miễn phí).
func _cap_saved_hp() -> void:
	if room_snapshot.is_empty():
		return
	var saved := int(room_snapshot.get("mau", 0))
	room_snapshot["mau"] = player.hp if saved <= 0 else mini(saved, player.hp)


func _can_revive() -> bool:
	if state.challenge != null:
		return false
	return not state.revive_paid_used


func _revive_options() -> PackedStringArray:
	return PackedStringArray(["ad", "gem", "no"])


# =====================================================================================================
# Quyết định
# =====================================================================================================

func _begin_decision(kind: String, options: Variant, extra: Dictionary = {}) -> void:
	phase = Phase.AWAITING_DECISION
	awaiting_kind = kind
	awaiting_options = options
	var f := {"kind": kind, "options": options}
	f.merge(extra)
	push_event(Events.DECISION_NEEDED, f)


## Bắt đầu chờ quyết định (Market, Tutorial dùng). `extra` thêm vào sự kiện `decision_needed`.
func begin_decision_with(kind: String, options: Variant, extra: Dictionary = {}) -> void:
	_begin_decision(kind, options, extra)


## Hết chờ quyết định, trận chạy tiếp.
func end_decision() -> void:
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null


## Mời chọn thẻ (RoomRunner gọi sau khi sạch phòng). `min_tier = "quy"`: trùm phụ (cả 3 thẻ Quý trở lên, 02 §1.1; Bốn Phương: 4 thẻ).
## Đổi thẻ rút lại cùng luật (nhớ ở `room.card_min_tier` / `card_count` / `card_context`).
func offer_cards(min_tier: String = "") -> void:
	room.card_min_tier = min_tier
	room.card_context = ""
	room.card_count = 3
	if min_tier == Skills.QUY:
		room.card_count = MetaEffects.sub_boss_card_count(rules, state, 3)
	_offer_cards_now()


## Món "kỹ năng Quý" ở Chợ: 2 thẻ đúng bậc Quý (bể Quý hết thì bậc Thường), chọn xong quay lại Chợ.
func offer_market_cards() -> void:
	room.card_min_tier = Skills.QUY
	room.card_context = "market"
	room.card_count = maxi(1, roundi(rules.econ("cho/ky_nang_quy/so_the", 2.0)))
	_offer_cards_now()


## Phòng 0: bộ thẻ cố định (05 §7.1 "Đa Tia · Tốc Đánh · Máu Cây"); id không có trong data / đã đủ chồng thì bù `tr_hoi_15`. Không đổi thẻ.
func offer_fixed_cards(ids: PackedStringArray) -> void:
	room.card_context = "co_dinh"
	room.card_count = ids.size()
	var offer := PackedStringArray()
	for id in ids:
		var ok := rules.skills.has(id) and skills.count(id) < int((rules.skills[id] as Dictionary).get("chong_toi_da", 1))
		offer.append(id if ok else Skills.HEAL_CARD)
	_begin_card_decision(offer)


func _offer_cards_now() -> void:
	var opts := {"min_tier": room.card_min_tier,
		"guarantee_quy": bool(state.rule_settings.get("luot_dau_tien", false)) and state.room_index == 2,
		"than_bonus": MetaEffects.than_bonus(rules, state)}
	if room.card_context == "market":
		opts = {"tier_only": Skills.QUY, "than_bonus": 0.0}
	opts["hanh"] = state.challenge_element()   # "Nhất hành" (thử thách ngày)
	var offer := Skills.draw_offer(rules, skills.stacks, state.unlocked_skills(), rng.cards, room.card_count, opts)
	_begin_card_decision(offer)


func _begin_card_decision(offer: PackedStringArray) -> void:
	var tiers := PackedStringArray()
	var twins := PackedStringArray()
	for id in offer:
		tiers.append(Skills.tier_of(rules, id))
		twins.append(Skills.completes_twin(rules, skills.stacks, id))
	_begin_decision(RunDecision.CARD, offer, {"tiers": tiers, "twins": twins, "min_tier": room.card_min_tier,
		"context": room.card_context, "rerolls_free": state.rerolls_free + state.rerolls_reserve,
		"reroll_paid_used": state.reroll_paid_used, "rerolls_used": state.rerolls_used})


## Miếu (RoomRunner gọi khi người chơi tới bàn thờ / chạm cửa mà chưa dâng hương): "Hồi 40% máu" hoặc 1 Thần khí ngẫu nhiên chưa có
## (luồng `cards`). options = ["heal"] hoặc ["heal", <id Thần khí>]; quyết định `shrine` = "heal" | "relic".
func begin_shrine() -> void:
	var relic := Relics.draw(rules, state.relics, rng.cards)
	var opts := PackedStringArray(["heal"])
	if relic != "":
		opts.append(relic)
	_begin_decision(RunDecision.SHRINE, opts, {"heal_amount": shrine_heal_amount(), "relic": relic})


func shrine_heal_amount() -> int:
	return roundi(float(player.hp_max) * MetaEffects.shrine_heal_pct(rules, state, rules.p("mieu/hoi_mau", 0.4)))   # + Hương Khói


## Áp một quyết định. Chỉ nhận quyết định hợp lệ với trạng thái chờ hiện tại (sai: trả false, `strict` thì push_error).
func apply_decision(d: RunDecision) -> bool:
	last_error = ""
	if d == null:
		return _reject("quyết định null")
	if d.kind == RunDecision.QUIT:
		if phase == Phase.OVER or str(d.value) != "abandon":
			return _reject("quit không hợp lệ")
		push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
		_end_run("bo")
		return true
	if phase != Phase.AWAITING_DECISION:
		return _reject("không chờ quyết định (%s)" % d.kind)
	if strict and d.step != step_index:
		return _reject("sai bước: quyết định ở %d, World ở %d" % [d.step, step_index])
	match d.kind:
		RunDecision.CARD:
			return _apply_card(d)
		RunDecision.REROLL:
			return _apply_reroll(d)
		RunDecision.REVIVE:
			return _apply_revive(d)
		RunDecision.SHRINE:
			return _apply_shrine(d)
		RunDecision.MARKET:
			if awaiting_kind != RunDecision.MARKET:
				return _reject("không đang ở Chợ")
			var why := Market.apply(self, str(d.value))
			return true if why == "" else _reject(why)
		RunDecision.START_BONUS:
			return _apply_start_bonus(d)
	return _reject("loại quyết định chưa hỗ trợ ở trạng thái '%s': %s" % [awaiting_kind, d.kind])


func _reject(msg: String) -> bool:
	last_error = msg
	if strict:
		push_error("World.apply_decision: " + msg)
	return false


func _apply_card(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.CARD:
		return _reject("không đang chọn thẻ")
	var offer: PackedStringArray = awaiting_options
	if not (d.value is int) or int(d.value) < 0 or int(d.value) >= offer.size():
		return _reject("chỉ số thẻ sai: %s" % str(d.value))
	var id := offer[int(d.value)]
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	if id == Skills.HEAL_CARD:
		heal_player(roundi(player.hp_max * rules.p("the_hoi_mau", 0.15)))
	else:
		var n := skills.add(id)
		state.skills = skills.to_dict()
		if skill_effects != null and skill_effects.has_method("on_pick"):
			skill_effects.call("on_pick", self, id)
		_recompute_stats()
		push_event(Events.SKILL_TAKEN, {"id": id, "stacks": n, "tier": Skills.tier_of(rules, id)})
	end_decision()
	if room.card_context == "market":
		room.card_context = ""
		Market.open(self)   # món kỹ năng Quý xong → quay lại bảng Chợ
		return true
	room.card_taken = true
	return true


func _apply_start_bonus(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.START_BONUS:
		return _reject("không đang chọn Hành Trang")
	var offer: PackedStringArray = awaiting_options
	if not (d.value is int) or int(d.value) < 0 or int(d.value) >= offer.size():
		return _reject("chỉ số Hành Trang sai: %s" % str(d.value))
	var id := offer[int(d.value)]
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	if id != Skills.HEAL_CARD:
		var n := skills.add(id)
		state.skills = skills.to_dict()
		if skill_effects != null and skill_effects.has_method("on_pick"):
			skill_effects.call("on_pick", self, id)
		_recompute_stats()
		push_event(Events.SKILL_TAKEN, {"id": id, "stacks": n, "tier": Skills.tier_of(rules, id)})
	state.start_bonus_done = true
	end_decision()
	_pending_start_bonus = false
	player.hp = player.hp_max
	_enter_room(step_index)
	return true


func _apply_reroll(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.CARD:
		return _reject("đổi thẻ chỉ khi đang chọn thẻ")
	if room.card_context == "co_dinh":
		return _reject("phòng 0: bộ thẻ cố định, không đổi")
	var max_total := int(RulesData.num(rules.player, "doi_the/toi_da", 4.0))
	if state.rerolls_used >= max_total:
		return _reject("hết lượt đổi thẻ")
	match str(d.value):
		"free":
			# Lượt miễn phí (gốc + Gieo Quẻ + mua ở Chợ) trước, rồi lượt dự trữ của rương (chỉ trừ khi thật dùng, 02 §14).
			if state.rerolls_free > 0:
				state.rerolls_free -= 1
			elif state.rerolls_reserve > 0:
				state.rerolls_reserve -= 1
				state.rerolls_reserve_used += 1
			else:
				return _reject("hết lượt đổi miễn phí")
		"ad", "gem":
			if state.rerolls_free > 0 or state.rerolls_reserve > 0:
				return _reject("phải dùng lượt miễn phí trước")
			if state.reroll_paid_used:
				return _reject("đã dùng lượt đổi trả phí")
			state.reroll_paid_used = true
		_:
			return _reject("giá trị reroll sai: %s" % str(d.value))
	state.rerolls_used += 1
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	_offer_cards_now()
	return true


func _apply_shrine(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.SHRINE:
		return _reject("không đang ở Miếu")
	var opts: PackedStringArray = awaiting_options
	match str(d.value):
		"heal":
			push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
			heal_player(shrine_heal_amount())
		"relic":
			if opts.size() < 2:
				# Hết Thần khí: Miếu chỉ có ["heal"]. strict (test, phát lại) → từ chối để lỗi bot/UI lộ ra.
				# Ngoài strict: dự phòng hồi máu cho lượt khỏi kẹt, có cảnh báo; DECISION_APPLIED ghi giá trị đã áp ("heal").
				if strict:
					return _reject("Miếu hết Thần khí (options = %s): chỉ nhận \"heal\"" % str(opts))
				push_warning("World: quyết định Miếu \"relic\" khi options chỉ có [\"heal\"] → áp hồi máu (bên chọn phải xem awaiting_options)")
				push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": "heal", "requested": d.value})
				heal_player(shrine_heal_amount())
			else:
				push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
				gain_relic(opts[1])
		_:
			return _reject("giá trị shrine sai: %s" % str(d.value))
	room.shrine_used = true
	phase = Phase.PLAYING
	awaiting_kind = ""
	awaiting_options = null
	return true


func _apply_revive(d: RunDecision) -> bool:
	if awaiting_kind != RunDecision.REVIVE:
		return _reject("không đang chờ hồi sinh")
	var v := str(d.value)
	if v == "no":
		push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
		_end_run("thua")
		return true
	if v != "ad" and v != "gem":
		return _reject("giá trị revive sai: %s" % v)
	if not _can_revive():
		return _reject("hết quyền hồi sinh")
	push_event(Events.DECISION_APPLIED, {"kind": d.kind, "value": d.value})
	state.revive_paid_used = true
	state.awaiting_revive = false
	# Bản lưu vẫn là trạng thái đầu phòng, nhưng phải mang quyền hồi sinh đã dùng (02 §10: 1 lần mỗi lượt) — RunController
	# ghi lại khi nhận PLAYER_REVIVED, nên tắt app sau khi hồi sinh không được hồi sinh trả phí lần nữa.
	room_snapshot["cho_hoi_sinh"] = false
	room_snapshot["hoi_sinh_tra_phi_da_dung"] = true
	var hp_back := maxi(1, roundi(player.hp_max * RulesData.num(rules.player, "hoi_sinh/mau", 0.5)))
	if _pending_room_build:
		# Nạp lại từ bản lưu lúc chết: vào lại đầu phòng với 50% máu (04 §8).
		player.state = Player.State.STANDING
		player.hp = hp_back
		_enter_room(step_index)
	else:
		player.state = Player.State.STANDING
		player.hp = hp_back
		player.invuln_steps = steps(RulesData.num(rules.player, "hoi_sinh/bat_tu", 2.0))
		_cap_saved_hp()
		clear_enemy_bullets("hoi_sinh")
		phase = Phase.PLAYING
		awaiting_kind = ""
		awaiting_options = null
	push_event(Events.PLAYER_REVIVED, {"how": v})
	return true


# =====================================================================================================
# Băm trạng thái
# =====================================================================================================

## Băm SHA-256 (hex) của mọi trạng thái ảnh hưởng luật. Dùng cho phát lại và test tất định.
func state_hash() -> String:
	var parts: Array = [step_index, phase, awaiting_kind, var_to_str(awaiting_options), result,
		state.to_dict(), skills.stacks, player.hash_parts(), grid.door_open, grid.cells, room.hash_parts(),
		rng.rule_state(), _next_uid, _next_telegraph_uid, boss_uid, pickups.hash_parts(), props.hash_parts(), grid.tide_wet,
		_pending_start_bonus]
	for e in enemies:
		parts.append(e.hash_parts())
		for a in e.ai:
			if a.has_method("hash_parts"):
				parts.append(a.call("hash_parts"))
	parts.append(player_bullets.hash_parts())
	parts.append(enemy_bullets.hash_parts())
	for t in telegraphs:
		parts.append(t.hash_parts())
	if skill_effects != null and skill_effects.has_method("hash_parts"):
		parts.append(canonical(skill_effects.call("hash_parts", self)))
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(var_to_bytes(canonical(parts)))
	return ctx.finish().hex_encode()


## Dạng chuẩn để băm: Dictionary → mảng [khóa, giá trị] xếp theo khóa (thứ tự chèn và JSON/var_to_str không làm đổi băm);
## float có giá trị nguyên → int (JSON đọc mọi số thành float).
static func canonical(v: Variant) -> Variant:
	if v is Dictionary:
		var d: Dictionary = v
		var keys: Array = d.keys()
		keys.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x) < str(y))
		var out: Array = []
		for k: Variant in keys:
			out.append([str(k), canonical(d[k])])
		return out
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(canonical(x))
		return out
	if v is float:
		var f: float = v
		if f == floorf(f) and absf(f) < 9.0e15:
			return int(f)
	return v
