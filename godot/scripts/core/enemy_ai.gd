class_name EnemyAI
extends RefCounted
## Giao diện AI quái (docs/07 §8). Mỗi kiểu AI (`lao`, `huc`, `ban_thang`, `ban_toa`, `nem_vong`, `tach`, `bay`, `don_tho`, `khien`)
## là một file `res://scripts/core/ai/<kiểu>.gd` (luồng B) `extends EnemyAI`, ghi đè các móc dưới.
## Chưa có file của kiểu đó thì quái dùng lớp nền này (đứng yên, chỉ có sát thương chạm).
##
## Luật cho AI: chỉ dùng `world.rng.ai` (không RNG toàn cục), thời gian theo `World.DT` / số bước, di chuyển bằng
## `enemy.move(world, motion)` (có va tường), bắn bằng `world.spawn_enemy_bullet(...)`, báo trước bằng `world.add_telegraph(...)`.
## Trạng thái riêng của AI để trong biến thành viên của đối tượng AI (mỗi quái một đối tượng) hoặc `enemy.vars`.

const AI_DIR := "res://scripts/core/ai/"
const BOSS_DIR := "res://scripts/core/boss/"

static var _script_cache: Dictionary = {}
## Script AI đang nạp nền (`prefetch`): khóa bộ đệm → đường dẫn. `_create_from` lấy bằng `load_threaded_get` (chờ nếu chưa xong).
static var _pending: Dictionary = {}

var params: Dictionary = {}


## Gọi một lần khi quái được tạo (trước vòng sáng hiện quái).
func setup(_enemy: Enemy, _world: World) -> void:
	pass


## Mỗi bước mô phỏng khi quái đã hiện xong (`enemy.is_active()`), trước khi đạn di chuyển.
func tick(_enemy: Enemy, _world: World) -> void:
	pass


## Sau khi quái nhận sát thương (hit.amount đã trừ vào máu).
func on_damaged(_enemy: Enemy, _world: World, _hit: Damage.Hit) -> void:
	pass


## Chạm thân của quái vừa trúng người chơi (World._contact_damage, sau `damage_player` trả true; chỉ chạm thân tự động của lõi,
## không gồm đòn AI tự gọi `damage_player` như kẹp Cua). Quái thường dùng để hồi chạm + lùi lại (AIKit.ContactRecoil).
func on_contact_hit(_enemy: Enemy, _world: World) -> void:
	pass


## Khi quái chết (trước khi bị gỡ khỏi World) — vd. Ốc Mượn Hồn tách Ốc Con.
func on_death(_enemy: Enemy, _world: World) -> void:
	pass


## Hệ số V của mục tiêu khi trúng đạn ở `hit_pos` (vỏ Cua Đá 0,6...). Nhân dồn giữa các AI của quái.
func damage_factor(_enemy: Enemy, _world: World, _hit_pos: Vector2) -> float:
	return 1.0


## Trùm: máu vừa qua ngưỡng pha (World đã đặt `enemy.phase`, bất tử chuyển pha `enemy.invuln_steps`, xóa đạn, phát PHASE_CHANGED).
func on_phase_changed(_enemy: Enemy, _world: World, _phase: int) -> void:
	pass


## Đạn người chơi có bị chặn hẳn không (khiên Yêu Binh). `bullet_flags` để AI biết đạn xuyên giáp/nảy (M1).
func blocks_bullet(_enemy: Enemy, _world: World, _bullet_pos: Vector2, _bullet_vel: Vector2, _bullet_flags: int) -> bool:
	return false


## Tạo AI theo tên kiểu. Không có file → lớp nền.
static func create(kind_name: String, p_params: Dictionary) -> EnemyAI:
	return _create_from(AI_DIR, kind_name, p_params)


## AI trùm `scripts/core/boss/<id>.gd` (luồng B). Không có file → lớp nền (trùm đứng yên, chỉ có sát thương chạm).
static func create_boss(boss_id: String, p_params: Dictionary) -> EnemyAI:
	return _create_from(BOSS_DIR, boss_id, p_params)


static func _create_from(dir: String, kind_name: String, p_params: Dictionary) -> EnemyAI:
	var script: GDScript = null
	var key := dir + kind_name
	if _script_cache.has(key):
		script = _script_cache[key]
	elif _pending.has(key):
		# Nạp nền xong (thường lệ) → lấy ngay. Chưa xong → chờ (hiếm: kiểu quái cần ngay sau prefetch).
		script = ResourceLoader.load_threaded_get(str(_pending[key])) as GDScript
		_pending.erase(key)
		_script_cache[key] = script
	else:
		var path := dir + kind_name + ".gd"
		if ResourceLoader.exists(path):
			script = load(path) as GDScript
		_script_cache[key] = script
	var ai: EnemyAI = null
	if script != null and script.can_instantiate():
		ai = script.new() as EnemyAI
	if ai == null:
		ai = new()
	ai.params = p_params
	return ai


## Xóa bộ đệm script (công cụ/test gọi trước khi thoát). Lấy nốt các lượt nạp nền còn treo rồi thả.
static func clear_cache() -> void:
	for k: Variant in _pending:
		ResourceLoader.load_threaded_get(str(_pending[k]))
	_pending.clear()
	_script_cache.clear()


## Nạp nền (luồng phụ) mọi script AI quái + trùm mà `rules` dùng — RunController gọi ngay sau khi World dựng phòng đầu (lượt có hình).
## Lý do (Pixel 3 lượt 2, 19/10): lần đầu gặp một kiểu quái, `load()` biên dịch script AI ngay trên luồng chính giữa bước mô phỏng —
## `boss/thuong_luong.gd` mất 37 ms trên Mac (≈ 150–250 ms trên Pixel 3) đúng lúc vào phòng 10, mỗi kiểu quái thường 5–12 ms lúc
## vào phòng 2/3/4/8. Nạp nền thì tới lúc cần script đã biên dịch xong. Chỉ đổi lúc biên dịch, không đổi kết quả mô phỏng (tất định).
## Không nạp lại kiểu đã có trong bộ đệm / đang nạp. Trả số lượt nạp nền vừa xin.
static func prefetch(rules: RulesData) -> int:
	var jobs: Array[PackedStringArray] = []
	for id: Variant in rules.enemies:
		var row: Dictionary = rules.enemies[id]
		var ai_v: Variant = row.get("ai", "")
		var kinds: Array = ai_v if ai_v is Array else [str(ai_v)]
		for k: Variant in kinds:
			if str(k) != "":
				jobs.append(PackedStringArray([AI_DIR, str(k)]))
	for n: Variant in rules.chapters:
		var ch: Dictionary = rules.chapters[n]
		for key: String in ["trum_phu", "trum"]:
			if str(ch.get(key, "")) != "":
				jobs.append(PackedStringArray([BOSS_DIR, str(ch[key])]))
	var n_req := 0
	for j in jobs:
		var key := j[0] + j[1]
		if _script_cache.has(key) or _pending.has(key):
			continue
		var path := j[0] + j[1] + ".gd"
		if not ResourceLoader.exists(path):
			_script_cache[key] = null
			continue
		if ResourceLoader.load_threaded_request(path, "GDScript") == OK:
			_pending[key] = path
			n_req += 1
	return n_req


## Có file AI thật cho kiểu này chưa (test, công cụ).
static func has_kind(kind_name: String) -> bool:
	return ResourceLoader.exists(AI_DIR + kind_name + ".gd")
