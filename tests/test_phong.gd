extends RefCounted
## Test phòng (luồng G): mọi sơ đồ assets/data/phong/*.json đúng luật docs/07 §6 (kích thước, viền, P, flood-fill, điểm hiện, luật theo `loai`)
## và luật thiết kế màn mới (bao-cao/phong-cach/thiet-ke-man/THIET_KE_MAN.md §3, §6, §7 — docs/06 §0.3): không ngõ cụt, không khe 1 ô,
## quái to (hb 8) đi được, bãi né 5 × 5, vùng vào phòng sạch, có vật che, ≤ 3 loại vật tương tác, phần lấp 20–45%, cửa lệch, điểm nhấn
## 8–12 ô, hình bóng các phòng khác nhau. assets/data/chuong.json khớp docs/02 §1.1 + 03 §3.1 cho đủ 20 phòng chương 1 (M2: 12 sơ đồ chiến đấu,
## Chợ, Tinh Anh 19, trùm Ngư Tinh `c1_tru`), mốc mở yếu tố + lọc cấp / khuôn của `RoomRunner.pick_map`, chuỗi rút phòng 1–10 (liệt kê hết)
## và 12–19 (mô phỏng nhiều seed); luật "không trùng 5 sơ đồ chiến đấu gần nhất" (02 §1.1) chạy qua World/RoomRunner thật.
## Quy ước tests/run_tests.gd: hàm test_*(t) gọi t.check / t.eq, trả true ở cuối.

const LOAI: PackedStringArray = ["chien_dau", "phu", "trum", "mieu", "cho", "huong_dan"]
## Ký tự lưới 07 §6 + vật tương tác THIET_KE_MAN §3.4 / §6 (`o x | n t z`).
const KY_TU: String = ".#~,^PDsbhLTMCBox|ntz=kG"   # `=` cửa cống, `k` bẫy kẹp: chương 2; `G` chiêng rừng: chương 3 (THIET_KE_MAN §4.1)
## Vật tương tác (tối đa 3 loại mỗi phòng, THIET_KE_MAN §3.1): vò, vò dầu, cọc, lưới, bãi triều, sò, nước nông, gai.
const VAT_TUONG_TAC: String = "ox|ntz,^=kG"
## Vật riêng chương 2 (THIET_KE_MAN §4.1, §4.3): cửa cống, bẫy kẹp — chương 1 không cần mốc mở.
const VAT_CHUONG_2: String = "=k"
## Vật riêng chương 3 (THIET_KE_MAN §4.1, §4.4): `G` chiêng rừng — chương 1 không dùng.
const VAT_CHUONG_3: String = "G"
## Bảy khuôn hình dạng phòng (THIET_KE_MAN §3.2).
const KHUON: PackedStringArray = ["bai_mo", "vet_cheo", "pheu_coc", "song_cau", "dong_ho_cat", "vong_dao", "loi_nuoc"]
## Quái chương 1 theo docs/03 §2.1 (id → giá). Chép từ tài liệu (quai.json có thì đọc giá ở đó).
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
const DOT_PHONG_1_10: Array[int] = [1, 2, 2, 2, 0, 2, 2, 2, 2, 0]   # story 007 (29/10 tối, nhịp phòng): 2–4, 6–9 hai đợt
## Đủ 20 phòng (docs/02 §1.1): 11 Chợ, 12–14 / 16–18 chiến đấu 3 đợt, 15 Miếu, 19 Tinh Anh 3 đợt (story 007; trước 2), 20 trùm.
const LOAI_PHONG_11_20: PackedStringArray = ["cho", "chien_dau", "chien_dau", "chien_dau", "mieu",
	"chien_dau", "chien_dau", "chien_dau", "tinh_anh", "trum"]
const DOT_PHONG_11_20: Array[int] = [0, 3, 3, 3, 0, 3, 3, 3, 3, 0]   # story 007: 12–19 ba đợt
const DIEM_CACH_P_TOI_THIEU: float = 48.0
const HB_TOI_DA_MAC_DINH: float = 8.0      # Cua Đá (03 §2.1), lớn nhất chương 1
const SO_DO_CHIEN_DAU_M1: int = 6           # docs/08 §1: ≥ 6 sơ đồ c1_* ở M1
const SO_DO_CHIEN_DAU_M2: int = 12          # docs/08 §1 M2: đủ 12 sơ đồ c1_* (02 §1.1 "12 sơ đồ của chương")
## Sơ đồ chiến đấu thêm ở M2 (phòng 12–19, cấp 3): không rút được trước phòng 12.
const SO_DO_M2: PackedStringArray = ["c1_10", "c1_11", "c1_12"]
## Phòng rút sơ đồ chiến đấu (02 §1.1): 1–4, 6–9, 12–14, 16–18, 19 (Tinh Anh).
const PHONG_RUT: Array[int] = [1, 2, 3, 4, 6, 7, 8, 9, 12, 13, 14, 16, 17, 18, 19]
const GAN_DAY: int = 5                      # không trùng 5 sơ đồ chiến đấu gần nhất
## THIET_KE_MAN §2, §3.5, §3.6, §7 (bắt buộc và chỉ báo dùng làm luật cho sơ đồ của luồng G).
const LAP_TOI_THIEU: float = 0.20           # phần lấp (ô chặn đi bộ, gồm viền) — hình bóng đọc được ở 64 px
const LAP_TOI_DA: float = 0.45
## Phòng trùm phụ: hồ là sàn đấu chiếm ≥ 1/3 lòng phòng (chơi thử M1 lượt 1, người chơi 1 T4) — viền 80 ô + hồ 112 ô đã 46%; nước sâu không
## che hình bóng (đạn bay qua, sóng in sáng) nên trần phần lấp của `phu` nới tới 55%. Cùng trần cho `trum` (c1_tru: biển hàng 0–8 là sàn đấu
## của Ngư Tinh) và `cho` (Chợ: cầu tàu giữa biển, không quái — không cần chỗ né).
const LAP_TOI_DA_PHU: float = 0.55
## Phần lấp trong lòng: ô chặn đi bộ (#, ~, vò, cọc, sò…) trong 14 × 24 ô bỏ hàng/cột viền, trên 336. Viền + cửa một mình đã là 19% toàn lưới
## nên LAP_TOI_THIEU gần như không lọc gì; hình bóng chỉ nhận ra ở 64 px khi lòng phòng có khối (review chéo 19/10: c1_09 cũ 6%).
const LAP_TRONG_TOI_THIEU: float = 0.08
## Phần cảnh: ô chặn đi bộ + nước nông / lưới / bãi triều trên cả lưới (chơi thử M1 lượt 1, giám đốc mỹ thuật C1 'bỏ hộp cát', 19/10).
const PHAN_CANH_TOI_THIEU: float = 0.375     # ≥ 156/416 ô (Miếu 158)
## Điểm nhấn chính vẽ chồng lên ô chặn của nó (THIET_KE_MAN §3.5): ô sàn trống (., s, b, P còn là sàn) trong hình chữ nhật ≤ 20%.
## Miễn các loại vẽ phẳng trên chỗ đi được (cầu đá, am Miếu): phần sàn chỉ trang trí thấp, không viền ("có viền = có luật").
const DIEM_NHAN_SAN_TOI_DA: float = 0.20
const DIEM_NHAN_TREN_SAN: PackedStringArray = ["cau_da", "am_da"]
## Bẫy hai phía (vò dầu, gai, bãi triều) không bao giờ ở lối duy nhất tới cửa (§3.6): coi các ô này là chặn mà P vẫn tới được dưới cửa.
const BAY_HAI_PHIA: String = "x^tk"   # + bẫy kẹp `k` (chương 2)
## Sơ đồ gốc mà THIET_KE_MAN §5 chỉ cho vào "bể 6–9 và 12–18" (m3, m5, m6): không được rút ở phòng 2–4.
const CHI_TU_PHONG_6: PackedStringArray = ["c1_09", "c1_05", "c1_02"]
const CHE_CHAN_TOI_THIEU: float = 0.25      # tỉ lệ ô đi được có vật chặn đạn trong 2 ô
const CHE_CHAN_TOI_DA: float = 0.80
const THAY_P_TOI_DA: float = 0.75           # tỉ lệ điểm hiện nhìn thẳng thấy P lúc vào phòng
const SAN_CHAM_TOI_DA: float = 0.35         # nước nông + lưới + bãi triều trên số ô đi được
const DIEM_NHAN_O: Vector2i = Vector2i(8, 12)   # điểm nhấn chính chiếm 8–12 ô (06 §0.3)
const HINH_BONG_KHAC_TOI_THIEU: int = 30    # hai sơ đồ của một chương khác nhau ≥ 30 ô chặn (≈ 7% lưới)
const VO_TOI_DA: int = 4
const VO_DAU_TOI_DA: int = 3
const VO_DAU_CACH_P: float = 4.0            # ô
const DIR4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


# ---------------------------------------------------------------- Tiện ích

func _rules() -> RulesData:
	return RulesData.get_default()


func _co_file(id: String) -> bool:
	return FileAccess.file_exists("res://assets/data/phong/%s.json" % id)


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


func _trong_luoi(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < Grid.W and c.y < Grid.H


## Flood-fill 4 hướng từ `from` theo luật đi của Grid (cửa theo `g.door_open`). Trả mảng W × H, 1 = tới được.
## Vật phá được (vò, vò dầu, sò) chặn như còn nguyên — trường hợp xấu nhất (THIET_KE_MAN §3.6.1).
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
			if not _trong_luoi(n):
				continue
			if seen[n.y * Grid.W + n.x] == 1 or g.blocks_walk(n, flying):
				continue
			seen[n.y * Grid.W + n.x] = 1
			queue.append(n)
	return seen


func _toi(seen: PackedByteArray, c: Vector2i) -> bool:
	if not _trong_luoi(c):
		return false
	return seen[c.y * Grid.W + c.x] == 1


## Có ít nhất một ô kề (4 hướng) của c tới được.
func _ke_toi(seen: PackedByteArray, c: Vector2i) -> bool:
	for d in DIR4:
		if _toi(seen, c + d):
			return true
	return false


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
				if not seen.has(n) and _trong_luoi(n) and _ky_tu(rows, n) == ch:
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


## Mặt nạ hình bóng: 1 = ô chặn đi bộ (cửa đóng, vật còn nguyên, điểm `b`/`B` giữa nước là nước). Đây là thứ còn lại khi thu nhỏ 64 px.
func _mat_na(g: Grid) -> PackedByteArray:
	var m := PackedByteArray()
	m.resize(Grid.W * Grid.H)
	var mo := g.door_open
	g.door_open = false
	for y in Grid.H:
		for x in Grid.W:
			m[y * Grid.W + x] = 1 if g.blocks_walk(Vector2i(x, y), false) else 0
	g.door_open = mo
	return m


## Loại vật tương tác có trong lưới (chuỗi ký tự đã sắp).
func _vat_co(rows: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for i in VAT_TUONG_TAC.length():
		var ch := VAT_TUONG_TAC[i]
		if not _o_co(rows, ch).is_empty():
			out.append(ch)
	out.sort()
	return out


## Sơ đồ của chương `n` (mặc định 1) theo luật thiết kế màn mới (bể chiến đấu + Miếu + trùm phụ + Chợ + trùm). test_chuong_2 gọi với n = 2.
func _so_do_thiet_ke_moi(n: int = 1) -> PackedStringArray:
	var ch := _rules().chapter(n)
	var out := PackedStringArray()
	for v: Variant in ch.get("so_do_chien_dau", []):
		out.append(str(v))
	for k: String in ["so_do_mieu", "so_do_phu", "so_do_cho", "so_do_trum"]:
		var id := str(ch.get(k, ""))
		if id != "" and _co_file(id) and not out.has(id):
			out.append(id)
	return out


## Sơ đồ `id` có được `pick_map` rút ở phòng `r` không (bỏ qua luật gần đây): mọi ký tự vật đã mở (`yeu_to_tu_phong`), `cap` ≤
## `cap_toi_da_theo_phong[r − 1]` (0 = không lọc), và — khi lõi đã đọc khóa này (`_lo_doc_tu_phong`) — `so_do_tu_phong[id]` ≤ r.
func _rut_duoc(rules: RulesData, ch: Dictionary, id: String, r: int) -> bool:
	var mo: Dictionary = ch.get("yeu_to_tu_phong", {})
	if not mo.is_empty() and not RoomRunner.map_unlocked(rules, id, mo, r):
		return false
	var caps: Array = ch.get("cap_toi_da_theo_phong", [])
	if r - 1 < caps.size() and int(caps[r - 1]) > 0 and int(rules.room(id).get("cap", 1)) > int(caps[r - 1]):
		return false
	if _lo_doc_tu_phong(rules) and int((ch.get("so_do_tu_phong", {}) as Dictionary).get(id, 1)) > r:
		return false
	return true


var _tu_phong_cache: int = -1

## Lõi (`RoomRunner.pick_map`) đã đọc `chuong.so_do_tu_phong` chưa (khóa G đề nghị A ở M2): dò bằng chính pick_map — phòng 12, chưa gặp sơ đồ nào,
## 400 seed — có rút ra sơ đồ mà `so_do_tu_phong` > 12 không. Chưa đọc thì test mô phỏng đúng pick_map hiện tại và in cảnh báo (không đỏ).
func _lo_doc_tu_phong(rules: RulesData) -> bool:
	if _tu_phong_cache >= 0:
		return _tu_phong_cache == 1
	var ch := rules.chapter(1)
	var tu: Dictionary = ch.get("so_do_tu_phong", {})
	var muon := {}
	for k: Variant in tu:
		if int(tu[k]) > 12:
			muon[str(k)] = true
	_tu_phong_cache = 1
	if muon.is_empty():
		return true
	var st := RunState.new()
	st.chapter = 1
	st.room_index = 12
	var rng := RandomNumberGenerator.new()
	for s in 400:
		rng.seed = s
		if muon.has(RoomRunner.pick_map(rules, st, rng)):
			_tu_phong_cache = 0
			push_warning("test_phong: RoomRunner.pick_map chưa đọc chuong.so_do_tu_phong (đề nghị G → A M2) — %s rút được từ phòng 12" % str(muon.keys()))
			break
	return _tu_phong_cache == 1


var _toi_thieu_cache: int = -1

## Lõi đã đọc `chuong.cap_toi_thieu_theo_phong` chưa (đề nghị G → A, review chéo M2): dò bằng pick_map trên bản RulesData riêng BỎ
## `trong_so_so_do` (lớp đỡ cấp 1/2 ×0 che mất chặn dưới) — phòng 19, chưa gặp sơ đồ nào, 300 seed: rút ra sơ đồ cấp < chặn dưới là chưa đọc.
func _lo_doc_cap_toi_thieu() -> bool:
	if _toi_thieu_cache >= 0:
		return _toi_thieu_cache == 1
	var rieng := RulesData.load_dir(RulesData.DATA_DIR)
	var ch: Dictionary = rieng.chapters[1]
	ch.erase("trong_so_so_do")
	var san: Array = ch.get("cap_toi_thieu_theo_phong", [])
	_toi_thieu_cache = 1
	if san.size() < 19 or int(san[18]) <= 1:
		return true
	var st := RunState.new()
	st.chapter = 1
	st.room_index = 19
	var rng := RandomNumberGenerator.new()
	for s in 300:
		rng.seed = s
		if int(rieng.room(RoomRunner.pick_map(rieng, st, rng)).get("cap", 1)) < int(san[18]):
			_toi_thieu_cache = 0
			push_warning("test_phong: CHỜ A — RoomRunner.pick_map chưa đọc chuong.cap_toi_thieu_theo_phong (đề nghị G → A, review chéo M2); "
				+ "nhịp 16–18 chỉ kiểm phần lớp đỡ trong_so_so_do làm được")
			break
	return _toi_thieu_cache == 1


# ---------------------------------------------------------------- Mọi sơ đồ (07 §6)

func test_moi_so_do_dung_luat(t: Object) -> bool:
	var rules := _rules()
	var ids := rules.room_ids()
	t.check(ids.size() >= SO_DO_CHIEN_DAU_M2 + 4, "đủ sơ đồ trong assets/data/phong: 12 chiến đấu + Miếu, trùm phụ, Chợ, trùm (có %d)" % ids.size())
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
			t.check(KY_TU.contains(row[x]), "%s: ký tự '%s' ở (%d,%d) có trong 07 §6 / THIET_KE_MAN §6" % [id, row[x], x, y])
	# Viền là # hoặc ~ (biển mở, THIET_KE_MAN §2.1); cửa D chỉ ở hàng 0. Đạn bay qua ~ ở viền thì tan ở mép lưới (ngoài lưới = tường).
	var vien_sai: Array[Vector2i] = []
	for y in Grid.H:
		for x in Grid.W:
			if x != 0 and y != 0 and x != Grid.W - 1 and y != Grid.H - 1:
				continue
			var ch := _ky_tu(rows, Vector2i(x, y))
			if ch == "#" or ch == "~" or (ch == "D" and y == 0):
				continue
			vien_sai.append(Vector2i(x, y))
	t.eq(vien_sai.size(), 0, "%s: viền là # / ~ (D ở hàng 0): ô sai %s" % [id, str(vien_sai.slice(0, 4))])
	for c in _o_co(rows, "D"):
		t.eq(c.y, 0, "%s: cửa D ở hàng 0 (ô %s)" % [id, str(c)])
	# Flood-fill đi bộ từ P (cửa đóng, vật còn nguyên): mọi ô đi được đều tới được, không ô nào bị bao kín.
	g.door_open = false
	var p := g.player_start
	var di := _lan(g, p, false)
	var bay := _lan(g, p, true)
	var kin: Array[Vector2i] = []
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			if g.blocks_walk(c, false) or _toi(di, c):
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
	# Điểm hiện: không trong tường, tới được (BFS đi bộ cho s/h, bay cho b), cách P ≥ 48 px, hình tròn quái lớn nhất đứng vừa.
	var hb := _hb_toi_da()
	var tam_p := Grid.cell_center(p)
	for c in g.spawn_ground:
		t.check(_toi(di, c), "%s: điểm s %s đi bộ tới được từ P" % [id, str(c)])
		t.check(not g.circle_blocked(Grid.cell_center(c), hb, false), "%s: điểm s %s không chạm tường (hb %.0f)" % [id, str(c), hb])
		t.eq(g.tile(c), Grid.FLOOR, "%s: điểm s %s trên sàn (không trên gai / nước / vật)" % [id, str(c)])
	for c in g.spawn_air:
		t.check(_toi(bay, c), "%s: điểm b %s bay tới được từ P" % [id, str(c)])
		t.check(not g.circle_blocked(Grid.cell_center(c), hb, true), "%s: điểm b %s không chạm tường" % [id, str(c)])
	for c in g.spawn_high:
		t.check(_toi(di, c), "%s: điểm h %s tới được" % [id, str(c)])
	# Không đặt điểm s/b trong hốc: ≥ 3 ô kề (4 hướng) thông theo kiểu di chuyển.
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
	# Không ngõ cụt, không khe rộng 1 ô (THIET_KE_MAN §3.6.2) — mọi loại phòng. Cửa coi như mở; hàng 0 bỏ qua.
	_kiem_goc_chet(t, id, g)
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


## Ngõ cụt = ô đi được chỉ có ≤ 1 ô kề đi được (hàng > 1); khe 1 ô = ô đi được bị chặn cả trái–phải hoặc cả trên–dưới (hàng > 0).
func _kiem_goc_chet(t: Object, id: String, g: Grid) -> void:
	var mo := g.door_open
	g.door_open = true
	var cut: Array[Vector2i] = []
	var khe: Array[Vector2i] = []
	for y in range(1, Grid.H):
		for x in Grid.W:
			var c := Vector2i(x, y)
			if g.blocks_walk(c, false):
				continue
			var thong := 0
			for d in DIR4:
				if not g.blocks_walk(c + d, false):
					thong += 1
			if thong <= 1 and y > 1:
				cut.append(c)
			var ngang := g.blocks_walk(c + Vector2i(-1, 0), false) and g.blocks_walk(c + Vector2i(1, 0), false)
			var doc := g.blocks_walk(c + Vector2i(0, -1), false) and g.blocks_walk(c + Vector2i(0, 1), false)
			if ngang or doc:
				khe.append(c)
	g.door_open = mo
	t.eq(cut.size(), 0, "%s: không ngõ cụt (%s)" % [id, str(cut.slice(0, 4))])
	t.eq(khe.size(), 0, "%s: không khe rộng 1 ô (%s)" % [id, str(khe.slice(0, 4))])


## Mặt nạ ô đi bộ được (cửa mở; vật phá được coi như còn — trường hợp xấu nhất, §3.6 luật 1).
func _mat_na_di(g: Grid) -> PackedByteArray:
	var mo := g.door_open
	g.door_open = true
	var walk := PackedByteArray()
	walk.resize(Grid.W * Grid.H)
	for y in Grid.H:
		for x in Grid.W:
			if not g.blocks_walk(Vector2i(x, y), false):
				walk[y * Grid.W + x] = 1
	g.door_open = mo
	return walk


## Túi cụt (review chéo M2: bờ phải c1_phu sâu 11 hàng, một lối ra 2 ô — `_kiem_goc_chet` chỉ bắt ô ≤ 1 láng giềng): bỏ một đoạn thẳng
## 1–2 ô đi được (ngang hoặc dọc, không chứa P) mà phần lưới không còn tới được P có ô cách đoạn bỏ > 3 bước — tức một vùng chỉ có lối ra
## hẹp hơn 3 ô và sâu hơn 3 ô. Trả mảng [độ sâu, đoạn bỏ, số ô] (vùng sâu nhất cho mỗi đoạn), rỗng nếu không có.
func _tui_cut(g: Grid) -> Array:
	var walk := _mat_na_di(g)
	var p := g.player_start
	var out: Array = []
	var mark := PackedInt32Array()
	mark.resize(Grid.W * Grid.H)
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			if walk[y * Grid.W + x] == 0:
				continue
			for seg: Array in [[c], [c, c + Vector2i(1, 0)], [c, c + Vector2i(0, 1)]]:
				var ok := true
				for s: Vector2i in seg:
					if s.x >= Grid.W or s.y >= Grid.H or walk[s.y * Grid.W + s.x] == 0 or s == p:
						ok = false
				if not ok:
					continue
				# BFS từ P bỏ qua đoạn: mark 1 = tới được P.
				mark.fill(0)
				for s: Vector2i in seg:
					mark[s.y * Grid.W + s.x] = 2
				var q: Array[Vector2i] = [p]
				mark[p.y * Grid.W + p.x] = 1
				var i := 0
				while i < q.size():
					var cc := q[i]
					i += 1
					for d in DIR4:
						var n := cc + d
						if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H:
							continue
						var k := n.y * Grid.W + n.x
						if walk[k] == 1 and mark[k] == 0:
							mark[k] = 1
							q.append(n)
				# Độ sâu vùng bị cắt: BFS từ đoạn bỏ qua các ô chưa tới P.
				var q2: Array[Vector2i] = []
				var dist := {}
				for s: Vector2i in seg:
					q2.append(s)
					dist[s] = 0
				var sau := 0
				var so := 0
				i = 0
				while i < q2.size():
					var cc := q2[i]
					i += 1
					for d in DIR4:
						var n := cc + d
						if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H:
							continue
						var k := n.y * Grid.W + n.x
						if walk[k] == 1 and mark[k] == 0 and not dist.has(n):
							dist[n] = int(dist[cc]) + 1
							sau = maxi(sau, int(dist[n]))
							so += 1
							q2.append(n)
				if sau > 3:
					out.append([sau, seg, so])
	return out


## Lối hẹp (THIET_KE_MAN §3.6 'lối có quái đi qua ≥ 3 ô'; review chéo M2: làn trái/phải c1_11 chỉ 2 ô): ô đi được không nằm trong ô vuông
## 3 × 3 toàn ô đi được nào là ô "hẹp"; một cụm hẹp (liền 4 hướng) có cạnh dài ≥ 4 ô là một lối < 3 ô dài ≥ 4 ô. Trả mảng Rect2i hộp bao.
func _loi_hep(g: Grid) -> Array:
	var walk := _mat_na_di(g)
	var phu := PackedByteArray()
	phu.resize(Grid.W * Grid.H)
	for y in range(1, Grid.H - 1):
		for x in range(1, Grid.W - 1):
			var ok := true
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if walk[(y + dy) * Grid.W + x + dx] == 0:
						ok = false
			if ok:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						phu[(y + dy) * Grid.W + x + dx] = 1
	var seen := PackedByteArray()
	seen.resize(Grid.W * Grid.H)
	var out: Array = []
	for y in Grid.H:
		for x in Grid.W:
			var k0 := y * Grid.W + x
			if walk[k0] == 0 or phu[k0] == 1 or seen[k0] == 1:
				continue
			var lo := Vector2i(x, y)
			var hi := Vector2i(x, y)
			var q: Array[Vector2i] = [Vector2i(x, y)]
			seen[k0] = 1
			var i := 0
			while i < q.size():
				var c := q[i]
				i += 1
				lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
				hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
				for d in DIR4:
					var n := c + d
					if n.x < 0 or n.y < 0 or n.x >= Grid.W or n.y >= Grid.H:
						continue
					var k := n.y * Grid.W + n.x
					if walk[k] == 1 and phu[k] == 0 and seen[k] == 0:
						seen[k] = 1
						q.append(n)
			var r := Rect2i(lo, hi - lo + Vector2i.ONE)
			if maxi(r.size.x, r.size.y) >= 4:
				out.append(r)
	return out


## Lối hẹp của sơ đồ `id` (mảng Rect2i; rỗng = mọi lối rộng ≥ 3 ô) — test_chuong_2 bắt buộc cho mọi sơ đồ chương 2.
func loi_hep_cua(id: String) -> Array:
	var g := Grid.from_rows(_rules().room(id).get("luoi", []))
	return [] if not g.errors.is_empty() else _loi_hep(g)


## Không túi cụt ở MỌI sơ đồ (gồm trùm phụ, trùm, Chợ, Miếu, phòng 0).
func test_khong_tui_cut(t: Object) -> bool:
	var rules := _rules()
	for id in rules.room_ids():
		var g := Grid.from_rows(rules.room(id).get("luoi", []))
		if not g.errors.is_empty():
			continue
		var tui := _tui_cut(g)
		var mau := ""
		if not tui.is_empty():
			tui.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
			mau = "sâu %d ô sau đoạn %s" % [int(tui[0][0]), str(tui[0][1])]
		t.check(tui.is_empty(), "%s: không túi cụt (vùng chỉ một lối ra < 3 ô mà sâu > 3 ô: %s)" % [id, mau])
	return true


## Lối có quái đi qua ≥ 3 ô: bắt buộc ở sơ đồ M2 (c1_10–12, trùm phụ, trùm; Chợ / Miếu không quái nên bỏ qua); sơ đồ M1 (c1_01–09) chỉ cảnh báo — dựng theo luật cũ
## (khe 1 ô, ngõ cụt) và đã chơi thử / cân bằng ở M1, sửa lại là việc của trưởng thiết kế chọn (giao-viec G 20/10 M2 review chéo).
func test_lan_quai_rong_3(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var bat_buoc := PackedStringArray(SO_DO_M2)
	for k: String in ["so_do_phu", "so_do_trum"]:
		bat_buoc.append(str(ch.get(k, "")))
	var canh_bao := PackedStringArray()
	for id in rules.room_ids():
		if str(rules.room(id).get("loai", "chien_dau")) in ["cho", "mieu"]:
			continue   # không quái đi qua (Chợ, Miếu)
		var g := Grid.from_rows(rules.room(id).get("luoi", []))
		if not g.errors.is_empty():
			continue
		var hep := _loi_hep(g)
		if bat_buoc.has(id):
			t.check(hep.is_empty(), "%s: mọi lối rộng ≥ 3 ô (lối hẹp dài ≥ 4 ô: %s)" % [id, str(hep)])
		elif not hep.is_empty():
			canh_bao.append("%s %s" % [id, str(hep)])
	if not canh_bao.is_empty():
		push_warning("test_phong: sơ đồ M1 có lối < 3 ô dài ≥ 4 ô (THIET_KE_MAN §3.6, chỉ cảnh báo): %s" % "; ".join(canh_bao))
	return true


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
				t.eq(_o_co(rows, "x").size(), 0, "%s: so_do_phong_1 không có vò dầu" % id)
			# Đủ chỗ né: ≥ 50% ô bên trong đi bộ được.
			var trong := 0
			for y in range(1, Grid.H - 1):
				for x in range(1, Grid.W - 1):
					if not g.blocks_walk(Vector2i(x, y), false):
						trong += 1
			t.check(trong * 2 >= (Grid.W - 2) * (Grid.H - 2), "%s: ≥ 50%% sàn đi được (%d/%d)" % [id, trong, (Grid.W - 2) * (Grid.H - 2)])
			_kiem_chien_dau_thiet_ke(t, id, rows, g, di)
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
			t.eq(_vat_co(rows).size(), 0, "%s: Miếu không có vật tương tác / phá được (03 §1.4)" % id)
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


## Luật bắt buộc của phòng chiến đấu theo THIET_KE_MAN §3.3–§3.6 (port từ kiem_phong.py) + số vật theo §3.4.
func _kiem_chien_dau_thiet_ke(t: Object, id: String, rows: Array, g: Grid, di: PackedByteArray) -> void:
	var p := g.player_start
	# Quái to (Cua Đá hb 8) đi được: mọi điểm s nối tới P qua các ô thuộc ít nhất một khối 2 × 2 đi được.
	var to := PackedByteArray()
	to.resize(Grid.W * Grid.H)
	for y in Grid.H - 1:
		for x in Grid.W - 1:
			var ok := true
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				if g.blocks_walk(Vector2i(x, y) + o, false):
					ok = false
			if ok:
				for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					to[(y + o.y) * Grid.W + x + o.x] = 1
	var lan_to := PackedByteArray()
	lan_to.resize(Grid.W * Grid.H)
	if to[p.y * Grid.W + p.x] == 1:
		lan_to[p.y * Grid.W + p.x] = 1
		var q: Array[Vector2i] = [p]
		var head := 0
		while head < q.size():
			var c := q[head]
			head += 1
			for d in DIR4:
				var n := c + d
				if _trong_luoi(n) and to[n.y * Grid.W + n.x] == 1 and lan_to[n.y * Grid.W + n.x] == 0:
					lan_to[n.y * Grid.W + n.x] = 1
					q.append(n)
	for c in g.spawn_ground:
		t.check(_toi(lan_to, c), "%s: điểm s %s có lối rộng ≥ 2 ô tới P (quái to hb 8)" % [id, str(c)])
	# Bãi né: ≥ 1 khối 5 × 5 toàn sàn sạch (không gai, không chậm, không vật) ở nửa trận (hàng < 19).
	var bai_ne := 0
	for y in range(1, 19 - 4):
		for x in range(1, Grid.W - 5):
			var sach := true
			for j in 5:
				for i in 5:
					if g.tile(Vector2i(x + i, y + j)) != Grid.FLOOR:
						sach = false
			if sach:
				bai_ne += 1
	t.check(bai_ne >= 1, "%s: có bãi né 5 × 5 sạch ở hàng < 19 (có %d)" % [id, bai_ne])
	# Vùng vào phòng: 5 × 3 quanh P (P ở hàng giữa dưới cùng) toàn sàn sạch; vò dầu cách P ≥ 4 ô.
	var vung_sai: Array[Vector2i] = []
	for y in range(p.y - 2, p.y + 1):
		for x in range(p.x - 2, p.x + 3):
			if g.tile(Vector2i(x, y)) != Grid.FLOOR:
				vung_sai.append(Vector2i(x, y))
	t.eq(vung_sai.size(), 0, "%s: vùng vào phòng 5 × 3 quanh P sạch (%s)" % [id, str(vung_sai)])
	var vo_dau := _o_co(rows, "x")
	for c in vo_dau:
		t.check(Vector2(c).distance_to(Vector2(p)) >= VO_DAU_CACH_P, "%s: vò dầu %s cách P ≥ 4 ô" % [id, str(c)])
	t.check(vo_dau.size() <= VO_DAU_TOI_DA, "%s: ≤ %d vò dầu (có %d)" % [id, VO_DAU_TOI_DA, vo_dau.size()])
	# Bẫy kẹp `k` (chương 2, §3.6 "không bẫy bất công"): như vật nổ — cách P ≥ 4 ô, không ở vùng vào phòng.
	for c in _o_co(rows, "k"):
		t.check(Vector2(c).distance_to(Vector2(p)) >= VO_DAU_CACH_P, "%s: bẫy kẹp %s cách P ≥ 4 ô" % [id, str(c)])
	t.check(_o_co(rows, "o").size() <= VO_TOI_DA, "%s: ≤ %d vò (có %d)" % [id, VO_TOI_DA, _o_co(rows, "o").size()])
	# Có vật che (§3.3): ≥ 1 loại chặn đạn bên trong phòng, che chắn 25–80%; ≥ 1 loại "chặn một nửa" (~ | , n t).
	var chan_dan := false
	var nua := false
	for y in range(1, Grid.H - 1):
		for x in range(1, Grid.W - 1):
			var c := Vector2i(x, y)
			if g.blocks_bullet(c):
				chan_dan = true
	for y in Grid.H:
		for x in Grid.W:
			if g.tile(Vector2i(x, y)) in [Grid.DEEP, Grid.STAKE, Grid.SHALLOW, Grid.NET, Grid.TIDE]:
				nua = true
	t.check(chan_dan, "%s: có vật chặn đạn bên trong phòng" % id)
	t.check(nua, "%s: có loại chặn một nửa (~ | , n t)" % id)
	var di_duoc := 0
	var co_che := 0
	var cham := 0
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			if not _toi(di, c):
				continue
			di_duoc += 1
			if g.tile(c) in [Grid.SHALLOW, Grid.NET, Grid.TIDE]:
				cham += 1
			var gan := false
			for j in range(-2, 3):
				for i in range(-2, 3):
					var n := c + Vector2i(i, j)
					if n.x >= 1 and n.y >= 1 and n.x <= Grid.W - 2 and n.y <= Grid.H - 2 and g.blocks_bullet(n):
						gan = true
			if gan:
				co_che += 1
	var che := float(co_che) / maxf(1.0, float(di_duoc))
	t.check(che >= CHE_CHAN_TOI_THIEU and che <= CHE_CHAN_TOI_DA, "%s: che chắn %.0f%% (25–80%%)" % [id, che * 100.0])
	t.check(float(cham) <= SAN_CHAM_TOI_DA * float(di_duoc), "%s: sàn làm chậm %d/%d ≤ 35%%" % [id, cham, di_duoc])
	# Điểm hiện nhìn thẳng thấy P lúc vào phòng ≤ 75% (§3.6.6).
	var tam_p := Grid.cell_center(p)
	var diem: Array[Vector2i] = []
	diem.append_array(g.spawn_ground)
	diem.append_array(g.spawn_air)
	var thay := 0
	for c in diem:
		if g.line_of_sight(Grid.cell_center(c), tam_p):
			thay += 1
	t.check(float(thay) <= THAY_P_TOI_DA * float(diem.size()), "%s: %d/%d điểm hiện nhìn thẳng thấy P lúc vào (≤ 75%%)" % [id, thay, diem.size()])
	# Không khe chéo giữa hai vật chặn đạn chỉ chạm góc (§3.3; test_ai_dieu_huong bắt đạn lọt khe chéo): đặt vò / đá liền cạnh hoặc cách ≥ 1 ô.
	for y in range(1, Grid.H - 2):
		for x in range(1, Grid.W - 2):
			var a := Vector2i(x, y)
			for cheo: Array in [[a, a + Vector2i(1, 1), a + Vector2i(1, 0), a + Vector2i(0, 1)], [a + Vector2i(1, 0), a + Vector2i(0, 1), a, a + Vector2i(1, 1)]]:
				if g.blocks_bullet(cheo[0]) and g.blocks_bullet(cheo[1]) and not g.blocks_bullet(cheo[2]) and not g.blocks_bullet(cheo[3]):
					t.check(false, "%s: khe chéo giữa hai vật chặn đạn %s – %s" % [id, str(cheo[0]), str(cheo[1])])
	# Bẫy hai phía không ở lối duy nhất tới cửa (§3.6): coi vò dầu, gai, bãi triều là chặn mà P vẫn tới được ô ngay dưới cửa.
	var kho := PackedByteArray()
	kho.resize(Grid.W * Grid.H)
	kho[p.y * Grid.W + p.x] = 1
	var hang: Array[Vector2i] = [p]
	var dau := 0
	while dau < hang.size():
		var c := hang[dau]
		dau += 1
		for d in DIR4:
			var n := c + d
			if _trong_luoi(n) and kho[n.y * Grid.W + n.x] == 0 and not g.blocks_walk(n, false) and not BAY_HAI_PHIA.contains(_ky_tu(rows, n)):
				kho[n.y * Grid.W + n.x] = 1
				hang.append(n)
	var toi_cua := false
	for c in _o_co(rows, "D"):
		if _toi(kho, c + Vector2i(0, 1)):
			toi_cua = true
	t.check(toi_cua, "%s: có lối khô tới cửa không qua vò dầu / gai / bãi triều (§3.6)" % id)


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


# ---------------------------------------------------------------- Thiết kế màn mới (THIET_KE_MAN §3, docs/06 §0.3)

## Mỗi sơ đồ chương 1 (bể chiến đấu + Miếu + trùm phụ): "một câu" (hình bóng, cơ chế, điểm nhấn), điểm nhấn chính 8–12 ô vẽ chồng lên ô
## chặn (≤ 20% sàn trống), ≤ 3 loại vật tương tác và `yeu_to` khai đúng, phần lấp 20–45% và trong lòng ≥ 8%; phòng chiến đấu có `cap` 1–3 và
## `khuon` hợp lệ.
func test_thiet_ke_man_moi_so_do(t: Object) -> bool:
	return kiem_thiet_ke_man(t, 1)


## Thân của test_thiet_ke_man_moi_so_do cho chương `n` (test_chuong_2 dùng lại với n = 2).
func kiem_thiet_ke_man(t: Object, n: int) -> bool:
	var rules := _rules()
	var ids := _so_do_thiet_ke_moi(n)
	t.check(ids.size() >= SO_DO_CHIEN_DAU_M2 + 4, "đủ sơ đồ chương %d theo thiết kế mới (có %d)" % [n, ids.size()])
	for id in ids:
		var m := rules.room(id)
		var rows: Array = m.get("luoi", [])
		var g := Grid.from_rows(rows)
		if not g.errors.is_empty():
			t.check(false, "%s: lưới lỗi" % id)
			continue
		var cau: Variant = m.get("mot_cau", {})
		t.check(cau is Dictionary, "%s: có mot_cau" % id)
		if cau is Dictionary:
			for k: String in ["hinh_bong", "co_che", "diem_nhan"]:
				t.check(str((cau as Dictionary).get(k, "")).length() >= 10, "%s: mot_cau.%s có nội dung (THIET_KE_MAN §3.1)" % [id, k])
		# Điểm nhấn: đúng một `chinh`, chiếm 8–12 ô; mọi điểm nhấn nằm trong lưới, có loai.
		var chinh := 0
		for dn: Variant in m.get("diem_nhan", []):
			t.check(dn is Dictionary, "%s: diem_nhan là đối tượng" % id)
			if not dn is Dictionary:
				continue
			var d: Dictionary = dn
			var r := Rect2i(int(d.get("x", -1)), int(d.get("y", -1)), int(d.get("w", 0)), int(d.get("h", 0)))
			t.check(str(d.get("loai", "")) != "", "%s: diem_nhan có loai" % id)
			t.check(r.size.x >= 1 and r.size.y >= 1 and r.position.x >= 0 and r.position.y >= 0 and r.end.x <= Grid.W and r.end.y <= Grid.H,
				"%s: diem_nhan %s nằm trong lưới" % [id, str(d.get("loai", ""))])
			if bool(d.get("chinh", false)):
				chinh += 1
				var o := r.size.x * r.size.y
				t.check(o >= DIEM_NHAN_O.x and o <= DIEM_NHAN_O.y, "%s: điểm nhấn chính %s chiếm 8–12 ô (có %d)" % [id, str(d.get("loai", "")), o])
				if not DIEM_NHAN_TREN_SAN.has(str(d.get("loai", ""))):
					var san := 0
					for y in range(r.position.y, r.end.y):
						for x in range(r.position.x, r.end.x):
							if _ky_tu(rows, Vector2i(x, y)) in [".", "s", "b", "P"] and g.tile(Vector2i(x, y)) == Grid.FLOOR:
								san += 1
					t.check(float(san) <= DIEM_NHAN_SAN_TOI_DA * float(o),
						"%s: điểm nhấn chính %s vẽ chồng lên ô chặn — ô sàn trống %d/%d ≤ 20%% (§3.5)" % [id, str(d.get("loai", "")), san, o])
		t.eq(chinh, 1, "%s: đúng một điểm nhấn chính" % id)
		# Vật tương tác: ≤ 3 loại, `yeu_to` khai đúng các loại có trong lưới.
		var vat := _vat_co(rows)
		t.check(vat.size() <= 3, "%s: ≤ 3 loại vật tương tác (có %s)" % [id, "".join(vat)])
		var khai := PackedStringArray()
		for v: Variant in m.get("yeu_to", []):
			khai.append(str(v))
		khai.sort()
		t.eq(khai, vat, "%s: yeu_to khai đúng vật trong lưới" % id)
		# Phần lấp: hình bóng nhận ra được ở 64 px.
		var lap := 0
		var na := _mat_na(g)
		for i in na.size():
			lap += na[i]
		var ti := float(lap) / float(Grid.W * Grid.H)
		var tran := LAP_TOI_DA_PHU if str(m.get("loai", "")) in ["phu", "trum", "cho"] else LAP_TOI_DA
		t.check(ti >= LAP_TOI_THIEU and ti <= tran, "%s: phần lấp %.0f%% (20–%.0f%%)" % [id, ti * 100.0, tran * 100.0])
		var lap_trong := 0
		for y in range(1, Grid.H - 1):
			for x in range(1, Grid.W - 1):
				lap_trong += na[y * Grid.W + x]
		var ti_trong := float(lap_trong) / float((Grid.W - 2) * (Grid.H - 2))
		t.check(ti_trong >= LAP_TRONG_TOI_THIEU, "%s: phần lấp trong lòng (bỏ viền) %.1f%% ≥ 8%%" % [id, ti_trong * 100.0])
		# Phần cảnh (ô chặn đi bộ + nước nông / lưới / bãi triều) ≥ 38% lưới — chơi thử M1 lượt 1 (giám đốc mỹ thuật, C1: "hộp cát").
		var canh := lap
		for y in Grid.H:
			for x in Grid.W:
				if g.tile(Vector2i(x, y)) in [Grid.SHALLOW, Grid.NET, Grid.TIDE]:
					canh += 1
		t.check(float(canh) >= PHAN_CANH_TOI_THIEU * float(Grid.W * Grid.H), "%s: phần cảnh %.1f%% ≥ 37,5%% (không 'hộp cát')" % [id, 100.0 * canh / float(Grid.W * Grid.H)])
		if str(m.get("loai", "")) == "chien_dau":
			var cap := int(m.get("cap", 0))
			t.check(cap >= 1 and cap <= 3, "%s: cap 1–3 (có %d)" % [id, cap])
			t.check(KHUON.has(str(m.get("khuon", ""))), "%s: khuon '%s' là một trong 7 khuôn §3.2" % [id, str(m.get("khuon", ""))])
	return true


## Yếu tố chính của sơ đồ: vật tương tác chiếm nhiều ô nhất (hòa thì ký tự đứng trước trong VAT_TUONG_TAC); "" nếu không có vật nào.
func _yeu_to_chinh(rows: Array) -> String:
	var tot := ""
	var nhieu := 0
	for i in VAT_TUONG_TAC.length():
		var n := _o_co(rows, VAT_TUONG_TAC[i]).size()
		if n > nhieu:
			nhieu = n
			tot = VAT_TUONG_TAC[i]
	return tot


## Cả bể chương 1: cửa lệch (≥ 3 vị trí cửa khác nhau, ≥ nửa số sơ đồ có cửa lệch tâm ≥ 2 ô), hình bóng đôi một khác nhau, nhiều khuôn,
## hai sơ đồ cùng khuôn thì khác cơ chế chính (THIET_KE_MAN §3.2) — đo bằng yếu tố chính (vật tương tác chiếm nhiều ô nhất) khác nhau.
func test_be_so_do_da_dang(t: Object) -> bool:
	return kiem_be_da_dang(t, 1)


## Thân của test_be_so_do_da_dang cho chương `n` (test_chuong_2 dùng lại với n = 2).
func kiem_be_da_dang(t: Object, n: int) -> bool:
	var rules := _rules()
	var ch := rules.chapter(n)
	var pool: Array = ch.get("so_do_chien_dau", [])
	var cua_x := {}
	var lech := 0
	var khuon := {}
	for v: Variant in pool:
		var id := str(v)
		var rows: Array = rules.room(id).get("luoi", [])
		var d := _o_co(rows, "D")
		if d.size() != 3:
			continue
		var giua := float(d[0].x + d[1].x + d[2].x) / 3.0
		cua_x[d[0].x] = true
		if absf(giua - (Grid.W - 1) / 2.0) >= 2.0:
			lech += 1
		var k := str(rules.room(id).get("khuon", ""))
		var chinh := _yeu_to_chinh(rows)
		if khuon.has(k):
			for khac: Array in khuon[k]:
				t.check(str(khac[1]) != chinh, "%s: cùng khuôn '%s' với %s thì khác yếu tố chính (cả hai là '%s')" % [id, k, str(khac[0]), chinh])
			(khuon[k] as Array).append([id, chinh])
		else:
			khuon[k] = [[id, chinh]]
	t.check(cua_x.size() >= 3, "cửa ở ≥ 3 vị trí khác nhau trong bể (có %d)" % cua_x.size())
	t.check(lech * 2 >= pool.size(), "≥ nửa bể có cửa lệch tâm ≥ 2 ô (có %d/%d)" % [lech, pool.size()])
	# THIET_KE_MAN §3.2: 12 sơ đồ chiến đấu của chương phủ ≥ 5 trong 7 khuôn (M2: đủ 12 sơ đồ).
	t.check(khuon.size() >= 5, "bể chương %d phủ ≥ 5 trong 7 khuôn hình dạng (có %d: %s)" % [n, khuon.size(), str(khuon.keys())])
	# Hình bóng đôi một khác nhau (bể + Miếu + trùm phụ).
	var ids := _so_do_thiet_ke_moi(n)
	var na := {}
	for id in ids:
		na[id] = _mat_na(Grid.from_rows(rules.room(id).get("luoi", [])))
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a: PackedByteArray = na[ids[i]]
			var b: PackedByteArray = na[ids[j]]
			var khac := 0
			for k in a.size():
				if a[k] != b[k]:
					khac += 1
			t.check(khac >= HINH_BONG_KHAC_TOI_THIEU, "hình bóng %s và %s khác nhau ≥ %d ô (có %d)" % [ids[i], ids[j], HINH_BONG_KHAC_TOI_THIEU, khac])
	return true


# ---------------------------------------------------------------- Ghi chú riêng từng sơ đồ (03 §3.1, THIET_KE_MAN §5)

func test_ghi_chu_rieng_chuong_1(t: Object) -> bool:
	var rules := _rules()
	# c1_01 Bãi Triều: biển mở mép phải (viền ~), bãi triều, vò; đá 2×1 hàng 12 cột 7–8 + cột 6 / 9 trống hàng 7–13 (test_core trượt góc),
	# P (8, 24), cửa cột 6–8 (test_core, kịch bản co_ban / goc_da).
	var r1: Array = rules.room("c1_01").get("luoi", [])
	var bien := 0
	for y in Grid.H:
		if _ky_tu(r1, Vector2i(Grid.W - 1, y)) == "~":
			bien += 1
	t.check(bien >= 12, "c1_01: mép phải là biển mở (%d ô viền ~)" % bien)
	t.check(not _o_co(r1, "t").is_empty() and not _o_co(r1, "o").is_empty(), "c1_01: có bãi triều và vò")
	t.check(_ky_tu(r1, Vector2i(7, 12)) == "#" and _ky_tu(r1, Vector2i(8, 12)) == "#", "c1_01: đá hàng 12 cột 7–8")
	for y in range(7, 14):
		for x: int in [6, 9]:
			t.check(_ky_tu(r1, Vector2i(x, y)) in [".", "s", "b"], "c1_01: (%d,%d) trống quanh đá hàng 12" % [x, y])
	t.eq(str(_o_co(r1, "P")), str([Vector2i(8, 24)]), "c1_01: P ở (8, 24)")
	t.eq(str(_o_co(r1, "D")), str([Vector2i(6, 0), Vector2i(7, 0), Vector2i(8, 0)]), "c1_01: cửa cột 6–8")
	# c1_02 Vòng San Hô: 4 góc rạn # rời (không chạm viền), đầm ~ giữa phòng có điểm b giữa nước.
	var r2: Array = rules.room("c1_02").get("luoi", [])
	t.eq(_khoi(r2, "#", true).size(), 4, "c1_02: 4 góc rạn san hô")
	var g2 := Grid.from_rows(r2)
	var dam := false
	for c in g2.spawn_air:
		if g2.tile(c) == Grid.DEEP and c.x >= 5 and c.x <= 10:
			dam = true
	t.check(dam, "c1_02: Sứa hiện giữa đầm (b giữa nước)")
	# c1_03 Thuyền Bị Nuốt: thân thuyền hai khúc (2 khối # lớn rời nhau), khúc trên chéo đều; 2 vò dầu.
	var r3: Array = rules.room("c1_03").get("luoi", [])
	var than: Array = _khoi(r3, "#", true)
	than.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	t.check(than.size() >= 2 and (than[1] as Array).size() >= 8, "c1_03: thân thuyền hai khúc")
	if than.size() >= 2:
		var tren: Array = than[0] if _bao(than[0]).position.y < _bao(than[1]).position.y else than[1]
		var bt := _bao(tren)
		t.check(bt.size.y >= 5, "c1_03: khúc trên trải ≥ 5 hàng")
		# Chéo: mép trái của khúc trên lệch 0–1 cột mỗi hàng về một phía, tổng lệch ≥ 3 cột.
		var x_dau := -1
		var x_truoc := -1
		for y in range(bt.position.y, bt.end.y):
			var x_min := 99
			for c: Vector2i in tren:
				if c.y == y:
					x_min = mini(x_min, c.x)
			if x_truoc >= 0:
				t.check(x_min - x_truoc in [0, 1], "c1_03: khúc trên chéo đều ở hàng %d" % y)
			else:
				x_dau = x_min
			x_truoc = x_min
		t.check(x_truoc - x_dau >= 3, "c1_03: khúc trên chéo ≥ 3 cột (có %d)" % (x_truoc - x_dau))
	# 2 vò dầu cạnh cụm điểm hiện (11,6), (3,13) — kịch bản vo_dau / vo_dau_phia_minh của Q dựa vào hai vò này — + 1 vò giữa lối xuống P.
	t.eq(_o_co(r3, "x").size(), 3, "c1_03: 3 vò dầu rái")
	t.check(_o_co(r3, "x").has(Vector2i(11, 6)) and _o_co(r3, "x").has(Vector2i(3, 13)), "c1_03: vò dầu (11,6), (3,13) giữ chỗ (kịch bản Q)")
	# c1_04 Lạch Triều: dải nước ngang, 2 cầu rộng 3 ô; Cá Kiếm không hiện trên cầu; tối đa 1 Cá Kiếm.
	var m4 := rules.room("c1_04")
	var r4: Array = m4.get("luoi", [])
	var nuoc_hang: Array[int] = []
	for c in _o_co(r4, "~"):
		if not nuoc_hang.has(c.y):
			nuoc_hang.append(c.y)
	t.check(nuoc_hang.size() >= 2, "c1_04: dải nước ~ ngang (≥ 2 hàng)")
	for c in _o_co(r4, "s"):
		t.check(not nuoc_hang.has(c.y), "c1_04: điểm s %s không nằm trên cầu" % str(c))
	if not nuoc_hang.is_empty():
		var cau: Array[int] = []
		var y := nuoc_hang[0]
		var x := 1
		while x < Grid.W - 1:
			if _ky_tu(r4, Vector2i(x, y)) != "~":
				var x0 := x
				while x < Grid.W - 1 and _ky_tu(r4, Vector2i(x, y)) != "~":
					x += 1
				cau.append(x - x0)
			x += 1
		t.eq(str(cau), str([3, 3]), "c1_04: 2 cầu đá rộng 3 ô qua lạch")
	t.eq(int((m4.get("gioi_han", {}) as Dictionary).get("ca_kiem", -1)), 1, "c1_04: gioi_han ca_kiem = 1")
	# c1_05 Hang Ngầm: đồng hồ cát — eo hẹp nhất 6 ô ở giữa phòng, hai sảnh rộng ≥ 12 ô; tối đa 1 Cá Kiếm cả phòng.
	var m5 := rules.room("c1_05")
	t.eq(int((m5.get("gioi_han", {}) as Dictionary).get("ca_kiem", -1)), 1, "c1_05: gioi_han ca_kiem = 1")
	var r5: Array = m5.get("luoi", [])
	var rong: Array[int] = []
	for y in range(1, Grid.H - 1):
		var n := 0
		for x in Grid.W:
			if not _ky_tu(r5, Vector2i(x, y)) in ["#", "~"]:
				n += 1
		rong.append(n)
	var hep := int(rong.min())
	var hep_y := rong.find(hep) + 1
	t.eq(hep, 6, "c1_05: eo hẹp nhất rộng 6 ô")
	t.check(hep_y >= 7 and hep_y <= 13, "c1_05: eo ở giữa phòng (hàng %d)" % hep_y)
	t.check(int(rong.slice(0, hep_y - 1).max()) >= 12 and int(rong.slice(hep_y).max()) >= 12, "c1_05: hai sảnh rộng ≥ 12 ô")
	# c1_06 Bãi Nhím Biển: ≥ 8 ô gai, có vò.
	var r6: Array = rules.room("c1_06").get("luoi", [])
	t.check(_o_co(r6, "^").size() >= 8, "c1_06: ≥ 8 ô nhím biển (có %d)" % _o_co(r6, "^").size())
	t.check(not _o_co(r6, "o").is_empty(), "c1_06: có vò")
	# c1_07 Bãi Ghe Lật: cơ chế chính nước nông — ≥ 2 vũng `,` rời mỗi vũng ≥ 15 ô, nằm lệch chéo (một vũng nửa trên phải, một vũng nửa dưới
	# trái); không bãi triều (khác cơ chế "chờ triều" của c1_04); ghe lật là khối # lớn nhất ở giữa, có đá che khác; P (8, 24).
	var r7: Array = rules.room("c1_07").get("luoi", [])
	var vung: Array = _khoi(r7, ",", false)
	vung.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	t.check(vung.size() >= 2 and (vung[1] as Array).size() >= 15, "c1_07: ≥ 2 vũng nước nông ≥ 15 ô")
	if vung.size() >= 2:
		var v0 := _bao(vung[0])
		var v1 := _bao(vung[1])
		var tren := v0 if v0.position.y < v1.position.y else v1
		var duoi := v1 if v0.position.y < v1.position.y else v0
		t.check(tren.end.y <= duoi.position.y and tren.get_center().x > 7.5 and duoi.get_center().x < 7.5,
			"c1_07: hai vũng lệch chéo (trên phải %s, dưới trái %s)" % [str(tren), str(duoi)])
	t.eq(_o_co(r7, "t").size(), 0, "c1_07: không bãi triều (cơ chế chính khác c1_04)")
	var da7: Array = _khoi(r7, "#", true)
	da7.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	t.check(da7.size() >= 3 and (da7[0] as Array).size() >= 8, "c1_07: ghe lật (khối # ≥ 8 ô) và ≥ 2 tảng đá che")
	if not da7.is_empty():
		var bg := _bao(da7[0])
		t.check(bg.position.y >= 8 and bg.end.y <= 16, "c1_07: ghe lật ở giữa phòng (%s)" % str(bg))
	t.eq(str(_o_co(r7, "P")), str([Vector2i(8, 24)]), "c1_07: P ở (8, 24)")
	# c1_08 Cột Đá (vòng / đảo giữa, review chéo lượt 2): khối # lớn nhất trong lòng ≥ 10 ô, không chạm viền, tâm ở giữa phòng; vòng chạy
	# quanh: mọi ô của vành 1 ô quanh khối đều đi bộ được (lưới đi được); lưới chài ≥ 6 ô sát chân cột (trong 2 ô quanh khối); biển mép trái.
	var r8: Array = rules.room("c1_08").get("luoi", [])
	var g8 := Grid.from_rows(r8)
	var cot: Array = _khoi(r8, "#", true)
	cot.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	t.check(not cot.is_empty() and (cot[0] as Array).size() >= 10, "c1_08: cột đá lớn giữa phòng ≥ 10 ô")
	if not cot.is_empty():
		var bc := _bao(cot[0])
		var tam := Vector2(bc.position) + Vector2(bc.size) / 2.0
		t.check(tam.x >= 7.0 and tam.x <= 10.0 and tam.y >= 9.0 and tam.y <= 15.0, "c1_08: cột đá ở giữa phòng (tâm %s)" % str(tam))
		var vanh_chan := 0
		var luoi_gan := 0
		for y in range(bc.position.y - 2, bc.end.y + 2):
			for x in range(bc.position.x - 2, bc.end.x + 2):
				var c := Vector2i(x, y)
				if bc.has_point(c):
					continue
				var vanh := x >= bc.position.x - 1 and x <= bc.end.x and y >= bc.position.y - 1 and y <= bc.end.y
				if vanh and g8.blocks_walk(c, false):
					vanh_chan += 1
				if _ky_tu(r8, c) == "n":
					luoi_gan += 1
		t.eq(vanh_chan, 0, "c1_08: vành 1 ô quanh cột đá đi được hết (chạy vòng)")
		t.check(luoi_gan >= 6, "c1_08: ≥ 6 ô lưới chài sát chân cột (có %d)" % luoi_gan)
	var bien8 := 0
	for y in Grid.H:
		if _ky_tu(r8, Vector2i(0, y)) == "~":
			bien8 += 1
	t.check(bien8 >= 15, "c1_08: biển ôm mép trái (%d ô viền ~)" % bien8)
	t.eq(str(rules.room("c1_08").get("khuon", "")), "vong_dao", "c1_08: khuôn vong_dao")
	# c1_09 Cọc Đáy: hàng cọc hình phễu đối xứng trái–phải, lưới ở đầu phễu, ưu tiên Cá Kiếm.
	var m9 := rules.room("c1_09")
	var r9: Array = m9.get("luoi", [])
	var coc := _o_co(r9, "|")
	t.check(coc.size() >= 10, "c1_09: ≥ 10 cọc đáy (có %d)" % coc.size())
	for c in coc:
		t.eq(_ky_tu(r9, Vector2i(Grid.W - 1 - c.x, c.y)), "|", "c1_09: cọc %s đối xứng trái–phải" % str(c))
	var luoi := _o_co(r9, "n")
	var coc_tren := 99
	for c in coc:
		coc_tren = mini(coc_tren, c.y)
	t.check(not luoi.is_empty() and luoi.all(func(c: Vector2i) -> bool: return c.y <= coc_tren + 1), "c1_09: lưới chài ở đầu phễu")
	# "Đầu phễu là lưới, lối thẳng nhất mà chậm": cột lưới nằm trong dải cột cửa.
	var cua9 := _o_co(r9, "D")
	t.check(not cua9.is_empty() and luoi.all(func(c: Vector2i) -> bool: return c.x >= cua9[0].x and c.x <= cua9[cua9.size() - 1].x),
		"c1_09: lưới đầu phễu nằm ngay dưới cửa")
	t.check((m9.get("uu_tien", {}) as Dictionary).has("ca_kiem"), "c1_09: ưu tiên Cá Kiếm (dụ húc cọc)")
	# c1_phu Hồ Thuồng Luồng (sửa 19/10 sau chơi thử M1 lượt 1, GĐMT 14 / người chơi 1 T4): hồ hình tự nhiên chiếm ≥ 1/3 sàn trong
	# (14 × 24), không phải hình chữ nhật (lấp ≤ 75% hộp bao), một khối, B trong hồ, không ô ~ nào ngoài hồ; `duong_boi` là vòng bơi cong nằm
	# trọn trên ô nước (xem _kiem_duong_boi).
	var mp := rules.room("c1_phu")
	var rp: Array = mp.get("luoi", [])
	var ho := _o_co(rp, "~")
	var b_trum := _o_co(rp, "B")
	var so_ho := ho.size() + b_trum.size()
	t.check(so_ho * 3 >= (Grid.W - 2) * (Grid.H - 2), "c1_phu: hồ ≥ 1/3 sàn trong (%d/%d ô)" % [so_ho, (Grid.W - 2) * (Grid.H - 2)])
	t.eq(_khoi(rp, "~", false).size(), 1, "c1_phu: chỉ một khối nước (không ~ ngoài hồ)")
	var bh := _bao(ho)
	# Không phải chữ nhật. Ba luật cùng lúc — hồ ≥ 1/3 sàn trong (112 ô), bờ quanh hồ ≥ 3 ô mọi phía để có VÒNG KÍN (review chéo M2:
	# hồ dựa vách tạo túi cụt), bờ dưới ≥ 5 hàng — ép hộp bao tối đa 8 × 16 = 128 ô, nên tỉ lệ lấp hộp bao không thể ≤ 80% (112/128 = 87,5%).
	# Thay thước "lấp ≤ 75/80%" (chỉ là đại diện cho "không chữ nhật") bằng kiểm thẳng: lấp ≤ 90% VÀ bốn góc hộp bao đều bo (mỗi khối 2 × 2
	# ở góc có ≥ 1 ô cạn) VÀ hai thùy lệch nhau (cột trái nhất của 4 hàng trên ≠ của 4 hàng dưới — hồ chữ S hạt đậu, không phải hộp).
	t.check(so_ho * 10 <= bh.size.x * bh.size.y * 9, "c1_phu: hồ không phải chữ nhật (lấp %d/%d ô hộp bao ≤ 90%%)" % [so_ho, bh.size.x * bh.size.y])
	for goc: Vector2i in [bh.position, Vector2i(bh.end.x - 2, bh.position.y), Vector2i(bh.position.x, bh.end.y - 2), bh.end - Vector2i(2, 2)]:
		var can := 0
		for dy in 2:
			for dx in 2:
				if _ky_tu(rp, goc + Vector2i(dx, dy)) != "~":
					can += 1
		t.check(can >= 1, "c1_phu: góc hộp bao hồ tại %s bo tròn (≥ 1 ô cạn trong 2 × 2)" % str(goc))
	var trai_tren := 99
	var trai_duoi := 99
	for c in ho:
		if c.y < bh.position.y + 4:
			trai_tren = mini(trai_tren, c.x)
		if c.y >= bh.end.y - 4:
			trai_duoi = mini(trai_duoi, c.x)
	t.check(trai_tren != trai_duoi, "c1_phu: hai thùy hồ lệch nhau (cột trái thùy trên %d, thùy dưới %d)" % [trai_tren, trai_duoi])
	t.check(_tui_cut(Grid.from_rows(rp)).is_empty(), "c1_phu: vòng kín quanh hồ — không túi cụt bên bờ (chơi thử M1 lượt 4; review chéo M2)")
	# Bờ quanh hồ (chơi thử M1 lượt 4, người chơi 1 T1/C1: dải bờ 2 ô kẹp giữa vách và hồ là chỗ chết): mỗi hàng có hồ, dải sàn giữa vách và hồ
	# mỗi bên rộng ≥ 3 ô (không dựa vách — dựa vách là túi cụt, review chéo M2); bờ dưới (từ đáy hồ tới hàng P) ≥ 5 hàng.
	var gp := Grid.from_rows(rp)
	for y in range(bh.position.y, bh.end.y):
		var x0 := 99
		var x1 := -1
		for x in Grid.W:
			if gp.tile(Vector2i(x, y)) == Grid.DEEP:
				x0 = mini(x0, x)
				x1 = maxi(x1, x)
		var trai := 0
		for x in range(x0 - 1, 0, -1):
			if gp.blocks_walk(Vector2i(x, y), false):
				break
			trai += 1
		var phai := 0
		for x in range(x1 + 1, Grid.W - 1):
			if gp.blocks_walk(Vector2i(x, y), false):
				break
			phai += 1
		t.check(trai >= 3 and phai >= 3, "c1_phu: hàng %d bờ trái %d / phải %d ô (≥ 3 — hồ không dựa vách, review chéo M2)" % [y, trai, phai])
	t.check(gp.player_start.y - (bh.end.y - 1) >= 5, "c1_phu: bờ dưới hồ ≥ 5 hàng (đáy hồ hàng %d)" % (bh.end.y - 1))
	# Giữa phòng theo chiều ngang (lệch ≤ 1,5 cột).
	t.check(absf((bh.position.x + bh.end.x - 1) / 2.0 - 7.5) <= 1.5, "c1_phu: hồ giữa phòng theo chiều ngang")
	for c in b_trum:
		t.check(bh.has_point(c), "c1_phu: điểm trùm B nằm trong hồ")
	t.eq(_vat_co(rp).size(), 0, "c1_phu: không vật tương tác trong trận trùm (THIET_KE_MAN §3.8)")
	_kiem_duong_boi(t, "c1_phu", mp)
	# Miếu: bàn thờ M ở giữa (theo chiều ngang), 2 cột đèn # đứng riêng.
	var rm: Array = rules.room("chung_mieu").get("luoi", [])
	var mm := _o_co(rm, "M")
	t.check(not mm.is_empty() and mm.all(func(c: Vector2i) -> bool: return c.x >= 6 and c.x <= 9), "chung_mieu: bàn thờ giữa phòng")
	var den := 0
	for k: Array in _khoi(rm, "#", true):
		if k.size() == 1:
			den += 1
	t.eq(den, 2, "chung_mieu: 2 cột đèn đá")
	return true


## Ghi chú riêng sơ đồ M2 (THIET_KE_MAN §3.8, §5.7, §5.8; 03 §3.1, §3.3): Bến Chài, Hai Hồ, Lò Rèn Nguội, Chợ, Cửa Biển.
func test_ghi_chu_rieng_m2(t: Object) -> bool:
	var rules := _rules()
	# Ba sơ đồ M2: cấp 3, tổ hợp vật tương tác chưa sơ đồ nào của phòng 1–10 có (THIET_KE_MAN §3.4 — 'tăng độ khó, tổ hợp mới').
	var cu := {}
	for v: Variant in rules.chapter(1).get("so_do_chien_dau", []):
		if not SO_DO_M2.has(str(v)):
			cu["".join(_vat_co(rules.room(str(v)).get("luoi", [])))] = str(v)
	for id in SO_DO_M2:
		t.check(_co_file(id), "có assets/data/phong/%s.json" % id)
		if not _co_file(id):
			continue
		var m := rules.room(id)
		t.eq(int(m.get("cap", 0)), 3, "%s: cấp 3 (phòng 12–19)" % id)
		var to_hop := "".join(_vat_co(m.get("luoi", [])))
		t.check(_vat_co(m.get("luoi", [])).size() >= 3 and not cu.has(to_hop), "%s: tổ hợp vật mới '%s' (đã có ở %s)" % [id, to_hop, str(cu.get(to_hop, "-"))])
	# c1_10 Bến Chài (lối nước): ≥ 40% ô chặn đi là nước sâu; cầu dọc nối hai cầu ngang rộng ≥ 4 ô (§7.4: cầu 3 ô là nơi bot chết nhiều);
	# ≥ 3 điểm b giữa nước; Sứa ưu tiên điểm b.
	var m10 := rules.room("c1_10")
	var r10: Array = m10.get("luoi", [])
	var g10 := Grid.from_rows(r10)
	t.eq(str(m10.get("khuon", "")), "loi_nuoc", "c1_10: khuôn loi_nuoc")
	var chan := 0
	var nuoc := 0
	var hep := 99
	for y in Grid.H:
		var ngang := 0
		for x in Grid.W:
			var c := Vector2i(x, y)
			if g10.blocks_walk(c, false):
				chan += 1
				if g10.tile(c) == Grid.DEEP:
					nuoc += 1
			elif y > 0 and y < Grid.H - 1:
				ngang += 1
		if y > 0 and y < Grid.H - 1:
			hep = mini(hep, ngang)
	t.check(nuoc * 10 >= chan * 4, "c1_10: nước sâu ≥ 40%% ô chặn đi (%d/%d)" % [nuoc, chan])
	t.check(hep >= 4, "c1_10: hàng hẹp nhất của cầu còn ≥ 4 ô đi được (có %d)" % hep)
	var b_nuoc := 0
	for c in g10.spawn_air:
		if g10.tile(c) == Grid.DEEP:
			b_nuoc += 1
	t.check(b_nuoc >= 3, "c1_10: ≥ 3 điểm b giữa nước (có %d)" % b_nuoc)
	t.check((m10.get("uu_tien", {}) as Dictionary).has("sua_lua"), "c1_10: Sứa Lửa ưu tiên (lượn trên sóng)")
	# c1_11 Hai Hồ (03 §3.1 'hai hồ hai bên, Sứa ưu tiên hiện trên hồ'): đúng 2 hồ `~` không chạm viền, mỗi hồ ≥ 16 ô, một nửa trái một nửa phải,
	# mỗi hồ có điểm b giữa nước; vành 1 ô quanh mỗi hồ ≥ 75% đi được (chạy số 8); yếu tố chính là nước nông.
	var m11 := rules.room("c1_11")
	var r11: Array = m11.get("luoi", [])
	var g11 := Grid.from_rows(r11)
	var ho: Array = []
	for k: Array in _khoi(r11, "~", true):
		if k.size() >= 16:
			ho.append(k)
	t.eq(ho.size(), 2, "c1_11: đúng 2 hồ ≥ 16 ô không chạm viền")
	if ho.size() == 2:
		var tam_x: Array[float] = []
		for k: Array in ho:
			var bk := _bao(k)
			tam_x.append(bk.get_center().x)
			var co_b := false
			for c in g11.spawn_air:
				if bk.has_point(c) and g11.tile(c) == Grid.DEEP:
					co_b = true
			t.check(co_b, "c1_11: hồ %s có điểm b giữa nước" % str(bk))
			var vanh := 0
			var di := 0
			for y in range(bk.position.y - 1, bk.end.y + 1):
				for x in range(bk.position.x - 1, bk.end.x + 1):
					var c := Vector2i(x, y)
					if k.has(c) or g11.tile(c) == Grid.DEEP:
						continue
					vanh += 1
					if not g11.blocks_walk(c, false) or g11.tile(c) == Grid.CLAM:
						di += 1
			t.check(di * 4 >= vanh * 3, "c1_11: vành quanh hồ %s đi được ≥ 75%% (%d/%d)" % [str(bk), di, vanh])
		t.check(minf(tam_x[0], tam_x[1]) < 7.5 and maxf(tam_x[0], tam_x[1]) > 7.5, "c1_11: một hồ nửa trái, một hồ nửa phải (%s)" % str(tam_x))
	t.eq(_yeu_to_chinh(r11), ",", "c1_11: yếu tố chính là nước nông")
	t.check((m11.get("uu_tien", {}) as Dictionary).has("sua_lua"), "c1_11: Sứa Lửa ưu tiên hiện trên hồ")
	# c1_12 Lò Rèn Nguội: sàn tro, tối; điểm nhấn chính `lo_ren` phủ khối # liền vách; có đe `de_ren`; ≥ 6 ô than hồng, yếu tố chính than hồng.
	var m12 := rules.room("c1_12")
	var r12: Array = m12.get("luoi", [])
	t.eq(str(m12.get("san", "")), "tro", "c1_12: sàn tro")
	t.check(float(m12.get("toi", 1.0)) < 1.0, "c1_12: nền tối (xưởng bỏ hoang)")
	var loai12 := {}
	for dn: Variant in m12.get("diem_nhan", []):
		var d: Dictionary = dn
		loai12[str(d.get("loai", ""))] = d
		if str(d.get("loai", "")) in ["lo_ren", "de_ren"]:
			for y in range(int(d["y"]), int(d["y"]) + int(d["h"])):
				for x in range(int(d["x"]), int(d["x"]) + int(d["w"])):
					t.eq(_ky_tu(r12, Vector2i(x, y)), "#", "c1_12: %s phủ ô # (%d,%d)" % [str(d["loai"]), x, y])
	t.check(loai12.has("lo_ren") and bool((loai12.get("lo_ren", {}) as Dictionary).get("chinh", false)), "c1_12: điểm nhấn chính là lò rèn")
	t.check(loai12.has("de_ren"), "c1_12: có đe rèn")
	t.check(_o_co(r12, "^").size() >= 6, "c1_12: ≥ 6 ô than hồng (có %d)" % _o_co(r12, "^").size())
	t.eq(_yeu_to_chinh(r12), "^", "c1_12: yếu tố chính là than hồng")
	# chung_cho Chợ phiên: thúng C một khối ở nửa trên; vành 1 ô quanh khối đi được hết (đi tới gần là mở bảng); không vật, không điểm hiện.
	var mc := rules.room("chung_cho")
	var rc: Array = mc.get("luoi", [])
	var gc := Grid.from_rows(rc)
	var thung := _o_co(rc, "C")
	t.check(thung.size() >= 4 and _khoi(rc, "C", false).size() == 1, "chung_cho: thúng C là một khối ≥ 4 ô")
	if not thung.is_empty():
		var bc := _bao(thung)
		t.check(bc.end.y <= Grid.H / 2, "chung_cho: sạp ở nửa trên (gần cửa)")
		var chan_vanh := 0
		for y in range(bc.position.y - 1, bc.end.y + 1):
			for x in range(bc.position.x - 1, bc.end.x + 1):
				var c := Vector2i(x, y)
				if not bc.has_point(c) and gc.blocks_walk(c, false):
					chan_vanh += 1
		t.eq(chan_vanh, 0, "chung_cho: vành 1 ô quanh sạp đi được hết")
	t.eq(_vat_co(rc).size(), 0, "chung_cho: không vật tương tác / phá được")
	# c1_tru Cửa Biển (03 §3.1, §3.3): hàng 0–7 toàn biển, hàng 8 trong lòng là biển; một khối nước; B trong biển; bờ hàng 9–24 mỗi hàng ≥ 10 ô
	# đi được (bờ hẹp 2–3 ô là chỗ chết — chơi thử M1 lượt 4; hàng có lò gạch còn 10); 2 lò L ở hai góc dưới (hàng ≥ 19, một cột ≤ 4, một cột ≥ 11), mỗi lò sát một khối
	# lò gạch # có điểm nhấn lo_ren; ĐƯỜNG NÉM: từ mỗi L thấy thẳng (không ô chặn đạn) mọi ô mép bờ cột 2–13; không vật tương tác.
	var mt := rules.room("c1_tru")
	var rt: Array = mt.get("luoi", [])
	var gt := Grid.from_rows(rt)
	for y in 8:
		t.eq(str(rt[y]).replace("B", "~"), "~".repeat(Grid.W), "c1_tru: hàng %d là biển" % y)
	for x in range(1, Grid.W - 1):
		t.eq(_ky_tu(rt, Vector2i(x, 8)), "~", "c1_tru: hàng 8 trong lòng là biển (%d)" % x)
	t.eq(_khoi(rt, "~", false).size(), 1, "c1_tru: một khối biển (không ~ trên bờ)")
	for c in gt.boss_points:
		t.check(c.y <= 7 and gt.tile(c) == Grid.DEEP, "c1_tru: điểm trùm B %s giữa biển" % str(c))
	for y in range(9, Grid.H - 1):
		var n := 0
		for x in Grid.W:
			if not gt.blocks_walk(Vector2i(x, y), false):
				n += 1
		t.check(n >= 10, "c1_tru: bờ hàng %d rộng ≥ 10 ô (có %d)" % [y, n])
	var lo := _o_co(rt, "L")
	t.eq(lo.size(), 2, "c1_tru: 2 lò L")
	if lo.size() == 2:
		lo.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
		t.check(lo[0].y >= 19 and lo[1].y >= 19 and lo[0].x <= 4 and lo[1].x >= 11, "c1_tru: lò ở hai góc dưới (%s)" % str(lo))
	var khoi_lo: Array = []
	for dn: Variant in mt.get("diem_nhan", []):
		if str((dn as Dictionary).get("loai", "")) == "lo_ren":
			var d: Dictionary = dn
			khoi_lo.append(Rect2i(int(d["x"]), int(d["y"]), int(d["w"]), int(d["h"])))
	for l in lo:
		var sat := false
		for r: Rect2i in khoi_lo:
			if r.grow(1).has_point(l):
				sat = true
				for y in range(r.position.y, r.end.y):
					for x in range(r.position.x, r.end.x):
						t.eq(_ky_tu(rt, Vector2i(x, y)), "#", "c1_tru: khối lò gạch %s là ô #" % str(r))
		t.check(sat, "c1_tru: lò L %s nằm sát một khối lò gạch có điểm nhấn lo_ren" % str(l))
		for x in range(2, Grid.W - 2):
			var mep := Vector2i(x, 9)
			t.check(gt.line_of_sight(Grid.cell_center(l), Grid.cell_center(mep)), "c1_tru: đường ném thẳng từ lò %s tới mép bờ %s" % [str(l), str(mep)])
	t.eq(_vat_co(rt).size(), 0, "c1_tru: không vật tương tác trong trận trùm (THIET_KE_MAN §3.8)")
	return true


## `duong_boi` (vòng bơi trùm quanh hồ, px logic, khép kín — ThuongLuongAI): ≥ 12 đỉnh, chiều kim đồng hồ trên màn hình; lấy mẫu mỗi 0,5 px
## thì mọi điểm nằm trên ô `~` (DEEP) và cách mọi ô không phải nước ≥ 2 px (thân trùm không bao giờ vắt lên bờ); góc gãy mỗi đỉnh ≤ 35°
## (thân uốn cong, không gãy 90° như vòng chữ nhật cũ); có đoạn vòng sát bờ (≤ 4 px) để người chơi đứng sát mép còn chạm được thân (03 §6).
## Sinh lại bằng `tools/sinh_duong_boi.py <id> --ghi` khi đổi lưới hồ.
func _kiem_duong_boi(t: Object, id: String, m: Dictionary) -> void:
	var raw: Variant = m.get("duong_boi", [])
	t.check(raw is Array and (raw as Array).size() >= 12, "%s: có duong_boi ≥ 12 đỉnh" % id)
	if not (raw is Array) or (raw as Array).size() < 12:
		return
	var g := Grid.from_rows(m.get("luoi", []))
	var pts := PackedVector2Array()
	for p: Variant in raw:
		pts.append(Vector2(float(p[0]), float(p[1])))
	var n := pts.size()
	var dien_tich := 0.0
	for i in n:
		dien_tich += pts[i].x * pts[(i + 1) % n].y - pts[(i + 1) % n].x * pts[i].y
	t.check(dien_tich > 0.0, "%s: duong_boi chiều kim đồng hồ trên màn hình" % id)
	var ngoai := 0
	var gan_nhat := INF
	var sat_bo := 0
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		var k := maxi(1, int(a.distance_to(b) * 2.0))
		for j in k:
			var q := a.lerp(b, float(j) / float(k))
			var c := Grid.cell_of(q)
			if g.tile(c) != Grid.DEEP:
				ngoai += 1
				continue
			var d := INF
			for yy in range(c.y - 2, c.y + 3):
				for xx in range(c.x - 2, c.x + 3):
					if g.tile(Vector2i(xx, yy)) == Grid.DEEP:
						continue
					var lo := Vector2(xx, yy) * Grid.TILE
					var dx := maxf(maxf(lo.x - q.x, 0.0), q.x - lo.x - Grid.TILE)
					var dy := maxf(maxf(lo.y - q.y, 0.0), q.y - lo.y - Grid.TILE)
					d = minf(d, Vector2(dx, dy).length())
			gan_nhat = minf(gan_nhat, d)
			if d <= 4.0:
				sat_bo += 1
	t.eq(ngoai, 0, "%s: mọi điểm duong_boi nằm trên ô nước sâu" % id)
	t.check(gan_nhat >= 2.0, "%s: duong_boi cách bờ ≥ 2 px (gần nhất %.2f)" % [id, gan_nhat])
	t.check(sat_bo >= 40, "%s: có đoạn vòng sát bờ ≤ 4 px để chạm được thân khi đứng sát mép (%d mẫu)" % [id, sat_bo])
	var gay := 0.0
	for i in n:
		var u := pts[i] - pts[(i - 1 + n) % n]
		var v := pts[(i + 1) % n] - pts[i]
		gay = maxf(gay, absf(rad_to_deg(u.angle_to(v))))
	t.check(gay <= 35.0, "%s: góc gãy mỗi đỉnh duong_boi ≤ 35° (lớn nhất %.1f°)" % [id, gay])


# ---------------------------------------------------------------- chuong.json (đủ 20 phòng chương 1, M2)

func test_chuong_1_phong_1_10(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	t.check(not ch.is_empty(), "có chương 1")
	var thu_tu: Array = ch.get("thu_tu_phong", [])
	var dot: Array = ch.get("so_dot", [])
	t.eq(thu_tu.size(), 20, "thu_tu_phong 20 phòng")
	t.eq(dot.size(), 20, "so_dot 20 số")
	for i in 20:
		var loai := LOAI_PHONG_1_10[i] if i < 10 else LOAI_PHONG_11_20[i - 10]
		var so := DOT_PHONG_1_10[i] if i < 10 else DOT_PHONG_11_20[i - 10]
		t.eq(str(thu_tu[i]) if i < thu_tu.size() else "", loai, "phòng %d loại (02 §1.1)" % (i + 1))
		t.eq(int(dot[i]) if i < dot.size() else -1, so, "phòng %d số đợt" % (i + 1))
	# Sơ đồ chiến đấu: đủ 12 (M2, 02 §1.1), không trùng, đều tồn tại và là chien_dau của chương 1, gồm so_do_phong_1, lưới khác nhau.
	var pool: Array = ch.get("so_do_chien_dau", [])
	t.eq(pool.size(), SO_DO_CHIEN_DAU_M2, "đủ %d sơ đồ chiến đấu (M2)" % SO_DO_CHIEN_DAU_M2)
	for id in SO_DO_M2:
		t.check(pool.has(id), "bể có sơ đồ M2 %s" % id)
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
		t.check(_co_file(id), "có assets/data/phong/%s.json" % id)
		if not _co_file(id):
			continue
		var m := rules.room(id)
		t.eq(str(m.get("loai", "")), "chien_dau", "%s là chien_dau" % id)
		t.eq(int(m.get("chuong", 0)), 1, "%s thuộc chương 1" % id)
		var key := "|".join(PackedStringArray(m.get("luoi", [])))
		t.check(not luoi_da_co.has(key), "%s: lưới khác các sơ đồ khác" % id)
		luoi_da_co[key] = true
	# Miếu, trùm phụ (M1), Chợ, trùm chương (M2): đủ file, đúng loai.
	for pair: Array in [["so_do_mieu", "mieu"], ["so_do_phu", "phu"], ["so_do_cho", "cho"], ["so_do_trum", "trum"]]:
		var id := str(ch.get(pair[0], ""))
		t.check(id != "", "chuong.%s có giá trị" % pair[0])
		t.check(_co_file(id), "có sơ đồ %s (%s)" % [id, pair[0]])
		if _co_file(id):
			t.eq(str(rules.room(id).get("loai", "")), pair[1], "%s có loai %s" % [id, pair[1]])
	t.eq(str(ch.get("trum", "")), "ngu_tinh", "trùm chương 1 là Ngư Tinh")
	t.eq(str(ch.get("trum_phu", "")), "thuong_luong", "trùm phụ chương 1 là Thuồng Luồng")
	# Quái chương 1: đúng 5 quái docs/03 §2.1 (Ốc Con là quái phụ, không nằm trong danh sách rút).
	var quai: Array = ch.get("quai", [])
	t.eq(quai.size(), QUAI_C1.size(), "chương 1 có 5 quái")
	for id: String in QUAI_C1:
		t.check(quai.has(id), "chương 1 có quái %s" % id)
	# quai_tu_phong: khóa là quái của chương, mỗi quái bắt đầu ở một phòng chiến đấu 1–9 (trước trùm phụ).
	var tu: Dictionary = ch.get("quai_tu_phong", {})
	for k: Variant in tu:
		t.check(quai.has(str(k)), "quai_tu_phong.%s là quái của chương" % str(k))
	for id: String in QUAI_C1:
		var r := int(tu.get(id, 1))
		t.check(r >= 1 and r <= 9, "%s xuất hiện từ phòng %d (1–9)" % [id, r])
		t.check(LOAI_PHONG_1_10[r - 1] == "chien_dau", "%s: phòng %d là phòng chiến đấu" % [id, r])
	# Từng phòng rút sơ đồ chiến đấu (1–19): còn quái để rút và ngân sách B(r) đủ mua ít nhất 1 đơn vị; phòng 2 đợt thì mỗi đợt ≥ 1.
	for r in PHONG_RUT:
		var co: PackedStringArray = _quai_phong(ch, r)
		t.check(not co.is_empty(), "phòng %d có quái để rút" % r)
		var re_nhat := 99
		for id in co:
			re_nhat = mini(re_nhat, _gia(id))
		t.check(Spawner.budget(rules, r) >= re_nhat, "phòng %d: B(%d) = %d ≥ giá rẻ nhất %d" % [r, r, Spawner.budget(rules, r), re_nhat])
		var so_dot := int(dot[r - 1]) if r - 1 < dot.size() else 1
		for b in Spawner.wave_budgets(rules, r, str(thu_tu[r - 1]), so_dot):
			t.check(b >= re_nhat, "phòng %d: mỗi đợt có ngân sách ≥ giá rẻ nhất (%s)" % [r, str(Spawner.wave_budgets(rules, r, str(thu_tu[r - 1]), so_dot))])
	# Tinh Anh phòng 1–10 Thường theo 02 §8: 0% ở 1–4, bậc thang 10% / 20% / 45% ở phòng 6 / 7 / 8–9 (C 20/10, trước 30% cả 6–9;
	# bảng ở ngan_sach.json của luồng C).
	t.check(Spawner.elite_rate(rules, 1, "thuong") == 0.0 and Spawner.elite_rate(rules, 4, "thuong") == 0.0, "Tinh Anh 0% phòng 1–4")
	t.check(absf(Spawner.elite_rate(rules, 6, "thuong") - 0.15) < 0.0001 and absf(Spawner.elite_rate(rules, 7, "thuong") - 0.25) < 0.0001
		and absf(Spawner.elite_rate(rules, 8, "thuong") - 0.35) < 0.0001 and absf(Spawner.elite_rate(rules, 9, "thuong") - 0.35) < 0.0001,
		"Tinh Anh 15/25/35% phòng 6/7/8–9 (02 §8; story 007 29/10 — phòng 6–9 hai đợt)")
	# Phòng 19 (02 §1.1): "2 đợt, 50% quái là Tinh Anh" — Spawner lấy tỉ lệ của phòng 19 cho phòng `tinh_anh`.
	t.check(Spawner.elite_rate(rules, 19, "thuong") >= 0.5, "Tinh Anh phòng 19 ≥ 50%% (có %.2f)" % Spawner.elite_rate(rules, 19, "thuong"))
	return true


## Mốc mở yếu tố + lọc cấp (THIET_KE_MAN §3.7, §5) — kiểm tĩnh: `yeu_to_tu_phong` khóa là ký tự vật tương tác, phòng 1–20; sơ đồ phòng 1 chỉ
## dùng yếu tố mở ở phòng 1 và cấp 1; `cap_toi_da_theo_phong` 20 số, 0 đúng ở phòng không rút sơ đồ chiến đấu; mọi sơ đồ M1 rút được trước phòng 10,
## ba sơ đồ M2 (cấp 3) KHÔNG rút được trước phòng 12 nhưng rút được ở phòng 12–19 (Lò Rèn Nguội từ 16 khi lõi đọc `so_do_tu_phong`); ở phòng sớm
## nhất một sơ đồ được rút, nó đem tối đa 1 yếu tố mở sau phòng chiến đấu trước đó; phòng 2–4 chỉ ≤ 1 sơ đồ cấp ≥ 2 rút được; m3/m5/m6
## (c1_09, c1_05, c1_02) không rút được trước phòng 6 (§5 "bể 6–9"); phòng 6–9 ≤ 1 sơ đồ cấp 3; phòng 12–19 rút được ≥ 8 sơ đồ (bể đủ rộng
## cho luật 8 / 5 gần nhất). Luật theo CHUỖI phòng: `test_chuoi_rut_phong_1_10`, `test_chuoi_rut_phong_12_19`.
func test_moc_mo_yeu_to(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var mo: Dictionary = ch.get("yeu_to_tu_phong", {})
	t.check(not mo.is_empty(), "chuong 1 có yeu_to_tu_phong")
	for k: Variant in mo:
		t.check(VAT_TUONG_TAC.contains(str(k)) and str(k).length() == 1, "yeu_to_tu_phong.%s là ký tự vật tương tác" % str(k))
		t.check(int(mo[k]) >= 1 and int(mo[k]) <= 20, "yeu_to_tu_phong.%s là phòng 1–20" % str(k))
	for i in VAT_TUONG_TAC.length():
		if VAT_CHUONG_2.contains(VAT_TUONG_TAC[i]) or VAT_CHUONG_3.contains(VAT_TUONG_TAC[i]):
			continue   # vật riêng chương 2 / 3 — chương 1 không dùng
		t.check(mo.has(VAT_TUONG_TAC[i]), "yeu_to_tu_phong có mốc cho '%s'" % VAT_TUONG_TAC[i])
	var cap_toi_da: Array = ch.get("cap_toi_da_theo_phong", [])
	t.eq(cap_toi_da.size(), 20, "cap_toi_da_theo_phong 20 số")
	var thu_tu: Array = ch.get("thu_tu_phong", [])
	for i in mini(cap_toi_da.size(), thu_tu.size()):
		var rut := PHONG_RUT.has(i + 1)
		t.eq(int(cap_toi_da[i]) > 0, rut, "cap_toi_da_theo_phong[%d] %s 0 (phòng %s)" % [i, "≠" if rut else "=", str(thu_tu[i])])
	var pool: Array = ch.get("so_do_chien_dau", [])
	var tu: Dictionary = ch.get("so_do_tu_phong", {})
	for k: Variant in tu:
		t.check(pool.has(str(k)) and int(tu[k]) >= 2 and int(tu[k]) <= 19, "so_do_tu_phong.%s: sơ đồ của bể, phòng 2–19" % str(k))
	for e: Variant in ch.get("trong_so_so_do", []):
		var d: Dictionary = e
		var ph: Array = d.get("phong", [])
		# `nhan` 0 = không rút ở phòng đó (API §4; mọi ứng viên về 0 thì lõi rút đều).
		t.check(ph.size() == 2 and int(ph[0]) <= int(ph[1]) and d.has("nhan") and float(d.get("nhan", -1)) >= 0.0
			and (d.has("cap") or pool.has(str(d.get("so_do", "")))), "trong_so_so_do %s hợp lệ" % str(d))
	# Chặn dưới cấp (THIET_KE_MAN §3.7 '12–14 / 16–18 cấp 2–3, 19 cấp 3'; review chéo M2): 20 số, 0 ở phòng không rút, ≤ chặn trên.
	var cap_toi_thieu: Array = ch.get("cap_toi_thieu_theo_phong", [])
	t.eq(cap_toi_thieu.size(), 20, "cap_toi_thieu_theo_phong 20 số")
	for i in mini(cap_toi_thieu.size(), cap_toi_da.size()):
		t.check(int(cap_toi_thieu[i]) <= int(cap_toi_da[i]) and (int(cap_toi_thieu[i]) == 0 or PHONG_RUT.has(i + 1)),
			"cap_toi_thieu_theo_phong[%d] = %d ≤ chặn trên %d, 0 ở phòng không rút" % [i, int(cap_toi_thieu[i]), int(cap_toi_da[i])])
	for r: int in [12, 13, 14, 16, 17, 18]:
		t.check(r - 1 < cap_toi_thieu.size() and int(cap_toi_thieu[r - 1]) >= 2, "phòng %d: chặn dưới cấp ≥ 2 (§3.7)" % r)
	t.check(cap_toi_thieu.size() >= 19 and int(cap_toi_thieu[18]) == 3, "phòng 19 Tinh Anh: chặn dưới cấp 3 (§3.7)")
	var p1 := str(ch.get("so_do_phong_1", ""))
	t.check(RoomRunner.map_unlocked(rules, p1, mo, 1), "so_do_phong_1 chỉ dùng yếu tố mở ở phòng 1")
	t.eq(int(rules.room(p1).get("cap", 0)), 1, "so_do_phong_1 cấp 1")
	for v: Variant in pool:
		var id := str(v)
		if SO_DO_M2.has(id):
			for r: int in [2, 3, 4, 6, 7, 8, 9]:
				t.check(not _rut_duoc(rules, ch, id, r), "%s (M2) không rút được ở phòng %d (trước 12)" % [id, r])
			t.check(_rut_duoc(rules, ch, id, 19), "%s (M2) rút được ở phòng 19" % id)
			t.eq(_rut_duoc(rules, ch, id, 12), int(tu.get(id, 1)) <= 12 or not _lo_doc_tu_phong(rules), "%s: phòng 12 rút được ↔ so_do_tu_phong ≤ 12" % id)
		else:
			t.check(_rut_duoc(rules, ch, id, 9), "%s rút được trước phòng 10 (M1 gặp được)" % id)
	# Từng sơ đồ: tối đa 1 yếu tố mới ở phòng chiến đấu sớm nhất nó được rút.
	for v: Variant in pool:
		var id := str(v)
		if id == p1:
			continue
		var r0 := 0
		var truoc := 1
		for r in PHONG_RUT:
			if r == 1:
				continue
			if _rut_duoc(rules, ch, id, r):
				r0 = r
				break
			truoc = r
		t.check(r0 > 0, "%s rút được ở một phòng nào đó" % id)
		if r0 == 0:
			continue
		var moi := PackedStringArray()
		for k in _vat_co(rules.room(id).get("luoi", [])):
			if int(mo.get(k, 1)) > truoc:
				moi.append(k)
		t.check(moi.size() <= 1, "%s: phòng sớm nhất %d đem ≤ 1 yếu tố mới (có '%s')" % [id, r0, "".join(moi)])
	var cap_24 := {}
	var cap3_69 := {}
	for r in PHONG_RUT:
		if r == 1:
			continue
		var co := 0
		for v: Variant in pool:
			var id := str(v)
			if id == p1 or not _rut_duoc(rules, ch, id, r):
				continue
			co += 1
			var cap := int(rules.room(id).get("cap", 1))
			t.check(cap <= int(cap_toi_da[r - 1]), "phòng %d: %s cấp %d ≤ cap_toi_da_theo_phong %d" % [r, id, cap, int(cap_toi_da[r - 1])])
			if r <= 4:
				t.check(not CHI_TU_PHONG_6.has(id), "phòng %d: %s (THIET_KE_MAN §5 chỉ cho bể 6–9) không rút được trước phòng 6" % [r, id])
				if cap >= 2:
					cap_24[id] = true
			elif r <= 9 and cap >= 3:
				cap3_69[id] = true
		if r >= 12:
			t.check(co + 1 >= RoomRunner.RECENT_LIMIT, "phòng %d: rút được %d sơ đồ (+ c1_01) ≥ %d" % [r, co, RoomRunner.RECENT_LIMIT])
	t.check(cap_24.size() <= 1, "phòng 2–4: ≤ 1 sơ đồ cấp ≥ 2 rút được → tối đa 1 phòng cấp 2 (có %s)" % str(cap_24.keys()))
	t.check(cap3_69.size() <= 1, "phòng 6–9: ≤ 1 sơ đồ cấp 3 rút được → tối đa 1 phòng cấp 3 (có %s)" % str(cap3_69.keys()))
	return true


## Ứng viên `RoomRunner.pick_map` ở phòng `r` với danh sách gần đây `recent` (chép đúng thứ tự lọc của pick_map: mốc mở yếu tố → [`so_do_tu_phong`
## khi lõi đã đọc] → cấp ≤ `cap_toi_da_theo_phong` → không cùng `khuon` với sơ đồ chiến đấu liền trước (`tranh_khuon_lien_ke`) — mỗi lọc lọc hết
## thì bỏ — → tránh 8 / 5 / 0 sơ đồ gần nhất). `test_chuoi_rut_phong_1_10` đối chiếu bản chép này với pick_map thật trước khi dùng.
func _ung_vien(rules: RulesData, ch: Dictionary, r: int, recent: Array) -> Array:
	var pool: Array = ch.get("so_do_chien_dau", [])
	var loc := func(src: Array, giu: Callable) -> Array:
		var out: Array = []
		for m: Variant in src:
			if giu.call(str(m)):
				out.append(m)
		return out if not out.is_empty() else src
	var mo: Variant = ch.get("yeu_to_tu_phong")
	if mo is Dictionary and not (mo as Dictionary).is_empty():
		pool = loc.call(pool, func(m: String) -> bool: return RoomRunner.map_unlocked(rules, m, mo, r))
	if _lo_doc_tu_phong(rules):
		var tu: Dictionary = ch.get("so_do_tu_phong", {})
		pool = loc.call(pool, func(m: String) -> bool: return int(tu.get(m, 1)) <= r)
	var caps: Array = ch.get("cap_toi_da_theo_phong", [])
	if r - 1 < caps.size() and int(caps[r - 1]) > 0:
		var cap := int(caps[r - 1])
		pool = loc.call(pool, func(m: String) -> bool: return int(rules.room(m).get("cap", 1)) <= cap)
	# Chặn dưới (đề nghị G → A, ngay sau chặn trên): chỉ khi lõi đã đọc.
	var floors: Array = ch.get("cap_toi_thieu_theo_phong", [])
	if _lo_doc_cap_toi_thieu() and r - 1 < floors.size() and int(floors[r - 1]) > 0:
		var san := int(floors[r - 1])
		pool = loc.call(pool, func(m: String) -> bool: return int(rules.room(m).get("cap", 1)) >= san)
	if bool(ch.get("tranh_khuon_lien_ke", false)) and not recent.is_empty():
		var truoc := str(rules.room(str(recent[recent.size() - 1])).get("khuon", ""))
		if truoc != "":
			pool = loc.call(pool, func(m: String) -> bool: return str(rules.room(m).get("khuon", "")) != truoc)
	for lim in RoomRunner.RECENT_TIERS:
		var tail := recent.slice(maxi(0, recent.size() - lim)) if lim > 0 else []
		var out: Array = []
		for m: Variant in pool:
			if not tail.has(m):
				out.append(str(m))
		if not out.is_empty():
			return out
	return []


## Nhịp phòng 1–10 theo CHUỖI pick_map thật sự rút được (review chéo lượt 2: kiểm tĩnh từng sơ đồ bỏ sót 41,6% lượt có phòng mở 2 yếu tố
## mới, 57% lượt có hai phòng liền nhau cùng khuôn). Liệt kê HẾT mọi chuỗi sơ đồ phòng chiến đấu 1–9 (pick_map rút đều trong ứng viên nên
## mọi chuỗi ứng viên đều có xác suất > 0) và kiểm trên từng chuỗi (THIET_KE_MAN §3.7):
## - mỗi phòng 2–9 đem ≤ 1 yếu tố mới (ký tự vật chưa có ở các phòng trước của lượt; 2–4 là luật, 6–9 giữ cùng tinh thần);
## - không hai phòng liền nhau cùng `khuon` (phòng 1 so_do_phong_1 tính; Miếu 5 / trùm phụ 10 ngắt chuỗi);
## - phòng 2–4 ≤ 1 phòng cấp ≥ 2, phòng 6–9 ≤ 1 phòng cấp 3;
## - đủ đa dạng: phòng 2 có ≥ 2 lựa chọn, ≥ 4 chuỗi phòng 2–4 khác nhau, ≥ 60 chuỗi 1–9 khác nhau, mọi sơ đồ M1 của bể đều có mặt
##   (ba sơ đồ M2 thì không — chỉ từ phòng 12).
## Trước đó: bản chép `_ung_vien` khớp pick_map thật (mọi kết quả pick_map nằm trong ứng viên, mọi ứng viên đều được pick_map rút ra).
func test_chuoi_rut_phong_1_10(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var p1 := str(ch.get("so_do_phong_1", ""))
	# 1. Bản chép khớp pick_map.
	for pair: Array in [[2, [p1]], [3, [p1, "c1_08"]], [6, [p1, "c1_03", "c1_07", "c1_08"]], [8, [p1, "c1_08", "c1_03", "c1_07", "c1_02", "c1_09"]]]:
		var r := int(pair[0])
		var st := RunState.new()
		st.chapter = 1
		st.room_index = r
		st.recent_maps = (pair[1] as Array).duplicate()
		var uv := _ung_vien(rules, ch, r, st.recent_maps)
		var thay := {}
		var rng := RandomNumberGenerator.new()
		for s in 400:
			rng.seed = s
			var m := RoomRunner.pick_map(rules, st, rng)
			t.check(uv.has(m), "phòng %d gần đây %s: pick_map rút %s nằm trong ứng viên %s" % [r, str(pair[1]), m, str(uv)])
			thay[m] = true
		t.eq(thay.size(), uv.size(), "phòng %d gần đây %s: pick_map rút ra đủ %d ứng viên" % [r, str(pair[1]), uv.size()])
	# 2. Liệt kê mọi chuỗi phòng 1–9 (DFS; phòng không chiến đấu bỏ qua, ngắt "liền nhau").
	var chuoi_ok := 0
	var chuoi_24 := {}
	var dung := {}
	var loi := {}
	var ngan: Array = [[p1]]
	var lua_chon_2 := _ung_vien(rules, ch, 2, [p1]).size()
	t.check(lua_chon_2 >= 2, "phòng 2 có ≥ 2 sơ đồ để rút (có %d)" % lua_chon_2)
	var phong: Array[int] = []
	for r in range(1, 10):
		if LOAI_PHONG_1_10[r - 1] == "chien_dau":
			phong.append(r)
	while not ngan.is_empty():
		var chuoi: Array = ngan.pop_back()
		# chuoi[i] = sơ đồ của phòng chiến đấu phong[i]; phòng kế tiếp cần rút là phong[chuoi.size()].
		if chuoi.size() == phong.size():
			chuoi_ok += 1
			var k24: Array = []
			for i in phong.size():
				dung[chuoi[i]] = true
				if phong[i] >= 2 and phong[i] <= 4:
					k24.append(chuoi[i])
			chuoi_24["-".join(PackedStringArray(k24))] = true
			_kiem_chuoi(rules, phong, chuoi, loi)
			continue
		var r_ke := phong[chuoi.size()]
		for m: String in _ung_vien(rules, ch, r_ke, chuoi.slice(maxi(0, chuoi.size() - RoomRunner.RECENT_LIMIT))):
			var tiep := chuoi.duplicate()
			tiep.append(m)
			ngan.append(tiep)
	for k: String in loi:
		t.check(false, "%s (ví dụ chuỗi %s; %d chuỗi)" % [k, str((loi[k] as Array)[0]), int((loi[k] as Array)[1])])
	t.check(chuoi_ok >= 60, "≥ 60 chuỗi sơ đồ phòng 1–9 khác nhau (có %d)" % chuoi_ok)
	t.check(chuoi_24.size() >= 4, "≥ 4 chuỗi phòng 2–4 khác nhau (có %d)" % chuoi_24.size())
	var be_m1 := 0
	for v: Variant in ch.get("so_do_chien_dau", []):
		if not SO_DO_M2.has(str(v)):
			be_m1 += 1
	t.eq(dung.size(), be_m1, "mọi sơ đồ M1 của bể (trừ ba sơ đồ phòng 12–19) đều có mặt trong ít nhất một chuỗi 1–9")
	for id in SO_DO_M2:
		t.check(not dung.has(id), "%s không có mặt ở phòng 1–9" % id)
	return true


## Kiểm một chuỗi (phòng `phong[i]` hiện sơ đồ `chuoi[i]`); gom lỗi theo loại vào `loi` (khóa → [chuỗi ví dụ, số chuỗi]).
func _kiem_chuoi(rules: RulesData, phong: Array[int], chuoi: Array, loi: Dictionary) -> void:
	var da_gap := {}
	var cap2_24 := 0
	var cap3_69 := 0
	var bao := func(k: String) -> void:
		if loi.has(k):
			(loi[k] as Array)[1] = int((loi[k] as Array)[1]) + 1
		else:
			loi[k] = [chuoi, 1]
	for i in phong.size():
		var r := phong[i]
		var m := rules.room(str(chuoi[i]))
		var moi := PackedStringArray()
		for k in _vat_co(m.get("luoi", [])):
			if not da_gap.has(k):
				moi.append(k)
				da_gap[k] = true
		if r >= 2 and moi.size() > 1:
			bao.call("phòng %d: %s mở %d yếu tố mới cùng lúc ('%s')" % [r, str(chuoi[i]), moi.size(), "".join(moi)])
		if i > 0 and phong[i - 1] == r - 1 and str(m.get("khuon", "")) == str(rules.room(str(chuoi[i - 1])).get("khuon", "")):
			bao.call("phòng %d–%d liền nhau cùng khuôn '%s' (%s, %s)" % [r - 1, r, str(m.get("khuon", "")), str(chuoi[i - 1]), str(chuoi[i])])
		var cap := int(m.get("cap", 1))
		if r >= 2 and r <= 4 and cap >= 2:
			cap2_24 += 1
		if r >= 6 and r <= 9 and cap >= 3:
			cap3_69 += 1
	if cap2_24 > 1:
		bao.call("phòng 2–4 có %d phòng cấp ≥ 2" % cap2_24)
	if cap3_69 > 1:
		bao.call("phòng 6–9 có %d phòng cấp 3" % cap3_69)


## Nhịp phòng 12–19 (THIET_KE_MAN §3.7) theo chuỗi pick_map THẬT, mô phỏng 1000 lượt (bể 12 sơ đồ × 15 phòng rút — liệt kê hết thì quá nhiều):
## mỗi lượt chạy pick_map lần lượt phòng 1–19 (bỏ Miếu, trùm phụ, Chợ) với danh sách gần đây như RoomRunner (giữ 8). Kiểm:
## - sơ đồ M2 (c1_10–12) không bao giờ ra trước phòng 12, và cấp ≤ cap_toi_da_theo_phong ở mọi phòng;
## - phòng 12–19 không hai phòng chiến đấu liền nhau cùng khuôn (Miếu 15 ngắt), không trùng 5 sơ đồ gần nhất;
## - cả ba sơ đồ M2 đều hiện ở phòng 12–19 trong ≥ 50% lượt mỗi sơ đồ (lượt nào cũng gặp ít nhất một), mọi sơ đồ cấp ≥ 2 của bể có mặt ở 12–19;
## - sơ đồ chỉ ra từ `so_do_tu_phong` khi lõi đọc khóa này;
## - PHÂN BỐ (review chéo M2 — trước đây cấp 1 chiếm 35–53% phòng 16–18, phòng 19 chỉ 15% cấp 3 / 13% Lò Rèn vì chỉ có chặn trên):
##   phòng 19 cấp 3 ≥ 60% và Lò Rèn Nguội ≥ 40%; phòng 12–14, 16–18 cấp 1 ≤ 15% mỗi phòng (khi lõi đọc `cap_toi_thieu_theo_phong`;
##   chưa đọc thì chỉ cảnh báo CHỜ A kèm số đo); phòng 16–18 có sơ đồ cấp 3 ở ≥ 1 phòng trong ≥ 80% lượt ('ưu tiên cấp 3').
func test_chuoi_rut_phong_12_19(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var pool: Array = ch.get("so_do_chien_dau", [])
	var caps: Array = ch.get("cap_toi_da_theo_phong", [])
	var tu: Dictionary = ch.get("so_do_tu_phong", {})
	var doc_tu := _lo_doc_tu_phong(rules)
	const N := 1000
	var cap_dem := {}       # "phòng:cấp" → số lượt
	var lo_ren_19 := 0
	var cap3_16_18 := 0
	var gap := {}
	var dung_12_19 := {}
	var it_nhat_mot := 0
	var loi := {}
	var bao := func(k: String) -> void:
		loi[k] = int(loi.get(k, 0)) + 1
	var rng := RandomNumberGenerator.new()
	for seed_v in N:
		rng.seed = 7919 * seed_v + 13
		var st := RunState.new()
		st.chapter = 1
		var luot := {}
		var truoc_phong := 0
		var truoc_khuon := ""
		var co_cap3_16_18 := false
		for r in PHONG_RUT:
			st.room_index = r
			var m := RoomRunner.pick_map(rules, st, rng)
			var cap_m := int(rules.room(m).get("cap", 1))
			cap_dem["%d:%d" % [r, cap_m]] = int(cap_dem.get("%d:%d" % [r, cap_m], 0)) + 1
			if r == 19 and m == "c1_12":
				lo_ren_19 += 1
			if r >= 16 and r <= 18 and cap_m >= 3:
				co_cap3_16_18 = true
			if st.recent_maps.slice(maxi(0, st.recent_maps.size() - GAN_DAY)).has(m):
				bao.call("phòng %d: %s trùng 5 sơ đồ gần nhất" % [r, m])
			if SO_DO_M2.has(m) and r < 12:
				bao.call("phòng %d: sơ đồ M2 %s ra trước phòng 12" % [r, m])
			if doc_tu and int(tu.get(m, 1)) > r:
				bao.call("phòng %d: %s ra trước so_do_tu_phong %d" % [r, m, int(tu.get(m, 1))])
			if r - 1 < caps.size() and int(caps[r - 1]) > 0 and int(rules.room(m).get("cap", 1)) > int(caps[r - 1]):
				bao.call("phòng %d: %s cấp %d > %d" % [r, m, int(rules.room(m).get("cap", 1)), int(caps[r - 1])])
			var k := str(rules.room(m).get("khuon", ""))
			if r >= 12 and truoc_phong == r - 1 and k == truoc_khuon:
				bao.call("phòng %d–%d liền nhau cùng khuôn %s" % [r - 1, r, k])
			if r >= 12:
				luot[m] = true
				dung_12_19[m] = true
			truoc_phong = r
			truoc_khuon = k
			st.recent_maps.append(m)
			while st.recent_maps.size() > RoomRunner.RECENT_LIMIT:
				st.recent_maps.remove_at(0)
		if co_cap3_16_18:
			cap3_16_18 += 1
		var co_m2 := false
		for id in SO_DO_M2:
			if luot.has(id):
				gap[id] = int(gap.get(id, 0)) + 1
				co_m2 = true
		if co_m2:
			it_nhat_mot += 1
	for k: String in loi:
		t.check(false, "%s (%d lượt)" % [k, int(loi[k])])
	for id in SO_DO_M2:
		t.check(int(gap.get(id, 0)) * 2 >= N, "%s hiện ở phòng 12–19 trong ≥ 50%% lượt (có %d/%d)" % [id, int(gap.get(id, 0)), N])
	t.eq(it_nhat_mot, N, "lượt nào cũng gặp ít nhất một sơ đồ M2 ở phòng 12–19")
	var be_cao: Array = pool.filter(func(m: Variant) -> bool: return int(rules.room(str(m)).get("cap", 1)) >= 2)
	var thieu: Array = be_cao.filter(func(m: Variant) -> bool: return not dung_12_19.has(m))
	t.check(thieu.is_empty(), "mọi sơ đồ cấp ≥ 2 của bể đều có mặt ở phòng 12–19 (thiếu %s)" % str(thieu))
	# Phân bố cấp theo phòng.
	var ti := func(r: int, c: int) -> float: return float(cap_dem.get("%d:%d" % [r, c], 0)) / float(N)
	t.check(ti.call(19, 3) >= 0.6, "phòng 19 Tinh Anh: cấp 3 ≥ 60%% (có %.1f%%)" % (100.0 * ti.call(19, 3)))
	t.check(float(lo_ren_19) >= 0.4 * N, "phòng 19: Lò Rèn Nguội c1_12 ≥ 40%% (có %.1f%%)" % (100.0 * lo_ren_19 / N))
	t.check(float(cap3_16_18) >= 0.8 * N, "phòng 16–18: có phòng cấp 3 trong ≥ 80%% lượt (có %.1f%%)" % (100.0 * cap3_16_18 / N))
	var cap1 := PackedStringArray()
	for r: int in [12, 13, 14, 16, 17, 18]:
		cap1.append("%d: %.0f%%" % [r, 100.0 * ti.call(r, 1)])
	if _lo_doc_cap_toi_thieu():
		for r: int in [12, 13, 14, 16, 17, 18]:
			t.check(ti.call(r, 1) <= 0.15, "phòng %d: sơ đồ cấp 1 ≤ 15%% (có %.1f%%)" % [r, 100.0 * ti.call(r, 1)])
	else:
		push_warning("test_phong: CHỜ A (cap_toi_thieu_theo_phong) — tỉ lệ sơ đồ cấp 1 phòng 12–18: %s (đích ≤ 15%%)" % ", ".join(cap1))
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
## trùm phụ (10), Chợ (11), Tinh Anh (19), trùm (20; chưa có dữ liệu Ngư Tinh thì chạy tạm), với nhiều seed. Kiểm sau mỗi phòng:
## - phòng rút sơ đồ chiến đấu (chiến đấu, Tinh Anh, phòng chạy tạm `placeholder` — người chơi thấy đúng sơ đồ đó): sơ đồ thuộc bể, không
##   trùng 5 sơ đồ đã hiện gần nhất, và mọi yếu tố của nó đã mở ở phòng này (`yeu_to_tu_phong`);
## - Miếu / trùm phụ / Chợ / trùm thật: dùng sơ đồ riêng của chương, KHÔNG đẩy gì vào `recent_maps`;
## - `recent_maps` luôn đúng bằng 5 sơ đồ chiến đấu đã hiện gần nhất, chỉ chứa id của `so_do_chien_dau`.
func test_khong_trung_5_so_do_gan_nhat(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var pool: Array = ch.get("so_do_chien_dau", [])
	var thu_tu: Array = ch.get("thu_tu_phong", [])
	var mo: Dictionary = ch.get("yeu_to_tu_phong", {})
	var rieng := {"mieu": str(ch.get("so_do_mieu", "")), "phu": str(ch.get("so_do_phu", "")), "cho": str(ch.get("so_do_cho", "")),
		"trum": str(ch.get("so_do_trum", ""))}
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
				if not mo.is_empty():
					t.check(RoomRunner.map_unlocked(rules, m, mo, r), "seed %d phòng %d: %s chỉ dùng yếu tố đã mở" % [seed_v, r, m])
				chuoi.append(m)
				dung[m] = true
			else:
				t.eq(w.state.recent_maps, truoc, "seed %d phòng %d (%s): không đẩy sơ đồ vào recent_maps" % [seed_v, r, loai])
				t.check(not pool.has(m), "seed %d phòng %d (%s): không dùng sơ đồ chiến đấu (%s)" % [seed_v, r, loai, m])
				if rieng.has(loai) and rules.has_room(str(rieng[loai])):
					t.eq(m, str(rieng[loai]), "seed %d phòng %d: dùng sơ đồ riêng của chương" % [seed_v, r])
			for v: Variant in w.state.recent_maps:
				t.check(pool.has(v), "seed %d phòng %d: recent_maps chỉ có sơ đồ chiến đấu (%s)" % [seed_v, r, str(v)])
			t.eq(w.state.recent_maps, chuoi.slice(maxi(0, chuoi.size() - RoomRunner.RECENT_LIMIT)),
				"seed %d phòng %d: recent_maps = %d sơ đồ chiến đấu hiện gần nhất" % [seed_v, r, RoomRunner.RECENT_LIMIT])
			if r == 10:
				# Chơi thử 19/10 T7 (A): phòng 1–10 không lặp sơ đồ khi bể còn sơ đồ chưa gặp (bể 9 > 8 phòng chiến đấu).
				var uniq := {}
				for m2 in chuoi:
					uniq[m2] = true
				t.eq(uniq.size(), chuoi.size(), "seed %d: phòng 1–10 không lặp sơ đồ %s" % [seed_v, str(chuoi)])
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


## `gioi_han` (03 §3.1 "c1_05 tối đa 1 Cá Kiếm", 07 §6) tính cho cả phòng: ép phòng 12 (2 đợt) rút đúng sơ đồ có `gioi_han`, hiện cả hai đợt,
## tổng quái mỗi loại ≤ giới hạn. Mọi sơ đồ có `gioi_han` của chương 1 đều được kiểm. Ép bằng một RulesData RIÊNG (nạp lại data/) có bể chương 1
## chỉ còn sơ đồ đó — bể 12 sơ đồ + luật 8 gần nhất không ép được bằng danh sách gần đây (M2); RulesData mặc định không bị đụng.
func test_gioi_han_tinh_ca_phong(t: Object) -> bool:
	var rules := _rules()
	t.eq(int((rules.room("c1_05").get("gioi_han", {}) as Dictionary).get("ca_kiem", -1)), 1, "c1_05: gioi_han ca_kiem = 1")
	var pool: Array = rules.chapter(1).get("so_do_chien_dau", [])
	var co_gioi_han: Array[String] = []
	for v: Variant in pool:
		if not (rules.room(str(v)).get("gioi_han", {}) as Dictionary).is_empty():
			co_gioi_han.append(str(v))
	var rieng := RulesData.load_dir("res://assets/data")
	for id in co_gioi_han:
		(rieng.chapter(1) as Dictionary)["so_do_chien_dau"] = [id]
		var gh: Dictionary = rules.room(id).get("gioi_han", {})
		var so_lan := 0
		var dung_tran := 0
		for seed_v in range(1, 81):
			var w := World.new()
			w.start(_header(seed_v), rieng)
			w.state.room_index = 11
			w._exit_room()
			if w.room.map_id != id:
				continue
			t.check(w.room.waves_total >= 2, "%s seed %d: phòng 12 có ≥ 2 đợt" % [id, seed_v])
			while w.room.wave_index < w.room.waves_total:
				w.room._spawn_next_wave(w)
			var dem := {}
			for e: Enemy in w.enemies:
				dem[e.kind] = int(dem.get(e.kind, 0)) + 1
			so_lan += 1
			for q: Variant in gh:
				var n := int(dem.get(str(q), 0))
				if n == int(gh[q]):
					dung_tran += 1
				t.check(n <= int(gh[q]), "%s seed %d: phòng 12 cả 2 đợt có %d %s (≤ %d)" % [id, seed_v, n, str(q), int(gh[q])])
		t.eq(so_lan, 80, "%s: ép được sơ đồ ở phòng 12 mọi seed" % id)
		t.check(dung_tran > 0, "%s: có lượt rút tới đúng giới hạn (luật có tác dụng)" % id)
	return true


## Đường độ khó phòng 1–9 (chơi thử M1 lượt 2, 19/10: phòng 2–3 nặng hơn 7–9; người mới đứng yên ở P phòng 3 mất 56 máu, phần lớn do đạn
## Tôm Binh; tay không nổ được vò dầu nào; chín phòng đầu không dạy né vòng đỏ dưới đất trước Thuồng Luồng):
## - mọi sơ đồ rút được ở phòng 1–4: `gioi_han.tom_binh` ≤ 3 (tối đa 3 Tôm Binh cùng bắn);
## - sơ đồ phòng 2–4: ≤ 50% điểm hiện nhìn thẳng thấy P lúc vào (luật chung ≤ 75%) — có chỗ nấp quanh chỗ vào;
## - sơ đồ có vò dầu: ≥ 1 vò cách ≤ 1 ô lối đi (Grid.find_path) từ một điểm s tới P — quái dồn về người chơi đi ngang vò;
## - phòng 6–9 (bể rút = sơ đồ mở ở phòng 6 trừ sơ đồ đã rút hết ở 2–4): sơ đồ "dạy vòng đỏ" (vò dầu + `uu_tien.cua_da`, kẹp có vòng đỏ)
##   nhiều tới mức mọi cách rút 4 phòng 6–9 đều gặp ít nhất một.
func test_duong_do_kho_phong_1_9(t: Object) -> bool:
	var rules := _rules()
	var ch := rules.chapter(1)
	var pool: Array = ch.get("so_do_chien_dau", [])
	var som: Array[String] = []
	var be_6_9: Array[String] = []
	for v: Variant in pool:
		var id := str(v)
		if id == str(ch.get("so_do_phong_1", "")) or _rut_duoc(rules, ch, id, 4):
			som.append(id)
		elif _rut_duoc(rules, ch, id, 6):
			be_6_9.append(id)
	t.check(som.size() >= 4 and be_6_9.size() >= 4, "bể phòng 1–4 (%s) và 6–9 (%s)" % [str(som), str(be_6_9)])
	for id in som:
		var m := rules.room(id)
		var gh: Dictionary = m.get("gioi_han", {})
		t.check(gh.has("tom_binh") and int(gh["tom_binh"]) <= 3, "%s (phòng 1–4): gioi_han tom_binh ≤ 3 (có %s)" % [id, str(gh.get("tom_binh", "-"))])
		if _la_so_do_phong_1(id):
			continue
		var g := Grid.from_rows(m.get("luoi", []))
		var diem: Array[Vector2i] = []
		diem.append_array(g.spawn_ground)
		diem.append_array(g.spawn_air)
		var thay := 0
		for c in diem:
			if g.line_of_sight(Grid.cell_center(c), Grid.cell_center(g.player_start)):
				thay += 1
		t.check(float(thay) <= 0.5 * float(diem.size()), "%s (phòng 2–4): %d/%d điểm hiện thấy P (≤ 50%%)" % [id, thay, diem.size()])
	for v: Variant in pool:
		var id := str(v)
		var rows: Array = rules.room(id).get("luoi", [])
		var vo_dau := _o_co(rows, "x")
		if vo_dau.is_empty():
			continue
		var g := Grid.from_rows(rows)
		var gan := 99.0
		for s in g.spawn_ground:
			for q: Vector2i in g.find_path(s, g.player_start, false):
				for c in vo_dau:
					gan = minf(gan, Vector2(q).distance_to(Vector2(c)))
		t.check(gan <= 1.0, "%s: có vò dầu cách lối quái tới P ≤ 1 ô (gần nhất %.1f)" % [id, gan])
	var day: Array[String] = []
	for id in be_6_9:
		var m := rules.room(id)
		if not _o_co(m.get("luoi", []), "x").is_empty() and (m.get("uu_tien", {}) as Dictionary).has("cua_da"):
			day.append(id)
	t.check(be_6_9.size() - day.size() < 4, "phòng 6–9 luôn gặp sơ đồ dạy vòng đỏ: %s trong bể %s (rút 4)" % [str(day), str(be_6_9)])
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
