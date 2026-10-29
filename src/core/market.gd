class_name Market
extends RefCounted
## Chợ phiên — phòng 11 (docs/02 §1.3, 04 §2.1, §3 Bạn Chài / Chợ Lớn, 05 §4.6). Hàm tĩnh trên World; trạng thái phòng nằm ở RoomRunner
## (`market_pos`, `market_done`, `market_relic`), trạng thái lượt ở RunState (`market_bought`, `shells`, `shells_spent`).
##
## Ông Lão Chài bày các món, **mỗi món mua tối đa 1 lần**, trả bằng vỏ sò nhặt trong lượt (trừ khỏi phần mang về):
##   `ky_nang_quy` — 1 kỹ năng bậc Quý, chọn 1 trong 2 thẻ (World chờ `card` 2 thẻ Quý; chọn xong quay lại Chợ) — 60
##   `hoi_mau`     — hồi 30% máu tối đa (`kinh_te.cho.hoi_mau.ti_le`) — 40
##   `doi_the`     — +1 lượt đổi thẻ miễn phí trong lượt này — 30
##   `than_khi`    — chỉ khi có ô Chợ Lớn (`mt_cho_them`): 1 Thần khí ngẫu nhiên chưa có (rút lúc mở Chợ, luồng `cards`) — 120 (giá ở mat_trong.json)
## Giá thật = roundi(giá gốc × `chuong.he_so_so` × `do_kho.<độ khó>.vo_so` × (1 − Bạn Chài)). Giá gốc: `kinh_te.json › cho.<id>.gia`
## (luồng F), thiếu thì số 02 §1.3.
## Quyết định `market`: id món (trong `awaiting_options`, đủ vỏ sò) | `"leave"` (rời Chợ — Chợ đóng, đi cửa là sang phòng). Đứng gần thúng
## (`kinh_te.cho.ban_kinh`, 48 px tính từ tâm khối `C`) hoặc chạm cửa khi chưa ghé thì World mở Chợ (như Miếu).

const ITEMS: PackedStringArray = ["ky_nang_quy", "hoi_mau", "doi_the"]
const RELIC_ITEM := "than_khi"
const LEAVE := "leave"
const DEFAULT_PRICES := {"ky_nang_quy": 60.0, "hoi_mau": 40.0, "doi_the": 30.0}


## Hệ số giá chung (chương × độ khó × (1 − Bạn Chài)).
static func price_mult(world: World) -> float:
	var ch := float(world.rules.chapter(world.state.chapter).get("he_so_so", 1.0))
	var dk: Dictionary = (world.rules.budget.get("do_kho", {}) as Dictionary).get(world.state.difficulty, {})
	var diff := float(dk.get("vo_so", 1.25 if world.state.difficulty == "ac_mong" else 1.0))
	return ch * diff * (1.0 - MetaEffects.market_discount(world.rules, world.state))


## Giá thật của món `id` (vỏ sò, số nguyên).
static func price(world: World, id: String) -> int:
	var base := 0.0
	if id == RELIC_ITEM:
		base = MetaEffects.market_relic_price(world.rules, world.state)
	else:
		base = world.rules.econ("cho/%s/gia" % id, float(DEFAULT_PRICES.get(id, 0.0)))
	return maxi(0, roundi(base * price_mult(world)))


## Danh sách món đang bày (theo thứ tự cố định), kể cả đã mua — `bought` = true. Món Thần khí chỉ khi có Chợ Lớn và còn Thần khí chưa có.
static func stall(world: World) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids := ITEMS.duplicate()
	if world.room.market_relic != "":
		ids.append(RELIC_ITEM)
	for id in ids:
		var p := price(world, id)
		var bought := world.state.market_bought.has(id)
		out.append({"id": id, "price": p, "bought": bought, "can_buy": not bought and world.state.shells >= p,
			"relic": world.room.market_relic if id == RELIC_ITEM else ""})
	return out


## Mở Chợ: rút Thần khí của Chợ Lớn (lần đầu trong phòng), chờ quyết định `market`.
static func open(world: World) -> void:
	var room := world.room
	if not room.market_relic_drawn:
		room.market_relic_drawn = true
		if MetaEffects.market_relic_price(world.rules, world.state) > 0.0:
			room.market_relic = Relics.draw(world.rules, world.state.relics, world.rng.cards)
	var items := stall(world)
	var opts := PackedStringArray()
	for it in items:
		if not bool(it["bought"]):
			opts.append(str(it["id"]))
	opts.append(LEAVE)
	room.market_opened = true
	world.begin_decision_with(RunDecision.MARKET, opts, {"items": items, "shells": world.state.shells})


## Áp quyết định `market`. Trả "" nếu nhận, còn lại là lý do từ chối.
static func apply(world: World, value: String) -> String:
	var room := world.room
	var opts: PackedStringArray = world.awaiting_options
	if not opts.has(value):
		return "món '%s' không có trong Chợ (%s)" % [value, str(opts)]
	if value == LEAVE:
		room.market_done = true
		world.push_event(Events.DECISION_APPLIED, {"kind": RunDecision.MARKET, "value": value})
		world.end_decision()
		return ""
	var p := price(world, value)
	if world.state.shells < p:
		return "không đủ vỏ sò cho '%s' (%d < %d)" % [value, world.state.shells, p]
	world.state.shells_milli -= p * 1000
	world.state.shells = floori(float(world.state.shells_milli) / 1000.0)
	world.state.shells_spent += p
	world.state.market_bought.append(value)
	world.push_event(Events.DECISION_APPLIED, {"kind": RunDecision.MARKET, "value": value})
	world.push_event(Events.MARKET_BOUGHT, {"id": value, "price": p, "shells": world.state.shells,
		"relic": room.market_relic if value == RELIC_ITEM else ""})
	match value:
		"hoi_mau":
			world.heal_player(roundi(float(world.player.hp_max) * world.rules.econ("cho/hoi_mau/ti_le", 0.3)))
		"doi_the":
			world.state.rerolls_free += roundi(world.rules.econ("cho/doi_the/so_luot", 1.0))
		RELIC_ITEM:
			world.gain_relic(room.market_relic)
		"ky_nang_quy":
			room.card_context = "market"
			world.end_decision()
			world.offer_market_cards()
			return ""
	world.end_decision()
	open(world)
	return ""
