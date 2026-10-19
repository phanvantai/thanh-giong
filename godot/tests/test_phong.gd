extends RefCounted
## Test phòng (luồng G): mọi sơ đồ data/phong/*.json đúng luật docs/07 §6 (kích thước, viền, P, flood-fill, điểm hiện, luật theo `loai`),
## data/chuong.json khớp docs/02 §1.1 + 03 §3.1 cho phòng 1–10 chương 1 (M1), luật "không trùng 5 sơ đồ chiến đấu gần nhất" (02 §1.1)
## chạy qua World/RoomRunner thật.
## Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.

const LOAI: PackedStringArray = ["chien_dau", "phu", "trum", "mieu", "cho", "huong_dan"]
const KY_TU: String = ".#~,^PDsbhLTMCB"
## Quái chương 1 theo docs/03 §2.1 (id → giá). Chép từ tài liệu, không đọc quai.json (luồng B đang thêm quái song song).
const QUAI_C1: Dictionary = {"tom_binh": 1, "cua_da": 2, "sua_lua": 2, "ca_kiem": 2, "oc_muon_hon": 2}
## Mọi quái thường có trong docs/03 §2 (cho `quai_cho_phep` / `gioi_han` / `uu_tien` của chương 2–3 sau này).
const QUAI_DOCS: PackedStringArray = [
	"tom_binh", "cua_da", "sua_lua", "ca_kiem", "oc_muon_hon",
	"cao_lua", "ma_troi", "doi_dem", "ho_ly", "yeu_binh",
	"nam_doc", "re_quy", "ong_vo_ve", "khi_nem", "moc_nhan",
]
## Loại phòng 1–10 chương 1 (docs/02 §1.1) và số đợt.
const LOAI_PHONG_1_10: PackedStringArray = ["chien_dau", "chien_dau", "chien_dau", "chien_dau", "mieu",
	"chien_dau", "chien_dau", "chien_dau", "chien_dau", "phu"]
const DOT_PHONG_1_10: Array[int] = [1, 1, 1, 1, 0, 1, 1, 1, 1, 0]
const DIEM_CACH_P_TOI_THIEU: float = 48.0
const HB_TOI_DA_MAC_DINH: float = 8.0      # Cua Đá (03 §2.1), lớn nhất chương 1
const SO_DO_CHIEN_DAU_M1: int = 6           # docs/08 §1: ≥ 6 sơ đồ c1_* ở M1
const GAN_DAY: int = 5                      # không trùng 5 sơ đồ chiến đấu gần nhất
const DIR4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


# ---------------------------------------------------------------- Tiện ích

func _rules() -> RulesData:
	return RulesData.get_default()


func _co_file(id: String) -> bool:
	return FileAccess.file_exists("res://data/phong/%s.json" % id)


## Ký tự thô của lưới ở ô c ("#" nếu ngoài lưới).
func _ky_tu(rows: Array, c: Vector2i) -> String:
	if c.y < 0 or c.y >= rows.size():
		return "#"
	var row := str(rows[c.y])
	if c.x < 0 or c.x >= row.length():
		return "#"
	return row[c.x]


## Các ô mang ký tự ch.
func _o_co(rows: Array, ch: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in rows.size():
		var row := str(rows[y])
		for x in row.length():
			if row[x] == ch:
				out.append(Vector2i(x, y))
	return out


## Flood-fill 4 hướng từ `from` theo luật đi của Grid (cửa đóng). Trả mảng W × H, 1 = tới được.
func _lan(g: Grid, from: Vector2i, flying: bool) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(Grid.W * Grid.H)
	if g.blocks_walk(from, flying):
		return seen
	seen[from.y * Grid.W + from.x] = 1
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for d in DIR4:
			var n := c + d
			if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H:
				continue
			if seen[n.y * Grid.W + n.x] == 1 or g.blocks_walk(n, flying):
				continue
			seen[n.y * Grid.W + n.x] = 1
			queue.append(n)
	return seen


func _toi(seen: PackedByteArray, c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return false
	return seen[c.y * Grid.W + c.x] == 1


## Có ít nhất một ô kề (4 hướng) của c tới được.
func _ke_toi(seen: PackedByteArray, c: Vector2i) -> bool:
	for d in DIR4:
		if _toi(seen, c + d):
			return true
	return false


## Điểm `b`/`B` đặt giữa nước (mọi ô kề là `~` hoặc điểm khác): Grid coi là sàn nhưng không ai đi bộ tới — không tính "ô bị bao kín".
func _diem_giua_nuoc(rows: Array, c: Vector2i) -> bool:
	if not _ky_tu(rows, c) in ["b", "B"]:
		return false
	for d in DIR4:
		if not _ky_tu(rows, c + d) in ["~", "b", "B"]:
			return false
	return true


## Các khối liền (4 hướng) của ký tự ch. `bo_vien`: bỏ khối chạm viền (tường bao). Mỗi khối là mảng ô.
func _khoi(rows: Array, ch: String, bo_vien: bool) -> Array:
	var seen := {}
	var out: Array = []
	for c0 in _o_co(rows, ch):
		if seen.has(c0):
			continue
		var khoi: Array[Vector2i] = [c0]
		seen[c0] = true
		var head := 0
		var cham_vien := false
		while head < khoi.size():
			var c := khoi[head]
			head += 1
			if c.x == 0 or c.y == 0 or c.x == Grid.W - 1 or c.y == Grid.H - 1:
				cham_vien = true
			for d in DIR4:
				var n := c + d
				if not seen.has(n) and _ky_tu(rows, n) == ch and n.x >= 0 and n.y >= 0 and n.x < Grid.W and n.y < Grid.H:
					seen[n] = true
					khoi.append(n)
		if not (bo_vien and cham_vien):
			out.append(khoi)
	return out


## Hình chữ nhật bao một khối: Rect2i(góc trên trái, kích thước).
func _bao(khoi: Array) -> Rect2i:
	var a := Vector2i(99, 99)
	var b := Vector2i(-1, -1)
	for c: Vector2i in khoi:
		a = Vector2i(mini(a.x, c.x), mini(a.y, c.y))
		b = Vector2i(maxi(b.x, c.x), maxi(b.y, c.y))
	return Rect2i(a, b - a + Vector2i.ONE)


## Kiểm: đúng `so` khối ch rời (bỏ tường bao), khối nào cũng kín đặc hình chữ nhật `co`.
func _kiem_khoi_vuong(t: Object, id: String, ch: String, so: int, co: Vector2i) -> Array:
	var ds := _khoi(_rules().room(id).get("luoi", []), ch, ch == "#")
	t.eq(ds.size(), so, "%s: %d khối '%s' rời (có %d)" % [id, so, ch, ds.size()])
	for k: Array in ds:
		var r := _bao(k)
		t.check(r.size == co and k.size() == co.x * co.y, "%s: khối '%s' ở %s là %d×%d đặc (có %s, %d ô)" % [id, ch, str(r.position), co.x, co.y, str(r.size), k.size()])
	return ds


func _hb_toi_da() -> float:
	var r := HB_TOI_DA_MAC_DINH
	for id: String in QUAI_C1:
		var row: Dictionary = _rules().enemies.get(id, {})
		if not row.is_empty():
			r = maxf(r, float(row.get("hb", 0)))
	return r


## Giá một đơn vị hiện: quai.json nếu đã có, không thì theo docs/03.
func _gia(id: String) -> int:
	var row: Dictionary = _rules().enemies.get(id, {})
	if not row.is_empty() and row.get("gia") != null:
		return int(row["gia"])
	return int(QUAI_C1.get(id, 1))


# ---------------------------------------------------------------- Mọi sơ đồ (07 §6)

func test_moi_so_do_dung_luat(t: Object) -> bool:
	var rules := _rules()
	var ids := rules.room_ids()
	t.check(ids.size() >= SO_DO_CHIEN_DAU_M1 + 2, "đủ sơ đồ trong data/phong (có %d)" % ids.size())
	for id in ids:
		_kiem_so_do(t, id, rules.room(id))
	return true


func _kiem_so_do(t: Object, id: String, m: Dictionary) -> void:
	t.eq(str(m.get("id", "")), id, "%s: trường id trùng tên file" % id)
	var loai := str(m.get("loai", ""))
	t.check(LOAI.has(loai), "%s: loai '%s' hợp lệ" % [id, loai])
	var chuong := int(m.get("chuong", -1))
	if id.begins_with("chung_") or id.begins_with("c0_"):
		t.eq(chuong, 0, "%s: sơ đồ dùng chung có chuong = 0" % id)
	elif id.length() > 2 and id[0] == "c" and id[1].is_valid_int():
		t.eq(chuong, int(id[1]), "%s: chuong khớp tiền tố c%s_" % [id, id[1]])
	var rows: Array = m.get("luoi", [])
	var g := Grid.from_rows(rows)
	t.eq(g.errors.size(), 0, "%s: lưới hợp lệ (16 × 26, ký tự, đúng 1 P): %s" % [id, ", ".join(g.errors)])
	if not g.errors.is_empty():
		return
	for y in Grid.H:
		var row := str(rows[y])
		for x in Grid.W:
			t.check(KY_TU.contains(row[x]), "%s: ký tự '%s' ở (%d,%d) có trong 07 §6" % [id, row[x], x, y])
	# Viền là # trừ cửa D (cửa chỉ ở hàng 0).
	var vien_sai := 0
	for y in Grid.H:
		for x in Grid.W:
			if x != 0 and y != 0 and x != Grid.W - 1 and y != Grid.H - 1:
				continue
			var ch := _ky_tu(rows, Vector2i(x, y))
			if ch == "#" or (ch == "D" and y == 0):
				continue
			vien_sai += 1
	t.eq(vien_sai, 0, "%s: viền là # (trừ D ở hàng 0)" % id)
	for c in _o_co(rows, "D"):
		t.eq(c.y, 0, "%s: cửa D ở hàng 0 (ô %s)" % [id, str(c)])
	# Flood-fill đi bộ từ P (cửa đóng): mọi ô đi được đều tới được, không ô nào bị bao kín.
	g.door_open = false
	var p := g.player_start
	var di := _lan(g, p, false)
	var bay := _lan(g, p, true)
	var kin: Array[Vector2i] = []
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			if g.blocks_walk(c, false) or _toi(di, c) or _diem_giua_nuoc(rows, c):
				continue
			kin.append(c)
	t.eq(kin.size(), 0, "%s: không ô đi được nào bị bao kín (%s)" % [id, str(kin.slice(0, 6))])
	# Vật thể: tới được ô kề mỗi trống T; tới được ô kề bàn thờ M / thúng C (ít nhất một ô của khối).
	for c in _o_co(rows, "T"):
		t.check(_ke_toi(di, c), "%s: tới được ô kề trống T %s" % [id, str(c)])
	for ch: String in ["M", "C"]:
		var khoi := _o_co(rows, ch)
		if not khoi.is_empty():
			t.check(khoi.any(func(o: Vector2i) -> bool: return _ke_toi(di, o)), "%s: tới được ô kề %s" % [id, ch])
	# Điểm hiện: không trong tường, tới được, cách P ≥ 48 px, hình tròn quái lớn nhất đứng vừa.
	var hb := _hb_toi_da()
	var tam_p := Grid.cell_center(p)
	for c in g.spawn_ground:
		t.check(_toi(di, c), "%s: điểm s %s đi bộ tới được từ P" % [id, str(c)])
		t.check(not g.circle_blocked(Grid.cell_center(c), hb, false), "%s: điểm s %s không chạm tường (hb %.0f)" % [id, str(c), hb])
	for c in g.spawn_air:
		t.check(_toi(bay, c), "%s: điểm b %s bay tới được từ P" % [id, str(c)])
		t.check(not g.circle_blocked(Grid.cell_center(c), hb, true), "%s: điểm b %s không chạm tường" % [id, str(c)])
	for c in g.spawn_high:
		t.check(_toi(di, c), "%s: điểm h %s tới được" % [id, str(c)])
	# Không đặt điểm s/b trong hốc: ≥ 3 ô kề (4 hướng) thông theo kiểu di chuyển. circle_blocked dùng "<" nên quái hb 8 vừa khít hốc
	# một ô vẫn qua kiểm ở trên, nhưng hình đè tường và quái hiện ra quay mặt vào tường.
	for pair: Array in [[g.spawn_ground, false, "s"], [g.spawn_air, true, "b"]]:
		for c: Vector2i in pair[0]:
			var thong := 0
			for d in DIR4:
				if not g.blocks_walk(c + d, bool(pair[1])):
					thong += 1
			t.check(thong >= 3, "%s: điểm %s %s không nằm trong hốc (%d/4 ô kề thông)" % [id, str(pair[2]), str(c), thong])
	var diem: Array[Vector2i] = []
	diem.append_array(g.spawn_ground)
	diem.append_array(g.spawn_air)
	diem.append_array(g.spawn_high)
	for c in diem:
		t.check(Grid.cell_center(c).distance_to(tam_p) >= DIEM_CACH_P_TOI_THIEU,
			"%s: điểm hiện %s cách P ≥ 48 px (%.0f)" % [id, str(c), Grid.cell_center(c).distance_to(tam_p)])
	# Dữ liệu quái của sơ đồ.
	var cho_phep: Array = m.get("quai_cho_phep", [])
	for q: Variant in cho_phep:
		t.check(QUAI_DOCS.has(str(q)), "%s: quai_cho_phep '%s' có trong docs/03 §2" % [id, str(q)])
	var gioi_han: Dictionary = m.get("gioi_han", {})
	for q: Variant in gioi_han:
		t.check(QUAI_DOCS.has(str(q)), "%s: gioi_han '%s' là quái có thật" % [id, str(q)])
		t.check((gioi_han[q] is float or gioi_han[q] is int) and float(gioi_han[q]) >= 0.0, "%s: gioi_han %s là số ≥ 0" % [id, str(q)])
	var uu_tien: Dictionary = m.get("uu_tien", {})
	for q: Variant in uu_tien:
		t.check(QUAI_DOCS.has(str(q)), "%s: uu_tien '%s' là quái có thật" % [id, str(q)])
		var u: Variant = uu_tien[q]
		if u is Dictionary and (u as Dictionary).has("diem"):
			var dk := str((u as Dictionary)["diem"])
			t.check(dk in ["s", "b", "h"], "%s: uu_tien.%s.diem là s/b/h" % [id, str(q)])
			t.check(not _o_co(rows, dk).is_empty(), "%s: uu_tien.%s chỉ điểm '%s' mà sơ đồ có" % [id, str(q), dk])
	_kiem_theo_loai(t, id, loai, m, rows, g, di)


func _kiem_theo_loai(t: Object, id: String, loai: String, m: Dictionary, rows: Array, g: Grid, di: PackedByteArray) -> void:
	var cua := _o_co(rows, "D")
	var so_diem := g.spawn_ground.size() + g.spawn_air.size()
	if loai != "trum":
		_kiem_cua(t, id, rows, g, di, cua)
	match loai:
		"chien_dau":
			t.check(so_diem >= 8, "%s: ≥ 8 điểm s/b (có %d)" % [id, so_diem])
			t.check(not g.spawn_ground.is_empty(), "%s: có điểm s" % id)
			var cho_phep: Array = m.get("quai_cho_phep", [])
			if cho_phep.has("khi_nem"):
				t.check(g.spawn_high.size() >= 3, "%s: có Khỉ Ném Quả thì ≥ 3 điểm h (có %d)" % [id, g.spawn_high.size()])
			if _la_so_do_phong_1(id):
				t.eq(_o_co(rows, "^").size(), 0, "%s: so_do_phong_1 không có gai" % id)
			# Đủ chỗ né: ≥ 50% ô bên trong đi bộ được.
			var trong := 0
			for y in range(1, Grid.H - 1):
				for x in range(1, Grid.W - 1):
					if not g.blocks_walk(Vector2i(x, y), false):
						trong += 1
			t.check(trong * 2 >= (Grid.W - 2) * (Grid.H - 2), "%s: ≥ 50%% sàn đi được (%d/%d)" % [id, trong, (Grid.W - 2) * (Grid.H - 2)])
		"phu":
			t.check(not g.boss_points.is_empty(), "%s: có điểm trùm B" % id)
			t.eq(so_diem, 0, "%s: phòng trùm phụ không có điểm hiện quái thường" % id)
		"trum":
			t.check(not g.boss_points.is_empty(), "%s: có điểm trùm B" % id)
			t.eq(cua.size(), 0, "%s: phòng trùm không có cửa D (thắng là sang tranh)" % id)
			if id == "c1_tru":
				t.eq(_o_co(rows, "L").size(), 2, "c1_tru: 2 lò rèn L")
			if id == "c3_tru":
				t.eq(_o_co(rows, "T").size(), 4, "c3_tru: 4 trống đồng T")
				for c in _o_co(rows, "T"):
					t.check(c.x in [3, 12] and c.y in [12, 21], "c3_tru: trống ở cột 3/12, hàng 12/21 (03 §5.1): %s" % str(c))
					t.check(_ke_toi(di, c), "c3_tru: tới được ô kề trống %s" % str(c))
		"mieu":
			t.check(not _o_co(rows, "M").is_empty(), "%s: có bàn thờ M" % id)
			t.eq(so_diem + g.spawn_high.size(), 0, "%s: Miếu không có điểm hiện (không có quái ở Miếu, 03 §1.4)" % id)
			t.check(_o_co(rows, "M").any(func(c: Vector2i) -> bool: return c.y <= Grid.H / 2), "%s: bàn thờ ở nửa trên" % id)
		"cho":
			t.check(not _o_co(rows, "C").is_empty(), "%s: có thúng C" % id)
			t.eq(so_diem + g.spawn_high.size(), 0, "%s: Chợ không có điểm hiện" % id)
		"huong_dan":
			t.check(g.spawn_ground.size() >= 4, "%s: ≥ 4 điểm s (có %d)" % [id, g.spawn_ground.size()])
			var giua := false
			for c in _o_co(rows, "#"):
				if c.x >= 4 and c.x <= Grid.W - 5 and c.y >= 6 and c.y <= Grid.H - 7:
					giua = true
			t.check(giua, "%s: có khối # giữa phòng (dạy chặn đạn, 05 §7.1)" % id)


## Cửa: đúng 3 ô liền ở hàng 0; tới được ô ngay dưới cửa khi cửa đóng; có đường từ P vào cửa khi cửa mở.
func _kiem_cua(t: Object, id: String, rows: Array, g: Grid, di: PackedByteArray, cua: Array[Vector2i]) -> void:
	t.eq(cua.size(), 3, "%s: cửa D đúng 3 ô" % id)
	if cua.size() != 3:
		return
	cua.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	t.check(cua[1].x == cua[0].x + 1 and cua[2].x == cua[1].x + 1, "%s: 3 ô cửa liền nhau" % id)
	for c in cua:
		t.check(_toi(di, c + Vector2i(0, 1)), "%s: tới được ô ngay dưới cửa %s" % [id, str(c)])
	g.door_open = true
	var duong := g.find_path(g.player_start, cua[1], false)
	g.door_open = false
	t.check(not duong.is_empty(), "%s: có đường đi bộ từ P tới cửa" % id)


func _la_so_do_phong_1(id: String) -> bool:
	for n: int in _rules().chapters:
		if str((_rules().chapter(n) as Dictionary).get("so_do_phong_1", "")) == id:
			return true
	return false


# ---------------------------------------------------------------- Ghi chú riêng từng sơ đồ (03 §3.1)

func test_ghi_chu_rieng_chuong_1(t: Object) -> bool:
	var rules := _rules()
	# c1_01 Bãi Cát: 4 tảng đá # rải (mỗi tảng 2 ô ngang, giữ từ M0b).
	_kiem_khoi_vuong(t, "c1_01", "#", 4, Vector2i(2, 1))
	# c1_02 Rạn San Hô: 4 cụm san hô # 2×2, không vật chắn # nào khác.
	_kiem_khoi_vuong(t, "c1_02", "#", 4, Vector2i(2, 2))
	# c1_03 Thuyền Đắm: thân thuyền # chéo giữa phòng — khối # lớn nhất trải ≥ 6 hàng, mỗi hàng lệch 1 cột cùng một chiều, qua hàng giữa.
	var than: Array = []
	for k: Array in _khoi(rules.room("c1_03").get("luoi", []), "#", true):
		if k.size() > than.size():
			than = k
	var bt := _bao(than)
	t.check(bt.size.y >= 6, "c1_03: thân thuyền trải ≥ 6 hàng (có %d)" % bt.size.y)
	t.check(bt.position.y <= Grid.H / 2 and bt.end.y > Grid.H / 2 - 1, "c1_03: thân thuyền qua giữa phòng (hàng %d–%d)" % [bt.position.y, bt.end.y - 1])
	var trai: Array[int] = []
	for y in range(bt.position.y, bt.end.y):
		var x_min := 99
		for c: Vector2i in than:
			if c.y == y:
				x_min = mini(x_min, c.x)
		trai.append(x_min)
	var buoc := trai[1] - trai[0] if trai.size() > 1 else 0
	t.check(absi(buoc) == 1, "c1_03: thân thuyền chéo (lệch %d cột mỗi hàng)" % buoc)
	for i in range(1, trai.size()):
		t.eq(trai[i] - trai[i - 1], buoc, "c1_03: thân thuyền chéo đều ở hàng %d" % (bt.position.y + i))
	# c1_07 Vũng Triều: 4 vũng ~ 3×3 rời nhau.
	_kiem_khoi_vuong(t, "c1_07", "~", 4, Vector2i(3, 3))
	# c1_08 Cột Đá: 12 cột # 2×2 xếp lưới 3 cột × 4 hàng.
	var cot := _kiem_khoi_vuong(t, "c1_08", "#", 12, Vector2i(2, 2))
	var cot_x := {}
	var cot_y := {}
	for k: Array in cot:
		cot_x[_bao(k).position.x] = true
		cot_y[_bao(k).position.y] = true
	t.eq(Vector2i(cot_x.size(), cot_y.size()), Vector2i(3, 4), "c1_08: lưới cột 3 cột × 4 hàng")
	# c1_04 Lạch Nước: dải nước ngang, 2 cầu; Cá Kiếm không hiện trên cầu → không điểm s ở hàng có nước.
	var m := rules.room("c1_04")
	var rows: Array = m.get("luoi", [])
	var nuoc_hang: Array[int] = []
	for c in _o_co(rows, "~"):
		if not nuoc_hang.has(c.y):
			nuoc_hang.append(c.y)
	t.check(nuoc_hang.size() >= 2, "c1_04: dải nước ~ ngang (≥ 2 hàng)")
	for c in _o_co(rows, "s"):
		t.check(not nuoc_hang.has(c.y), "c1_04: điểm s %s không nằm trên cầu" % str(c))
	var g := Grid.from_rows(rows)
	var cau := 0
	if not nuoc_hang.is_empty():
		var y := nuoc_hang[0]
		var x := 1
		while x < Grid.W - 1:
			if _ky_tu(rows, Vector2i(x, y)) != "~":
				cau += 1
				while x < Grid.W - 1 and _ky_tu(rows, Vector2i(x, y)) != "~":
					x += 1
			x += 1
	t.eq(cau, 2, "c1_04: 2 cầu đá qua lạch")
	t.check(g.errors.is_empty(), "c1_04: lưới hợp lệ")
	# c1_05 Hang Ngầm: tối đa 1 Cá Kiếm; hành lang rộng 8 ô.
	var m5 := rules.room("c1_05")
	t.eq(int((m5.get("gioi_han", {}) as Dictionary).get("ca_kiem", -1)), 1, "c1_05: gioi_han ca_kiem = 1")
	var r5: Array = m5.get("luoi", [])
	# Hàng 1–20: ô không phải # (bỏ hốc một ô — trên và dưới đều là #) là đúng một dải liền 8 ô, cột 4–11. Hàng 21–24 là cửa hang mở rộng.
	for y in range(1, 21):
		var o: Array[int] = []
		for x in Grid.W:
			var c := Vector2i(x, y)
			if _ky_tu(r5, c) == "#":
				continue
			if _ky_tu(r5, c + Vector2i(0, -1)) == "#" and _ky_tu(r5, c + Vector2i(0, 1)) == "#":
				continue
			o.append(x)
		t.check(o.size() == 8 and o[0] == 4 and o[7] == 11, "c1_05: hàng %d hành lang rộng 8 ô ở cột 4–11 (có %s)" % [y, str(o)])
	# c1_06 Bãi Nhím Biển: 10 ô gai.
	t.eq(_o_co(rules.room("c1_06").get("luoi", []), "^").size(), 10, "c1_06: 10 ô gai ^")
	# c1_07 Vũng Triều: 4 vũng 3×3 = 36 ô nước.
	t.eq(_o_co(rules.room("c1_07").get("luoi", []), "~").size(), 36, "c1_07: 4 vũng ~ 3×3")
	# c1_phu Hồ Thuồng Luồng: hồ ~ 6 × 10 (tính cả ô B giữa hồ), B trong hồ.
	var phu := rules.room("c1_phu")
	var rp: Array = phu.get("luoi", [])
	var ho := _o_co(rp, "~")
	var b_trum := _o_co(rp, "B")
	t.eq(ho.size() + b_trum.size(), 60, "c1_phu: hồ 6 × 10")
	var x0 := 99
	var x1 := -1
	var y0 := 99
	var y1 := -1
	for c in ho:
		x0 = mini(x0, c.x)
		x1 = maxi(x1, c.x)
		y0 = mini(y0, c.y)
		y1 = maxi(y1, c.y)
	t.eq(Vector2i(x1 - x0 + 1, y1 - y0 + 1), Vector2i(6, 10), "c1_phu: hồ là một khối 6 × 10")
	t.check(absf((x0 + x1) / 2.0 - 7.5) <= 0.5, "c1_phu: hồ giữa phòng theo chiều ngang")
	for c in b_trum:
		t.check(c.x >= x0 and c.x <= x1 and c.y >= y0 and c.y <= y1, "c1_phu: điểm trùm B nằm trong hồ")
	# Miếu: bàn thờ M ở giữa (theo chiều ngang).
	var mm := _o_co(rules.room("chung_mieu").get("luoi", []), "M")
	t.check(not mm.is_empty() and mm.all(func(c: Vector2i) -> bool: return c.x >= 6 and c.x <= 9), "chung_mieu: bàn thờ giữa phòng")
	return true


# ---------------------------------------------------------------- chuong.json (phòng 1–10 chương 1, M1)

func test_chuong_1_phong_1_10(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	t.check(not ch.is_empty(), "có chương 1")
	var thu_tu: Array = ch.get("thu_tu_phong", [])
	var dot: Array = ch.get("so_dot", [])
	t.eq(thu_tu.size(), 20, "thu_tu_phong 20 phòng")
	t.eq(dot.size(), 20, "so_dot 20 số")
	for i in 10:
		t.eq(str(thu_tu[i]) if i < thu_tu.size() else "", LOAI_PHONG_1_10[i], "phòng %d loại (02 §1.1)" % (i + 1))
		t.eq(int(dot[i]) if i < dot.size() else -1, DOT_PHONG_1_10[i], "phòng %d số đợt" % (i + 1))
	# Sơ đồ chiến đấu: ≥ 6 (M1), không trùng, đều tồn tại và là chien_dau của chương 1, gồm so_do_phong_1, lưới khác nhau.
	var pool: Array = ch.get("so_do_chien_dau", [])
	t.check(pool.size() >= SO_DO_CHIEN_DAU_M1, "≥ %d sơ đồ chiến đấu (có %d)" % [SO_DO_CHIEN_DAU_M1, pool.size()])
	t.check(pool.size() > GAN_DAY, "bể > %d sơ đồ để luật không trùng 5 gần nhất còn lựa chọn" % GAN_DAY)
	t.check(pool.size() <= 12, "≤ 12 sơ đồ chiến đấu mỗi chương (02 §1.1)")
	var p1 := str(ch.get("so_do_phong_1", ""))
	t.check(pool.has(p1), "so_do_phong_1 nằm trong bể so_do_chien_dau (03 §3.1)")
	var luoi_da_co := {}
	var seen := {}
	for v: Variant in pool:
		var id := str(v)
		t.check(not seen.has(id), "sơ đồ %s không lặp trong bể" % id)
		seen[id] = true
		t.check(_co_file(id), "có data/phong/%s.json" % id)
		if not _co_file(id):
			continue
		var m := rules.room(id)
		t.eq(str(m.get("loai", "")), "chien_dau", "%s là chien_dau" % id)
		t.eq(int(m.get("chuong", 0)), 1, "%s thuộc chương 1" % id)
		var key := "|".join(PackedStringArray(m.get("luoi", [])))
		t.check(not luoi_da_co.has(key), "%s: lưới khác các sơ đồ khác" % id)
		luoi_da_co[key] = true
	# Miếu, trùm phụ (M1). Chợ, trùm chương là M2: chỉ kiểm khi đã có file.
	for pair: Array in [["so_do_mieu", "mieu"], ["so_do_phu", "phu"], ["so_do_cho", "cho"], ["so_do_trum", "trum"]]:
		var id := str(ch.get(pair[0], ""))
		t.check(id != "", "chuong.%s có giá trị" % pair[0])
		if pair[0] in ["so_do_mieu", "so_do_phu"]:
			t.check(_co_file(id), "có sơ đồ %s (%s) cho M1" % [id, pair[0]])
		if _co_file(id):
			t.eq(str(rules.room(id).get("loai", "")), pair[1], "%s có loai %s" % [id, pair[1]])
	t.eq(str(ch.get("trum_phu", "")), "thuong_luong", "trùm phụ chương 1 là Thuồng Luồng")
	# Quái chương 1: đúng 5 quái docs/03 §2.1 (Ốc Con là quái phụ, không nằm trong danh sách rút).
	var quai: Array = ch.get("quai", [])
	t.eq(quai.size(), QUAI_C1.size(), "chương 1 có 5 quái")
	for id: String in QUAI_C1:
		t.check(quai.has(id), "chương 1 có quái %s" % id)
	# quai_tu_phong (khóa đề xuất của G, chờ trưởng nhóm chốt 07 §5; số cụ thể là của G, docs chưa cho): chỉ kiểm cấu trúc — khóa là quái
	# của chương, mỗi quái bắt đầu ở một phòng chiến đấu 1–9 (trước trùm phụ). Không chốt luật "phòng 1 chỉ quái giá 1" khi docs chưa có.
	var tu: Dictionary = ch.get("quai_tu_phong", {})
	for k: Variant in tu:
		t.check(quai.has(str(k)), "quai_tu_phong.%s là quái của chương" % str(k))
	for id: String in QUAI_C1:
		var r := int(tu.get(id, 1))
		t.check(r >= 1 and r <= 9, "%s xuất hiện từ phòng %d (1–9)" % [id, r])
		t.check(LOAI_PHONG_1_10[r - 1] == "chien_dau", "%s: phòng %d là phòng chiến đấu" % [id, r])
	# Từng phòng chiến đấu 1–10: còn quái để rút và ngân sách B(r) đủ mua ít nhất 1 đơn vị.
	for r in range(1, 11):
		if LOAI_PHONG_1_10[r - 1] != "chien_dau":
			continue
		var co: PackedStringArray = _quai_phong(ch, r)
		t.check(not co.is_empty(), "phòng %d có quái để rút" % r)
		var re_nhat := 99
		for id in co:
			re_nhat = mini(re_nhat, _gia(id))
		t.check(Spawner.budget(rules, r) >= re_nhat, "phòng %d: B(%d) = %d ≥ giá rẻ nhất %d" % [r, r, Spawner.budget(rules, r), re_nhat])
	# Tinh Anh phòng 1–10 Thường theo 02 §8: 0% ở 1–4, 8% ở 6–9 (bảng ở ngan_sach.json của luồng C).
	t.check(Spawner.elite_rate(rules, 1, "thuong") == 0.0 and Spawner.elite_rate(rules, 4, "thuong") == 0.0, "Tinh Anh 0% phòng 1–4")
	t.check(absf(Spawner.elite_rate(rules, 6, "thuong") - 0.08) < 0.0001 and absf(Spawner.elite_rate(rules, 9, "thuong") - 0.08) < 0.0001,
		"Tinh Anh 8% phòng 6–9")
	return true


## Quái được rút ở phòng r theo `quai_tu_phong` (vắng = từ phòng 1).
func _quai_phong(ch: Dictionary, r: int) -> PackedStringArray:
	var tu: Dictionary = ch.get("quai_tu_phong", {})
	var out := PackedStringArray()
	for v: Variant in ch.get("quai", []):
		var id := str(v)
		if int(tu.get(id, 1)) <= r:
			out.append(id)
	return out


# ---------------------------------------------------------------- Không trùng 5 sơ đồ chiến đấu gần nhất (02 §1.1, 07 §6)

func _header(seed_v: int) -> Dictionary:
	return {
		"phien_ban_luat": RunState.RULES_VERSION, "seed": str(seed_v), "chuong": 1, "do_kho": "thuong", "thu_thach": null,
		"cai_dat_luat": {"hoa_rong_tu_dong": false, "luot_dau_tien": false},
		"ho_so": {"mat_trong": {}, "vu_khi": {"lao_dong": 1}, "ky_nang_mo": []},
		"vu_khi_chon": "lao_dong", "go_loi": {"bat_tu": true},
	}


## Đi qua cả 20 phòng chương 1 bằng `World._exit_room` (đúng đường ra cửa của lượt thật: room_index += 1 rồi dựng phòng), gồm Miếu (5, 15),
## trùm phụ (10), Chợ (11, M2 chạy tạm), Tinh Anh (19), trùm (20), với nhiều seed. Kiểm sau mỗi phòng:
## - phòng rút sơ đồ chiến đấu (chiến đấu, Tinh Anh, phòng chạy tạm `placeholder` — người chơi thấy đúng sơ đồ đó): sơ đồ thuộc bể và không
##   trùng 5 sơ đồ đã hiện gần nhất;
## - Miếu / trùm phụ / trùm thật: dùng sơ đồ riêng của chương, KHÔNG đẩy gì vào `recent_maps`;
## - `recent_maps` luôn đúng bằng 5 sơ đồ chiến đấu đã hiện gần nhất, chỉ chứa id của `so_do_chien_dau`.
func test_khong_trung_5_so_do_gan_nhat(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var pool: Array = ch.get("so_do_chien_dau", [])
	var thu_tu: Array = ch.get("thu_tu_phong", [])
	var rieng := {"mieu": str(ch.get("so_do_mieu", "")), "phu": str(ch.get("so_do_phu", "")), "trum": str(ch.get("so_do_trum", ""))}
	var dung := {}
	var cac_chuoi := {}
	var da_qua := {}
	for seed_v in range(1, 41):
		var w := World.new()
		w.start(_header(seed_v))
		w.take_events()
		var chuoi: Array[String] = []
		t.eq(w.room.map_id, str(ch.get("so_do_phong_1", "")), "seed %d: phòng 1 dùng so_do_phong_1" % seed_v)
		chuoi.append(w.room.map_id)
		for r in range(2, thu_tu.size() + 1):
			var truoc: Array = w.state.recent_maps.duplicate()
			w._exit_room()
			w.take_events()
			t.eq(w.state.room_index, r, "seed %d: sang phòng %d" % [seed_v, r])
			var loai := str(thu_tu[r - 1])
			var m := w.room.map_id
			var rut := loai in ["chien_dau", "tinh_anh"] or w.room.placeholder
			da_qua[loai + ("_tam" if w.room.placeholder else "")] = true
			if rut:
				t.check(pool.has(m), "seed %d phòng %d (%s): sơ đồ %s thuộc so_do_chien_dau" % [seed_v, r, loai, m])
				t.check(not truoc.has(m), "seed %d phòng %d: %s không trùng 5 sơ đồ chiến đấu gần nhất %s" % [seed_v, r, m, str(truoc)])
				chuoi.append(m)
				dung[m] = true
			else:
				t.eq(w.state.recent_maps, truoc, "seed %d phòng %d (%s): không đẩy sơ đồ vào recent_maps" % [seed_v, r, loai])
				t.check(not pool.has(m), "seed %d phòng %d (%s): không dùng sơ đồ chiến đấu (%s)" % [seed_v, r, loai, m])
				if rieng.has(loai) and rules.has_room(str(rieng[loai])):
					t.eq(m, str(rieng[loai]), "seed %d phòng %d: dùng sơ đồ riêng của chương" % [seed_v, r])
			for v: Variant in w.state.recent_maps:
				t.check(pool.has(v), "seed %d phòng %d: recent_maps chỉ có sơ đồ chiến đấu (%s)" % [seed_v, r, str(v)])
			t.eq(w.state.recent_maps, chuoi.slice(maxi(0, chuoi.size() - GAN_DAY)),
				"seed %d phòng %d: recent_maps = 5 sơ đồ chiến đấu hiện gần nhất" % [seed_v, r])
		cac_chuoi["-".join(PackedStringArray(chuoi))] = true
	t.check(da_qua.has("mieu"), "đã đi qua Miếu thật (không chạy tạm)")
	t.eq(dung.size(), pool.size(), "40 seed dùng đủ mọi sơ đồ trong bể")
	t.check(cac_chuoi.size() >= 30, "chuỗi sơ đồ đa dạng theo seed (%d/40 khác nhau)" % cac_chuoi.size())
	# Cùng seed → cùng chuỗi (luồng RNG map tất định).
	var a := World.new()
	a.start(_header(7))
	var b := World.new()
	b.start(_header(7))
	for r in range(2, 11):
		a._exit_room()
		b._exit_room()
		t.eq(a.room.map_id, b.room.map_id, "cùng seed cùng sơ đồ phòng %d" % r)
	return true


## c1_05 "Tối đa 1 Cá Kiếm" (03 §3.1) tính cho cả phòng: rút c1_05 ở phòng 2 đợt (12) rồi hiện cả hai đợt, tổng Cá Kiếm ≤ gioi_han.
## Lúc `quai.json` chưa có `ca_kiem` (B chưa thêm) ca này không rút được Cá Kiếm nào — vẫn để sẵn, B thêm quái là có tác dụng.
func test_gioi_han_tinh_ca_phong(t: Object) -> bool:
	var rules := _rules()
	var toi_da := int((rules.room("c1_05").get("gioi_han", {}) as Dictionary).get("ca_kiem", -1))
	t.eq(toi_da, 1, "c1_05: gioi_han ca_kiem = 1")
	var so_lan := 0
	var co_ca_kiem := 0
	for seed_v in range(1, 301):
		var w := World.new()
		w.start(_header(seed_v))
		w.state.room_index = 11
		w._exit_room()
		if w.room.map_id != "c1_05":
			continue
		t.check(w.room.waves_total >= 2, "seed %d: phòng 12 có ≥ 2 đợt" % seed_v)
		while w.room.wave_index < w.room.waves_total:
			w.room._spawn_next_wave(w)
		var n := 0
		for e: Enemy in w.enemies:
			if e.kind == "ca_kiem":
				n += 1
		so_lan += 1
		co_ca_kiem += 1 if n > 0 else 0
		t.check(n <= toi_da, "seed %d: c1_05 phòng 12 cả 2 đợt có %d Cá Kiếm (≤ %d)" % [seed_v, n, toi_da])
	t.check(so_lan >= 10, "rút được c1_05 ở phòng 12 đủ lần (%d)" % so_lan)
	if not rules.enemies.has("ca_kiem"):
		print("    test_gioi_han_tinh_ca_phong: quai.json chưa có ca_kiem — ca này chưa rút được Cá Kiếm (%d lần c1_05)" % so_lan)
	return true


## pick_map thuần: danh sách gần đây đủ 5 sơ đồ thì không bao giờ chọn lại chúng.
func test_pick_map_bo_qua_gan_day(t: Object) -> bool:
	var rules := _rules()
	var pool: Array = rules.chapter(1).get("so_do_chien_dau", [])
	if pool.size() <= GAN_DAY:
		t.check(false, "bể quá nhỏ")
		return true
	var st := RunState.new()
	st.chapter = 1
	st.room_index = 7
	st.recent_maps = pool.slice(0, GAN_DAY)
	var rng := RandomNumberGenerator.new()
	for s in 200:
		rng.seed = s
		var m := RoomRunner.pick_map(rules, st, rng)
		t.check(pool.has(m) and not st.recent_maps.has(m), "seed %d: %s ngoài 5 sơ đồ gần đây" % [s, m])
	return true
