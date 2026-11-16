class_name SpikeTrace
extends RefCounted
## Truy vết khung giật (16/11, perf/giat-khung): cộng µs theo nhãn trong MỘT khung; PerfLog in `HN-GIAT` khi khung xử lý script vượt
## ngưỡng. Chỉ bật khi PerfLog chạy (`--log-hieu-nang`); tắt thì mỗi lần gọi chỉ là một phép so bool tĩnh.
##   SpikeTrace.lap_start()            # bắt đầu đồng hồ bấm giờ
##   SpikeTrace.lap("wv_enemies")      # cộng thời gian từ lần lap trước vào nhãn, đặt lại đồng hồ
##   SpikeTrace.add("save", us)        # cộng thẳng
##   SpikeTrace.wrap("hud_ev", cb)     # bọc callable 1 tham số (handler events_emitted) để đo

static var on: bool = false
static var _acc: Dictionary = {}
static var _t: int = 0


static func lap_start() -> void:
	if on:
		_t = Time.get_ticks_usec()


static func lap(label: String) -> void:
	if not on:
		return
	var now := Time.get_ticks_usec()
	_acc[label] = int(_acc.get(label, 0)) + (now - _t)
	_t = now


static func add(label: String, us: int) -> void:
	if on:
		_acc[label] = int(_acc.get(label, 0)) + us


static func wrap(label: String, cb: Callable) -> Callable:
	return func(arg: Variant) -> void:
		if not on:
			cb.call(arg)
			return
		var t0 := Time.get_ticks_usec()
		cb.call(arg)
		var dt := Time.get_ticks_usec() - t0
		var lb := label
		if dt > 3000 and arg is Array:
			var ts := {}
			for e: Variant in arg:
				if e is Dictionary:
					ts[str((e as Dictionary).get("type", "?"))] = true
			lb = "%s[%s]" % [label, ",".join(PackedStringArray(ts.keys()))]
		add(lb, dt)


static func reset() -> void:
	_acc.clear()


## "nhan=ms ..." các nhãn ≥ 0,5 ms, lớn trước.
static func text() -> String:
	var keys := _acc.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(_acc[a]) > int(_acc[b]))
	var parts := PackedStringArray()
	for k: Variant in keys:
		if int(_acc[k]) >= 500:
			parts.append("%s=%.1f" % [str(k), int(_acc[k]) / 1000.0])
	return " ".join(parts)
