class_name Props
extends RefCounted
## Vật tương tác của phòng (THIET_KE_MAN §3.3–§3.4, §6; docs/06 §0.3) — trạng thái động, thuần, tất định, có trong băm.
## Lưới (`Grid`) giữ loại ô; lớp này giữ máu vò, ngòi vò dầu, nhịp triều, nhịp sò, nhịp gai với quái. Dựng lại mỗi đầu phòng
## (`RoomRunner._setup_grid` → `setup`), nên lưu đầu phòng không cần chép gì thêm. Số liệu: `assets/data/vat_the.json` (mặc định = tài liệu).
##
## - `o` **vò sành**: chặn đi + đạn; mỗi viên đạn **bất kỳ phe nào** chạm là 1 đòn (đạn xuyên cũng 1 — đạn dừng ở vò); 3 đòn thì vỡ → sàn,
##   50% rơi 1 vỏ sò, 50% +3 Long Khí (luồng RNG `combat`).
## - `x` **vò dầu rái**: như vò nhưng 2 đòn; vỡ → sàn + cháy âm ỉ 0,6 s (vòng đỏ r 28 hiện ngay — Telegraph `vong`, không soft) rồi nổ:
##   người chơi trong vòng mất 14, quái thường (không trùm) mất 60 (`source "vo_dau"`); vò dầu còn nguyên trong 28 px bắt lửa theo (cháy 0,6 s).
## - `|` **cọc đáy**: chặn đi bộ (người, quái đi bộ), không chặn đạn, quái bay qua; Cá Kiếm húc vào thì choáng như tường (AI dùng circle_blocked).
## - `n` **lưới chài**: đi được, người và quái đi bộ chậm 40%; Hóa Rồng lướt qua thì xé (→ sàn).
## - `,` **nước nông** (và `t` khi dâng): người chơi chậm 25% nhưng +20% tốc đánh; chương 1 quái biển không chậm (`nuoc_nong.quai_cham` = 0).
## - `t` **bãi triều**: chu kỳ 14 s — khô 8 s → báo trước (bọt) 1,0 s → dâng (nước nông) 5 s → rút. Lệch pha theo luồng `map` (chỉ khi
##   phòng có ô `t`; phòng luôn bắt đầu ở pha khô). Sạch phòng thì rút hẳn. Không bao giờ thành nước sâu.
## - `z` **sò tai tượng**: chặn đi + đạn; khép 5 s → hé 0,3 s → mở 2 s (lặp, chung một nhịp cho cả phòng); đạn **người chơi** trúng lúc mở
##   thì nhả ngọc +8 Long Khí, mỗi sò một lần mỗi phòng.
## - `^` gai: ngoài người chơi (World._spikes), **quái đi bộ** (không bay, không trùm) đứng trên gai cũng mất `gai.st_quai` (8) mỗi
##   `chuong.gai_chu_ky` (0,5 s) — dụ quái vào gai. Bật mặc định (`gai.bat_quai` = 1, 19/10): AI quái đi bộ đi theo `world.nav`
##   (chi phí gai 6) nên tự tránh gai; quái lao/húc (Ốc Con, Cá Kiếm) đi thẳng qua thì dính (THIET_KE_MAN §3.4). `bat_quai` = 0 để tắt.
##
## **Lớp vỏ theo chương** (THIET_KE_MAN §4.1 "cùng ký tự, cùng code, chỉ đổi hình và tham số"): `vat_the.json › theo_chuong.<n>` ghi đè mọi
## số ở trên cho chương n (thiếu khóa → số chung), và `he_so_st` nhân sát thương của vật (THIET_KE_MAN §3.4 "chương 2/3 nhân hệ số sát thương
## chương"). Chương 2 (§4.3 — ba yếu tố chữ ký):
## - `x` **đèn dầu đổ** (`vo_dau.lan_lau` = 1): như vò dầu, và cỏ lau `^` chạm vòng nổ bắt lửa lúc nổ (vòng đỏ ô hiện từ lúc đèn cháy âm ỉ);
##   lửa lan sang ô lau kề 4 hướng mỗi `lau_chay.buoc_giay` (0,5 s — ô sắp cháy có vòng đỏ đúng 0,5 s trước), tối đa `toi_da_o` (3) ô tính từ
##   ô cháy đầu; ô cháy đỏ `chay_giay` (3 s): ai đứng trên (người chơi, quái đi bộ) mất `st_nguoi_choi` / `st_quai` mỗi `chu_ky` (thay
##   cho sát thương gai của ô đó), rồi lau cháy hết → sàn. Chỉ phòng sàn ngoài trời: phòng `san` = "hang" vẽ `^` là măng đá — không cháy.
## - `t` **ruộng ngập theo cống** (`trieu.theo_cong` = 1): không chạy nhịp triều; khi một **cửa cống `=`** vỡ (chỉ đạn người chơi tính đòn,
##   `cong.mau` = 3 đòn), mọi ô `t` báo trước `trieu.bao_truoc` rồi thành nước nông tới hết phòng: luật nước nông chung (người chơi chậm 25%,
##   +20% tốc đánh; chương 2 `nuoc_nong.quai_cham` = 0,4 — quái cạn chậm 40%). Dạy trước pha 3 Hồ Tinh.
## - `z` **lồng chim** (`so_tai_tuong.luon_mo` = 1): luôn mở — đạn người chơi trúng thì thả chim, +8 Long Khí, mỗi lồng một lần; lồng vẫn đứng.
## - `k` **bẫy kẹp thú**: người chơi hoặc quái đi bộ (không bay, không trùm) bước vào thì bẫy sập (→ sàn): Trói `bay_kep.troi_giay` (0,6 s),
##   mất `st_nguoi_choi` / `st_quai` (6 × hệ số); quái **đang lao** (RushAI DASH — Cáo Lửa) bị kẹp `kep_lao_giay` (1,5 s). Bẫy hiện rõ, không ẩn
##   (§3.6); trường dòng coi bẫy như gai (quái đi bộ tránh, quái lao đi thẳng thì dính).
## Phòng không có vật chương 2 và chương không có `theo_chuong` thì `hash_parts` giữ đúng băm cũ (bản ghi chương 1 vẫn khớp).
##
## Chương 3 (THIET_KE_MAN §4.1, §4.4 — ba yếu tố chữ ký: chiêng rừng, rễ sống, độc rừng; số `theo_chuong.3`). Phần băm chương 3 chỉ thêm khi
## `c3_on` (chương 2 giữ đúng băm cũ):
## - `x` **nấm phấn** (`vo_dau.may_doc` = 1): vỡ → cháy âm ỉ như vò dầu (vòng đỏ `ban_kinh` 24 px, 0,6 s) rồi **không nổ** mà thả **mây độc**
##   (`may_doc`: bán kính 24 px, 3 s; ai đứng trong mây — người chơi, quái — mất `st_nguoi_choi` / `st_quai` × hệ số mỗi `chu_ky` 0,5 s,
##   nhịp đầu sau 0,5 s trong mây). Nấm phấn còn nguyên trong `lan_ban_kinh` bắt theo. Mây là Telegraph vòng `soft` (bot tránh; view không vẽ
##   vòng đỏ mà vẽ mây tím xanh — WorldView). `add_cloud` dùng chung cho mây độc Nấm Độc chết (BurstAI `may_doc`, chỉ hại người chơi).
## - `t` **rễ trồi theo nhịp** (`trieu.re_tuong` = 1): nhịp như triều (`trieu.kho` 5 s → `bao_truoc` 0,8 s vạch nứt → 3 s) nhưng lúc "dâng" mỗi
##   ô `t` **thành tường tạm** (ô ROOT: chặn đi + đạn), hết 3 s thì về `t` (sàn). Ô đang có người chơi / quái chồng lên thì không trồi nhịp đó
##   (không nhốt ai). Sạch phòng thì rễ rút hẳn.
## - `z` **tổ ong mật** (`so_tai_tuong.luon_mo` = 1, `hoi_mau` = 0,05): đạn người chơi trúng thì tổ rơi, hồi 5% máu tối đa, mỗi tổ một lần.
## - `G` **chiêng rừng trên giá** (`chieng`): chặn đi, không chặn đạn. Người chơi (cả đầu rồng khi Hóa Rồng) tới gần (tâm cách tâm ô ≤ `tam`
##   px) → Long Quân đánh chiêng: sóng âm `ban_kinh` 48 px đẩy lùi `day_lui` px và Choáng `choang` 1 s mọi quái thường trong vòng; chiêng nghỉ
##   `hoi` 12 s (view vẽ chiêng mờ + cung hồi). Dạy trước 4 trống đồng của Mộc Tinh (03 §5.3).

enum Tide { DRY, WARN, WET }
enum Clam { CLOSED, AJAR, OPEN }

const TIDE_NAMES: PackedStringArray = ["kho", "bao_truoc", "dang"]
const CLAM_NAMES: PackedStringArray = ["khep", "he", "mo"]
const SRC_OIL := "vo_dau"
const SRC_SPIKE := "gai"
const SRC_TRAP := "bay_kep"
const SRC_FIRE := "lau_chay"
const SRC_CLOUD := "may_doc"

var hp: PackedByteArray = PackedByteArray()        # máu còn lại của vò / vò dầu theo ô (0 = không phải vò còn nguyên)
var fuse: PackedInt32Array = PackedInt32Array()    # vò dầu đã vỡ: số bước tới lúc nổ (0 = không cháy)
var fuse_tele: PackedInt32Array = PackedInt32Array()  # uid Telegraph vòng đỏ của ngòi
var fuse_order: Array[Vector2i] = []               # ô đang cháy theo thứ tự châm (nổ theo thứ tự này)
var clam_used: PackedByteArray = PackedByteArray() # 1 = sò đã nhả ngọc
var clam_count: int = 0
var clam_t: int = 0                                # bước trong chu kỳ sò
var clam_state: int = Clam.CLOSED
var tide_count: int = 0
var tide_on: bool = false                          # còn chạy nhịp triều
var tide_t: int = 0                                # bước trong chu kỳ triều
var tide_state: int = Tide.DRY
var enemy_spike: Dictionary = {}                   # uid quái → số bước tới nhịp gai kế (0 = tới hạn); rời gai thì xóa
var slow_terrain: bool = false                     # lưới có ô làm chậm (`n` `,` `t`) — không thì bỏ qua địa hình (dẫn xuất từ lưới)
var _spike_grid_id: int = 0                        # đệm "lưới có gai không" (dẫn xuất, không vào băm)
var _spike_any: bool = false
var fuse_lit: PackedInt32Array = PackedInt32Array()  # `world.step_index` lúc châm (dẫn xuất trong bước: chỉ dùng để không trừ ngòi ở chính bước châm)

# Số liệu (đọc một lần lúc setup; không vào băm — hàm của dữ liệu).
var crate_hp: int = 3
var oil_hp: int = 2
var oil_fuse_steps: int = 36
var oil_radius: float = 28.0
var oil_spread: float = 28.0
var oil_dmg_player: float = 14.0
var oil_dmg_enemy: float = 60.0
var crate_shell_chance: float = 0.5
var crate_shells: int = 1
var crate_long_khi: float = 3.0
var net_slow: float = 0.4
var shallow_player_slow: float = 0.25
var shallow_attack_bonus: float = 0.2
var shallow_enemy_slow: float = 0.0
var tide_cycle: int = 840
var tide_dry: int = 480
var tide_warn: int = 60
var clam_closed: int = 300
var clam_ajar: int = 18
var clam_open: int = 120
var clam_long_khi: float = 8.0
var spike_enemy_dmg: float = 8.0
var spike_enemy_on: bool = true                    # `gai.bat_quai` — gai có làm quái đi bộ mất máu không (xem đầu file)
var spike_period: int = 30

# Lớp vỏ chương 2 (xem đầu file). Trạng thái động chỉ vào băm khi `ext_on`.
var ext_on: bool = false                           # phòng có `=`/`k` hoặc chương có `theo_chuong` → thêm phần băm
var dmg_coef: float = 1.0                          # `theo_chuong.<n>.he_so_st`
var sluice_hp: int = 3
var sluice_player_only: bool = true
var tide_gate: bool = false                        # `t` ngập theo cửa cống, không theo nhịp
var flood_t: int = 0                               # bước còn lại của pha báo trước ngập (0 = không báo)
var clam_always_open: bool = false
var reed_fire: bool = false
var fire_spread_steps: int = 30
var fire_depth_max: int = 3
var fire_burn_steps: int = 180
var fire_dmg_player: float = 10.0
var fire_dmg_enemy: float = 20.0
var fire_period: int = 30
var burn: PackedInt32Array = PackedInt32Array()      # > 0: số bước ô lau còn cháy
var burn_wait: PackedInt32Array = PackedInt32Array() # > 0: số bước tới lúc ô lau bắt lửa (đang báo trước)
var burn_depth: PackedByteArray = PackedByteArray()  # ô thứ mấy tính từ ô cháy đầu (0 = chạm vòng nổ)
var burn_tele: PackedInt32Array = PackedInt32Array() # uid Telegraph của ô (vòng báo trước rồi dải cháy)
var burn_order: Array[Vector2i] = []                 # ô đang chờ cháy / đang cháy, theo thứ tự châm
var burn_lit: PackedInt32Array = PackedInt32Array()  # dẫn xuất: `step_index` lúc xếp lịch (không trừ ở chính bước đó)
var fire_player_t: int = 0                           # bước tới nhịp lửa kế của người chơi (0 = tới hạn)
var enemy_fire: Dictionary = {}                      # uid quái → bước tới nhịp lửa kế
var trap_count: int = 0
var trap_root_steps: int = 36
var trap_dash_root_steps: int = 90
var trap_dmg_player: float = 6.0
var trap_dmg_enemy: float = 6.0
var player_root: int = 0                             # bước còn Trói của người chơi (bẫy kẹp)
var _ch: Dictionary = {}                             # `theo_chuong.<n>` (không vào băm — hàm của dữ liệu)

# Lớp vỏ chương 3 (xem đầu file). Trạng thái động chỉ vào băm khi `c3_on`.
var c3_on: bool = false
var root_walls: bool = false                         # `trieu.re_tuong`: ô `t` là rễ trồi (tường tạm), không phải nước
var root_cells: Array[Vector2i] = []                 # ô `t` đang là tường rễ (ROOT)
var cloud_mode: bool = false                         # `vo_dau.may_doc`: nấm phấn thả mây độc thay cho nổ
var cloud_radius: float = 24.0
var cloud_steps: int = 180
var cloud_period: int = 30
var cloud_dmg_player: float = 8.0
var cloud_dmg_enemy: float = 16.0
## Mây đang bay: mỗi mục [x, y, bán kính, bước còn lại, st người chơi, st quái, uid Telegraph, nhịp bước].
var clouds: Array = []
var cloud_player_t: int = -1                         # bước tới nhịp mây kế của người chơi (-1 = đang ngoài mây)
var enemy_cloud: Dictionary = {}                     # uid quái → bước tới nhịp mây kế
var nest_heal: float = 0.0                           # `so_tai_tuong.hoi_mau` (tỉ lệ máu tối đa) — tổ ong mật
var gong_cd: PackedInt32Array = PackedInt32Array()   # theo `grid.gong_cells`: bước còn nghỉ (0 = sẵn sàng)
var gong_reach: float = 20.0
var gong_radius: float = 48.0
var gong_stun: float = 1.0
var gong_push: float = 24.0
var gong_rest_steps: int = 720


func _init() -> void:
	var n := Grid.W * Grid.H
	hp.resize(n)
	fuse.resize(n)
	fuse_tele.resize(n)
	fuse_lit.resize(n)
	clam_used.resize(n)
	burn.resize(n)
	burn_wait.resize(n)
	burn_depth.resize(n)
	burn_tele.resize(n)
	burn_lit.resize(n)


## Số trong vat_the.json theo đường dẫn, ghi đè bởi `theo_chuong.<chương>` nếu có (vd. `_num(r, "nuoc_nong/quai_cham", 0.0)`).
func _num(r: RulesData, path: String, default_value: float) -> float:
	return RulesData.num(_ch, path, r.prop(path, default_value))


## Dựng trạng thái cho lưới vừa nạp (RoomRunner gọi sau `Grid.from_rows`). `room_row` = hàng sơ đồ (tùy chọn khóa `trieu` ghi đè nhịp).
func setup(world: World, room_row: Dictionary) -> void:
	var r := world.rules
	var by_ch: Variant = r.props.get("theo_chuong", {})
	_ch = {}
	if by_ch is Dictionary and (by_ch as Dictionary).get(str(world.state.chapter)) is Dictionary:
		_ch = (by_ch as Dictionary)[str(world.state.chapter)]
	dmg_coef = RulesData.num(_ch, "he_so_st", 1.0)
	crate_hp = maxi(1, int(_num(r, "vo/mau", 3.0)))
	oil_hp = maxi(1, int(_num(r, "vo_dau/mau", 2.0)))
	oil_fuse_steps = maxi(1, World.steps(_num(r, "vo_dau/chay_giay", 0.6)))
	oil_radius = _num(r, "vo_dau/ban_kinh", 28.0)
	oil_spread = _num(r, "vo_dau/lan_ban_kinh", 28.0)
	oil_dmg_player = roundf(_num(r, "vo_dau/st_nguoi_choi", 14.0) * dmg_coef)
	oil_dmg_enemy = roundf(_num(r, "vo_dau/st_quai", 60.0) * dmg_coef)
	crate_shell_chance = _num(r, "vo/ti_le_vo_so", 0.5)
	crate_shells = int(_num(r, "vo/vo_so", 1.0))
	crate_long_khi = _num(r, "vo/long_khi", 3.0)
	net_slow = _num(r, "luoi/cham", 0.4)
	shallow_player_slow = _num(r, "nuoc_nong/nguoi_choi_cham", 0.25)
	shallow_attack_bonus = _num(r, "nuoc_nong/toc_danh", 0.2)
	shallow_enemy_slow = _num(r, "nuoc_nong/quai_cham", 0.0)
	var tide_cfg: Dictionary = room_row.get("trieu", {}) if room_row.get("trieu") is Dictionary else {}
	var cyc := RulesData.num(tide_cfg, "chu_ky", _num(r, "trieu/chu_ky", 14.0))
	var dry := RulesData.num(tide_cfg, "kho", _num(r, "trieu/kho", 8.0))
	var warn := RulesData.num(tide_cfg, "bao_truoc", _num(r, "trieu/bao_truoc", 1.0))
	tide_cycle = maxi(3, World.steps(cyc))
	tide_dry = clampi(World.steps(dry), 1, tide_cycle - 2)
	tide_warn = clampi(World.steps(warn), 1, tide_cycle - tide_dry - 1)
	tide_gate = _num(r, "trieu/theo_cong", 0.0) > 0.5
	clam_closed = maxi(1, World.steps(_num(r, "so_tai_tuong/khep", 5.0)))
	clam_ajar = maxi(1, World.steps(_num(r, "so_tai_tuong/he", 0.3)))
	clam_open = maxi(1, World.steps(_num(r, "so_tai_tuong/mo", 2.0)))
	clam_long_khi = _num(r, "so_tai_tuong/long_khi", 8.0)
	clam_always_open = _num(r, "so_tai_tuong/luon_mo", 0.0) > 0.5
	spike_enemy_dmg = _num(r, "gai/st_quai", 8.0)
	spike_enemy_on = _num(r, "gai/bat_quai", 1.0) > 0.5
	sluice_hp = maxi(1, int(_num(r, "cong/mau", 3.0)))
	sluice_player_only = _num(r, "cong/chi_nguoi_choi", 1.0) > 0.5
	# Chỉ cỏ lau cháy: phòng sàn hang (`san` = "hang") vẽ `^` là măng đá (kgd_phong.py) — không cháy.
	reed_fire = _num(r, "vo_dau/lan_lau", 0.0) > 0.5 and str(room_row.get("san", "")) != "hang"
	fire_spread_steps = maxi(1, World.steps(_num(r, "lau_chay/buoc_giay", 0.5)))
	fire_depth_max = maxi(0, int(_num(r, "lau_chay/toi_da_o", 3.0)))
	fire_burn_steps = maxi(1, World.steps(_num(r, "lau_chay/chay_giay", 3.0)))
	fire_dmg_player = roundf(_num(r, "lau_chay/st_nguoi_choi", 8.0) * dmg_coef)
	fire_dmg_enemy = roundf(_num(r, "lau_chay/st_quai", 16.0) * dmg_coef)
	fire_period = maxi(1, World.steps(_num(r, "lau_chay/chu_ky", 0.5)))
	trap_root_steps = maxi(1, World.steps(_num(r, "bay_kep/troi_giay", 0.6)))
	trap_dash_root_steps = maxi(1, World.steps(_num(r, "bay_kep/kep_lao_giay", 1.5)))
	trap_dmg_player = roundf(_num(r, "bay_kep/st_nguoi_choi", 6.0) * dmg_coef)
	trap_dmg_enemy = roundf(_num(r, "bay_kep/st_quai", 6.0) * dmg_coef)
	spike_period = maxi(1, World.steps(float(r.chapter(world.state.chapter).get("gai_chu_ky", 0.5))))
	root_walls = _num(r, "trieu/re_tuong", 0.0) > 0.5
	cloud_mode = _num(r, "vo_dau/may_doc", 0.0) > 0.5
	cloud_radius = _num(r, "may_doc/ban_kinh", 24.0)
	cloud_steps = maxi(1, World.steps(_num(r, "may_doc/giay", 3.0)))
	cloud_period = maxi(1, World.steps(_num(r, "may_doc/chu_ky", 0.5)))
	cloud_dmg_player = roundf(_num(r, "may_doc/st_nguoi_choi", 8.0) * dmg_coef)
	cloud_dmg_enemy = roundf(_num(r, "may_doc/st_quai", 16.0) * dmg_coef)
	nest_heal = _num(r, "so_tai_tuong/hoi_mau", 0.0)
	gong_reach = _num(r, "chieng/tam", 20.0)
	gong_radius = _num(r, "chieng/ban_kinh", 48.0)
	gong_stun = _num(r, "chieng/choang", 1.0)
	gong_push = _num(r, "chieng/day_lui", 24.0)
	gong_rest_steps = maxi(1, World.steps(_num(r, "chieng/hoi", 12.0)))
	root_cells.clear()
	clouds.clear()
	cloud_player_t = -1
	enemy_cloud.clear()
	var g := world.grid
	clam_count = 0
	for c in g.prop_cells:
		var i := c.y * Grid.W + c.x
		match g.tile(c):
			Grid.CRATE:
				hp[i] = crate_hp
			Grid.OIL_JAR:
				hp[i] = oil_hp
			Grid.CLAM:
				clam_count += 1
			Grid.SLUICE:
				hp[i] = sluice_hp
	trap_count = g.trap_cells.size()
	ext_on = not _ch.is_empty() or trap_count > 0 or g.cells.has(Grid.SLUICE)
	gong_cd.resize(g.gong_cells.size())
	gong_cd.fill(0)
	c3_on = root_walls or cloud_mode or nest_heal > 0.0 or not g.gong_cells.is_empty()
	slow_terrain = g.cells.has(Grid.NET) or g.cells.has(Grid.SHALLOW) or g.cells.has(Grid.TIDE)
	tide_count = g.tide_cells.size()
	tide_on = tide_count > 0 and not tide_gate
	tide_state = Tide.DRY
	tide_t = 0
	g.tide_wet = false
	if tide_on:
		# Lệch pha theo luồng map (THIET_KE_MAN §3.4), luôn bắt đầu trong pha khô.
		tide_t = world.rng.map.randi_range(0, tide_dry - 1)
	clam_t = 0
	clam_state = Clam.OPEN if clam_always_open else Clam.CLOSED


# =====================================================================================================
# Đạn trúng vật
# =====================================================================================================

## Một viên đạn (phe `side`: "player" | "enemy") vừa bị chặn ở ô `c` (World gọi khi `grid.is_prop(c)`).
func on_bullet(world: World, c: Vector2i, side: String) -> void:
	var g := world.grid
	var t := g.tile(c)
	var i := c.y * Grid.W + c.x
	match t:
		Grid.CRATE, Grid.OIL_JAR:
			if hp[i] <= 0:
				return
			hp[i] -= 1
			world.push_event(Events.PROP_HIT, {"cell": c, "kind": Grid.TILE_NAMES[t], "hp": int(hp[i]), "side": side})
			if hp[i] == 0:
				_break(world, c)
		Grid.CLAM:
			if side == "player" and clam_state == Clam.OPEN and clam_used[i] == 0:
				clam_used[i] = 1
				if nest_heal > 0.0:
					# Tổ ong mật (chương 3): hồi `hoi_mau` máu tối đa thay cho Long Khí.
					var heal := maxi(1, roundi(float(world.player.hp_max) * nest_heal))
					world.heal_player(heal)
					world.push_event(Events.CLAM_PEARL, {"cell": c, "pos": Grid.cell_center(c), "amount": float(heal), "kind": "to_ong"})
					return
				world.player.add_long_khi(world, clam_long_khi)
				world.push_event(Events.CLAM_PEARL, {"cell": c, "pos": Grid.cell_center(c), "amount": clam_long_khi,
					"kind": "long_chim" if clam_always_open else "so"})
		Grid.SLUICE:
			if hp[i] <= 0 or (sluice_player_only and side != "player"):
				return
			hp[i] -= 1
			world.push_event(Events.PROP_HIT, {"cell": c, "kind": Grid.TILE_NAMES[t], "hp": int(hp[i]), "side": side})
			if hp[i] == 0:
				_break(world, c)


## Vò / vò dầu vỡ: thành sàn; vò rơi vỏ sò hoặc Long Khí, vò dầu bắt đầu cháy.
func _break(world: World, c: Vector2i) -> void:
	var g := world.grid
	var t := g.tile(c)
	var i := c.y * Grid.W + c.x
	hp[i] = 0
	g.set_tile(c, Grid.FLOOR)
	var at := Grid.cell_center(c)
	if t == Grid.CRATE:
		if world.rng.combat.randf() < crate_shell_chance:
			world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "vo", "pos": at, "drop": Pickups.VO_SO, "amount": crate_shells})
			world.drop_shells(at, crate_shells)
		else:
			world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "vo", "pos": at, "drop": "long_khi", "amount": crate_long_khi})
			world.player.add_long_khi(world, crate_long_khi)
	elif t == Grid.OIL_JAR:
		world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "vo_dau", "pos": at, "drop": "", "amount": 0})
		_ignite(world, c)
	elif t == Grid.SLUICE:
		# Cửa cống vỡ: lòng cống thành nước nông (nước chảy qua), rồi cả vùng `t` ngập.
		g.set_tile(c, Grid.SHALLOW)
		slow_terrain = true
		world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "cong", "pos": at, "drop": "", "amount": 0})
		flood(world)


func _ignite(world: World, c: Vector2i) -> void:
	var i := c.y * Grid.W + c.x
	if fuse[i] > 0:
		return
	# Ngòi đúng `oil_fuse_steps` bước từ bước châm tới bước nổ (= vòng đỏ 0,6 s), dù châm ở đâu: đạn châm trước `props.tick` trong cùng bước,
	# lan châm trong `_tick_fuses` — `_tick_fuses` không trừ ngòi ở chính bước châm.
	fuse[i] = oil_fuse_steps
	fuse_lit[i] = world.step_index
	var at := Grid.cell_center(c)
	var tg := world.add_telegraph(Telegraph.ring(at, oil_radius, float(oil_fuse_steps) * World.DT, 0, oil_dmg_player))
	fuse_tele[i] = tg.uid
	fuse_order.append(c)
	world.push_event(Events.PROP_IGNITED, {"cell": c, "pos": at, "seconds": float(oil_fuse_steps) * World.DT, "radius": oil_radius})
	if reed_fire:
		# Đèn dầu đổ (chương 2): ô lau chạm vòng nổ bắt lửa đúng lúc nổ — vòng đỏ ô hiện ngay từ bây giờ (= ngòi 0,6 s).
		var g := world.grid
		for y in range(maxi(0, c.y - 2), mini(Grid.H, c.y + 3)):
			for x in range(maxi(0, c.x - 2), mini(Grid.W, c.x + 3)):
				var rc := Vector2i(x, y)
				if g.tile(rc) == Grid.SPIKE and _cell_touches(rc, at, oil_radius):
					_schedule_burn(world, rc, 0, oil_fuse_steps)


## Uid các vòng đỏ của vò dầu đang cháy (RoomRunner giữ lại khi sạch phòng xóa báo trước).
func telegraph_uids() -> PackedInt32Array:
	var out := PackedInt32Array()
	for c in fuse_order:
		out.append(fuse_tele[c.y * Grid.W + c.x])
	for c in burn_order:
		out.append(burn_tele[c.y * Grid.W + c.x])
	for cl: Array in clouds:
		out.append(int(cl[6]))
	return out


# =====================================================================================================
# Mỗi bước
# =====================================================================================================

## World.step gọi sau gai người chơi, trước khi gỡ quái chết.
func tick(world: World) -> void:
	if not fuse_order.is_empty():
		_tick_fuses(world)
	if tide_on:
		_tick_tide(world)
	if clam_count > 0 and not clam_always_open:
		_tick_clams(world)
	if spike_enemy_on:
		_tick_enemy_spikes(world)
	if ext_on:
		if flood_t > 0:
			_tick_flood(world)
		if player_root > 0:
			player_root -= 1
		if trap_count > 0:
			_tick_traps(world)
		if not burn_order.is_empty():
			_tick_fires(world)
	if c3_on:
		if not clouds.is_empty() or cloud_player_t >= 0 or not enemy_cloud.is_empty():
			_tick_clouds(world)
		if not gong_cd.is_empty():
			_tick_gongs(world)


func _tick_fuses(world: World) -> void:
	var due: Array[Vector2i] = []
	for c in fuse_order:
		var i := c.y * Grid.W + c.x
		if fuse_lit[i] == world.step_index:
			continue
		fuse[i] -= 1
		if fuse[i] <= 0:
			due.append(c)
	for c in due:
		_explode(world, c)


func _explode(world: World, c: Vector2i) -> void:
	var i := c.y * Grid.W + c.x
	fuse[i] = 0
	fuse_order.erase(c)
	var tuid := fuse_tele[i]
	fuse_tele[i] = 0
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.uid != tuid:
			keep.append(t)
	world.telegraphs = keep
	var at := Grid.cell_center(c)
	if cloud_mode:
		# Nấm phấn (chương 3): không nổ — thả mây độc hai phía; nấm phấn khác trong bán kính lan bắt theo.
		add_cloud(world, at, cloud_radius, float(cloud_steps) * World.DT, cloud_dmg_player, cloud_dmg_enemy, "")
		world.push_event(Events.PROP_EXPLODED, {"cell": c, "pos": at, "radius": cloud_radius, "hit_player": false, "hits": 0, "may_doc": true})
		_spread_jars(world, at)
		return
	var p := world.player
	var hb := float(p.stats.get("hb_bullet", 4.0))
	var hit_player := false
	if p.state != Player.State.DEAD and at.distance_to(p.pos) <= oil_radius + hb:
		hit_player = world.damage_player(oil_dmg_player, SRC_OIL, at, 0, SRC_OIL)
	var hits := 0
	for e in world.enemies:
		if not e.is_targetable() or e.boss:
			continue
		var part := e.overlap(at, oil_radius)
		if part < 0:
			continue
		if world.damage_enemy(e, oil_dmg_enemy, false, SRC_OIL, e.part_pos(part), part) != null:
			hits += 1
	world.push_event(Events.PROP_EXPLODED, {"cell": c, "pos": at, "radius": oil_radius, "hit_player": hit_player, "hits": hits})
	_spread_jars(world, at)


## Lan: vò dầu còn nguyên trong bán kính lan bắt lửa (thứ tự đọc lưới → tất định).
func _spread_jars(world: World, at: Vector2) -> void:
	var g := world.grid
	for o in g.prop_cells:
		if g.tile(o) != Grid.OIL_JAR:
			continue
		if Grid.cell_center(o).distance_to(at) <= oil_spread:
			_break(world, o)


func _tick_tide(world: World) -> void:
	tide_t = (tide_t + 1) % tide_cycle
	var s := Tide.DRY
	if tide_t >= tide_dry + tide_warn:
		s = Tide.WET
	elif tide_t >= tide_dry:
		s = Tide.WARN
	if s == tide_state:
		return
	tide_state = s
	if root_walls:
		_tick_roots(world, s)
		return
	world.grid.tide_wet = s == Tide.WET
	var left := 0
	match s:
		Tide.DRY:
			left = tide_dry
		Tide.WARN:
			left = tide_warn
		Tide.WET:
			left = tide_cycle - tide_dry - tide_warn
	world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[s], "seconds": float(left) * World.DT})


func _tick_clams(world: World) -> void:
	clam_t = (clam_t + 1) % (clam_closed + clam_ajar + clam_open)
	var s := Clam.CLOSED
	if clam_t >= clam_closed + clam_ajar:
		s = Clam.OPEN
	elif clam_t >= clam_closed:
		s = Clam.AJAR
	if s != clam_state:
		clam_state = s
		world.push_event(Events.CLAM_CHANGED, {"state": CLAM_NAMES[s]})


func _tick_enemy_spikes(world: World) -> void:
	if enemy_spike.is_empty() and not _any_spike(world.grid):
		return
	for e in world.enemies:
		if not e.is_active() or e.flying or e.boss or e.chain != null:
			continue
		var ec := Grid.cell_of(e.pos)
		if world.grid.tile(ec) != Grid.SPIKE or is_burning(ec):
			enemy_spike.erase(e.uid)
			continue
		var left := int(enemy_spike.get(e.uid, 0))
		if left > 0:
			left -= 1
		if left <= 0:
			left = spike_period
			world.damage_enemy(e, spike_enemy_dmg, false, SRC_SPIKE, e.pos, 0)
		enemy_spike[e.uid] = left
	# Bỏ mục của quái đã chết (giữ băm gọn, tất định).
	for uid: Variant in enemy_spike.keys():
		if world.find_enemy(int(uid)) == null:
			enemy_spike.erase(uid)


func _any_spike(g: Grid) -> bool:
	var gid := g.get_instance_id()
	if gid != _spike_grid_id:
		_spike_grid_id = gid
		_spike_any = g.cells.has(Grid.SPIKE)
	return _spike_any


## Sạch phòng / hạ trùm: triều rút hẳn (02 §1.2 "khoảnh khắc thở" nhìn thấy được). Vò dầu đang cháy vẫn nổ.
func on_room_cleared(world: World) -> void:
	if tide_on:
		tide_on = false
		if tide_state != Tide.DRY:
			tide_state = Tide.DRY
			if root_walls:
				_lower_roots(world)
				world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[Tide.DRY], "seconds": -1.0, "re": true, "cells": 0})
				return
			world.grid.tide_wet = false
			world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[Tide.DRY], "seconds": -1.0})


## Hóa Rồng: đầu và mọi đốt rồng xé lưới ở ô mình đang ở (LongKhi.tick_dragon gọi).
func on_dragon(world: World, chain: Chain) -> void:
	if chain == null:
		return
	var g := world.grid
	for j in chain.size():
		var c := Grid.cell_of(chain.pos[j])
		if g.tile(c) == Grid.NET:
			g.set_tile(c, Grid.FLOOR)
			world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": "luoi", "pos": Grid.cell_center(c), "drop": "", "amount": 0})


# =====================================================================================================
# Địa hình (tốc chạy, tốc đánh) và tự ngắm
# =====================================================================================================

## Hệ số tốc chạy của người chơi ở `p`: lưới ×(1 − 0,4), nước nông / triều dâng ×(1 − 0,25); 0 khi đang bị bẫy kẹp Trói.
func player_speed_mult(g: Grid, p: Vector2) -> float:
	if player_root > 0:
		return 0.0
	var c := Grid.cell_of(p)
	if g.tile(c) == Grid.NET:
		return 1.0 - net_slow
	if g.is_shallow(c):
		return 1.0 - shallow_player_slow
	return 1.0


## Hệ số tốc đánh của người chơi ở `p`: nước nông / triều dâng ×(1 + 0,2) (luật nước nông của Hồ Tinh pha 3).
func attack_speed_mult(g: Grid, p: Vector2) -> float:
	return 1.0 + shallow_attack_bonus if g.is_shallow(Grid.cell_of(p)) else 1.0


## Hệ số tốc chạy theo địa hình cho quái (World đặt `enemy.terrain_mult` mỗi bước): bay / trùm / chuỗi = 1; lưới ×0,6;
## nước nông ×(1 − `nuoc_nong.quai_cham`) (chương 1 = 0: quái biển không chậm).
func enemy_speed_mult(g: Grid, e: Enemy) -> float:
	if not slow_terrain or e.flying or e.boss or e.chain != null:
		return 1.0
	var c := Grid.cell_of(e.pos)
	if g.tile(c) == Grid.NET:
		return 1.0 - net_slow
	if g.is_shallow(c):
		return 1.0 - shallow_enemy_slow
	return 1.0


## Vật bắn được để tự ngắm (THIET_KE_MAN §3.4): vò, vò dầu còn nguyên, sò đang mở chưa nhả ngọc (lồng chim chưa thả), cửa cống còn nguyên.
func is_aim_target(g: Grid, c: Vector2i) -> bool:
	match g.tile(c):
		Grid.CRATE, Grid.OIL_JAR, Grid.SLUICE:
			return hp[c.y * Grid.W + c.x] > 0
		Grid.CLAM:
			return clam_state == Clam.OPEN and clam_used[c.y * Grid.W + c.x] == 0
	return false


## Hàm vào băm trạng thái (07 §9.2). Phần chương 2 chỉ thêm khi `ext_on` (băm phòng chương 1 không đổi).
func hash_parts() -> Array:
	var out: Array = [hp, fuse, fuse_tele, fuse_order, clam_used, clam_t, clam_state, tide_on, tide_t, tide_state, World.canonical(enemy_spike)]
	if ext_on:
		out.append_array([flood_t, player_root, trap_count, burn, burn_wait, burn_depth, burn_tele, burn_order, fire_player_t,
			World.canonical(enemy_fire)])
	if c3_on:
		out.append_array([root_cells, clouds, cloud_player_t, World.canonical(enemy_cloud), gong_cd])
	return out


# =====================================================================================================
# Chương 2: cống làng (ngập), bẫy kẹp, lau cháy lan (THIET_KE_MAN §4.1, §4.3)
# =====================================================================================================

## Cửa cống vỡ → mọi ô `t` báo trước `trieu.bao_truoc` rồi ngập (nước nông) tới hết phòng. Gọi lại khi đã ngập / đang báo thì bỏ qua.
## Ví dụ (test): `world.props.flood(world)` rồi chạy `tide_warn` bước → `world.grid.tide_wet == true`.
func flood(world: World) -> void:
	if tide_count == 0 or tide_state != Tide.DRY or tide_on:
		return
	tide_state = Tide.WARN
	flood_t = tide_warn
	world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[Tide.WARN], "seconds": float(tide_warn) * World.DT, "cong": true})


func _tick_flood(world: World) -> void:
	flood_t -= 1
	if flood_t > 0:
		return
	tide_state = Tide.WET
	world.grid.tide_wet = true
	world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[Tide.WET], "seconds": -1.0, "cong": true})


## Quái đang lao (RushAI ở pha DASH — Cáo Lửa): bẫy kẹp giữ lâu hơn.
static func _is_dashing(e: Enemy) -> bool:
	for a in e.ai:
		if a is RushAI and (a as RushAI).mode == RushAI.Mode.DASH:
			return true
	return false


func _tick_traps(world: World) -> void:
	var g := world.grid
	var p := world.player
	if p.state != Player.State.DRAGON and p.state != Player.State.DEAD:
		var pc := Grid.cell_of(p.pos)
		if g.tile(pc) == Grid.TRAP:
			_spring(world, pc, "player", trap_root_steps)
			player_root = maxi(player_root, trap_root_steps)
			world.damage_player(trap_dmg_player, SRC_TRAP, Grid.cell_center(pc), 0, SRC_TRAP)
	for e in world.enemies:
		if trap_count <= 0:
			break
		if not e.is_active() or e.flying or e.boss or e.chain != null:
			continue
		var c := Grid.cell_of(e.pos)
		if g.tile(c) != Grid.TRAP:
			continue
		var steps_root := trap_dash_root_steps if _is_dashing(e) else trap_root_steps
		_spring(world, c, e.kind, steps_root)
		e.root_cd_steps = 0   # bẫy là vật, không phải kỹ năng: luôn Trói được (Status.apply_root đặt lại nội nghỉ)
		Status.apply_root(world, e, float(steps_root) * World.DT)
		world.damage_enemy(e, trap_dmg_enemy, false, SRC_TRAP, e.pos, 0)


func _spring(world: World, c: Vector2i, who: String, steps_root: int) -> void:
	world.grid.set_tile(c, Grid.FLOOR)
	trap_count -= 1
	world.push_event(Events.PROP_BROKEN, {"cell": c, "kind": SRC_TRAP, "pos": Grid.cell_center(c), "drop": "", "amount": 0, "who": who,
		"seconds": float(steps_root) * World.DT})


## Ô `rc` có chạm hình tròn (tâm `at`, bán kính `r`) không — điểm gần nhất của ô tới tâm ≤ r.
static func _cell_touches(rc: Vector2i, at: Vector2, r: float) -> bool:
	var lo := Vector2(rc.x * Grid.TILE, rc.y * Grid.TILE)
	var q := Vector2(clampf(at.x, lo.x, lo.x + Grid.TILE), clampf(at.y, lo.y, lo.y + Grid.TILE))
	return q.distance_to(at) <= r


## Ô lau `c` đang cháy (đỏ, gây hại thay cho gai).
func is_burning(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return false
	return burn[c.y * Grid.W + c.x] > 0


## Ô lau `c` sắp cháy (đang báo trước).
func is_burn_warned(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return false
	return burn_wait[c.y * Grid.W + c.x] > 0


func _schedule_burn(world: World, c: Vector2i, depth: int, wait: int) -> void:
	var i := c.y * Grid.W + c.x
	if burn[i] > 0 or burn_wait[i] > 0 or world.grid.tile(c) != Grid.SPIKE:
		return
	burn_wait[i] = maxi(1, wait)
	burn_lit[i] = world.step_index
	burn_depth[i] = depth
	var tg := world.add_telegraph(Telegraph.ring(Grid.cell_center(c), Grid.TILE * 0.5, float(burn_wait[i]) * World.DT, 0, fire_dmg_player))
	burn_tele[i] = tg.uid
	burn_order.append(c)


func _drop_telegraph(world: World, uid: int) -> void:
	var keep: Array[Telegraph] = []
	for t in world.telegraphs:
		if t.uid != uid:
			keep.append(t)
	world.telegraphs = keep


func _tick_fires(world: World) -> void:
	var g := world.grid
	var n := burn_order.size()   # ô xếp lịch trong bước này bắt đầu đếm từ bước sau
	var keep: Array[Vector2i] = []
	for k in n:
		var c := burn_order[k]
		var i := c.y * Grid.W + c.x
		if burn_wait[i] > 0:
			if burn_lit[i] != world.step_index:
				burn_wait[i] -= 1
			if burn_wait[i] > 0:
				keep.append(c)
				continue
			if g.tile(c) != Grid.SPIKE:
				_drop_telegraph(world, burn_tele[i])
				burn_tele[i] = 0
				continue
			# Bắt lửa: vòng báo trước → dải đỏ phủ ô `chay_giay`; xếp lịch cho ô lau kề.
			_drop_telegraph(world, burn_tele[i])
			burn[i] = fire_burn_steps
			var tg := world.add_telegraph(Telegraph.band(Grid.cell_center(c), Vector2.RIGHT, Grid.TILE, Grid.TILE,
				float(fire_burn_steps) * World.DT, 0, fire_dmg_player))
			burn_tele[i] = tg.uid
			world.push_event(Events.REED_BURNING, {"cell": c, "pos": Grid.cell_center(c), "seconds": float(fire_burn_steps) * World.DT,
				"depth": int(burn_depth[i])})
			if int(burn_depth[i]) < fire_depth_max:
				for d: Vector2i in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
					var nc := c + d
					if nc.x >= 0 and nc.y >= 0 and nc.x < Grid.W and nc.y < Grid.H:
						_schedule_burn(world, nc, int(burn_depth[i]) + 1, fire_spread_steps)
			keep.append(c)
		elif burn[i] > 0:
			burn[i] -= 1
			if burn[i] > 0:
				keep.append(c)
				continue
			_drop_telegraph(world, burn_tele[i])
			burn_tele[i] = 0
			g.set_tile(c, Grid.FLOOR)
			world.push_event(Events.REED_BURNT, {"cell": c, "pos": Grid.cell_center(c)})
	# ô xếp lịch trong bước này (từ ô vừa bắt lửa) nối sau
	for k in range(n, burn_order.size()):
		keep.append(burn_order[k])
	burn_order = keep
	_tick_fire_damage(world)


func _tick_fire_damage(world: World) -> void:
	var p := world.player
	if p.state != Player.State.DRAGON and p.state != Player.State.DEAD and is_burning(Grid.cell_of(p.pos)):
		if fire_player_t > 0:
			fire_player_t -= 1
		if fire_player_t <= 0 and p.is_vulnerable():
			fire_player_t = fire_period
			world.damage_player(fire_dmg_player, SRC_FIRE, p.pos, 0, SRC_FIRE)
	else:
		fire_player_t = 0
	for e in world.enemies:
		if not e.is_active() or e.flying or e.boss or e.chain != null:
			continue
		if not is_burning(Grid.cell_of(e.pos)):
			enemy_fire.erase(e.uid)
			continue
		var left := int(enemy_fire.get(e.uid, 0))
		if left > 0:
			left -= 1
		if left <= 0:
			left = fire_period
			world.damage_enemy(e, fire_dmg_enemy, false, SRC_FIRE, e.pos, 0)
		enemy_fire[e.uid] = left
	for uid: Variant in enemy_fire.keys():
		if world.find_enemy(int(uid)) == null:
			enemy_fire.erase(uid)


# =====================================================================================================
# Chương 3: rễ trồi, mây độc, tổ ong mật, chiêng rừng (THIET_KE_MAN §4.1, §4.4)
# =====================================================================================================

## Rễ trồi (`trieu.re_tuong`): đổi pha nhịp → vạch nứt (WARN) / rễ thành tường (WET) / rễ rút (DRY).
func _tick_roots(world: World, s: int) -> void:
	var left := 0
	match s:
		Tide.DRY:
			left = tide_dry
			_lower_roots(world)
		Tide.WARN:
			left = tide_warn
		Tide.WET:
			left = tide_cycle - tide_dry - tide_warn
			_raise_roots(world)
	world.push_event(Events.TIDE_CHANGED, {"state": TIDE_NAMES[s], "seconds": float(left) * World.DT, "re": true, "cells": root_cells.size()})


## Mỗi ô `t` thành tường rễ (ROOT), trừ ô đang có người chơi / quái chồng lên (không nhốt ai trong tường).
func _raise_roots(world: World) -> void:
	var g := world.grid
	var p := world.player
	var phb := float(p.stats.get("hb_wall", 5.0))
	for c in g.tide_cells:
		if g.tile(c) != Grid.TIDE:
			continue
		var busy := p.state != Player.State.DEAD and _cell_touches(c, p.pos, phb)
		if not busy:
			for e in world.enemies:
				if e.alive and e.chain == null and _cell_touches(c, e.pos, e.radius):
					busy = true
					break
		if busy:
			continue
		g.set_tile(c, Grid.ROOT)
		root_cells.append(c)


func _lower_roots(world: World) -> void:
	for c in root_cells:
		if world.grid.tile(c) == Grid.ROOT:
			world.grid.set_tile(c, Grid.TIDE)
	root_cells.clear()


## Thả một đám mây độc tâm `at` bán kính `r` sống `seconds` giây: người chơi trong mây mất `dmg_player`, quái thường mất `dmg_enemy` (0 = không
## hại quái) mỗi `may_doc.chu_ky`. `owner_kind` chỉ để báo sự kiện / view ("" = nấm phấn). Ví dụ (BurstAI Nấm Độc chết):
## `world.props.add_cloud(world, enemy.pos, 20.0, 3.0, 8.0, 0.0, "nam_doc")`.
func add_cloud(world: World, at: Vector2, r: float, seconds: float, dmg_player: float, dmg_enemy: float, owner_kind: String,
		period_s: float = -1.0) -> void:
	c3_on = true
	var steps_left := maxi(1, World.steps(seconds))
	var period := cloud_period if period_s <= 0.0 else maxi(1, World.steps(period_s))
	var t := Telegraph.ring(at, r, float(steps_left) * World.DT, 0, dmg_player)
	t.soft = true   # bot tránh; TelegraphView không vẽ vòng đỏ — WorldView vẽ mây tím xanh
	var tg := world.add_telegraph(t)
	clouds.append([at.x, at.y, r, steps_left, dmg_player, dmg_enemy, tg.uid, period])
	world.push_event(Events.CLOUD_STARTED, {"pos": at, "radius": r, "seconds": float(steps_left) * World.DT, "owner_kind": owner_kind})


## Điểm `p` (bán kính `hb`) có nằm trong một mây đang bay không — trả chỉ số mây đầu tiên, -1 nếu không.
func cloud_at(p: Vector2, hb: float) -> int:
	for k in clouds.size():
		var cl: Array = clouds[k]
		if p.distance_to(Vector2(float(cl[0]), float(cl[1]))) <= float(cl[2]) + hb:
			return k
	return -1


func _tick_clouds(world: World) -> void:
	var keep: Array = []
	for cl: Array in clouds:
		cl[3] = int(cl[3]) - 1
		if int(cl[3]) > 0:
			keep.append(cl)
		else:
			_drop_telegraph(world, int(cl[6]))
	clouds = keep
	var p := world.player
	var k := -1
	if p.state != Player.State.DRAGON and p.state != Player.State.DEAD:
		k = cloud_at(p.pos, float(p.stats.get("hb_bullet", 4.0)))
	if k < 0:
		cloud_player_t = -1
	else:
		var cl: Array = clouds[k]
		if cloud_player_t < 0:
			cloud_player_t = int(cl[7])   # nhịp đầu sau một chu kỳ trong mây (mây không gây sát thương ngay lúc hiện)
		cloud_player_t -= 1
		if cloud_player_t <= 0:
			cloud_player_t = int(cl[7])
			if p.is_vulnerable() and float(cl[4]) > 0.0:
				world.damage_player(float(cl[4]), SRC_CLOUD, Vector2(float(cl[0]), float(cl[1])), 0, SRC_CLOUD)
	for e in world.enemies:
		if not e.is_active() or e.boss or e.chain != null:
			continue
		var ke := -1
		for j in clouds.size():
			var c2: Array = clouds[j]
			if float(c2[5]) > 0.0 and e.pos.distance_to(Vector2(float(c2[0]), float(c2[1]))) <= float(c2[2]) + e.radius:
				ke = j
				break
		if ke < 0:
			enemy_cloud.erase(e.uid)
			continue
		var cle: Array = clouds[ke]
		var left := int(enemy_cloud.get(e.uid, int(cle[7]))) - 1
		if left <= 0:
			left = int(cle[7])
			world.damage_enemy(e, float(cle[5]), false, SRC_CLOUD, e.pos, 0)
		enemy_cloud[e.uid] = left
	for uid: Variant in enemy_cloud.keys():
		if world.find_enemy(int(uid)) == null:
			enemy_cloud.erase(uid)


## Chiêng rừng `G`: hồi nghỉ; người chơi (hoặc đầu rồng) tới gần chiêng sẵn sàng → đánh.
func _tick_gongs(world: World) -> void:
	var g := world.grid
	var p := world.player
	for k in g.gong_cells.size():
		if gong_cd[k] > 0:
			gong_cd[k] -= 1
			continue
		if p.state == Player.State.DEAD:
			continue
		var at := Grid.cell_center(g.gong_cells[k])
		if p.pos.distance_to(at) <= gong_reach:
			strike_gong(world, k)


## Đánh chiêng thứ `k` của `grid.gong_cells`: sóng âm đẩy lùi + Choáng mọi quái thường trong `chieng.ban_kinh`; chiêng nghỉ `chieng.hoi`.
## Ví dụ (test): `world.props.strike_gong(world, 0)`.
func strike_gong(world: World, k: int) -> int:
	var g := world.grid
	if k < 0 or k >= g.gong_cells.size() or gong_cd[k] > 0:
		return 0
	gong_cd[k] = gong_rest_steps
	var c := g.gong_cells[k]
	var at := Grid.cell_center(c)
	var hits := 0
	for e in world.enemies:
		if not e.is_targetable() or e.boss or e.chain != null:
			continue
		if e.pos.distance_to(at) > gong_radius + e.radius:
			continue
		var away := e.pos - at
		if away.length_squared() < 0.0001:
			away = Vector2.UP
		e.pos = g.move_circle(e.pos, away.normalized() * gong_push, e.radius, e.flying)
		Status.apply_stun(world, e, gong_stun, true)
		hits += 1
	world.push_event(Events.GONG_STRUCK, {"cell": c, "pos": at, "radius": gong_radius, "hits": hits,
		"cooldown": float(gong_rest_steps) * World.DT})
	return hits


## Chiêng thứ `k` sẵn sàng đánh chưa (view vẽ chiêng sáng / mờ).
func gong_ready(k: int) -> bool:
	return k >= 0 and k < gong_cd.size() and gong_cd[k] == 0
