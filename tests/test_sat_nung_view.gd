extends RefCounted
## Hình Khối Sắt Nung (Ngư Tinh pha 3, 03 §3.3) — `src/view/forge_view.gd` + mảnh đầu theo miệng/pha ở `ChainView` (bao-cao/2026-10-28-kiem-c1-pixel3.md:
## pha 3 lò trông như pha 1, không thấy khối đang mang / đang bay). View chỉ đọc lõi: không đổi trạng thái World.

const NT := preload("res://tests/test_ngu_tinh.gd")
const BT := preload("res://tests/test_ai_ban_thang.gd")


func _view(top: bool) -> ForgeView:
	var v := ForgeView.new()
	v.setup(UiKit.frames(), top)
	return v


func test_lo_nguoi_pha_1_2_lua_pha_3(t: Object) -> bool:
	var w := NT.boss_world(30, false, true)
	var ai := NT.boss_ai(w)
	var v := _view(false)
	NT.to_phase(w, 2)
	v.update_forges(w, 0.0, 0.016, w.player.pos)
	t.check(not v.lit, "pha 2: lò nguội (không vẽ lửa)")
	t.eq(v.forges.size(), 0, "pha 2: không có lò nào được vẽ")
	w.player.pos = Vector2(128, 300)
	NT.to_phase(w, 3)
	v.update_forges(w, 0.0, 0.016, w.player.pos)
	t.check(v.lit, "pha 3: lò bật lửa")
	t.eq(v.ready_count(), 2, "pha 3: cả hai lò có sắt")
	for f in v.forges:
		var side := float(f["side"])
		t.check(Vector2(f["mouth"]).x * side > Vector2(f["at"]).x * side, "miệng lò nằm phía tường (lò gạch nướng ở ô ngoài)")
	# Nhặt ở lò 0 → lò 0 hồi (không còn sắt), khối lên đầu
	w.player.pos = NT.forge_at(w, 0)
	BT.run(w, 1)
	t.check(ai.carry_iron, "đã nhặt")
	var hash_before := w.state_hash()
	v.update_forges(w, 0.0, 0.016, w.player.pos)
	var top := _view(true)
	top.update_forges(w, 0.0, 0.016, w.player.pos)
	t.eq(v.ready_count(), 1, "lò vừa lấy: đang hồi")
	t.check(float(v.forges[0]["cd_k"]) < 0.05, "cung hồi bắt đầu từ 0")
	t.check(top.carry, "khối trên đầu Long Quân")
	t.check(top.carry_at.y < w.player.pos.y - 20.0, "khối nằm cao hơn đầu")
	t.eq(w.state_hash(), hash_before, "view không đổi trạng thái lõi")
	# Miệng há + đường thẳng tới đầu → vạch "đòn kế là ném"; miệng khép → không vạch
	var b := w.get_boss()
	ai.mouth = 2
	b.weak_open = true
	top.update_forges(w, 0.0, 0.016, w.player.pos)
	t.check(top.aim_to != Vector2.INF, "miệng há: vạch ném tới miệng")
	b.weak_open = false
	top.update_forges(w, 0.0, 0.016, w.player.pos)
	t.check(top.aim_to == Vector2.INF, "miệng khép: không vạch")
	v.free()
	top.free()
	return true


func test_khoi_bay_va_tan(t: Object) -> bool:
	var w := NT.boss_world(31, false, true)
	var ai := NT.boss_ai(w)
	NT.to_phase(w, 3)
	var top := _view(true)
	ai.iron_flying = true
	ai.iron_pos = Vector2(100, 250)
	ai.iron_vel = Vector2(0, -200)
	top.update_forges(w, 0.01, 0.016, w.player.pos)
	t.check(top.flying, "khối đang bay được vẽ")
	t.near(top.fly_at.y, 252.0, 0.01, "nội suy pos − vel·lag")
	t.check(top.fly_dir.dot(Vector2.UP) > 0.99, "xoay theo hướng bay")
	ai.iron_flying = false
	top.miss_at(Vector2(100, 200))
	top.update_forges(w, 0.0, 0.016, w.player.pos)
	t.check(not top.flying, "hết bay")
	top.update_forges(w, 0.0, 0.6, w.player.pos)
	top.clear()
	top.free()
	return true


## Đầu Ngư Tinh theo miệng + pha (`mieng_khung`, `hau_to_pha` của trum/ngu_tinh.png): há → dau_ha_p3, choáng → dau_choang_p3.
func test_dau_theo_mieng_va_pha(t: Object) -> bool:
	var w := NT.boss_world(32, false, true)
	var ai := NT.boss_ai(w)
	var b := w.get_boss()
	NT.to_phase(w, 3)
	var meta: Dictionary = UiKit.frames().get("trum/ngu_tinh.png", {})
	var sh := {"manh": meta.get("manh", {})}
	ai.mouth = 0
	b.weak_open = false
	t.eq(ChainView._phase_piece(sh, ChainView._mouth_piece(b, meta), "_p3"), "dau_khep_p3", "khép pha 3")
	ai.mouth = 2
	b.weak_open = true
	t.eq(ChainView._phase_piece(sh, ChainView._mouth_piece(b, meta), "_p3"), "dau_ha_p3", "há (điểm yếu mở) pha 3")
	b.weak_open = false
	t.eq(ChainView._mouth_piece(b, meta), "dau_ha_bao", "há gầm, điểm yếu đóng → báo")
	ai.iron_stunned = true
	t.eq(ChainView._phase_piece(sh, ChainView._mouth_piece(b, meta), "_p3"), "dau_choang_p3", "choáng sắt nung pha 3")
	ai.iron_stunned = false
	t.eq(ChainView._mouth_piece(b, {}), "", "tờ không có mieng_khung → luật cũ")
	return true
