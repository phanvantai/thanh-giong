class_name RngStreams
extends RefCounted
## RNG tách luồng (docs/07 §3.1). Mỗi luồng một RandomNumberGenerator, seed suy ra từ seed lượt + hằng số
## bằng splitmix64 → các luồng độc lập: chọn thẻ khác (luồng `cards`) không làm đổi quái phòng sau (luồng `spawn`, `map`).
## `fx` chỉ dùng cho hiển thị, không bao giờ ảnh hưởng luật (và không nằm trong băm trạng thái).

const NAMES: PackedStringArray = ["map", "spawn", "cards", "combat", "ai", "fx"]

var run_seed: int = 0
var map: RandomNumberGenerator
var spawn: RandomNumberGenerator
var cards: RandomNumberGenerator
var combat: RandomNumberGenerator
var ai: RandomNumberGenerator
var fx: RandomNumberGenerator
var _streams: Dictionary = {}


func _init(seed_value: int = 0) -> void:
	reseed(seed_value)


## Đặt lại mọi luồng từ seed lượt.
func reseed(seed_value: int) -> void:
	run_seed = seed_value
	_streams.clear()
	for i in NAMES.size():
		var r := RandomNumberGenerator.new()
		r.seed = derive_seed(seed_value, i + 1)
		_streams[NAMES[i]] = r
	map = _streams["map"]
	spawn = _streams["spawn"]
	cards = _streams["cards"]
	combat = _streams["combat"]
	ai = _streams["ai"]
	fx = _streams["fx"]


func get_stream(stream_name: String) -> RandomNumberGenerator:
	return _streams[stream_name]


## Trạng thái mọi luồng (lưu đầu phòng). `int` 64 bit → chỉ lưu bằng var_to_str, không JSON.
func get_state() -> Dictionary:
	var out := {}
	for n in NAMES:
		var r: RandomNumberGenerator = _streams[n]
		out[n] = r.state
	return out


func set_state(st: Dictionary) -> void:
	for n in NAMES:
		if st.has(n):
			var r: RandomNumberGenerator = _streams[n]
			r.state = int(st[n])


## Trạng thái các luồng ảnh hưởng luật (bỏ `fx`) — dùng cho băm.
func rule_state() -> Array:
	var out: Array = []
	for n in NAMES:
		if n != "fx":
			var r: RandomNumberGenerator = _streams[n]
			out.append(r.state)
	return out


## splitmix64: trộn seed lượt với số thứ tự luồng. Hằng số viết dạng int64 có dấu.
static func derive_seed(seed_value: int, salt: int) -> int:
	var z: int = seed_value + salt * -7046029254386353131  # 0x9E3779B97F4A7C15
	z = (z ^ _lsr(z, 30)) * -4658895280553007687  # 0xBF58476D1CE4E5B9
	z = (z ^ _lsr(z, 27)) * -7723592293110705685  # 0x94D049BB133111EB
	return z ^ _lsr(z, 31)


## Dịch phải logic (GDScript chỉ có dịch số học).
static func _lsr(x: int, n: int) -> int:
	return (x >> n) & ((1 << (64 - n)) - 1)
