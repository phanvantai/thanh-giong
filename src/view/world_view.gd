class_name WorldView
extends Node2D
## Vẽ World của RunController theo hướng **Khắc gỗ & Mực HD** (docs/06 §0, HUONG.md; 07 §3.1, §8; cảm giác đánh 02 §12):
##   nền phòng nướng sẵn (`assets/nen_phong/<map_id>/`, luồng D2: `nen.png` + lớp triều + lớp trước + mảnh đạo cụ xếp theo y),
##   vật tương tác có trạng thái (`world.props`: vò sành / vò dầu rái / sò tai tượng / lưới / bãi triều), cửa trống đồng, lửa bếp/đèn,
##   điểm nhấn động (bóng Ngư Tinh dưới nước, khói hương Miếu, lấp lánh ngọc), người chơi + lao cầm tay + vòng nghệ dưới chân, quái
##   (chớp trắng `chop_trang.gdshader`, Tinh Anh `tinh_anh.gdshader` của D), chuỗi đốt (ChainView), hộ vệ kỹ năng (GuardView), đạn
##   (BulletView — MultiMesh), báo trước gạch son (TelegraphView), vỏ sò, dấu trạng thái, số sát thương phông vector có viền,
##   hiệu ứng (FxView — mực loang, nổ, nhũ ≤ 5% màn) và một lượt nhân giấy toàn màn (PaperOverlay).
## Chỉ ĐỌC trạng thái mô phỏng + nghe `rc.events_emitted`. Không sửa World. Âm thanh: AmThanh (luồng E) tự nghe RunController.
##
## Tọa độ: nút này đặt ở độ lệch phòng (05 §1: giữa ngang, mép trên ở y = 40 + đệm an toàn) cộng rung màn; con vẽ theo px phòng.
## Texture HD ×4: Sprite2D.scale = `ti_le` (0,25), offset = −neo (px texture), vị trí float (snap 2D đã tắt — không làm tròn).
## Nội suy (07 §8): vẽ ở `pos − vel · lag` với lag = (1 − alpha) · DT.
##
## Thứ tự lớp (con sau đè con trước; 07 §4 theo đề xuất D2): Backdrop → Legacy (tile pixel dự phòng / nước dâng khi chờ hồi sinh)
## → RoomArt (nền + triều) → Floor (lưới, mảnh vò vỡ, vết cháy, bóng Ngư Tinh) → FxUnder (sóng, vệt, vòng hiện quái) → Shadows (vòng
## chân, bóng, vòng Long Khí) → Telegraphs → Pickups → PlayerBullets → Entities (y-sort: người, quái, vò, sò, cửa, lửa, mảnh đạo cụ)
## → Chains → Guards → Front (lá dừa — đã cắt khỏi vùng chơi) → Overlay (dấu trạng thái, thanh máu nhỏ, Long Khí bay về)
## → FxOver → Popups (số, "Né!"). PaperOverlay là CanvasLayer 3 (nhân giấy lên mọi thứ trên). EnemyBullets TRÊN CÙNG (02 §5.2) trong
## CanvasLayer 4 `LopDanDich` — trên cả giấy, chỉ HUD (5) nằm trên.

const T := 16
const ROOM_W := 256
const ROOM_H := 416
const HUD_H := 40.0
const SPAWN_STEPS_FULL := 36.0            # vòng hiện 0,6 s (02 §5) — chỉ để tính độ mờ
const ENEMY_POOL := 16
const POPUP_POOL := 24
const POPUP_PER_UID := 4                  # tối đa 4 số sống cùng lúc cho một quái (review F M1: cột số che vạch báo trước)
const POPUP_LIFE := 0.5                   # số nổi lên 12 px trong 0,5 s (02 §12)
const POPUP_RISE := 12.0
const POPUP_FADE_FROM := 0.75             # 25% cuối: thu nhỏ về tâm + tối nhẹ (không tối thành ô đen — báo cáo M0b lần 3)
const POPUP_MIN_TINT := 0.7
const POPUP_MIN_SCALE := 0.35
const POPUP_INK_PAD := 1.5                # px logic viền mực của phông số tràn ngang ngoài cỡ Label
const POPUP_SIDE := 5.0                   # lệch ngang ± cho số kế tiếp cùng quái
const PLAYER_POPUP_RISE := 40.0           # "Né!" trên đỉnh mũ lông (tâm hitbox − 33 px) và thanh máu nhỏ
const NE_RING_R := 6.0                    # chớp vòng ngọc khi "Né!" (đề xuất lượt 3 T2): bán kính 6 px quanh tâm hitbox Long Quân,
const NE_RING_GROW := 6.0                 # nở thêm 6 px,
const NE_RING_S := 0.25                   # trong 0,25 s (lượt 4 story 001: 0,1 s không ai thấy)
const NE_RING_W := 3.0                    # nét 3 px (trước 2 px)
const PLAYER_BAR_RISE := 38.0
const FLYING_SHADOW_DROP := 4.0           # quái bay (Sứa Lửa): bóng thấp hơn chân → lơ lửng
const PHASE_FLASH_S := 0.3                # trùm chuyển pha: chớp trắng (02 §12)
const BLINK_ALPHA := 0.45                 # nhịp "tắt" của nhấp nháy bất tử — mờ đi, không ẩn (GĐMT lượt 1 C1)
const POPUP_MERGE_S := 0.1                # cùng quái, cùng kiểu số trong 0,1 s → cộng vào số cũ (người chơi 2 lượt 1: "15" đè "15")
const POPUP_SMALL := 10                   # story 007: đòn < 10 gộp lâu hơn (POPUP_MERGE_SMALL_S)
const POPUP_MERGE_SMALL_S := 0.3
const BOTTOM_WALL_TOOTH := 2.5            # vách mực dưới phòng: biên độ răng mép trên (px logic)
const SQUASH_S := 0.08                    # quái trúng đòn: bẹp ngang rồi bật lại
const PROP_SHAKE_S := 0.12
const TIDE_RISE_S := 0.3
const TIDE_FALL_S := 0.8
const ORB_S := 0.45                       # Long Khí (ngọc sò) bay về thanh
const FRAMES_PATH := "res://assets/khung_hinh.json"
const ROOM_ART := "res://assets/nen_phong/%s/"
const KEY_PLAYER := "nhan_vat/long_quan.png"
## 1.1 Âu Cơ (docs/10 §7, luồng B): cùng xương / thứ tự 24 khung / neo của long_quan.png + khung `ao_long_*` (Áo Lông Tiên). `_update_player`
## đổi tờ theo `Player.nhan_vat` (tờ chưa có → vẽ tạm bằng tờ Long Quân). Không có trang phục riêng (không áp `costume_material`).
const KEY_AU_CO := "nhan_vat/au_co.png"
## 1.2 Thánh Gióng (docs/11 §2 #2–#5, luồng B): cùng xương / thứ tự 24 khung của long_quan.png; khung `tan_muc` (= `chet`) là dáng đứng
## tan dần thành mực (không ngã). Tuyệt chiêu Ngựa Sắt: ChainView vẽ `nhan_vat/ngua_sat.png` thay thân rồng. Không trang phục riêng.
const KEY_THANH_GIONG := "nhan_vat/thanh_giong.png"
const MUC_TAN_SHADER := "res://assets/shaders/muc_tan.gdshader"
const MUC_TAN_S := 1.6                    # giây từ lúc thua tới khi Gióng tan hẳn thành mực
const AO_LONG_RING := Color("#E7A321")   # NGHE: vòng áo lông quanh Âu Cơ lúc Áo Lông Tiên (đòn của người chơi)
const KEY_WEAPON := "nhan_vat/vu_khi_tay.png"
const KEY_RING := "fx/vong_nguoi_choi.png"
const KEY_TILES := "tiles/c1_tiles.png"   # dự phòng: sơ đồ chưa nướng nền HD
const KEY_DOOR := "vat_the/cua_trong.png"
const KEY_SHADOW := "fx/bong.png"
const KEY_SHELL := "vat_pham/vo_so.png"
const KEY_LONG_KHI := "fx/long_khi.png"
const KEY_STATUS := "fx/dau_trang_thai.png"
const KEY_CRATE := "vat_the/vo_sanh.png"
const KEY_OIL := "vat_the/vo_dau.png"
const KEY_CLAM := "vat_the/so_tai_tuong.png"
const KEY_NET := "vat_the/luoi.png"
const KEY_FIRE := "vat_the/lua.png"
## Lớp vỏ chương 2 (THIET_KE_MAN §4.1: cùng ký tự, cùng luật, đổi hình) — tools/sinh_hinh/kgd_vat_the_c2.py; cùng tên hoat_canh với tờ chương 1.
const KEY_CRATE_C2 := "vat_the/c2_thung_tre.png"   # `o` thúng tre
const KEY_OIL_C2 := "vat_the/c2_den_dau.png"       # `x` đèn dầu đổ
const KEY_CAGE_C2 := "vat_the/c2_long_chim.png"    # `z` lồng chim (luôn mở)
const KEY_SLUICE := "vat_the/c2_cong.png"          # `=` cửa cống làng
const KEY_TRAP := "vat_the/c2_bay_kep.png"         # `k` bẫy kẹp thú
const KEY_CRATE_C3 := "vat_the/c3_goc_muc.png"    # `o` gốc cây mục (thiếu tờ → WorldView._draw_c3 vẽ thay)
const KEY_OIL_C3 := "vat_the/c3_nam_phan.png"     # `x` nấm phấn
const KEY_NEST_C3 := "vat_the/c3_to_ong.png"      # `z` tổ ong mật
const KEY_GONG_C3 := "vat_the/c3_chieng.png"      # `G` chiêng rừng trên giá (san_sang / nghi / danh; thiếu tờ → _draw_gong vẽ thay)
const KEY_ROOT_C3 := "vat_the/c3_re_troi.png"     # `t` rễ trồi (nut / troi / tuong; thiếu tờ → _draw_c3_roots vẽ thay)
const ROOT_RISE_S := 0.12                         # khung "troi" (rễ nhú) trước khi thành tường rễ đầy
## Màu vẽ thay chương 3 (không dùng lõi đạn hồng / chanh, không son ngoài báo trước — 06 §2).
const C3_WOOD := Color("#6B4A2E")
const C3_WOOD_DARK := Color("#3E2A1A")
const C3_BRONZE := Color("#B8893A")
const C3_CLOUD := Color("#7B5FA6")     # mây độc tím
const C3_CLOUD_TEAL := Color("#4E9A8C") # vệt xanh trong mây (tím xanh — 03 §2.3 "màu tím xanh rõ")
const C3_SPORE := Color("#E2C25A")     # mũ nấm phấn
const C3_HONEY := Color("#D9A13A")
const TRAP_SCALE := 1.3                             # bẫy kẹp vẽ to hơn ô (21 px) — đọc được là bẫy, không phải đồ nhặt
const TRAP_NEAR_PX := 32.0                          # story 007: người chơi gần hơn ngần này thì răng bẫy lóe
const TRAP_FLASH_HZ := 6.0
const KEY_REED_ASH := "vat_the/c2_tro_lau.png"     # ô lau cháy (than hồng) → tro
const REED_FIRE_SCALE := 0.45                      # ngọn lửa trên ô lau cháy (lua.png × 0,45 ≈ 1 ô)
const KEY_DIVE := "fx/bong_lan.png"
const KEY_CHUM := "vat_the/chum_muc.png"     # 1.1 `T` của c4_tru: chum mực trận Giao Long (GiaoLongAI cùng trường drum_* với Mộc Tinh)
const HINH_RONG_COL := Color("#24506A")       # CHAM: vân mực "Hình Rồng" quanh người chơi (docs/10 §5)
## 1.2 `T` của c5_tru: bụi tre trận Yêu Khói Binh (AI trùm của luồng A — cùng trường drum_cells / drum_until như chum mực).
const KEY_TRE := "vat_the/bui_tre.png"
const TRE_BOSS_ID := "yeu_khoi_binh"          # id trùm (chuỗi — không phụ thuộc biên dịch lớp YeuKhoiBinhAI)
const TRE_NGA_COL := Color("#E7A321")         # NGHE: Tre Ngà trên tay Gióng (đòn của người chơi)
const KEY_DRUM := "vat_the/trong_dong.png"    # `T` trống đồng trên giá (chương 3, Mộc Tinh) — khung theo MocTinhAI (tat/sang/rung/nghi)
const KEY_STICK := "nhan_vat/dui_trong.png"   # dùi đánh trống (vung 0,15 s — MocTinhAI.swing_steps)
const DIVE_RX := 18.0                     # bóng lặn Thuồng Luồng: mảng mực bầu dục 36 × 22 px (vòng trồi bán kính 20 — 03 §3.2 "bóng đen")
const DIVE_RY := 11.0
const DIVE_INK := 0.68                    # mực 60–70% (chơi thử lượt 1 T3); lúc vòng đỏ hiện đậm lên 0,8
const FLASH_SHADER := "res://assets/shaders/chop_trang.gdshader"
## Lớp trước (lá dừa, vách tiền cảnh — `truoc.png`) nhạt xuống quanh Long Quân (GĐMT lượt 3 T5: tán lá dừa vẽ đè người chơi, nhất là lúc
## nhấp nháy bất tử). Hai bậc in (không dốc mờ): trong FRONT_HOLE_R × 0,7 còn FRONT_FADE, vành ngoài tới FRONT_HOLE_R còn 0,7.
const FRONT_HOLE_R := 24.0
const FRONT_FADE := 0.4
const FRONT_SHADER := """
shader_type canvas_item;
uniform vec2 lo = vec2(-9999.0);   // tâm lỗ (px texture của sprite lớp trước)
uniform float r = 96.0;            // bán kính (px texture)
uniform float nhat = 0.4;
varying vec2 vtx;
void vertex() {
	vtx = VERTEX;
}
void fragment() {
	float d = distance(vtx, lo);
	float k = d < r * 0.7 ? nhat : (d < r ? 0.7 : 1.0);
	COLOR.a *= k;
}
"""
## Đáp sau Hóa Rồng (bot lượt 3: bông nổ sóng + hàm Thuồng Luồng nằm ngay trên đầu Long Quân lúc 3,2 s — ở 33% như đứng trong miệng
## trùm): LAND_MARK_S giây in lại Long Quân đủ màu + viền nghệ trên mọi lớp quái / trùm.
const LAND_MARK_S := 0.7
## Số sát thương Hóa Rồng (nc lượt 3: chỉ "8" nhỏ như đòn thường; mockup_trum "450" mộc son lớn): mọi đòn rồng / sóng rồng vào một quái
## trong DRAGON_MERGE_S cộng vào MỘT số, kiểu chí mạng (mộc son), ×DRAGON_NUM_SCALE (22 px → 33 px, ≈ 2× số thường 16 px).
const DRAGON_MERGE_S := 0.5
const DRAGON_NUM_SCALE := 1.5
## Lần đầu Long Khí đầy trong lượt: mẩu giấy "Chạm đúp để Hóa Rồng" trên đầu Long Quân LK_TIP_S giây (nc lượt 3: người mới không biết).
const LK_TIP_S := 2.0
## Hạ trùm / trùm phụ (GĐMT + nc lượt 3: "trùm biến mất 0,6 s, không cao trào"): mực loang trên hồ, thân vỡ thành đốt chìm (ChainView),
## triện son "TRỪ YÊU" đóng xuống giữa hồ lúc BD_STAMP_AT, giữ tới khi bảng Kết quả hiện (RunOverlay chờ BOSS_CEREMONY_S).
const BD_STAMP_AT := 0.35
const BD_STAMP_IN := 0.12
const BD_STAMP_SIZE := 72.0
const BD_INK_R := 58.0
const BD_LIFE := 4.0
const BOSS_CEREMONY_S := 1.7
const ELITE_SHADER := "res://assets/shaders/tinh_anh.gdshader"

var rc: RunController
var frames: Dictionary = {}
var room_offset: Vector2 = Vector2(7, 40)
var safe_top: float = 0.0
var juice: Juice
var show_numbers: bool = true
var sound_enabled: bool = true            # giữ cho tương thích (âm thanh do AmThanh tự nghe RunController)
## Thời gian dựng phòng (nạp nền HD đồng bộ — review M1 F mục 7; PerfProbe in ra). Nạp trước chờ A phát sơ đồ kế (giao-viec).
var last_build_room_ms: float = 0.0
var max_build_room_ms: float = 0.0
var paper_enabled: bool = true            # Cài đặt › giấy (tắt ở chế độ tiết kiệm pin, HUONG §11)
## Trang phục (04 §6, story 007): ShaderMaterial đổi bảng màu (assets/shaders/trang_phuc.gdshader, TrangPhuc.material) — main.gd đặt khi
## dựng lượt. Gắn lên Long Quân (thay `null` khi không chớp trúng đòn), bản in lại "tren" của Long Quân và thân rồng (ChainView). null =
## mặc định, mọi hình y như cũ.
var costume_material: Material:
	set(m):
		costume_material = m
		if _chains != null:
			_chains.costume_material = m
		if _player_ghost != null and _player_ghost_mode == "tren":
			_player_ghost.material = _ghost_top_material()

var _k := 0.25                            # ti_le chung của tờ HD
var _backdrop: Node2D
var _legacy: Node2D
var _room_art: Node2D
var _bg: Sprite2D
var _tide: Sprite2D
var _tide_foam: Sprite2D
var _floor: Node2D
var fx_under: FxView
var _shadows: Node2D
var _telegraph: TelegraphView
var _telegraph_top: TelegraphView         # chỉ viền + "!" — trên người chơi, quái, lớp trước, nổ nhũ (chơi thử lượt 1)
var _dive_tex: Texture2D                  # fx/bong_lan.png — vây Thuồng Luồng lặn (vẽ ở lớp Shadows, dưới người chơi)
var _pickups: Node2D
var _player_bullets: Node2D
var _entities: Node2D
var _player: Sprite2D
var _player_key: String = KEY_PLAYER    # tờ đang gắn vào `_player` (KEY_PLAYER | KEY_AU_CO | KEY_THANH_GIONG)
var _muc_tan_mat: ShaderMaterial          # 1.2: Gióng thua → tan thành mực (dựng khi cần)
var _hr_total: float = 0.0               # Hình Rồng: thời lượng lần đang bật (vẽ cung còn lại)
var _weapon: Sprite2D
var _stick: Sprite2D                       # dùi trống (chương 3): thay vũ khí cầm tay suốt lúc vung
var _door: Sprite2D
var _enemy_sprites: Array[Sprite2D] = []
var _chains: ChainView
var _guards: GuardView
var _forge_under: ForgeView                # Khối Sắt Nung Ngư Tinh pha 3: lửa lò + chỗ nhặt (dưới Entities)
var _forge_over: ForgeView                 # khối đang mang / bay / tan + vạch ném (trên Entities)
var _front: Sprite2D
var _bottom_wall: Node2D                  # vách mực dưới hàng đá đáy (màn cao hơn 480 logic — Pixel 3: 84 px, 19,5:9: ~130 px)
var _overlay: Node2D
var _c3_layer: Node2D            # chương 3: mây độc, rễ trồi, chiêng rừng, vật vẽ thay (THIET_KE_MAN §4.1, §4.4) — _draw_c3
var _c3_props: Dictionary = {}
var _c3_room: bool = false   # ô → "vo" | "vo_dau" | "so": vật chương 3 chưa có tờ vat_the/c3_*.png → vẽ hình thay
var fx_over: FxView
var _enemy_bullets: Node2D
## Đạn địch là "bản in riêng" in SAU tờ giấy (review M1 F mục 5): lớp giấy nhân tới ~18% ở góc màn làm tối lõi/vành đạn; nên đạn địch
## nằm trong CanvasLayer PaperOverlay.LAYER + 1 (dưới HUD 5), biến đổi chép theo WorldView (độ lệch phòng + rung) trước mỗi lần vẽ.
var _bullet_layer: CanvasLayer
var _popups: Node2D
## Số nổi vẽ GOM trong một `_draw()` (review M1 F mục 2): mỗi Label tự vẽ thì mỗi nhãn tốn 2–3 draw call (bóng / viền / chữ đổi
## tham số MSDF) và xen kiểu thì cắt lô (đo 62–74 draw call). Nhãn Label chỉ còn giữ chữ, cỡ, vị trí, tỉ lệ, màu nhân (ẩn, không
## vẽ); nút `SoNoi` vẽ theo lượt: với từng kiểu (thường → vàng "Cháy/Né/Độn" → chí mạng) — mộc son (chí mạng) → bóng → viền mực → chữ,
## nên các nhãn cùng kiểu cùng lượt nằm liền nhau trong một lô.
const POPUP_KINDS: PackedStringArray = ["thuong", "vang", "ne", "chi_mang"]
var _popup_draw: Node2D
var _bullets: BulletView
var paper: PaperOverlay
var _flash_mat: Material
var _elite_mat: ShaderMaterial
var _popup_labels: Array[Label] = []
var _popup_age: PackedFloat32Array = PackedFloat32Array()
var _popup_from: PackedVector2Array = PackedVector2Array()
var _popup_size: PackedVector2Array = PackedVector2Array()    # cỡ đủ (đã nhân tỉ lệ) lúc hiện — tâm thu nhỏ
var _popup_scale: PackedFloat32Array = PackedFloat32Array()
var _popup_uid: PackedInt32Array = PackedInt32Array()
var _popup_kind: PackedStringArray = PackedStringArray()
var _popup_amount: PackedInt32Array = PackedInt32Array()       # số đang hiện (gộp đòn cùng quái trong POPUP_MERGE_S)
var _popup_next: int = 0
var _player_popup: int = -1               # ô pool đang giữ nhãn "Né!"/"Độn!" trên đầu người chơi (-1: không có)
var _enemy_info: Dictionary = {}          # kind → {tex, w, h, cols, tam, chan, anims, fps, colors, flying, flip_right, k} hoặc {}

# --- trạng thái phòng đang vẽ ---
var _grid_ref: Grid = null
var _map_id: String = ""
var _art: Dictionary = {}                 # phong.json của sơ đồ hiện tại ({} = dự phòng tile pixel)
var _art_dir: String = ""
var stale_art_rooms: Dictionary = {}       # map_id → true: nền nướng lệch lưới (đã quay về tile dự phòng) — test / chẩn đoán
var _preload_req: PackedStringArray = PackedStringArray()   # ảnh HD phòng kế đang nạp nền (door_opened.next_map)
var _preload_next: String = ""                               # sơ đồ phòng kế lõi đoán lúc cửa mở
var _room_nodes: Array[Node] = []         # nút dựng theo phòng (mảnh, vò, lửa, khói) — xóa khi đổi phòng
var _props: Dictionary = {}               # ô (Vector2i) → {spr, kind, key, broken}
var _reeds: Dictionary = {}               # ô lau cháy (Vector2i) → {ash: Sprite2D, fire: Sprite2D | null} (chương 2)
var _net_cells: Array[Vector2i] = []
var _mud_cells: Array[Vector2i] = []      # chương 2: ô `n` bùn đầm (nền nướng chỉ là mảng tối) → view vẽ thêm họa tiết bùn + viền đứt
var _mud_edge: Dictionary = {}            # ô bùn → mặt nạ cạnh KHÔNG giáp bùn (1 trên, 2 phải, 4 dưới, 8 trái)
var _base_rows: Array = []                # lưới gốc của sơ đồ (để biết ô nào mới hóa nước nông lúc chạy — nước dâng Hồ Tinh)
var _rise_cells: Array[Vector2i] = []     # ô sàn `.` gốc nay là nước nông (vẽ nước dâng như ruộng ngập c2_03)
var _rise_seen: Dictionary = {}           # ô → _t lúc thấy ngập (nước loang vào 0,35 s)
var _rise_ver: int = -1
var _rise_grid: Grid = null
var _net_mask: Dictionary = {}            # ô → mặt nạ láng giềng (lúc dựng phòng)
var _prop_hit_t: Dictionary = {}          # ô → _t lúc trúng (rung)
var _root_up_t: Dictionary = {}           # ô `t` → _t lúc thấy thành ROOT (khung "troi" ROOT_RISE_S đầu)
var _fires: Array[Sprite2D] = []
var _pieces: Array[Sprite2D] = []         # mảnh đạo cụ xếp theo y (trùng pixel với nền)
var _piece_rects: Array[Rect2] = []       # ô (px phòng) của từng mảnh
var _piece_static: PackedByteArray = PackedByteArray()   # 1 = luôn hiện (chồng lên vật tĩnh: vò, sò, lửa, cửa)
## "Nhìn xuyên" (review M1 F mục 3): quái đang sống bị mảnh đạo cụ đứng trước che ≥ XUYEN_RATIO thân → vẽ bản sao viền trắng điệp +
## bóng mực mờ của quái lên TRÊN mảnh (lớp `XuyenDaoCu`, ngay sau Entities) để không bao giờ mất dấu quái. Viền KHÔNG dùng son: viền
## son đã là dấu Tinh Anh (06 §2) — quái thường nhìn xuyên không được trông như Tinh Anh.
const XUYEN_RATIO := 0.3
const XUYEN_SHADER := """
shader_type canvas_item;
// Bản in "nhìn xuyên": viền trắng điệp ngoài hình quái + thân bóng mực mờ. Chỉ đọc alpha texture (luật in: nét in + mực, không quầng).
uniform vec4 vien_mau : source_color = vec4(0.980, 0.957, 0.894, 1.0);   // TRANG #FAF4E4
uniform vec4 muc : source_color = vec4(0.110, 0.094, 0.078, 1.0);
uniform float day = 5.0;      // độ dày viền (texel; tờ ×4 → ~1,25 px logic)
uniform float than = 0.28;    // alpha thân bóng mực
uniform float giu_mau = 0.0;  // 1 = thân giữ nguyên màu hình (Long Quân in đè lên quái / trùm), 0 = bóng mực mờ
varying vec4 dieu_bien;       // modulate (trong fragment COLOR đã nhân texture — alpha ngoài hình = 0)
void vertex() {
	dieu_bien = COLOR;
}
void fragment() {
	float a = texture(TEXTURE, UV).a;
	vec2 d = TEXTURE_PIXEL_SIZE * day;
	float n = max(max(texture(TEXTURE, UV + vec2(d.x, 0.0)).a, texture(TEXTURE, UV - vec2(d.x, 0.0)).a),
		max(texture(TEXTURE, UV + vec2(0.0, d.y)).a, texture(TEXTURE, UV - vec2(0.0, d.y)).a));
	float vien = smoothstep(0.25, 0.6, n - a);
	vec4 body = mix(vec4(muc.rgb, step(0.5, a) * than), texture(TEXTURE, UV), giu_mau);
	COLOR = mix(body, vec4(vien_mau.rgb, 1.0), vien) * vec4(1.0, 1.0, 1.0, dieu_bien.a);
}
"""
var _xuyen_layer: Node2D
var _xuyen: Array[Sprite2D] = []
## Long Quân bị quái / mảnh đạo cụ đứng TRƯỚC che ≥ XUYEN_RATIO (GĐMT lượt 1 C3: quái đứng sát dưới chân che hết người chơi — HUONG §6.4
## "tìm ra nhân vật trong 0,2 s") → cùng kiểu bản in nhìn xuyên, vẽ trên Entities.
var _player_ghost: Sprite2D
var _xuyen_mat: ShaderMaterial
## Long Quân luôn đọc được trên quái và trùm (GĐMT lượt 2 CHẶN, nc2 lượt 2: Thuồng Luồng trồi sát bờ + vòng đạn che kín người chơi):
## lớp `NguoiChoiTren` nằm TRÊN Chains / Guards / Front (chỉ dưới Overlay, hiệu ứng, số và đạn địch — 02 §5.2). Quái hoặc trùm che
## ≥ PLAYER_TOP_RATIO → in lại Long Quân ĐỦ MÀU + viền nghệ lên trên (`_player_top_mat`); chỉ mảnh đạo cụ / lá che ≥ XUYEN_RATIO → bóng
## mực + viền nghệ (`_player_ink_mat`, giữ chiều sâu "đứng sau thân dừa"). Viền nghệ = màu của vòng chân người chơi; quái dùng viền trắng.
const PLAYER_TOP_RATIO := 0.02          # nc2 lượt 3: Cua Đá đứng đè vẫn che (0,12 bỏ sót) — chạm thân quái là in lại trên
var _player_top_layer: Node2D
var _player_top_mat: ShaderMaterial
var _player_ink_mat: ShaderMaterial
var _player_ghost_mode: String = ""       # "" | "tren" (đủ màu, quái/trùm che) | "muc" (bóng mực, đạo cụ che)
## Vò dầu đang cháy (bấc cháy, sắp nổ) rời lớp xếp theo y sang lớp này — trên Long Quân và quái (bot lượt 2: đứng sát vò thì hình người
## chơi che hết vò + ngọn lửa, chỉ còn vòng đỏ + "Nổ!"). Nổ xong mảnh vỡ về lớp sàn như cũ.
var _lit_layer: Node2D
var _piece_img: Image                     # ảnh CPU của tờ mảnh đạo cụ (đọc alpha để đo độ che thật, không theo bbox) — dự phòng
var _piece_mask: BitMap                   # mặt nạ alpha > 0,5 nướng sẵn (`dao_cu_che.res`, tools/sinh_mat_na_che.gd) — khỏi đọc ngược GPU
var _piece_isz: Vector2 = Vector2.ZERO
var _piece_regions: Array[Rect2] = []     # vùng px texture của từng mảnh
var _ghost: Dictionary = {}               # bóng Ngư Tinh {tex, vung, k, period, water: Array[Rect2]}
var _sparkles: Array[Vector2] = []        # lấp lánh ngọc trai
var _sparkle_t: float = 0.0
var _tide_a: float = 0.0
var _orbs: Array[Dictionary] = []         # {from, t}
var _tiles_tex: Texture2D
var _tile_cols: int = 8
var _shadow_tex: Texture2D
var _shell_tex: Texture2D
var _lk_tex: Texture2D
var _ring_tex: Texture2D
var _status_tex: Texture2D

var _water_frame: int = -1
var _t: float = 0.0
var _bottom_vp: Vector2 = Vector2.ZERO
var _door_open_t: float = -1.0
## Chỉ lối ra (story 001 chơi thử lượt 1, người chơi A: sạch phòng 1 rồi lạc ~4 phút vì cửa mở trông như cửa đóng trên màn 6"):
## cửa đã mở, không chờ chọn, Long Quân cách tâm cửa > DOOR_HINT_FAR px → vầng nghệ nhấp nháy ở cửa + mũi tên chỉ lên dưới cửa.
const DOOR_HINT_FAR := 56.0
const DOOR_HINT_HZ := 1.2
var _door_hint_on := false
var _door_hint_at := Vector2.ZERO
var _door_arrow_at := Vector2.ZERO          # tâm mũi tên cửa (`_door_arrow_spot`): không đè ô chặn
## Mũi tên cửa (đề xuất lượt 3 T5b): cao 14 px, rộng 2 × DOOR_ARROW_HALF_W; tâm 1,5 ô dưới chân cửa. Cột đặt mũi tên phải thông
## DOOR_ARROW_LANE ô liền dưới cửa (lối thẳng tới cửa), không thì dời sang lối thông gần nhất trong cột cửa ± 1.
const DOOR_ARROW_H := 14.0
const DOOR_ARROW_HALF_W := 7.0
const DOOR_ARROW_LANE := 4
var _player_state: int = -1
var _player_state_t: float = 0.0
var _player_hit_t: float = -10.0
var _player_base: Vector2 = Vector2.ZERO  # tâm hitbox (đã nội suy)
var _player_shift: Vector2 = Vector2.ZERO
var _drawn_enemies: Array[Enemy] = []
var _flash_until: Dictionary = {}         # uid → _t hết chớp (trùm chuyển pha)
var _squash: Dictionary = {}              # uid → _t lúc trúng đòn: sprite bẹp 0,08 s
var _fade_from: Dictionary = {}           # uid → _t lúc Ma Trơi bắt đầu mờ đi (anim windup của AmbushAI, 03 §2.2)
var _pending: bool = false               # World chưa dựng phòng (mở lại lượt đang chờ hồi sinh) — xem room_pending()
var _lag: float = 0.0
var _shrine_room: bool = false
var _front_mat: ShaderMaterial
var _land_mark_until: float = -1.0
var _popup_big: PackedByteArray = PackedByteArray()       # 1 = số Hóa Rồng (gộp DRAGON_MERGE_S, ×DRAGON_NUM_SCALE)
var _popup_born: PackedFloat32Array = PackedFloat32Array() # _t lúc ô số sinh (cửa sổ gộp số rồng)
var _lk_tip_left: float = 0.0
var _lk_tip_done: bool = false
## Cài đặt › Giảm chuyển động (Profile.reduced_motion, story 007): vòng lặp TRANG TRÍ đứng yên (mũi tên cửa nhấp nhô, bọt bùn, vật trôi
## trong nước, quầng Ma Trơi phập phồng). Báo trước / vạch đòn / nhấp nháy bất tử KHÔNG đổi (luật đọc đòn). Đọc lúc dựng view.
var reduced_motion: bool = false
var _bd: Dictionary = {}                  # khoảnh khắc hạ trùm: {pos, t0, stamped}


func _ready() -> void:
	if rc == null:
		rc = get_parent() as RunController
	juice = Juice.new(rc)
	reduced_motion = Profile.reduced_motion()
	var txt := FileAccess.get_file_as_string(FRAMES_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	frames = parsed if parsed is Dictionary else {}
	_k = UiKit.ti_le(frames.get(KEY_PLAYER, {})) if (frames.get(KEY_PLAYER, {}) as Dictionary).has("ti_le") else 0.25
	_tiles_tex = _load_tex(KEY_TILES)
	_tile_cols = int((frames.get(KEY_TILES, {}) as Dictionary).get("cot", 8))
	_shadow_tex = _load_tex(KEY_SHADOW)
	_shell_tex = _load_tex(KEY_SHELL)
	_lk_tex = _load_tex(KEY_LONG_KHI)
	_ring_tex = _load_tex(KEY_RING)
	_status_tex = _load_tex(KEY_STATUS)
	_flash_mat = _make_flash_material()
	if ResourceLoader.exists(ELITE_SHADER):
		_elite_mat = ShaderMaterial.new()
		_elite_mat.shader = load(ELITE_SHADER) as Shader
	_build_layers()
	if not RenderingServer.frame_pre_draw.is_connected(_sync_bullet_layer):
		RenderingServer.frame_pre_draw.connect(_sync_bullet_layer)
	_warm_popup_fonts()
	_warm_shaders()
	if rc != null:
		rc.events_emitted.connect(SpikeTrace.wrap("ev_wv", _on_events))


## Giữ tham chiếu mọi texture đã nạp: texture chỉ dùng trong lệnh `draw_*` (lưới ở `_draw_floor`) mà không ai giữ thì bị giải phóng
## ngay khi hàm vẽ trả về → RID chết, Compatibility vẽ ô TRẮNG (lỗi tích hợp 19/10: lưới `n` thành khối trắng ở c1_08, c1_09).
static var _tex_cache: Dictionary = {}


static func _load_tex(key: String) -> Texture2D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var p := "res://assets/" + key
	var t: Texture2D = load(p) as Texture2D if ResourceLoader.exists(p) else null
	if t != null:
		_tex_cache[key] = t
	return t


## Chớp trắng: shader của luồng D (`chop_trang.gdshader` — "in bản trắng", giữ nét mực); thiếu file thì shader tạm cùng ý.
static func _make_flash_material() -> Material:
	var m := ShaderMaterial.new()
	if ResourceLoader.exists(FLASH_SHADER):
		m.shader = load(FLASH_SHADER) as Shader
	else:
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tCOLOR = vec4(mix(c.rgb, vec3(0.98, 0.96, 0.89), 0.85), c.a * COLOR.a);\n}\n"
		m.shader = sh
	return m


func _layer(n: String, parent: Node = self) -> Node2D:
	var l := Node2D.new()
	l.name = n
	parent.add_child(l)
	return l


func _build_layers() -> void:
	_backdrop = _layer("Backdrop")
	_backdrop.draw.connect(_draw_backdrop)
	_legacy = _layer("Legacy")
	_legacy.draw.connect(_draw_legacy)
	_room_art = _layer("RoomArt")
	_bg = Sprite2D.new()
	_bg.name = "Nen"
	_bg.centered = false
	_room_art.add_child(_bg)
	_tide = Sprite2D.new()
	_tide.name = "Trieu"
	_tide.centered = false
	_room_art.add_child(_tide)
	_tide_foam = Sprite2D.new()
	_tide_foam.name = "TrieuBot"
	_tide_foam.centered = false
	_room_art.add_child(_tide_foam)
	_floor = _layer("Floor")
	_floor.draw.connect(_draw_floor)
	_c3_layer = _layer("Chuong3")
	_c3_layer.draw.connect(_draw_c3)
	fx_under = FxView.new()
	fx_under.name = "FxUnder"
	add_child(fx_under)
	fx_under.setup(frames, false)
	_shadows = _layer("Shadows")
	_shadows.draw.connect(_draw_shadows)
	_forge_under = ForgeView.new()
	_forge_under.name = "LoRen"
	add_child(_forge_under)
	_forge_under.setup(frames, false)
	_telegraph = TelegraphView.new()
	_telegraph.name = "Telegraphs"
	add_child(_telegraph)
	_pickups = _layer("Pickups")
	_pickups.draw.connect(_draw_pickups)
	_player_bullets = _layer("PlayerBullets")
	_player_bullets.draw.connect(_draw_spear_trails)   # vẽ trước con (MultiMesh lao) → vệt nằm dưới thân lao
	_entities = _layer("Entities")
	_entities.y_sort_enabled = true
	var pinfo: Dictionary = frames.get(KEY_PLAYER, {})
	_player = Sprite2D.new()
	_player.name = "Player"
	_player.texture = _load_tex(KEY_PLAYER)
	_player.centered = false
	_player.hframes = int(pinfo.get("cot", 10))
	_player.vframes = int(pinfo.get("hang", 3))
	_player.scale = Vector2(UiKit.ti_le(pinfo), UiKit.ti_le(pinfo))
	_player.offset = -_vec(pinfo.get("chan", [96, 184]))
	_entities.add_child(_player)
	_weapon = Sprite2D.new()
	_weapon.name = "Weapon"
	_weapon.texture = _load_tex(KEY_WEAPON)
	_weapon.centered = false
	var winfo: Dictionary = frames.get(KEY_WEAPON, {})
	_weapon.hframes = int(winfo.get("cot", 2))
	_weapon.vframes = int(winfo.get("hang", 1))
	_weapon.visible = false
	_player.add_child(_weapon)
	_stick = Sprite2D.new()
	_stick.name = "DuiTrong"
	_stick.texture = _load_tex(KEY_STICK)
	_stick.centered = false
	_stick.hframes = int((frames.get(KEY_STICK, {}) as Dictionary).get("cot", 2))
	_stick.visible = false
	_player.add_child(_stick)
	_door = Sprite2D.new()
	_door.name = "Door"
	_door.centered = false
	_door.texture = _load_tex(KEY_DOOR)
	var dinfo: Dictionary = frames.get(KEY_DOOR, {})
	_door.hframes = int(dinfo.get("cot", 4))
	_door.scale = Vector2(UiKit.ti_le(dinfo), UiKit.ti_le(dinfo))
	_door.visible = false
	_entities.add_child(_door)
	for i in ENEMY_POOL:
		var s := Sprite2D.new()
		s.centered = false
		s.visible = false
		_entities.add_child(s)
		_enemy_sprites.append(s)
	_forge_over = ForgeView.new()
	_forge_over.name = "SatNung"
	add_child(_forge_over)
	_forge_over.setup(frames, true)
	_xuyen_layer = _layer("XuyenDaoCu")
	var xs := Shader.new()
	xs.code = XUYEN_SHADER
	_xuyen_mat = ShaderMaterial.new()
	_xuyen_mat.shader = xs
	for i in ENEMY_POOL:
		var gs := Sprite2D.new()
		gs.centered = false
		gs.visible = false
		gs.material = _xuyen_mat
		_xuyen_layer.add_child(gs)
		_xuyen.append(gs)
	_player_ghost = Sprite2D.new()
	_player_ghost.name = "NguoiChoiXuyen"
	_player_ghost.centered = false
	_player_ghost.visible = false
	_chains = ChainView.new()
	_chains.name = "Chains"
	add_child(_chains)
	_chains.setup(frames, _flash_mat)
	_chains.costume_material = costume_material
	_chains.fx_under = fx_under
	_chains.draw_dive_shadow = false
	_dive_tex = _load_tex(KEY_DIVE)
	_guards = GuardView.new()
	_guards.name = "Guards"
	add_child(_guards)
	_guards.setup(frames)
	_front = Sprite2D.new()
	_front.name = "Front"
	_front.centered = false
	_front.visible = false
	var fs := Shader.new()
	fs.code = FRONT_SHADER
	_front_mat = ShaderMaterial.new()
	_front_mat.shader = fs
	_front_mat.set_shader_parameter("nhat", FRONT_FADE)
	_front.material = _front_mat
	add_child(_front)
	_player_top_layer = _layer("NguoiChoiTren")
	_player_top_mat = ShaderMaterial.new()
	_player_top_mat.shader = xs
	_player_top_mat.set_shader_parameter("vien_mau", UiKit.NGHE)
	_player_top_mat.set_shader_parameter("giu_mau", 1.0)
	_player_top_mat.set_shader_parameter("day", 6.0)
	_player_ink_mat = ShaderMaterial.new()
	_player_ink_mat.shader = xs
	_player_ink_mat.set_shader_parameter("vien_mau", UiKit.NGHE)
	_player_ink_mat.set_shader_parameter("than", 0.4)
	_player_ghost.material = _player_ink_mat
	_player_top_layer.add_child(_player_ghost)
	# Vò dầu đang cháy TRÊN cả bản in lại Long Quân (nc1 lượt 3 T3: đứng sát vò thì người chơi che vò, chỉ còn vòng đỏ).
	_lit_layer = _layer("VoDauChay")
	_bottom_wall = _layer("VachDuoi")
	_bottom_wall.draw.connect(_draw_bottom_wall)
	_overlay = _layer("Overlay")
	_overlay.draw.connect(_draw_overlay)
	fx_over = FxView.new()
	fx_over.name = "FxOver"
	add_child(fx_over)
	fx_over.setup(frames, true)
	_popups = _layer("Popups")
	for i in POPUP_POOL:
		var l := UiKit.number_label("")
		l.visible = false                   # chỉ giữ dữ liệu — SoNoi vẽ thay
		_popups.add_child(l)
		_popup_labels.append(l)
	_popup_draw = _layer("SoNoi", _popups)
	_popup_draw.draw.connect(_draw_popups)
	# Story 007 (chơi thử chương 2 lượt 2 B lỗi 1): lớp viền báo trước TRÊN cả số nổi (trước đây số nằm trên vạch báo) — vạch báo trên
	# người chơi, quái, dấu trạng thái, nổ nhũ và số sát thương; chỉ đạn (LopDanDich) còn ở trên nó.
	_telegraph_top = TelegraphView.new()
	_telegraph_top.name = "TelegraphsTop"
	_telegraph_top.edges_only = true
	add_child(_telegraph_top)
	_popup_age.resize(POPUP_POOL)
	_popup_age.fill(99.0)
	_popup_from.resize(POPUP_POOL)
	_popup_size.resize(POPUP_POOL)
	_popup_scale.resize(POPUP_POOL)
	_popup_uid.resize(POPUP_POOL)
	_popup_uid.fill(-1)
	_popup_kind.resize(POPUP_POOL)
	_popup_amount.resize(POPUP_POOL)
	_popup_big.resize(POPUP_POOL)
	_popup_born.resize(POPUP_POOL)
	_bullet_layer = CanvasLayer.new()
	_bullet_layer.name = "LopDanDich"
	_bullet_layer.layer = PaperOverlay.LAYER + 1
	add_child(_bullet_layer)
	_enemy_bullets = _layer("EnemyBullets", _bullet_layer)
	_bullets = BulletView.new()
	_bullets.name = "BulletView"
	add_child(_bullets)
	_bullets.setup(frames, _enemy_bullets, _player_bullets)
	paper = PaperOverlay.new()
	paper.name = "Giay"
	add_child(paper)
	if not paper.is_node_ready():
		paper._ready()


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_sync_bullet_layer):
		RenderingServer.frame_pre_draw.disconnect(_sync_bullet_layer)
	drain_preloads()


## Test headless dựng run.tscn trong `SceneTree._init` (root chưa vào cây → không có _exit_tree): thả lượt nạp trước lúc giải phóng.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		drain_preloads()


## Lấy nốt mọi lượt nạp nền đang treo (`_preload_room_art`) rồi thả. Lượt `load_threaded_request` không ai `load_threaded_get` giữ
## một LoadToken (RefCounted) tới lúc thoát → Godot báo "ObjectDB instances were leaked" (RefCounted, đếm 0) — báo cáo bot lượt 1:
## test_giao_dien 8 (= 5 ảnh phòng kế + 3), test_giao_dien_m1 3, kịch bản có cửa sổ thoát lúc cửa đang mở 3.
func drain_preloads() -> void:
	for p: String in _preload_req:
		ResourceLoader.load_threaded_get(p)
	_preload_req.clear()
	if _boss_req != "":
		ResourceLoader.load_threaded_get(_boss_req)
		_boss_req = ""
	_boss_hold = null
	_preload_next = ""
	for p: String in _run_pre_req:
		ResourceLoader.load_threaded_get(p)
	_run_pre_req.clear()
	_run_pre_hold.clear()
	_run_pre_world = null


## Lớp đạn địch (CanvasLayer riêng) theo đúng biến đổi + ẩn/hiện của WorldView — gọi mỗi khung và ngay trước khi vẽ (rung màn do
## Juice đặt sau _process của nút này vẫn khớp).
func _sync_bullet_layer() -> void:
	if _bullet_layer == null:
		return
	_bullet_layer.transform = get_global_transform()
	_bullet_layer.visible = is_visible_in_tree() if is_inside_tree() else visible


static func _vec(a: Variant, fb: Vector2 = Vector2.ZERO) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return fb


# =====================================================================================================
# Mỗi khung
# =====================================================================================================

func _process(delta: float) -> void:
	if _warm_node != null:
		_warm_frames -= 1
		if _warm_frames <= 0:
			_warm_node.queue_free()
			_warm_node = null
	if rc == null or rc.world == null:
		return
	_t += delta
	_layout()
	_collect_boss_sheet()
	var w := rc.world
	_preload_run_assets(w)
	_collect_run_assets()
	var pl := w.player
	var ratio := -1.0
	if pl.state != Player.State.DEAD and pl.hp_max > 0 and not w.is_over():
		ratio = float(pl.hp) / float(pl.hp_max)
	juice.update(delta, ratio)
	position = room_offset + juice.offset
	_sync_bullet_layer()
	_telegraph.world = w
	_telegraph_top.world = w
	if paper != null:
		paper.visible = paper_enabled
	var pending := room_pending(w)
	if w.grid != _grid_ref or pending != _pending:
		_grid_ref = w.grid
		_pending = pending
		_shrine_room = w.room != null and w.room.room_type == "mieu" and not pending
		var t0 := Time.get_ticks_usec()
		_build_room(w)
		last_build_room_ms = float(Time.get_ticks_usec() - t0) / 1000.0
		SpikeTrace.add("wv_build_room", Time.get_ticks_usec() - t0)
		max_build_room_ms = maxf(max_build_room_ms, last_build_room_ms)
	var wf := int(_t * 6.0) % 4
	if wf != _water_frame:
		_water_frame = wf
		if _art.is_empty() or _pending:
			_legacy.queue_redraw()
	var lag := 0.0
	if w.phase == World.Phase.PLAYING and not rc.paused:
		lag = (1.0 - rc.interpolation_alpha()) * World.DT
	_lag = lag
	_update_player(w, lag)
	_update_front_hole(w)
	_lk_tip_left = maxf(0.0, _lk_tip_left - delta)
	_update_enemies(w, lag)
	var flashing := {}
	for e in w.enemies:
		if e.alive and (e.hit_flash_steps > 0 or float(_flash_until.get(e.uid, -1.0)) > _t):
			flashing[e.uid] = true
	_chains.update_chains(w, lag, delta, flashing)
	_guards.update_guards(w, delta, _player_shift)
	_forge_under.visible = not _pending
	_forge_over.visible = not _pending
	_forge_under.update_forges(w, lag, delta, _player_base)
	_forge_over.update_forges(w, lag, delta, _player_base)
	_bullets.update_bullets(w, lag, delta)
	_telegraph.visible = not _pending
	_telegraph_top.visible = not _pending
	_update_door(w)
	_update_props(w, delta)
	update_flood_state(w)
	_update_boss_death()
	_update_pieces(w)
	_update_see_through(true)
	_update_popups(delta)
	_update_orbs(delta)
	_shadows.queue_redraw()
	# Perf: các lớp dưới chỉ vẽ lại khi có gì để vẽ (hoặc khung trước có vẽ — để xoá); nội dung đứng yên thì giữ lệnh vẽ cũ.
	_pb_drew = _redraw_if(_player_bullets, not _pending and w.player_bullets != null and w.player_bullets.count > 0, _pb_drew)
	_pk_drew = _redraw_if(_pickups, not _pending and _shell_tex != null and w.pickups != null and w.pickups.count > 0, _pk_drew)
	_overlay.queue_redraw()
	_redraw_floor_if_changed()
	_c3_drew = _redraw_if(_c3_layer, _c3_maybe(w), _c3_drew)
	_pop_drew = _redraw_if(_popup_draw, _any_popup_alive(), _pop_drew)


var _pb_drew: bool = true
var _pk_drew: bool = true
var _c3_drew: bool = true
var _pop_drew: bool = true
var _floor_sig: Array = []


## Vẽ lại `ci` khi khung này có thể vẽ gì (`need`) hoặc khung trước đã vẽ (`had` — vẽ lại để xoá). Trả `need` (thành `had` khung sau).
static func _redraw_if(ci: CanvasItem, need: bool, had: bool) -> bool:
	if need or had:
		ci.queue_redraw()
	return need


func _any_popup_alive() -> bool:
	for i in _popup_age.size():
		if _popup_age[i] < POPUP_LIFE:
			return true
	return false


## Lớp chương 3 có thể vẽ gì (tập lớn hơn điều kiện thật của _draw_c3 — vẽ thì vẫn mỗi khung như cũ).
func _c3_maybe(w: World) -> bool:
	if _pending or w.grid == null or w.props == null:
		return false
	return _c3_room or w.props.root_walls or not _c3_props.is_empty() or not w.grid.gong_cells.is_empty() or not w.props.clouds.is_empty()


## Lớp sàn: có phần chạy theo thời gian (bọt bùn nhấp, nước dâng, cột sắp ngập, bóng Ngư Tinh trôi) → vẽ lại mỗi khung như cũ; còn lại
## (lưới nguyên / rách, bùn khi Giảm chuyển động) chỉ vẽ lại khi lưới / phòng đổi (`grid.version`, ô bùn / lưới / bóng / nước dâng).
func _redraw_floor_if_changed() -> void:
	var animated := (not _mud_cells.is_empty() and not reduced_motion) or not _rise_cells.is_empty() or flood_warn_drawn >= 0 \
		or (not _ghost.is_empty() and not reduced_motion)
	var sig := [_pending, _grid_ref, _grid_ref.version if _grid_ref != null else -1, _mud_cells.size(), _net_cells.size(),
		_ghost.is_empty(), reduced_motion, _rise_cells.size(), flood_warn_drawn, _map_id]
	if animated or sig != _floor_sig:
		_floor_sig = sig
		_floor.queue_redraw()


## Đặt phòng giữa ngang, mép trên dưới dải HUD (05 §1). Viewport có thể rộng/cao hơn 270 × 480 (aspect expand).
func _layout() -> void:
	var vp := UiKit.view_size(self)
	var nx := floorf((vp.x - ROOM_W) / 2.0)
	var ny := HUD_H + safe_top
	if nx != room_offset.x or ny != room_offset.y or vp != _bottom_vp:
		room_offset = Vector2(nx, ny)
		_bottom_vp = vp
		_backdrop.queue_redraw()
		_bottom_wall.queue_redraw()


## Px phòng → px logic màn hình (không tính rung).
func room_to_screen(p: Vector2) -> Vector2:
	return p + room_offset


## Phần nội suy (giây) WorldView dùng ở khung vừa vẽ: vật thể vẽ ở `pos − vel · lag`.
func draw_lag() -> float:
	return _lag


## Vị trí vẽ (px phòng) của viên đạn địch thứ i — ảnh chụp ghi đúng chỗ người thấy (07 §9.5). HD: không làm tròn (snap 2D tắt).
func enemy_bullet_draw_pos(i: int) -> Vector2:
	var bm := rc.world.enemy_bullets
	return bm.pos[i] - bm.vel[i] * _lag


## World chưa dựng phòng: mở lại lượt lưu lúc đang chờ hồi sinh. Khi đó view không vẽ phòng giả mà vẽ "nước dâng quanh" (05 §4.8).
static func room_pending(w: World) -> bool:
	return w != null and w.is_room_pending()


## Đang vẽ cảnh "chưa có phòng" (test + main.gd).
func is_showing_pending_room() -> bool:
	return _pending


## Nền nướng `phong.json` khớp lưới đang chơi: `so_do.luoi` trùng từng hàng với `luoi` của sơ đồ (assets/data/phong/<id>.json). Thiếu
## `so_do.luoi` (bộ nướng cũ) thì coi là khớp. Lưới trống (phòng dự phòng của lõi) cũng khớp — không có gì để lệch.
static func baked_matches_grid(pj: Dictionary, rows: Array) -> bool:
	var sd: Variant = pj.get("so_do", {})
	if not (sd is Dictionary) or not (sd as Dictionary).has("luoi") or rows.is_empty():
		return true
	var baked: Array = (sd as Dictionary)["luoi"]
	if baked.size() != rows.size():
		return false
	for i in rows.size():
		if str(baked[i]) != str(rows[i]):
			return false
	return true


## Phòng đang dùng nền nướng sẵn HD (`nen_phong/<map_id>/phong.json`) — false = dự phòng tile pixel.
func uses_baked_room() -> bool:
	return not _art.is_empty() and not _pending


## Cửa trống đồng đang hiện: {tex, src, dest} (dest = px logic màn hình gồm rung).
func door_draw_info() -> Dictionary:
	if _door == null or not _door.visible or _door.texture == null:
		return {}
	var fw := float(_door.texture.get_width()) / float(maxi(1, _door.hframes))
	var fh := float(_door.texture.get_height()) / float(maxi(1, _door.vframes))
	var src := Rect2(float(_door.frame % _door.hframes) * fw, float(_door.frame / _door.hframes) * fh, fw, fh)
	var dest := Rect2(position + _door.position + _door.offset * _door.scale, Vector2(fw, fh) * _door.scale)
	return {"tex": _door.texture, "src": src, "dest": dest}


# =====================================================================================================
# Dựng phòng: nền nướng sẵn + mảnh xếp theo y + vật tương tác + lửa + điểm nhấn động
# =====================================================================================================

func _clear_room_nodes() -> void:
	for n in _room_nodes:
		if is_instance_valid(n):
			n.get_parent().remove_child(n)
			n.queue_free()
	_room_nodes.clear()
	_props.clear()
	_reeds.clear()
	_net_cells.clear()
	_net_mask.clear()
	_mud_cells.clear()
	_mud_edge.clear()
	_rise_cells.clear()
	_rise_seen.clear()
	_rise_ver = -1
	_rise_grid = null
	_prop_hit_t.clear()
	_root_up_t.clear()
	_fires.clear()
	_pieces.clear()
	_piece_rects.clear()
	_piece_regions.clear()
	_piece_img = null
	_piece_mask = null
	_piece_static = PackedByteArray()
	_ghost = {}
	_sparkles.clear()


func _build_room(w: World) -> void:
	_clear_room_nodes()
	if paper != null and w.state != null:
		paper.set_chapter(w.state.chapter)
	if w.state != null and w.state.chapter == 2:
		wisp_glow_texture()   # dựng quầng Ma Trơi lúc dựng phòng (đang chuyển màn), không phải giữa trận khi Ma Trơi đầu tiên hiện
	_art = {}
	_art_dir = ""
	_map_id = w.room.map_id if w.room != null else ""
	_c3_room = w.state != null and props_chapter(w.state.chapter) == 3
	_base_rows = w.room.room_row.get("luoi", []) if w.room != null else []
	if not _pending and _map_id != "":
		var dir := ROOM_ART % _map_id
		if FileAccess.file_exists(dir + "phong.json"):
			var pj: Variant = _preload_json if _preload_json_id == _map_id else JSON.parse_string(FileAccess.get_file_as_string(dir + "phong.json"))
			_preload_json = null
			_preload_json_id = ""
			if pj is Dictionary and baked_matches_grid(pj, w.room.room_row.get("luoi", [])):
				_art = pj
				_art_dir = dir
			elif pj is Dictionary:
				# Rào chắn (D2 lượt 2): nền nướng theo lưới cũ sẽ vẽ tường / nước lệch va chạm — thà vẽ tile dự phòng.
				stale_art_rooms[_map_id] = true
				push_warning("nen_phong/%s cũ hơn sơ đồ — chạy python3 tools/sinh_hinh/kgd_phong.py rồi --import (đang vẽ tile dự phòng)" % _map_id)
	if paper != null and w.state != null:
		# Nền đã nhân sắc giấy chương thì lượt giấy toàn màn không nhân sắc chương lần nữa (quái / trùm / lửa cáo giữ màu — 06 §0.2).
		paper.set_chapter(w.state.chapter, bool(_art.get("giay_da_nuong", false)) and _art.get("giay_nhan") != null)
	_k = float(_art.get("ti_le", 0.25)) if not _art.is_empty() else 0.25
	var goc := _vec(_art.get("goc", [-24, -64]))
	# Nền
	_bg.texture = _room_tex(str(_art.get("nen", ""))) if not _art.is_empty() else null
	_bg.visible = _bg.texture != null
	_bg.position = goc
	_bg.scale = Vector2(_k, _k)
	# Triều
	var tg := _vec(_art.get("trieu_goc", _art.get("goc", [0, 0])))
	_tide.texture = _room_tex(str(_art.get("trieu", ""))) if not _art.is_empty() else null
	_tide_foam.texture = _room_tex(str(_art.get("trieu_bot", ""))) if not _art.is_empty() else null
	for s: Sprite2D in [_tide, _tide_foam]:
		s.position = tg
		s.scale = Vector2(_k, _k)
		s.visible = false
	_tide_a = 0.0
	# Lớp trước
	var fg := _vec(_art.get("truoc_goc", _art.get("goc", [0, 0])))
	_front.texture = _room_tex(str(_art.get("truoc", ""))) if not _art.is_empty() else null
	_front.visible = _front.texture != null
	_front.position = fg
	_front.scale = Vector2(_k, _k)
	_legacy.queue_redraw()
	_backdrop.queue_redraw()
	if _pending or w.grid == null:
		return
	# Mảnh đạo cụ xếp theo y (khoá xếp = y_sap; offset px texture trước scale)
	var atlas := _room_tex(str(_art.get("dao_cu", ""))) if not _art.is_empty() else null
	if atlas != null:
		var mask_p := _art_dir + "dao_cu_che.res"
		var mi := _preload_req.find(mask_p)
		if mi >= 0:
			_preload_req.remove_at(mi)
			_piece_mask = ResourceLoader.load_threaded_get(mask_p) as BitMap
		elif ResourceLoader.exists(mask_p):
			_piece_mask = load(mask_p) as BitMap
		if _piece_mask != null and _piece_mask.get_size() == Vector2i(atlas.get_size()):
			_piece_isz = Vector2(_piece_mask.get_size())
		else:
			_piece_mask = null
			_piece_img = atlas.get_image()
			if _piece_img != null and _piece_img.is_compressed():
				_piece_img.decompress()
			_piece_isz = Vector2(_piece_img.get_size()) if _piece_img != null else Vector2.ZERO
		for m: Dictionary in _art.get("manh", []):
			var v: Array = m.get("vung", [0, 0, 0, 0])
			var vt := _vec(m.get("vi_tri", [0, 0]))
			var ys := float(m.get("y_sap", vt.y))
			var sp := Sprite2D.new()
			sp.texture = atlas
			sp.centered = false
			sp.region_enabled = true
			sp.region_rect = Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
			sp.scale = Vector2(_k, _k)
			sp.position = Vector2(vt.x, ys)
			sp.offset = Vector2(0, (vt.y - ys) / _k)
			_add_room_node(sp, _entities)
			_pieces.append(sp)
			_piece_rects.append(Rect2(vt, Vector2(float(v[2]), float(v[3])) * _k))
			_piece_regions.append(Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3])))
	# Vật tương tác theo lưới (chương 2: lớp vỏ c2_* — THIET_KE_MAN §4.1)
	var g := w.grid
	var c2 := w.state != null and props_chapter(w.state.chapter) == 2
	var c3 := w.state != null and props_chapter(w.state.chapter) == 3
	var chum_room := w.state != null and w.state.chapter == 4 and frames.has(KEY_CHUM)
	var tre_room := is_tre_room(w) and frames.has(KEY_TRE)
	_c3_props.clear()
	for y in Grid.H:
		for x in Grid.W:
			var c := Vector2i(x, y)
			match g.tile(c):
				Grid.CRATE:
					_add_prop(c, KEY_CRATE_C3 if c3 else (KEY_CRATE_C2 if c2 else KEY_CRATE), "vo")
					if c3 and not _props.has(c):
						_c3_props[c] = "vo"
				Grid.OIL_JAR:
					_add_prop(c, KEY_OIL_C3 if c3 else (KEY_OIL_C2 if c2 else KEY_OIL), "vo_dau")
					if c3 and not _props.has(c):
						_c3_props[c] = "vo_dau"
				Grid.CLAM:
					_add_prop(c, KEY_NEST_C3 if c3 else (KEY_CAGE_C2 if c2 else KEY_CLAM), "so")
					if c3 and not _props.has(c):
						_c3_props[c] = "so"
				Grid.GONG:
					_add_prop(c, KEY_GONG_C3, "chieng")     # chương 3: chiêng trên giá xếp theo y (cung hồi + sóng âm: _draw_gong)
				Grid.TIDE:
					if c3:
						_add_prop(c, KEY_ROOT_C3, "re")      # chương 3: ô `t` đất rễ — sprite chỉ hiện lúc báo trước / thành tường
				Grid.SLUICE:
					_add_prop(c, KEY_SLUICE, "cong")
				Grid.DRUM:
					if tre_room:
						_add_prop(c, KEY_TRE, "tre")     # 1.2 chương 5: bụi tre của Yêu Khói Binh (chặn đi, không bao giờ bị phá)
					elif chum_room:
						_add_prop(c, KEY_CHUM, "chum")   # 1.1 chương 4: chum mực của Giao Long (thiếu tờ → trống đồng như Mộc Tinh)
					else:
						_add_prop(c, KEY_DRUM, "trong")
				Grid.TRAP:
					_add_prop(c, KEY_TRAP, "bay_kep")
					if _props.has(c):
						# chơi thử 29/10: bẫy 16 px trông như đồ nhặt — vẽ to ×TRAP_SCALE (chỉ hình; ô bẫy vẫn 1 ô)
						var tsp: Sprite2D = _props[c]["spr"]
						tsp.scale *= TRAP_SCALE
						_to_floor(_props[c])   # bẫy nằm sát đất: lớp sàn, dưới nhân vật
				Grid.NET:
					# chương 2: ô `n` là bùn đầm (THIET_KE_MAN §4.1) đã nướng vào nen_phong — không vẽ tấm lưới chài chương 1
					if not _art.is_empty() and _map_id.begins_with("c2_"):
						_mud_cells.append(c)
						continue
					if not _art.is_empty() and art_source_id(_art, _map_id).begins_with("c3_"):
						continue   # chương 3: ô `n` là dây leo đã nướng vào nen_phong (kgd_phong._day_leo_c3) — không tấm lưới chài
					_net_cells.append(c)
	for c in _mud_cells:
		var em := 0
		for spec: Array in [[1, Vector2i(0, -1)], [2, Vector2i(1, 0)], [4, Vector2i(0, 1)], [8, Vector2i(-1, 0)]]:
			if not _mud_cells.has(c + (spec[1] as Vector2i)):
				em |= int(spec[0])
		_mud_edge[c] = em
	for c in _net_cells:
		var m := 0
		for spec: Array in [[1, Vector2i(0, -1)], [2, Vector2i(1, 0)], [4, Vector2i(0, 1)], [8, Vector2i(-1, 0)]]:
			if _net_cells.has(c + (spec[1] as Vector2i)):
				m |= int(spec[0])
		_net_mask[c] = m
	# Lửa bếp / đèn (quầng đã nướng; đây chỉ là khung nhấp 8 fps)
	var finfo: Dictionary = frames.get(KEY_FIRE, {})
	var ftex := _load_tex(KEY_FIRE)
	if ftex != null:
		for f: Dictionary in _art.get("lua", []):
			var co := float(f.get("co", 1.0))
			var sp := Sprite2D.new()
			sp.texture = ftex
			sp.centered = false
			sp.hframes = int(finfo.get("cot", 4))
			sp.scale = Vector2(_k * co, _k * co)
			sp.position = Vector2(float(f.get("x", 0)), float(f.get("y", 0)))
			sp.offset = -_vec(finfo.get("chan_px", [48, 136]))
			sp.set_meta("pha", randf() * 4.0)
			_add_room_node(sp, _entities)
			_fires.append(sp)
	# Mảnh chồng lên vật tĩnh (vò, sò, lửa, cửa) luôn hiện; còn lại chỉ hiện khi có nhân vật / quái / chuỗi chồng lên (xem _update_pieces).
	_piece_static.resize(_pieces.size())
	_piece_static.fill(0)
	var statics: Array[Rect2] = []
	for c: Vector2i in _props:
		statics.append(_sprite_rect(_props[c]["spr"]))
	for f in _fires:
		statics.append(_sprite_rect(f))
	for i in _pieces.size():
		for r in statics:
			if _piece_rects[i].intersects(r):
				_piece_static[i] = 1
				break
	# Điểm nhấn động
	for dn: Dictionary in _art.get("dong", []):
		match str(dn.get("loai", "")):
			"bong_ngu_tinh":
				_setup_ghost(dn, g)
			"khoi_huong", "nhang":
				var sm := _make_smoke(str(dn.get("loai", "")) == "khoi_huong")
				sm.position = Vector2(float(dn.get("x", 0)), float(dn.get("y", 0)))
				_add_room_node(sm, _entities)
				sm.emitting = true
			"lap_lanh_ngoc":
				_sparkles.append(Vector2(float(dn.get("x", 0)), float(dn.get("y", 0))))
	# Miếu chưa nướng (dự phòng): khói ở bàn thờ
	if _art.is_empty() and _shrine_room and not g.shrine_cells.is_empty():
		var sm2 := _make_smoke(true)
		sm2.position = Vector2(Grid.cells_center(g.shrine_cells))
		_add_room_node(sm2, _entities)
		sm2.emitting = true
	_drop_preloads()   # thả ảnh nạp trước không dùng (giữ ảnh phòng kế nếu `door_opened` đã tới — Miếu mở cửa ngay đầu phòng)


func _room_tex(name: String) -> Texture2D:
	if name == "" or _art_dir == "":
		return null
	var p := _art_dir + name
	var i := _preload_req.find(p)
	if i >= 0:
		# Đã nạp nền từ lúc cửa mở: lấy kết quả (đợi nốt nếu chưa xong) — khỏi khựng ~90 ms lúc dựng phòng.
		_preload_req.remove_at(i)
		var r := ResourceLoader.load_threaded_get(p) as Texture2D
		if r != null:
			return r
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


## Cửa mở: lõi đoán sơ đồ phòng kế (`door_opened.next_map`, RoomRunner.predict_next_map) → nạp nền ảnh HD của phòng đó ở luồng
## nền (HUONG §11: chỉ giữ phòng hiện tại + kế tiếp). Đoán sai / không có ảnh thì `_room_tex` nạp đồng bộ như cũ.
var _preload_json: Variant = null
var _preload_json_id: String = ""


func _preload_room_art(map_id: String) -> void:
	_preload_next = map_id
	if map_id == "" or map_id == _map_id:
		return
	var dir := ROOM_ART % map_id
	if not FileAccess.file_exists(dir + "phong.json"):
		return
	var pj: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir + "phong.json"))
	if not pj is Dictionary:
		return
	_preload_json = pj   # dựng phòng dùng lại, khỏi đọc + phân tích lần hai (perf/giat-khung)
	_preload_json_id = map_id
	for key: String in ["nen", "dao_cu", "truoc", "trieu", "trieu_bot"]:
		var name := str((pj as Dictionary).get(key, ""))
		var p := dir + name
		if name != "" and ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p, "Texture2D") == OK:
			_preload_req.append(p)
	var mp := dir + "dao_cu_che.res"
	if ResourceLoader.exists(mp) and ResourceLoader.load_threaded_request(mp, "BitMap") == OK:
		_preload_req.append(mp)


## Giật khung lần đầu gặp (perf/giat-khung, Pixel 3 16/11): tờ quái / rồng / ngựa / lửa lau trước đây chỉ nạp (Basis → chuyển mã trên CPU,
## luồng chính) lúc chúng HIỆN lần đầu giữa trận — 8–30 ms mỗi tờ. Đầu lượt (World mới) xin nạp nền mọi tờ chương này có thể dùng (quái của
## `chuong.json` + quái trùm / trùm phụ gọi ra + tờ biến hình của nhân vật) rồi giữ tham chiếu tới hết lượt: `load()` về sau lấy ngay từ bộ đệm.
var _run_pre_world: Object = null
var _run_pre_req: PackedStringArray = PackedStringArray()
var _run_pre_hold: Array[Resource] = []


func _preload_run_assets(w: World) -> void:
	if w == _run_pre_world:
		return
	_run_pre_world = w
	_run_pre_hold.clear()
	var paths := PackedStringArray()
	var row: Dictionary = w.rules.chapter(w.state.chapter)
	var text := JSON.stringify(row)
	for key: String in ["trum", "trum_phu"]:
		var ids: Variant = row.get(key, [])
		for id: Variant in (ids if ids is Array else [ids]):
			var bp := "res://assets/data/trum/%s.json" % str(id)
			if str(id) != "" and FileAccess.file_exists(bp):
				text += FileAccess.get_file_as_string(bp)
	for kind: Variant in w.rules.enemies.keys():
		if text.find("\"%s\"" % str(kind)) < 0:
			continue
		for ch: String in ["c1_", "c2_", "c3_", ""]:
			var qp := "res://assets/quai/%s%s.png" % [ch, str(kind)]
			if ResourceLoader.exists(qp):
				paths.append(qp)
				break
	var sheets: Array[String] = [ChainView.HORSE_SHEET if w.player.is_thanh_giong() else ChainView.DRAGON_SHEET]
	if w.state.chapter == 2:
		sheets.append_array([KEY_FIRE, KEY_REED_ASH])
	for key: String in sheets:
		if ResourceLoader.exists("res://assets/" + key):
			paths.append("res://assets/" + key)
	for p: String in paths:
		if not _run_pre_req.has(p) and ResourceLoader.load_threaded_request(p, "Texture2D") == OK:
			_run_pre_req.append(p)


## Lấy kết quả nạp nền đầu lượt khi xong (không chờ) — mỗi khung.
func _collect_run_assets() -> void:
	var i := _run_pre_req.size() - 1
	while i >= 0:
		var p := _run_pre_req[i]
		var st := ResourceLoader.load_threaded_get_status(p)
		if st != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var r := ResourceLoader.load_threaded_get(p)
				if r != null:
					_run_pre_hold.append(r)
			_run_pre_req.remove_at(i)
		i -= 1


## Tồn M1 (Pixel 3: khung vào phòng Thuồng Luồng 145,8 ms — nạp + chuyển mã tờ trùm đồng bộ lúc trùm hiện): cửa mở mà phòng kế có trùm /
## trùm phụ (`door_opened.next_boss`) → nạp tờ `trum/<id>.png` ở luồng nền; giữ tham chiếu (`_boss_hold`) tới lần mở cửa sau để ChainView
## `load()` lấy ngay từ bộ đệm tài nguyên. Story 007.
var _boss_req: String = ""
var _boss_hold: Resource


func _preload_boss_sheet(boss_id: String) -> void:
	_collect_boss_sheet()
	if boss_id == "":
		return
	var p := "res://assets/trum/%s.png" % boss_id
	if p == _boss_req or not ResourceLoader.exists(p):
		return
	if ResourceLoader.load_threaded_request(p, "Texture2D") == OK:
		_boss_req = p


## Lấy kết quả nạp nền của tờ trùm khi xong (không chờ) — gọi mỗi khung từ _process và trước lượt nạp mới.
func _collect_boss_sheet() -> void:
	if _boss_req == "":
		return
	var st := ResourceLoader.load_threaded_get_status(_boss_req)
	if st == ResourceLoader.THREAD_LOAD_LOADED or st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_boss_hold = ResourceLoader.load_threaded_get(_boss_req) if st == ResourceLoader.THREAD_LOAD_LOADED else null
		_boss_req = ""


## Gọi cuối `_build_room`: bỏ các lượt nạp trước không dùng (của phòng vừa dựng mà không cần, hoặc đoán sai) — lấy kết quả rồi
## thả để loader không giữ ảnh. Giữ ảnh của phòng kế đã đoán (`_preload_next`) khi nó khác phòng vừa dựng: Miếu mở cửa ngay lúc vào
## phòng nên `door_opened` (nạp trước phòng sau Miếu) tới trước khi dựng xong Miếu.
func _drop_preloads() -> void:
	var keep_dir := ROOM_ART % _preload_next if _preload_next != "" and _preload_next != _map_id else ""
	var keep := PackedStringArray()
	for p: String in _preload_req:
		if keep_dir != "" and p.begins_with(keep_dir):
			keep.append(p)
		else:
			ResourceLoader.load_threaded_get(p)
	_preload_req = keep


func _add_room_node(n: Node, parent: Node) -> void:
	parent.add_child(n)
	_room_nodes.append(n)


## Ô (px phòng) của một Sprite2D không centered (offset + khung × scale).
static func _sprite_rect(sp: Sprite2D) -> Rect2:
	if sp.texture == null:
		return Rect2(sp.position, Vector2.ZERO)
	var fs := sp.region_rect.size if sp.region_enabled else sp.texture.get_size() / Vector2(maxi(1, sp.hframes), maxi(1, sp.vframes))
	return Rect2(sp.position + sp.offset * sp.scale, fs * sp.scale).abs()


## Mảnh đạo cụ trùng từng pixel với nền (D2): không có gì chồng lên thì không cần vẽ — chỉ bật mảnh đang chồng lên người chơi / quái /
## chuỗi đốt (hoặc vật tĩnh). Giữ lớp xếp theo y ít mảnh → ít lần đổi texture → draw call ≤ 60 (07 §10) dù phòng có 40–90 mảnh.
func _update_pieces(w: World) -> void:
	if _pieces.is_empty():
		return
	_ensure_piece_grid()
	var movers := _movers
	movers.clear()
	if _player.visible:
		movers.append(_sprite_rect(_player).grow(2.0))
	for s in _enemy_sprites:
		if s.visible:
			movers.append(_sprite_rect(s).grow(2.0))
	for e in w.enemies:
		if e.alive and e.chain != null:
			for i in e.chain.size():
				movers.append(Rect2(e.chain.pos[i] - Vector2(22, 22), Vector2(44, 44)))
	var p := w.player
	if p.state == Player.State.DRAGON and p.dragon_chain != null:
		for i in p.dragon_chain.size():
			movers.append(Rect2(p.dragon_chain.pos[i] - Vector2(24, 24), Vector2(48, 48)))
	# Perf: chỉ thử giao với mảnh nằm trong các ô lưới thô mà vật động phủ (kết quả y hệt thử mọi mảnh × mọi vật động).
	var n := _pieces.size()
	for i in n:
		_piece_on[i] = 1 if (_piece_static[i] != 0 if i < _piece_static.size() else true) else 0
	for m in movers:
		var cr := _piece_cell_range(m)
		for cy in range(cr.position.y, cr.end.y + 1):
			for cx in range(cr.position.x, cr.end.x + 1):
				for i: int in _piece_grid[cy * _pg_w + cx]:
					if _piece_on[i] == 0 and _piece_rects[i].intersects(m):
						_piece_on[i] = 1
	for i in n:
		var on := _piece_on[i] != 0
		if _pieces[i].visible != on:
			_pieces[i].visible = on


## Perf (giật khung Pixel 3): lưới thô PIECE_CELL px chia mảnh đạo cụ theo ô — mỗi ô giữ chỉ số các mảnh có ô hình chạm ô đó (biên tính
## cả hai đầu). Dựng lười khi bộ mảnh đổi (phòng mới: mảnh đầu là Sprite2D khác hoặc số mảnh khác). Chỉ lọc ứng viên — phép thử
## `Rect2.intersects` giữ nguyên nên kết quả không đổi.
const PIECE_CELL := 32.0
var _pg_w: int = 1
var _pg_h: int = 1
var _piece_grid: Array[PackedInt32Array] = []
var _piece_grid_key: Object = null
var _piece_grid_n: int = -1
var _piece_on: PackedByteArray = PackedByteArray()
var _piece_seen: PackedInt32Array = PackedInt32Array()
var _piece_seen_tag: int = 0
var _movers: Array[Rect2] = []


func _ensure_piece_grid() -> void:
	var key: Object = _pieces[0] if not _pieces.is_empty() else null
	if key == _piece_grid_key and _pieces.size() == _piece_grid_n and _piece_rects.size() == _piece_grid_n:
		return
	_piece_grid_key = key
	_piece_grid_n = _pieces.size()
	_pg_w = maxi(1, ceili(float(ROOM_W) / PIECE_CELL))
	_pg_h = maxi(1, ceili(float(ROOM_H) / PIECE_CELL))
	_piece_grid.clear()
	_piece_grid.resize(_pg_w * _pg_h)
	for j in _piece_grid.size():
		_piece_grid[j] = PackedInt32Array()
	for i in mini(_pieces.size(), _piece_rects.size()):
		var cr := _piece_cell_range(_piece_rects[i])
		for cy in range(cr.position.y, cr.end.y + 1):
			for cx in range(cr.position.x, cr.end.x + 1):
				var cell := _piece_grid[cy * _pg_w + cx]
				cell.append(i)
				_piece_grid[cy * _pg_w + cx] = cell
	_piece_on.resize(_pieces.size())
	_piece_seen.resize(_pieces.size())
	_piece_seen.fill(0)
	_piece_seen_tag = 0


## Ô lưới thô (cột/hàng đầu → `position`, cuối → `end`, cả hai đầu tính) mà ô hình `r` phủ, kẹp vào lưới. Hai ô hình giao nhau luôn có chung
## ít nhất một ô (kẹp đơn điệu), nên lưới chỉ bỏ những cặp chắc chắn không giao.
func _piece_cell_range(r: Rect2) -> Rect2i:
	var x0 := minf(r.position.x, r.end.x)
	var x1 := maxf(r.position.x, r.end.x)
	var y0 := minf(r.position.y, r.end.y)
	var y1 := maxf(r.position.y, r.end.y)
	var cx0 := clampi(floori(x0 / PIECE_CELL), 0, _pg_w - 1)
	var cx1 := clampi(floori(x1 / PIECE_CELL), 0, _pg_w - 1)
	var cy0 := clampi(floori(y0 / PIECE_CELL), 0, _pg_h - 1)
	var cy1 := clampi(floori(y1 / PIECE_CELL), 0, _pg_h - 1)
	return Rect2i(cx0, cy0, cx1 - cx0, cy1 - cy0)


## Chỉ số các mảnh có thể giao `r` (lọc theo lưới thô, không trùng, tăng dần — cùng thứ tự với duyệt mọi mảnh).
func _piece_candidates(r: Rect2) -> PackedInt32Array:
	var out := PackedInt32Array()
	if _pieces.is_empty():
		return out
	_ensure_piece_grid()
	_piece_seen_tag += 1
	var cr := _piece_cell_range(r)
	for cy in range(cr.position.y, cr.end.y + 1):
		for cx in range(cr.position.x, cr.end.x + 1):
			for i: int in _piece_grid[cy * _pg_w + cx]:
				if _piece_seen[i] != _piece_seen_tag:
					_piece_seen[i] = _piece_seen_tag
					out.append(i)
	out.sort()
	return out


## Tỉ lệ thân quái (sprite `s`) bị các mảnh đạo cụ đang bật và đứng TRƯỚC nó (y_sap lớn hơn chân) che — 0..1. Lấy mẫu lưới 7 × 7 trong
## 80% giữa ô hình quái; điểm bị che khi pixel mảnh tại đó đặc (alpha > 0,5 — đọc ảnh tờ mảnh, không theo bbox vì mảnh chéo như xác
## thuyền có bbox rỗng lớn). Không có ảnh CPU thì tính theo giao bbox.
func piece_cover(s: Sprite2D) -> float:
	return _piece_cover(s, -1.0)


## `piece_cover(s) >= ratio` — cùng phép lấy mẫu nhưng DỪNG SỚM khi đã đủ / không thể đủ số điểm bị che (story 007: _update_see_through
## gọi cho mọi quái mỗi khung, 49 mẫu × mảnh phía trước; kết quả bật / tắt bản nhìn xuyên y hệt).
func piece_covers(s: Sprite2D, ratio: float) -> bool:
	return _piece_cover(s, ratio) >= ratio


## `stop_at` < 0: tỉ lệ che đủ 49 mẫu; ≥ 0: trả ngay 1,0 khi số điểm che đủ đạt `stop_at`, 0,0 khi phần còn lại không đủ để đạt.
func _piece_cover(s: Sprite2D, stop_at: float) -> float:
	return _piece_cover_need(s, int(ceil(stop_at * float(COVER_N * COVER_N) - 0.0001)) if stop_at >= 0.0 else -1)


const COVER_N := 7


## Lõi của _piece_cover với ngưỡng số điểm `need` (−1 = đo đủ 49 mẫu). Mảnh phía trước lọc qua lưới thô (`_piece_candidates`, tăng dần
## như duyệt mọi mảnh) — cùng tập, cùng thứ tự nên kết quả y hệt.
func _piece_cover_need(s: Sprite2D, need: int) -> float:
	var r := _sprite_rect(s)
	if r.get_area() <= 0.0:
		return 0.0
	var front: Array[int] = []
	for i: int in _piece_candidates(r):
		var pc := _pieces[i]
		if pc.visible and pc.position.y > s.position.y and _piece_rects[i].intersects(r):
			front.append(i)
	if front.is_empty():
		return 0.0
	if (_piece_mask == null and _piece_img == null) or _piece_regions.size() != _pieces.size():
		var cov := 0.0
		for i in front:
			cov += r.intersection(_piece_rects[i]).get_area()
		return clampf(cov / r.get_area(), 0.0, 1.0)
	var inner := r.grow_individual(-r.size.x * 0.1, -r.size.y * 0.1, -r.size.x * 0.1, -r.size.y * 0.1)
	var isz := _piece_isz
	var hit := 0
	const N := COVER_N
	var seen := 0
	for gy in N:
		for gx in N:
			if need >= 0:
				if hit >= need:
					return 1.0
				if hit + (N * N - seen) < need:
					return 0.0
			seen += 1
			var p := inner.position + inner.size * Vector2((gx + 0.5) / N, (gy + 0.5) / N)
			for i in front:
				var pr := _piece_rects[i]
				if not pr.has_point(p):
					continue
				var tx := _piece_regions[i].position + (p - pr.position) / _k
				if tx.x < 0.0 or tx.y < 0.0 or tx.x >= isz.x or tx.y >= isz.y:
					continue
				if _piece_mask.get_bit(int(tx.x), int(tx.y)) if _piece_mask != null else _piece_img.get_pixel(int(tx.x), int(tx.y)).a > 0.5:
					hit += 1
					break
	return float(hit) / float(N * N)


## Bản sao "nhìn xuyên" cho quái bị che ≥ 30% (chép khung, lật, vị trí, tỉ lệ; alpha theo quái đang hiện).
## Story 007 (CPU Pixel 3: phòng 12 quái lấy mẫu che 12 × 49 điểm mỗi khung): `stagger` = true (gọi từ _process) thì mỗi quái chỉ đo lại độ
## che 1 khung / XUYEN_STAGGER (lệch pha theo ô), giữa hai lần đo dùng kết quả cũ — bản nhìn xuyên vẫn bám vị trí / khung hình mỗi khung, chỉ
## quyết định bật / tắt trễ tối đa 2 khung (33 ms). Ô đổi quái (uid khác) thì đo ngay. Gọi trực tiếp (test) = đo hết như trước.
const XUYEN_STAGGER := 3
var _cover_frame: int = 0
var _cover_uid := PackedInt32Array()
var _cover_on := PackedByteArray()


func _update_see_through(stagger: bool = false) -> void:
	var n := 0
	_cover_frame += 1
	if _cover_uid.size() != _enemy_sprites.size():
		_cover_uid.resize(_enemy_sprites.size())
		_cover_uid.fill(-1)
		_cover_on.resize(_enemy_sprites.size())
	if not _pieces.is_empty():
		for i in _drawn_enemies.size():
			if i >= _enemy_sprites.size() or n >= _xuyen.size():
				break
			var s := _enemy_sprites[i]
			if not s.visible or s.texture == null:
				_cover_uid[i] = -1
				continue
			var uid := _drawn_enemies[i].uid
			if not stagger or _cover_uid[i] != uid or (_cover_frame + i) % XUYEN_STAGGER == 0:
				_cover_uid[i] = uid
				_cover_on[i] = 1 if piece_covers(s, XUYEN_RATIO) else 0
			if _cover_on[i] == 0:
				continue
			var g := _xuyen[n]
			n += 1
			g.texture = s.texture
			g.hframes = s.hframes
			g.vframes = s.vframes
			g.frame = s.frame
			g.flip_h = s.flip_h
			g.offset = s.offset
			g.position = s.position
			g.scale = s.scale
			g.modulate = Color(1, 1, 1, s.modulate.a)
			g.visible = true
	for j in range(n, _xuyen.size()):
		if _xuyen[j].visible:
			_xuyen[j].visible = false
	_update_player_ghost()


## Độ che thân Long Quân (0..1) bởi quái vẽ sau người chơi (chân thấp hơn — y lớn hơn trong lớp xếp theo y) và mảnh trùm chuỗi đốt
## (lớp Chains luôn vẽ trên Entities) — theo giao ô hình, cộng dồn (chặn ở 1).
func enemy_cover() -> float:
	if _player == null or not _player.visible or _player.texture == null:
		return 0.0
	var r := _sprite_rect(_player)
	if r.get_area() <= 0.0:
		return 0.0
	var inner := r.grow_individual(-r.size.x * 0.15, -r.size.y * 0.1, -r.size.x * 0.15, -r.size.y * 0.1)
	var ia := maxf(1.0, inner.get_area())
	var cov := 0.0
	for s in _enemy_sprites:
		if s.visible and s.texture != null and s.position.y > _player.position.y:
			var sr := _sprite_rect(s)
			var o := sr.grow_individual(-sr.size.x * 0.12, -sr.size.y * 0.12, -sr.size.x * 0.12, 0.0)   # bỏ lề trong suốt của khung
			if o.intersects(inner):
				cov += o.intersection(inner).get_area() / ia
	if _chains != null:
		for br: Rect2 in _chains.boss_rects():
			if br.intersects(inner):
				cov += br.intersection(inner).get_area() / ia
	return clampf(cov, 0.0, 1.0)


## Độ che tổng: quái / trùm (enemy_cover) + mảnh đạo cụ đứng trước (piece_cover).
func player_cover() -> float:
	if _player == null or not _player.visible or _player.texture == null:
		return 0.0
	var cov := enemy_cover()
	if not _pieces.is_empty():
		cov += piece_cover(_player)
	return clampf(cov, 0.0, 1.0)


## `player_cover() >= ratio` khi đã biết `ec` = enemy_cover(): cùng biểu thức clampf(ec + che mảnh, 0, 1) >= ratio, nhưng lấy mẫu mảnh dừng
## sớm ở số điểm tối thiểu `need` (tìm đúng bằng chính biểu thức đó nên không lệch làm tròn).
func _player_covers(ec: float, ratio: float) -> bool:
	if _player == null or not _player.visible or _player.texture == null:
		return 0.0 >= ratio
	if _pieces.is_empty():
		return clampf(ec, 0.0, 1.0) >= ratio
	var nn := COVER_N * COVER_N
	var need := -1
	for h in nn + 1:
		if clampf(ec + float(h) / float(nn), 0.0, 1.0) >= ratio:
			need = h
			break
	if need < 0:
		return false
	return clampf(ec + _piece_cover_need(_player, need), 0.0, 1.0) >= ratio


func _update_player_ghost() -> void:
	if _player_ghost == null:
		return
	var mode := ""
	# Perf: enemy_cover đo MỘT lần mỗi khung (trước đây hai lần — lần nữa trong player_cover); độ che mảnh đạo cụ dừng sớm khi đã đủ /
	# không thể đủ ngưỡng (_player_covers) — quyết định y hệt `player_cover() >= XUYEN_RATIO`.
	var ec := enemy_cover()
	if ec >= PLAYER_TOP_RATIO or (_t < _land_mark_until and _player.visible):
		mode = "tren"
	elif _player_covers(ec, XUYEN_RATIO):
		mode = "muc"
	var on := mode != ""
	if mode != _player_ghost_mode:
		_player_ghost_mode = mode
		if on:
			_player_ghost.material = _ghost_top_material() if mode == "tren" else _player_ink_mat
	if on:
		_player_ghost.texture = _player.texture
		_player_ghost.region_enabled = _player.region_enabled
		_player_ghost.region_rect = _player.region_rect
		_player_ghost.hframes = _player.hframes
		_player_ghost.vframes = _player.vframes
		_player_ghost.frame = _player.frame
		_player_ghost.flip_h = _player.flip_h
		_player_ghost.offset = _player.offset
		_player_ghost.position = _player.position
		_player_ghost.scale = _player.scale
		_player_ghost.modulate = Color(1, 1, 1, _player.modulate.a)
	if _player_ghost.visible != on:
		_player_ghost.visible = on


## Bản in lại "tren" (đủ màu + viền nghệ). Có trang phục: in lại bằng material trang phục (đúng màu đang mặc; bỏ viền nghệ — shader viền
## giữ màu gốc của tờ, in đè màu gốc lên người chơi đang mặc màu khác sẽ sai hơn mất viền).
func _ghost_top_material() -> Material:
	return costume_material if costume_material != null else _player_top_mat


## Độ đậm sprite Long Quân đang vẽ: 0 = không vẽ (Hóa Rồng / ẩn), ngược lại alpha (nhấp nháy bất tử ≥ BLINK_ALPHA) — test.
func player_sprite_alpha() -> float:
	if _player == null or not _player.visible or _player.texture == null:
		return 0.0
	return _player.modulate.a


## Bản nhìn xuyên của Long Quân đang bật (test).
func player_ghost_visible() -> bool:
	return _player_ghost != null and _player_ghost.visible


## Kiểu bản in lại Long Quân đang bật: "tren" (đủ màu trên quái / trùm), "muc" (bóng mực sau đạo cụ), "" (tắt) — test.
func player_ghost_mode() -> String:
	return _player_ghost_mode if player_ghost_visible() else ""


## Số bản "nhìn xuyên" đang bật (test).
func see_through_count() -> int:
	var n := 0
	for g in _xuyen:
		n += 1 if g.visible else 0
	return n


## Số mảnh đạo cụ đang bật (test).
func visible_piece_count() -> int:
	var n := 0
	for sp in _pieces:
		n += 1 if sp.visible else 0
	return n


## Vò sành / vò dầu / sò: Sprite2D trong lớp xếp theo y, chân `chan_px` = giữa đáy ô (y = đáy ô − 2 px logic).
func _add_prop(c: Vector2i, key: String, kind: String) -> void:
	var tex := _load_tex(key)
	if tex == null:
		return
	var meta: Dictionary = frames.get(key, {})
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.hframes = int(meta.get("cot", 1))
	var k := UiKit.ti_le(meta)
	sp.scale = Vector2(k, k)
	sp.offset = -_vec(meta.get("chan_px", [48, 104]))
	sp.position = Vector2((c.x + 0.5) * T, (c.y + 1) * T - 2)
	_add_room_node(sp, _entities)
	_props[c] = {"spr": sp, "kind": kind, "key": key, "broken": false, "anims": meta.get("hoat_canh", {})}


## Khói hương (Miếu): hạt giấy điệp bốc chậm, lắc ngang, tan (alpha 0,4 → 0) — in mờ, không quầng.
func _make_smoke(big: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.name = "KhoiHuong"
	p.emitting = false
	p.amount = 12 if big else 6
	p.lifetime = 2.6
	p.direction = Vector2.UP
	p.spread = 10.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 7.0
	p.initial_velocity_max = 10.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(4 if big else 1.5, 0.5)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var g := Gradient.new()
	g.set_color(0, Color(UiKit.TRANG, 0.45))
	g.set_color(1, Color(UiKit.GIAY_TOI, 0.0))
	p.color_ramp = g
	return p


## Bóng Ngư Tinh dưới nước (D2 `dong[bong_ngu_tinh]`): lướt dọc `vung` mỗi ~20 s (≤ 8 px/s), chỉ hiện trên ô `~` (cắt theo ô).
func _setup_ghost(dn: Dictionary, g: Grid) -> void:
	var path := "res://assets/" + str(dn.get("anh", "vat_the/bong_ngu_tinh.png"))
	if not ResourceLoader.exists(path):
		return
	var tex := load(path) as Texture2D
	var v: Array = dn.get("vung", [0, 0, 32, 32])
	var vung := Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3]))
	var k := minf(1.0, vung.size.x / (tex.get_width() * _k)) * _k
	var water: Array[Rect2] = []
	for y in Grid.H:
		for x in Grid.W:
			if g.tile(Vector2i(x, y)) == Grid.DEEP:
				var r := Rect2(x * T, y * T, T, T)
				if r.intersects(vung.grow(64)):
					water.append(r)
	_ghost = {"tex": tex, "vung": vung, "k": k, "period": float(dn.get("chu_ky_s", 20.0)), "water": water}


func _update_props(w: World, delta: float) -> void:
	if _pending or w.grid == null:
		return
	var pr := w.props
	var g := w.grid
	for c: Vector2i in _props:
		var it: Dictionary = _props[c]
		var sp: Sprite2D = it["spr"]
		var anims: Dictionary = it["anims"]
		var i := c.y * Grid.W + c.x
		var frame := 0
		match str(it["kind"]):
			"vo":
				if g.tile(c) != Grid.CRATE:
					frame = _anim_frame(anims, "vo", 3)
					_to_floor(it)
				else:
					var hp := int(pr.hp[i]) if pr != null and i < pr.hp.size() else 3
					frame = _anim_frame(anims, "hp%d" % clampi(hp, 1, 3), 3 - clampi(hp, 1, 3))
			"vo_dau":
				var lit := pr != null and i < pr.fuse.size() and pr.fuse[i] > 0
				_set_lit(it, lit)   # vò cháy là vò ĐÃ VỠ (ô không còn OIL_JAR) đang chờ nổ
				if lit:
					var fr: Array = anims.get("chay", [2, 3])
					frame = int(fr[int(_t * 8.0) % fr.size()])
				elif g.tile(c) != Grid.OIL_JAR:
					frame = _anim_frame(anims, "no", 4)
					_to_floor(it)
				else:
					var hp2 := int(pr.hp[i]) if pr != null and i < pr.hp.size() else 2
					frame = _anim_frame(anims, "hp2" if hp2 >= 2 else "hp1", 0 if hp2 >= 2 else 1)
			"cong":
				if g.tile(c) != Grid.SLUICE:
					frame = _anim_frame(anims, "vo", 3)
					_to_floor(it)
				else:
					var hp3 := int(pr.hp[i]) if pr != null and i < pr.hp.size() else 3
					frame = _anim_frame(anims, "hp%d" % clampi(hp3, 1, 3), 3 - clampi(hp3, 1, 3))
			"bay_kep":
				frame = _anim_frame(anims, "mo", 0) if g.tile(c) == Grid.TRAP else _anim_frame(anims, "sap", 1)
				# Story 007 (chơi thử chương 2 lượt 2 B lỗi 5): bẫy còn giương mà người chơi trong TRAP_NEAR_PX thì răng lóe (nhấp sáng 6 Hz).
				sp.self_modulate = trap_flash(g.tile(c) == Grid.TRAP, Grid.cell_center(c).distance_to(w.player.pos), _t)
			"trong":
				frame = _anim_frame(anims, drum_state(drum_ai(w), w, c), 0)
			"chum":
				var cl: Array = anims.get(drum_state(drum_ai(w), w, c), anims.get("tat", [0]))
				frame = int(cl[int(_t * 3.0) % cl.size()]) if not cl.is_empty() else 0
			"tre":
				var tl: Array = anims.get(tre_state(w, c), anims.get("tat", [0]))
				frame = int(tl[int(_t * 3.0) % tl.size()]) if not tl.is_empty() else 0
			"chieng":
				frame = _anim_frame(anims, gong_state(pr, g.gong_cells.find(c)), 0)
			"re":
				var st_re := root_state(pr, g, c)
				sp.visible = st_re != ""
				if st_re == "tuong" and not _root_up_t.has(c):
					_root_up_t[c] = _t
				elif st_re != "tuong":
					_root_up_t.erase(c)
				if st_re == "tuong" and _t - float(_root_up_t.get(c, _t)) < ROOT_RISE_S:
					st_re = "troi"
				var fr_re: Array = anims.get(st_re, [0]) if st_re != "" else [0]
				frame = int(fr_re[int(_t * 6.0) % fr_re.size()]) if not fr_re.is_empty() else 0
			"so":
				var st := pr.clam_state if pr != null else Props.Clam.CLOSED
				var used := pr != null and i < pr.clam_used.size() and pr.clam_used[i] != 0
				match st:
					Props.Clam.AJAR:
						frame = _anim_frame(anims, "he", 1)
					Props.Clam.OPEN:
						frame = _anim_frame(anims, "mo_het_ngoc" if used else "mo", 3 if used else 2)
					_:
						frame = _anim_frame(anims, "khep", 0)
		sp.frame = clampi(frame, 0, sp.hframes - 1)
		var ht := _t - float(_prop_hit_t.get(c, -10.0))
		var base := Vector2((c.x + 0.5) * T, (c.y + 1) * T - 2)
		sp.position = base + (Vector2(sin(ht * 90.0) * 1.2 * (1.0 - ht / PROP_SHAKE_S), 0) if ht < PROP_SHAKE_S else Vector2.ZERO)
	for f in _fires:
		f.frame = int((_t + float(f.get_meta("pha", 0.0))) * 8.0) % maxi(1, f.hframes)
	for rc: Vector2i in _reeds:
		var fs: Variant = _reeds[rc].get("fire")
		if fs is Sprite2D:
			(fs as Sprite2D).frame = int((_t + float((fs as Sprite2D).get_meta("pha", 0.0))) * 8.0) % maxi(1, (fs as Sprite2D).hframes)
	# Triều: khô 0 → ngập 1 trong 0,3 s, rút dần 0,8 s; báo trước = bọt nhấp ~4 Hz
	if _tide.texture != null and pr != null:
		var target := 1.0 if pr.tide_state == Props.Tide.WET else 0.0
		_tide_a = move_toward(_tide_a, target, delta / (TIDE_RISE_S if target > _tide_a else TIDE_FALL_S))
		_tide.visible = _tide_a > 0.001
		_tide.modulate.a = _tide_a
		var warn := pr.tide_state == Props.Tide.WARN
		_tide_foam.visible = _tide_foam.texture != null and (warn or _tide_a > 0.001 and _tide_a < 0.999)
		_tide_foam.modulate.a = (0.55 + 0.45 * absf(sin(_t * TAU * 2.0))) if warn else _tide_a * (1.0 - _tide_a) * 2.0
	# Lấp lánh ngọc trai
	if not _sparkles.is_empty():
		_sparkle_t -= delta
		if _sparkle_t <= 0.0:
			_sparkle_t = 1.1 + randf() * 0.8
			for s in _sparkles:
				fx_under.play("nhat", s + Vector2(randf_range(-6, 6), randf_range(-4, 4)), "", 0.0, 0.7, 0.85)


## Ô lau bắt lửa (chương 2): than hồng (khung 0 của c2_tro_lau) trên sàn đè lau đã nướng + ngọn lửa nhấp (lua.png nhỏ) xếp theo y.
## Dải đỏ của ô là Telegraph `dai` của lõi (TelegraphView vẽ) — ở đây chỉ là hình.
func _reed_burning(c: Vector2i) -> void:
	if _reeds.has(c):
		return
	var item := {"ash": null, "fire": null}
	var atex := _load_tex(KEY_REED_ASH)
	if atex != null:
		var meta: Dictionary = frames.get(KEY_REED_ASH, {})
		var a := Sprite2D.new()
		a.texture = atex
		a.centered = false
		a.hframes = int(meta.get("cot", 2))
		var k := UiKit.ti_le(meta)
		a.scale = Vector2(k, k)
		a.position = Vector2(c.x * T, c.y * T)
		a.frame = 0
		_add_room_node(a, _floor)
		item["ash"] = a
	var ftex := _load_tex(KEY_FIRE)
	if ftex != null:
		var finfo: Dictionary = frames.get(KEY_FIRE, {})
		var f := Sprite2D.new()
		f.texture = ftex
		f.centered = false
		f.hframes = int(finfo.get("cot", 4))
		var kf := UiKit.ti_le(finfo) * REED_FIRE_SCALE
		f.scale = Vector2(kf, kf)
		f.offset = -_vec(finfo.get("chan_px", [48, 136]))
		f.position = Vector2((c.x + 0.5) * T, (c.y + 1) * T - 3)
		f.set_meta("pha", randf() * 4.0)
		_add_room_node(f, _entities)
		item["fire"] = f
	_reeds[c] = item


func _reed_burnt(c: Vector2i) -> void:
	if not _reeds.has(c):
		_reed_burning(c)
	var item: Dictionary = _reeds[c]
	var f: Variant = item.get("fire")
	if f is Sprite2D and is_instance_valid(f):
		(f as Sprite2D).visible = false
	item["fire"] = null
	var a: Variant = item.get("ash")
	if a is Sprite2D and is_instance_valid(a):
		(a as Sprite2D).frame = mini(1, (a as Sprite2D).hframes - 1)


## Số ô lau đang cháy có ngọn lửa trên view (test).
func burning_reed_count() -> int:
	var n := 0
	for c: Vector2i in _reeds:
		if _reeds[c].get("fire") != null:
			n += 1
	return n


## Ô vò đã vỡ / vò dầu đã nổ: mảnh vỡ / vết cháy nằm dưới đất tới hết phòng → chuyển sprite sang lớp sàn (không xếp theo y nữa).
func _to_floor(it: Dictionary) -> void:
	if bool(it["broken"]):
		return
	it["broken"] = true
	var sp: Sprite2D = it["spr"]
	var par := sp.get_parent()
	if par == _entities or par == _lit_layer:
		par.remove_child(sp)
		_floor.add_child(sp)


## Vò dầu đang cháy: sang lớp VoDauChay (trên người chơi + quái); tắt bấc (chưa nổ) thì về lớp xếp theo y.
func _set_lit(it: Dictionary, lit: bool) -> void:
	if bool(it["broken"]):
		return
	var sp: Sprite2D = it["spr"]
	var want := _lit_layer if lit else _entities
	var par := sp.get_parent()
	if par != want and (par == _entities or par == _lit_layer):
		par.remove_child(sp)
		want.add_child(sp)


## Số vò dầu đang cháy nằm trên lớp nhân vật (test).
func lit_jar_count() -> int:
	return _lit_layer.get_child_count() if _lit_layer != null else 0


static func _anim_frame(anims: Dictionary, name: String, fb: int) -> int:
	var fr: Variant = anims.get(name, null)
	if fr is Array and not (fr as Array).is_empty():
		return int(fr[0])
	return fb


# =====================================================================================================
# Người chơi, quái, cửa
# =====================================================================================================

## Gắn tờ `key` (khung_hinh.json) vào sprite người chơi: texture, lưới khung, tỉ lệ, gốc chân.
func _apply_player_sheet(key: String) -> void:
	var tex := _load_tex(key)
	if tex == null:
		return
	var pinfo: Dictionary = frames.get(key, {})
	_player_key = key
	_player.texture = tex
	_player.hframes = int(pinfo.get("cot", 10))
	_player.vframes = int(pinfo.get("hang", 3))
	_player.scale = Vector2(UiKit.ti_le(pinfo), UiKit.ti_le(pinfo))
	_player.offset = -_vec(pinfo.get("chan", [96, 184]))


## Tờ người chơi cho lượt (1.1): Âu Cơ nếu `player.is_au_co()` và tờ có trong khung_hinh.json, không thì Long Quân.
## 1.2: Thánh Gióng → `thanh_giong.png` (tờ chưa có → Long Quân).
func player_sheet_key(p: Player) -> String:
	if p != null and p.is_thanh_giong() and frames.has(KEY_THANH_GIONG):
		return KEY_THANH_GIONG
	return KEY_AU_CO if p != null and p.is_au_co() and frames.has(KEY_AU_CO) else KEY_PLAYER


## Gióng thua (1.2, docs/11 §2 #5): mức tan thành mực 0 → 1 theo giây từ lúc vào trạng thái DEAD (MUC_TAN_S). Ví dụ: `muc_tan_level(0.8)` → 0.5.
static func muc_tan_level(seconds: float) -> float:
	return clampf(seconds / MUC_TAN_S, 0.0, 1.0)


## Material tan thành mực (shader `muc_tan`, tham số `tan`) — một bản dùng chung, dựng lần đầu Gióng thua.
func muc_tan_material(level: float) -> ShaderMaterial:
	if _muc_tan_mat == null and ResourceLoader.exists(MUC_TAN_SHADER):
		_muc_tan_mat = ShaderMaterial.new()
		_muc_tan_mat.shader = load(MUC_TAN_SHADER) as Shader
	if _muc_tan_mat != null:
		_muc_tan_mat.set_shader_parameter("tan", level)
	return _muc_tan_mat


func _update_player(w: World, lag: float) -> void:
	var p := w.player
	var want_key := player_sheet_key(p)
	if want_key != _player_key:
		_apply_player_sheet(want_key)
	var pinfo: Dictionary = frames.get(_player_key, {})
	var anims: Dictionary = pinfo.get("hoat_canh", {})
	var fps: Dictionary = pinfo.get("fps_goi_y", {})
	var k := UiKit.ti_le(pinfo) if pinfo.has("ti_le") else 1.0
	if p.state != _player_state:
		_player_state = p.state
		_player_state_t = _t
	var el := _t - _player_state_t
	var up := p.facing.y < -0.2
	var sfx := "_len" if up else "_xuong"
	var frame := 0
	var bob := 0.0
	var weapon_col := 0                  # 0 cầm, 1 ném (gồng), -1 ẩn (lao đã bay)
	match p.state:
		Player.State.DEAD:
			# Gióng (1.2): `tan_muc` = dáng đứng tan thành mực, không ngã (docs/11 §2 #5); người khác: `chet`.
			var l: Array = anims.get("tan_muc" if p.is_thanh_giong() else "chet", anims.get("chet", [20]))
			frame = int(l[mini(int(el * float(fps.get("chet", 6))), l.size() - 1)])
			weapon_col = -1
		Player.State.WINDUP:
			var l: Array = anims.get("nem" + sfx, [6])
			frame = int(l[0])
			weapon_col = 1
		Player.State.ATTACKING:
			var l: Array = anims.get("nem" + sfx, [6, 7, 8])
			var i := mini(1 + int(el * float(fps.get("nem", 16))), l.size() - 1)
			frame = int(l[i])
			weapon_col = 1 if i == 0 else -1
		Player.State.MOVING:
			var l: Array = anims.get("chay" + sfx, [2, 3, 4, 5])
			var i := int(el * float(fps.get("chay", 10))) % l.size()
			frame = int(l[i])
			bob = -1.0 if i % 2 == 1 else 0.0     # nhún 1 px logic bằng code (khung chạy không vẽ sẵn nhún)
		Player.State.DRAGON:
			weapon_col = -1
			if p.is_au_co():   # Áo Lông Tiên: khung áo lông xoè (tờ Long Quân không có → đứng / chạy)
				var al: Array = anims.get("ao_long" + sfx, anims.get(("chay" if p.vel != Vector2.ZERO else "dung") + sfx, [0]))
				frame = int(al[int(_t * float(fps.get("chay", 10))) % al.size()])
				bob = -1.0 if int(_t * 4.0) % 2 == 1 else 0.0
		_:
			var l: Array = anims.get("dung" + sfx, [0, 1])
			frame = int(l[int(_t * float(fps.get("dung", 2))) % l.size()])
	if p.state != Player.State.DEAD and _t - _player_hit_t < 0.15:
		var l: Array = anims.get("trung" + sfx, [9])
		frame = int(l[0])
		weapon_col = 0
	_player.frame = clampi(frame, 0, _player.hframes * _player.vframes - 1)
	if absf(p.facing.x) > 0.05:
		_player.flip_h = p.facing.x < 0.0
	_player_shift = -p.vel * lag
	_player_base = p.pos - p.vel * lag
	if _pending:
		# Chưa có phòng (lượt mở lại khi đang chờ hồi sinh): Long Quân quỳ ở ô xuất phát giữa nước dâng, không ở (0, 0).
		_player_base = Vector2(w.grid.player_start) * T + Vector2(T / 2.0, T / 2.0)
	var tam := _vec(pinfo.get("tam_hitbox", [96, 134]))
	var chan := _vec(pinfo.get("chan", [96, 184]))
	_player.position = _player_base + (chan - tam) * k + Vector2(0, bob)
	# Nhấp nháy suốt thời gian bất tử (02 §12) bằng ĐỘ MỜ, không bao giờ ẩn hẳn (GĐMT lượt 1 C1: ẩn sprite 0,4–0,5 s liền đúng lúc
	# đang bị bắn — HUONG §6.4 "tìm ra nhân vật trong 0,2 s"). Nhịp tắt: alpha BLINK_ALPHA. Hóa Rồng: Long Quân thành rồng (ChainView vẽ).
	var blink := p.invuln_steps > 0 and p.state != Player.State.DEAD and p.state != Player.State.DRAGON
	_player.visible = p.state != Player.State.DRAGON or p.is_au_co()   # Áo Lông Tiên: nàng vẫn đi bộ trên màn (không thành rồng)
	_player.modulate = Color(1, 1, 1, BLINK_ALPHA if blink and int(_t * 15.0) % 2 == 1 else 1.0)
	# Trúng đòn: chớp "in bản trắng" 60 ms trước khi nhấp nháy bất tử — đòn trúng "đập" vào mắt người chơi (02 §12).
	_player.material = _flash_mat if p.state != Player.State.DEAD and _t - _player_hit_t < 0.06 else \
		(costume_material if not p.is_au_co() and not p.is_thanh_giong() else null)
	if p.state == Player.State.DEAD and p.is_thanh_giong():
		_player.material = muc_tan_material(muc_tan_level(el))   # mờ dần thành mực (không cảnh chết)
	_weapon_row = weapon_row(w.state.weapon_id if w.state != null else "lao_dong")
	_update_weapon(pinfo, weapon_col)
	_update_stick(w, pinfo)


## Hàng của vũ khí `id` trong tờ cầm tay (khung_hinh.json › vu_khi_tay › `vu_khi`: 0 lao_dong, 1 no_dong, 2 riu_xeo, 3 long_chau); không có
## trong danh sách → 0 (Lao Đồng). Khung vẽ = hàng × cot + cột (cầm / ném). Ví dụ: `weapon_row("long_chau")` → 3.
func weapon_row(id: String) -> int:
	var list: Array = (frames.get(KEY_WEAPON, {}) as Dictionary).get("vu_khi", [])
	return maxi(0, list.find(id))


var _weapon_row: int = 0

## Vũ khí cầm tay (khung_hinh.json › vu_khi_tay, hàng theo vũ khí đang cầm — `_weapon_row`): `neo_cam[cột]` trùng `neo_tay[khung]` của Long Quân, lật cùng nhân vật. Toạ độ con
## của _player = px texture (ăn scale của cha).
func _update_weapon(pinfo: Dictionary, col: int) -> void:
	if _weapon.texture == null or col < 0:
		_weapon.visible = false
		return
	var winfo: Dictionary = frames.get(KEY_WEAPON, {})
	var hands: Array = pinfo.get("neo_tay", [])
	var grips: Array = winfo.get("neo_cam", [[96, 120], [96, 120]])
	if _player.frame >= hands.size() or col >= grips.size():
		_weapon.visible = false
		return
	var hand: Array = hands[_player.frame]
	if float(hand[0]) == 0.0 and float(hand[1]) == 0.0:
		_weapon.visible = false    # khung không có neo (chết)
		return
	var grip: Array = grips[col]
	var pk := UiKit.khung_px(pinfo, Vector2i(192, 192))
	var wk := UiKit.khung_px(winfo, Vector2i(192, 192))
	var hx := float(hand[0])
	var gx := float(grip[0])
	if _player.flip_h:
		hx = float(pk.x) - 1.0 - hx
		gx = float(wk.x) - 1.0 - gx
	_weapon.flip_h = _player.flip_h
	_weapon.frame = clampi(_weapon_row * _weapon.hframes + col, 0, _weapon.hframes * _weapon.vframes - 1)
	_weapon.position = _player.offset + Vector2(hx - gx, float(hand[1]) - float(grip[1]))
	_weapon.visible = true


## Chương của VẬT + nền (1.1, docs/10 §4 #14): chương 4 dùng lại bố cục, nền và lớp vỏ vật của chương 3 (`vat_the.json › theo_chuong.4`
## = chương 3: `t` là rễ, `n` là dây leo đã nướng, `o x z` là gốc mục / nấm / tổ ong). Ví dụ: `props_chapter(4)` → 3, `props_chapter(2)` → 2.
## 1.2 (docs/11 §2 #11): đọc `vat_the.json › theo_chuong.<ch>.vo_chuong` (số chương mượn lớp vỏ vật) nếu dữ liệu có; không có khóa thì
## chương 4 → 3 (như 1.1), chương khác giữ nguyên (chương 5 dùng bố cục c1 → vỏ chương 1 khi luồng A chưa ghi khóa).
static func props_chapter(ch: int, rules: RulesData = null) -> int:
	var r := rules if rules != null else RulesData.get_default()
	var tc: Variant = r.props.get("theo_chuong", {}) if r != null and r.props is Dictionary else {}
	if tc is Dictionary:
		var row: Variant = (tc as Dictionary).get(str(ch), null)
		if row is Dictionary and (row as Dictionary).has("vo_chuong"):
			return int((row as Dictionary)["vo_chuong"])
	return 3 if ch == 4 else ch


## Sơ đồ gốc của nền nướng: `phong.json › nen` dạng "../c3_01/nen.png" (c4_01 mượn nền c3_01) → "c3_01"; nền riêng → `map_id`.
static func art_source_id(art: Dictionary, map_id: String) -> String:
	var nen := str(art.get("nen", ""))
	if nen.begins_with("../"):
		var parts := nen.split("/")
		if parts.size() >= 2 and parts[1] != "":
			return parts[1]
	return map_id


## AI Giao Long (chum mực + Hình Rồng: có `hinh_rong_active`) của trùm còn sống; null nếu không có. Trùm bụi tre (1.2) không tính.
static func giao_long_ai(w: World) -> Object:
	if tre_ai(w) != null:
		return null
	var a := drum_ai(w)
	return a if a != null and a.has_method("hinh_rong_active") else null


## AI trùm bụi tre (1.2 Yêu Khói Binh, luồng A — docs/11 §2 #9): AI có drum_cells / drum_until của trùm id `yeu_khoi_binh` (so chuỗi,
## không cần lớp YeuKhoiBinhAI khi biên dịch) hoặc AI có hàm `tre_nga_active`; null nếu không có.
static func tre_ai(w: World) -> Object:
	if w == null:
		return null
	for e in w.enemies:
		if not e.alive:
			continue
		for a in e.ai:
			if a == null or a.get("drum_until") == null or a.get("drum_cells") == null:
				continue
			if a.has_method("tre_nga_active") or str(e.kind) == TRE_BOSS_ID or str(e.kind).begins_with(TRE_BOSS_ID):
				return a
	return null


## Phòng có bụi tre (1.2): trùm của phòng là `yeu_khoi_binh` (RoomRunner.boss_id), hoặc phòng trùm chương 5 (`c5_*tru`) khi chưa rõ trùm.
static func is_tre_room(w: World) -> bool:
	if w == null or w.room == null:
		return false
	if w.room.boss_id.begins_with(TRE_BOSS_ID):
		return true
	return w.state != null and w.state.chapter == 5 and w.room.map_id.begins_with("c5_") and w.room.map_id.ends_with("tru")


## Khung bụi tre ô c (`vat_the/bui_tre.png`): đang mang Tre Ngà và đây là bụi vừa nhổ → nho; bụi đang sáng → sang; còn lại tat.
## Ví dụ: không có trùm → "tat".
static func tre_state(w: World, c: Vector2i) -> String:
	var a := tre_ai(w)
	if a == null:
		return "tat"
	var i := (a.get("drum_cells") as Array).find(c)
	if i >= 0 and tre_nga_on(w):
		for f: String in ["tre_last", "chum_last"]:
			if a.get(f) != null and int(a.get(f)) == i:
				return "nho"
	var st := drum_state(a, w, c)
	return "sang" if st == "sang" or st == "rung" else "tat"


## Đang mang Tre Ngà (1.2): AI trùm bụi tre `tre_nga_active(world)` (hoặc `hinh_rong_active` nếu A dùng lại tên của GiaoLongAI).
static func tre_nga_on(w: World) -> bool:
	var a := tre_ai(w)
	if a == null:
		return false
	if a.has_method("tre_nga_active"):
		return bool(a.call("tre_nga_active", w))
	return a.has_method("hinh_rong_active") and bool(a.call("hinh_rong_active", w))


## Giây Tre Ngà còn lại (0 khi không mang).
static func tre_nga_left(w: World) -> float:
	var a := tre_ai(w)
	if a == null or not tre_nga_on(w):
		return 0.0
	for m: String in ["tre_nga_left", "hinh_rong_left"]:
		if a.has_method(m):
			return float(a.call(m, w))
	return 0.0


## Ô bụi tre đang sáng (chỗ cần tới) của AI `a` (trường `chum_lit` hoặc `tre_lit`); -1 nếu không có.
static func tre_lit_index(a: Object) -> int:
	if a == null:
		return -1
	for f: String in ["tre_lit", "chum_lit"]:
		if a.get(f) != null:
			return int(a.get(f))
	return -1


## Đang mang Hình Rồng (GiaoLongAI.hinh_rong_active) — view vẽ vân mực chàm quanh người chơi.
static func hinh_rong_on(w: World) -> bool:
	var a := giao_long_ai(w)
	return a != null and bool(a.call("hinh_rong_active", w))


## AI giữ 4 trống đồng (MocTinhAI: có `drum_until`) của trùm còn sống; null nếu không có.
static func drum_ai(w: World) -> Object:
	if w == null:
		return null
	for e in w.enemies:
		if e.alive:
			for a in e.ai:
				if a != null and a.get("drum_until") != null and a.get("drum_cells") != null:
					return a
	return null


## Khung trống đồng ô c (vat_the/trong_dong.png `hoat_canh`): không có trùm → tat; đang nghỉ / phá giáp (drums_ready false) → nghi;
## đang sáng → sang (vừa vung dùi vào đúng trống này → rung); còn lại tat.
static func drum_state(ai: Object, w: World, c: Vector2i) -> String:
	if ai == null:
		return "tat"
	var cells: Array = ai.get("drum_cells")
	var i := cells.find(c)
	if ai.has_method("drums_ready") and not bool(ai.call("drums_ready", w)):
		return "nghi"
	if i >= 0 and ai.has_method("drum_lit") and bool(ai.call("drum_lit", i, w)):
		if int(ai.get("swing_drum") if ai.get("swing_drum") != null else -1) == i and int(ai.get("swing_steps") if ai.get("swing_steps") != null else 0) > 0:
			return "rung"
		return "sang"
	return "tat"


## Dùi trống (chương 3): MocTinhAI.swing_steps > 0 → giấu vũ khí cầm tay, vẽ dùi ở cùng neo tay — nửa đầu 'giơ', nửa sau 'gõ'.
func _update_stick(w: World, pinfo: Dictionary) -> void:
	if _stick == null or _stick.texture == null:
		return
	var ai := drum_ai(w)
	var left := int(ai.get("swing_steps")) if ai != null and ai.get("swing_steps") != null else 0
	if left <= 0 or w.player.state == Player.State.DRAGON or w.player.state == Player.State.DEAD:
		_stick.visible = false
		return
	var hands: Array = pinfo.get("neo_tay", [])
	if _player.frame >= hands.size():
		_stick.visible = false
		return
	var hand: Array = hands[_player.frame]
	var sinfo: Dictionary = frames.get(KEY_STICK, {})
	var grips: Array = sinfo.get("neo_cam", [[80, 80], [80, 80]])
	var total := maxi(1, World.steps(0.15))
	var col := 0 if left > total / 2 else 1
	var grip: Array = grips[mini(col, grips.size() - 1)]
	var pk := UiKit.khung_px(pinfo, Vector2i(192, 192))
	var sk := UiKit.khung_px(sinfo, Vector2i(160, 160))
	var hx := float(hand[0])
	var gx := float(grip[0])
	if _player.flip_h:
		hx = float(pk.x) - 1.0 - hx
		gx = float(sk.x) - 1.0 - gx
	_stick.flip_h = _player.flip_h
	_stick.frame = col
	_stick.position = _player.offset + Vector2(hx - gx, float(hand[1]) - float(grip[1]))
	_stick.visible = true
	_weapon.visible = false


func _info_for(kind: String) -> Dictionary:
	if _enemy_info.has(kind):
		return _enemy_info[kind]
	var info := {}
	for ch: String in ["c1_", "c2_", "c3_", ""]:
		var key := "quai/%s%s.png" % [ch, kind]
		if ResourceLoader.exists("res://assets/" + key):
			var meta: Dictionary = frames.get(key, {})
			var kp := UiKit.khung_px(meta)
			var tam := UiKit.tam_px(meta)
			var colors: Array = []
			for hex: String in meta.get("mau_hat_hex", []):
				colors.append(Color(hex))
			if colors.is_empty():
				colors = [UiKit.MUC, UiKit.SON]
			info = {"tex": load("res://assets/" + key), "w": kp.x, "h": kp.y, "cols": int(meta.get("cot", 1)),
				"tam": tam, "chan": _vec(meta.get("chan_px", null), Vector2(tam.x, float(kp.y) - 4.0)),
				"anims": meta.get("hoat_canh", {}), "fps": meta.get("fps_goi_y", {}), "k": UiKit.ti_le(meta),
				"colors": colors, "flip_right": str(meta.get("huong_ve", "phai")) == "phai", "flying": bool(meta.get("bay", false))}
			break
	if info.is_empty():
		var tkey := "trum/%s.png" % kind
		var tmeta: Dictionary = frames.get(tkey, {})
		var cols: Array = []
		for cname: String in tmeta.get("mau_hat_hex", []):
			cols.append(Color(cname))
		if not cols.is_empty():
			info = {"colors": cols, "tex": null}
	_enemy_info[kind] = info
	return info


## Tên tờ quái của e: bóng giả (`Enemy.vars.gia`, 03 §2.2 Hồ Ly; `vars.bong_gia` = hai bóng giả Hồ Ly gọi ra, cùng kind `ho_ly`,
## ban_thang.gd) dùng tờ `<kind>_gia` nếu có (quai/c2_ho_ly_gia.png: cùng cỡ, KHÔNG lửa cáo ở chóp đuôi — dấu hiệu bản thật duy nhất).
## Kind đã là `<id>_gia` thì tự tìm đúng tờ.
func sprite_kind(e: Enemy) -> String:
	if (bool(e.vars.get("gia", false)) or bool(e.vars.get("bong_gia", false))) and not e.kind.ends_with("_gia"):
		var gk := e.kind + "_gia"
		if not _info_for(gk).is_empty() and _info_for(gk).get("tex") != null:
			return gk
	return e.kind


func _colors_for(kind: String) -> Array:
	var info := _info_for(kind)
	var c: Array = info.get("colors", [])
	return c if not c.is_empty() else [UiKit.MUC, UiKit.SON]


func _update_enemies(w: World, lag: float) -> void:
	_drawn_enemies.clear()
	var idx := 0
	for e in w.enemies:
		if not e.alive:
			continue
		if idx >= _enemy_sprites.size():
			break
		_drawn_enemies.append(e)
		var s := _enemy_sprites[idx]
		idx += 1
		if e.anim == "an":
			# Ma Trơi đang ẩn (AmbushAI AN, 03 §2.2): không vẽ thân — chỉ vòng xanh báo chỗ mới của lõi (TelegraphView)
			s.visible = false
			s.position = e.pos
			s.set_meta("tam", e.pos)
			_fade_from.erase(e.uid)
			continue
		var info := _info_for(sprite_kind(e))
		var at := e.pos - e.vel * lag
		if info.is_empty() or info.get("tex") == null or e.chain != null:
			s.visible = false   # thiếu hình: Overlay vẽ vòng tròn thay; trùm ghép mảnh: ChainView vẽ
			s.position = at
			s.set_meta("tam", at)
			continue
		var k := float(info["k"])
		var tam: Vector2 = info["tam"]
		var chan: Vector2 = info["chan"]
		# Perf: chỉ gán khi đổi (mỗi phép gán thuộc tính Sprite2D là lệnh RenderingServer / tín hiệu dù giá trị như cũ).
		var tex: Texture2D = info["tex"]
		if s.texture != tex:
			s.texture = tex
		var cols := int(info["cols"])
		if s.hframes != cols:
			s.hframes = cols
		var fw := float(info["w"])
		var anims: Dictionary = info["anims"]
		var frame := 0
		if e.anim == "windup" and anims.has("chui") and _is_ambush(e):
			frame = int((anims["chui"] as Array)[0])   # Rễ Quỷ chui xuống (03 §2.3): ụ đất + chóp rễ, mờ dần theo _fade_alpha
		elif (e.anim == "windup" or e.anim == "attack") and anims.has("ra_don"):
			frame = int((anims["ra_don"] as Array)[0])
		elif anims.has("di"):
			var l: Array = anims["di"]
			var f := float((info["fps"] as Dictionary).get("di", 4)) if info["fps"] is Dictionary else 4.0
			if e.is_stunned() or e.is_rooted():
				f = 0.0
			frame = int(l[int((_t + float(e.uid) * 0.37) * f) % l.size()])
		var fr := clampi(frame, 0, s.hframes - 1)
		if s.frame != fr:
			s.frame = fr
		var flip := s.flip_h
		if absf(e.facing.x) > 0.05:
			flip = (e.facing.x < 0.0) == bool(info["flip_right"])
			if s.flip_h != flip:
				s.flip_h = flip
		# Gốc sprite = chân (khóa xếp theo y); tâm hitbox = e.pos. Lật ngang: tâm khung giữa nên chân lật quanh tâm.
		var cx := chan.x
		if flip:
			cx = fw - chan.x
		var tx := tam.x if not flip else fw - tam.x
		var off := -Vector2(cx, chan.y)
		if s.offset != off:
			s.offset = off
		s.position = at + Vector2(cx - tx, chan.y - tam.y) * k
		s.set_meta("tam", at)
		var sq := _t - float(_squash.get(e.uid, -10.0))
		var sc := Vector2(k, k)
		if sq < SQUASH_S:
			var kk := 1.0 - sq / SQUASH_S
			sc = Vector2(k * (1.0 + 0.18 * kk), k * (1.0 - 0.14 * kk))
		if s.scale != sc:
			s.scale = sc
		var a := 1.0
		if e.spawn_steps > 0:
			a = 0.25 + 0.75 * (1.0 - clampf(float(e.spawn_steps) / SPAWN_STEPS_FULL, 0.0, 1.0))
		a *= _fade_alpha(e)
		var mc := Color(_status_tint(e), a)
		if s.modulate != mc:
			s.modulate = mc
		var flash := e.hit_flash_steps > 0 or float(_flash_until.get(e.uid, -1.0)) > _t
		if e.elite and _elite_mat != null:
			# Tinh Anh (06 §2, D 19/10): material dùng chung, chớp bằng instance uniform `chop`; `khung_px` = px TEXTURE.
			var fresh := s.material != _elite_mat
			if fresh:
				s.material = _elite_mat
			if s.texture_filter != CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS:
				s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			# Tham số instance gửi lại khi vừa gán material hoặc khi giá trị đổi (ô pool đổi quái / đổi tờ / bật tắt chớp).
			var ip := Vector4(fw, float(info["h"]), 1.0 if flash else 0.0, float(e.uid % 7) * 0.13)
			if fresh or not s.has_meta("_ip") or Vector4(s.get_meta("_ip")) != ip:
				s.set_meta("_ip", ip)
				s.set_instance_shader_parameter("khung_px", Vector2(ip.x, ip.y))
				s.set_instance_shader_parameter("chop", ip.z)
				s.set_instance_shader_parameter("pha", ip.w)
		else:
			var want: Material = _flash_mat if flash else null
			if s.material != want:
				s.material = want
		if not s.visible:
			s.visible = true
	for i in range(idx, _enemy_sprites.size()):
		_enemy_sprites[i].visible = false


## Ma Trơi mờ đi (AmbushAI MO, `anim = "windup"`, `mo_di` 0,5 s): alpha 1 → 0,15 theo thời gian — "nó sắp đi" (03 §2.2). Quái khác: 1.
func _fade_alpha(e: Enemy) -> float:
	if e.anim != "windup" or not _is_ambush(e):
		_fade_from.erase(e.uid)
		return 1.0
	if not _fade_from.has(e.uid):
		_fade_from[e.uid] = _t
	var dur := 0.5
	for a in e.ai:
		if a is AmbushAI:
			dur = maxf(0.05, float((a as AmbushAI).fade_steps) * World.DT)
	return lerpf(1.0, 0.15, clampf((_t - float(_fade_from[e.uid])) / dur, 0.0, 1.0))


func _is_ambush(e: Enemy) -> bool:
	for a in e.ai:
		if a is AmbushAI:
			return true
	return false


## Khiên Yêu Binh (ShellAI có `guard`, 03 §2.2): cung khiên quanh `shield_dir` (= facing) bán kính hb + 4 — giơ khiên: cung mực dày
## lõi giấy trắng (bên này đạn bị chặn); hạ khiên (`vars.ha_khien`, đang đâm): cung mực mảnh mờ đứt nét (đánh được). Không màu đạn,
## không nghệ (nghệ = đòn người chơi). Cua Đá (guard = false) không vẽ.
func _draw_shield(e: Enemy, c: Vector2) -> void:
	for a in e.ai:
		if a is ShellAI and (a as ShellAI).guard:
			var sa := a as ShellAI
			var dir := sa.shield_dir if sa.shield_dir.length_squared() > 0.0001 else e.facing
			var half := acos(clampf(sa.shield_cos, -1.0, 1.0))
			var r := e.radius + 4.0
			var a0 := dir.angle() - half
			var a1 := dir.angle() + half
			if bool(e.vars.get("ha_khien", false)):
				var n := 6
				for i in n:
					if i % 2 == 0:
						var t0 := lerpf(a0, a1, float(i) / n)
						var t1 := lerpf(a0, a1, float(i + 1) / n)
						_arc_lines(_overlay, c, r, t0, t1, 4, Color(UiKit.MUC, 0.45), 1.0)
			else:
				_arc_lines(_overlay, c, r, a0, a1, 14, UiKit.MUC, 3.0)
				_arc_lines(_overlay, c, r, a0 + 0.08, a1 - 0.08, 12, UiKit.TRANG, 1.2)
				for t: float in [a0, a1]:
					var u := Vector2.from_angle(t)
					_overlay.draw_line(c + u * (r - 2.5), c + u * (r + 2.5), UiKit.MUC, 1.5)
			return


## Cung tròn vẽ bằng `segs` đoạn draw_line có bề rộng (primitive 4 đỉnh — GL Compatibility gom lô được), thay draw_arc (= draw_polyline =
## một polygon riêng = một draw call mỗi cung). Mỗi đoạn kéo dài nửa bề rộng ở hai đầu cho kín khớp nối (màu đặc; màu có alpha thì chỗ chồng
## đậm hơn một chút — chỉ dùng cho nét mảnh / nét đặc).
static func _arc_lines(ci: CanvasItem, c: Vector2, r: float, a0: float, a1: float, segs: int, col: Color, width: float) -> void:
	var n := maxi(1, segs)
	var ext := width * 0.5 if col.a >= 0.99 else 0.0
	var prev := c + Vector2.from_angle(a0) * r
	for i in n:
		var p := c + Vector2.from_angle(lerpf(a0, a1, float(i + 1) / float(n))) * r
		var d := (p - prev).normalized() * ext
		ci.draw_line(prev - d, p + d, col, width)
		prev = p


## Tâm hitbox (px phòng, đã nội suy) của quái thứ i trong `_drawn_enemies`.
func _enemy_center(i: int) -> Vector2:
	var s := _enemy_sprites[i]
	return s.get_meta("tam", s.position)


## Màu nhân nhẹ theo trạng thái (02 §4.4): Chậm ngả chàm nhạt, Cháy nhấp nghệ, Độc ngả lục. Không dùng màu đạn.
func _status_tint(e: Enemy) -> Color:
	var c := Color.WHITE
	if e.slow_steps > 0:
		c = c * Color(0.86, 0.94, 1.0)
	if e.poison_steps > 0:
		c = c * Color(0.88, 1.0, 0.84)
	if e.burn_steps > 0:
		var k := 0.5 + 0.5 * sin(_t * 18.0)
		c = c * Color(1.0, 0.9 + 0.06 * k, 0.8 + 0.08 * k)
	return c


## Cửa trống đồng (`vat_the/cua_trong.png`): chân giữa đáy 3 ô `D`, khóa xếp y_sap 17 (trên mảnh hàng 0); đóng → sáng (0,3 s) → mở.
func _update_door(w: World) -> void:
	var g := w.grid
	if g == null or g.door_cells.is_empty() or _pending or _door.texture == null:
		_door.visible = false
		_door_hint_on = false
		return
	var dinfo: Dictionary = frames.get(KEY_DOOR, {})
	var chan := _vec(dinfo.get("chan_px", [160, 192]))
	var cua: Dictionary = _art.get("cua", {})
	var cx := 0.0
	for c in g.door_cells:
		cx += (float(c.x) + 0.5) * T
	cx /= float(g.door_cells.size())
	var cy := float((g.door_cells[0].y + 1) * T)
	if not cua.is_empty():
		cx = float(cua.get("x", cx))
		cy = float(cua.get("y", cy))
	var ys := float(cua.get("y_sap", cy + 1.0))
	_door_hint_at = Vector2(cx, cy)
	_door_hint_on = g.door_open and not w.is_awaiting() and _player_base.distance_to(_door_hint_at) > DOOR_HINT_FAR
	if _door_hint_on:
		_door_arrow_at = _door_arrow_spot(g, _door_hint_at)
	_door.visible = true
	_door.position = Vector2(cx, ys)
	_door.offset = -chan + Vector2(0, (cy - ys) / _door.scale.y)
	var anims: Dictionary = dinfo.get("hoat_canh", {})
	var shine: Array = anims.get("sang", [1, 2])
	var open_f := _anim_frame(anims, "mo", _door.hframes - 1)
	if not g.door_open:
		_door.frame = _anim_frame(anims, "dong", 0)
	elif _door_open_t < 0.0:
		_door.frame = open_f
	else:
		var i := int((_t - _door_open_t) * float(dinfo.get("fps_goi_y", 8)))
		_door.frame = int(shine[i]) if i < shine.size() else open_f


## Tâm mũi tên cửa: 1,5 ô dưới chân cửa `at`. Giữ x của cửa khi mọi cột mũi tên phủ đều thông DOOR_ARROW_LANE ô liền dưới cửa; không thì
## lấy dải cột thông liền nhau (trong cột cửa ± 1) có tâm gần cửa nhất và đặt mũi tên giữa dải — c1_01: mỏ neo chắn dưới cột 6–7 → dải
## cột 8–9, x 144, hàng 2. Không cột nào thông → giữ x của cửa.
func _door_arrow_spot(g: Grid, at: Vector2) -> Vector2:
	var row0 := g.door_cells[0].y + 1
	var y := at.y + 1.5 * T
	var x0 := floori((at.x - DOOR_ARROW_HALF_W) / T)
	var x1 := floori((at.x + DOOR_ARROW_HALF_W - 0.01) / T)
	var giu := true
	for col in range(x0, x1 + 1):
		giu = giu and _door_lane_clear(g, col, row0)
	if giu:
		return Vector2(at.x, y)
	var c0 := Grid.W
	var c1 := -1
	for c in g.door_cells:
		c0 = mini(c0, c.x)
		c1 = maxi(c1, c.x)
	var best_x := at.x
	var best_d := INF
	var dau := -1
	for col in range(c0 - 1, c1 + 3):
		var ok := col <= c1 + 1 and _door_lane_clear(g, col, row0)
		if ok and dau < 0:
			dau = col
		elif not ok and dau >= 0:
			var mx := float(dau + col) * 0.5 * T
			if absf(mx - at.x) < best_d:
				best_d = absf(mx - at.x)
				best_x = mx
			dau = -1
	return Vector2(best_x, y)


## Cột `col` thông đi bộ DOOR_ARROW_LANE ô từ hàng `row0` xuống (lối thẳng tới cửa).
func _door_lane_clear(g: Grid, col: int, row0: int) -> bool:
	for r in range(row0, row0 + DOOR_ARROW_LANE):
		if g.blocks_walk(Vector2i(col, r)):
			return false
	return true


# =====================================================================================================
# Vẽ lớp (draw callbacks)
# =====================================================================================================

## Vầng nghệ nhấp nháy ở cửa đã mở + mũi tên mực viền nghệ chỉ lên, nhấp nhô ±3 px (DOOR_HINT_HZ). Gọi từ _draw_overlay.
func _draw_door_hint() -> void:
	var nhip := 0.5 + 0.5 * sin(_t * TAU * DOOR_HINT_HZ)
	var a := 0.35 + 0.45 * nhip
	_overlay.draw_circle(_door_hint_at - Vector2(0, 10), 18.0, Color(UiKit.NGHE, a * 0.5))
	var dinh := _door_arrow_at + Vector2(0, -DOOR_ARROW_H * 0.5 + (0.0 if reduced_motion else 3.0 * sin(_t * TAU * DOOR_HINT_HZ)))
	var hw := DOOR_ARROW_HALF_W
	var mui := PackedVector2Array([dinh, dinh + Vector2(hw, 8), dinh + Vector2(3, 8), dinh + Vector2(3, DOOR_ARROW_H),
			dinh + Vector2(-3, DOOR_ARROW_H), dinh + Vector2(-3, 8), dinh + Vector2(-hw, 8)])
	_overlay.draw_colored_polygon(mui, Color(UiKit.NGHE, minf(1.0, a + 0.2)))
	var vien := mui.duplicate()
	vien.append(mui[0])
	_overlay.draw_polyline(vien, UiKit.MUC, 1.0)


## Lấp ngoài tờ nền (máy rộng hơn 304 px logic — máy tính bảng): mực, như vách hai bên phòng.
func _draw_backdrop() -> void:
	var vp := UiKit.view_size(self)
	_backdrop.draw_rect(Rect2(-room_offset - Vector2(8, 8), vp + Vector2(16, 16)), UiKit.MUC)


## Vùng (px phòng) dưới hàng đá đáy tới mép dưới màn + lề rung — nền nướng tràn 144 px cát ở đó, trên màn cao (Pixel 3 logic
## 270 × 540) lộ thành dải cát có đá, vũng nước "trông như đi được" (người chơi 1 / 2, GĐMT lượt 1 T5). Rỗng khi màn không thừa.
static func bottom_wall_rect(vp: Vector2, offset: Vector2) -> Rect2:
	var top := float(ROOM_H)
	var bottom := vp.y - offset.y + 8.0
	if bottom <= top:
		return Rect2()
	return Rect2(Vector2(-offset.x - 8.0, top), Vector2(vp.x + 16.0, bottom - top))


## "Chân tranh" dưới phòng (GĐMT / nc2 / Q lượt 2: dải mực trống 60–85 px logic ở đáy màn 18:9 → lề in của tờ tranh khắc gỗ): mép
## mực răng đục ăn vào chân hàng đá đáy (mép ván), rồi lề giấy ố có khung hai nét mực và một băng hoa văn trống đồng Đông Sơn — vòng
## tròn đồng tâm nối tiếp tuyến chéo, viền răng cưa gạch chéo hai bên. Toàn nét mực một màu trên giấy (in được bằng một ván), rõ là lề
## tranh chứ không phải sân đi được. Băng "HÓA RỒNG" (HUD) mọc lên đúng dải giấy này. 4 draw call, vẽ lại khi đổi cỡ màn.
func _draw_bottom_wall() -> void:
	var r := bottom_wall_rect(UiKit.view_size(self), room_offset)
	if r.size.y <= 0.0:
		return
	var edge := PackedVector2Array()
	var x := r.position.x
	var i := 0
	while x <= r.end.x:
		var h := float(floor_hash(i, 7) % 1000) / 1000.0
		edge.append(Vector2(x, r.position.y - BOTTOM_WALL_TOOTH * (0.3 + 0.7 * h) * (1.0 if i % 2 == 0 else 0.25)))
		x += 5.0 + 3.0 * float(floor_hash(i, 11) % 100) / 100.0
		i += 1
	edge.append(Vector2(r.end.x, r.position.y))
	var poly := edge.duplicate()
	poly.append(r.end)
	poly.append(Vector2(r.position.x, r.end.y))
	_bottom_wall.draw_colored_polygon(poly, UiKit.MUC)
	var g := chan_tranh_geom(r, r.end.y - 8.0)
	var paper_top := float(g["giay"])
	if paper_top >= r.end.y:
		return
	# Lề giấy: mép trên gợn nhẹ (giấy dó xé), tràn xuống quá mép màn.
	var pe := PackedVector2Array()
	x = r.position.x
	i = 0
	while x <= r.end.x:
		pe.append(Vector2(x, paper_top + 0.6 * sin(float(i) * 1.7) + 0.4 * sin(float(i) * 4.1)))
		x += 4.0
		i += 1
	pe.append(Vector2(r.end.x, paper_top))
	pe.append(r.end)
	pe.append(Vector2(r.position.x, r.end.y))
	_bottom_wall.draw_colored_polygon(pe, UiKit.GIAY_TOI)
	var thick := PackedVector2Array()
	var thin := PackedVector2Array()
	var x0 := r.position.x
	var x1 := r.end.x
	for y: float in g["nep_dam"]:
		thick.append_array([Vector2(x0, y), Vector2(x1, y)])
	for y: float in g["nep_manh"]:
		thin.append_array([Vector2(x0, y), Vector2(x1, y)])
	var fr: Rect2 = g["bang"]
	if fr.size.y >= CHAN_TRANH_MIN_FRIEZE:
		_chan_tranh_frieze(fr, thick, thin)
	if thick.size() >= 2:
		_bottom_wall.draw_multiline(thick, UiKit.MUC, 1.4)
	if thin.size() >= 2:
		_bottom_wall.draw_multiline(thin, UiKit.MUC, 0.8)


const CHAN_TRANH_MIN_FRIEZE := 16.0       # băng hoa văn cần ≥ 16 px logic (màn 16:9 chỉ có khung nét)


## Hình học chân tranh (px phòng): `giay` mép trên lề giấy; `nep_dam` / `nep_manh` y các nét khung; `bang` ô băng hoa văn (rỗng nếu
## lề quá thấp). `bottom` = mép dưới màn thấy được.
static func chan_tranh_geom(r: Rect2, bottom: float) -> Dictionary:
	var top := r.position.y
	var paper := top + 5.0
	var out := {"giay": paper, "nep_dam": [], "nep_manh": [], "bang": Rect2()}
	var avail := bottom - paper
	if avail < 6.0:
		return out
	out["nep_dam"] = [paper + 3.0]
	out["nep_manh"] = [paper + 5.5]
	if avail < 26.0:
		return out
	var fb := bottom - 4.0
	out["nep_dam"] = [paper + 3.0, fb]
	out["nep_manh"] = [paper + 5.5, fb - 2.5]
	out["bang"] = Rect2(r.position.x, paper + 7.5, r.size.x, maxf(0.0, (fb - 4.5) - (paper + 7.5)))
	return out


## Băng hoa văn trống đồng trong ô `fr`: răng cưa gạch chéo sát hai nét khung, giữa là chuỗi vòng tròn đồng tâm (2 vòng + chấm) nối
## nhau bằng cặp tiếp tuyến chéo. Nét đậm → `thick`, nét mảnh → `thin` (mỗi mảng một lần draw_multiline).
func _chan_tranh_frieze(fr: Rect2, thick: PackedVector2Array, thin: PackedVector2Array) -> void:
	var tooth := clampf(fr.size.y * 0.16, 2.5, 5.0)
	var step := tooth * 1.6
	var x := fr.position.x
	while x < fr.end.x:
		# răng trên (đỉnh chĩa xuống) và răng dưới (đỉnh chĩa lên), mỗi răng một nét gạch chéo bên trong
		var yt := fr.position.y
		var yb := fr.end.y
		thin.append_array([Vector2(x, yt), Vector2(x + step / 2.0, yt + tooth), Vector2(x + step / 2.0, yt + tooth), Vector2(x + step, yt)])
		thin.append_array([Vector2(x + step * 0.3, yt), Vector2(x + step * 0.5, yt + tooth * 0.6)])
		thin.append_array([Vector2(x, yb), Vector2(x + step / 2.0, yb - tooth), Vector2(x + step / 2.0, yb - tooth), Vector2(x + step, yb)])
		thin.append_array([Vector2(x + step * 0.7, yb), Vector2(x + step * 0.5, yb - tooth * 0.6)])
		x += step
	var cy := fr.get_center().y
	var rad := clampf((fr.size.y - 2.0 * tooth) * 0.36, 4.0, 12.0)
	var gap := rad * 3.1
	var n := int(ceilf(fr.size.x / gap)) + 1
	var start := fr.position.x + fmod(fr.size.x, gap) / 2.0 - gap / 2.0
	for k in n:
		var c := Vector2(start + gap * float(k), cy)
		_ring(thick, c, rad, 18)
		_ring(thin, c, rad * 0.6, 14)
		_ring(thin, c, maxf(0.8, rad * 0.16), 6)
		# tiếp tuyến chéo tới vòng kế: từ đáy vòng này lên đỉnh vòng sau (hai nét song song)
		var nx := c + Vector2(gap, 0)
		for off: float in [-0.9, 0.9]:
			thin.append_array([c + Vector2(rad * 0.35 + off, rad * 0.94), nx + Vector2(-rad * 0.35 + off, -rad * 0.94)])


static func _ring(arr: PackedVector2Array, c: Vector2, rad: float, seg: int) -> void:
	for j in seg:
		var a0 := TAU * float(j) / float(seg)
		var a1 := TAU * float(j + 1) / float(seg)
		arr.append(c + Vector2(cos(a0), sin(a0)) * rad)
		arr.append(c + Vector2(cos(a1), sin(a1)) * rad)


## Dự phòng: sơ đồ chưa nướng nền HD → tile pixel M0b; chờ hồi sinh → nước dâng (chàm, sóng chữ S Đông Sơn in điệp).
func _draw_legacy() -> void:
	var g := _grid_ref
	if _pending:
		_draw_flood()
		return
	if g == null or not _art.is_empty() or _tiles_tex == null:
		return
	var info: Dictionary = frames.get(KEY_TILES, {})
	var floor_tab: Array = info.get("chon_san_bang", [0, 0, 0, 1, 1, 0, 2, 3])
	var floor_tiles: Array = info.get("san", [0, 1, 2, 3])
	if _shrine_room:
		floor_tab = info.get("chon_san_mieu_bang", floor_tab)
		floor_tiles = info.get("san_mieu", [38, 39, 40, 41])
	var water: Array = info.get("nuoc", [4, 5, 6, 7])
	var spikes: Array = info.get("gai", [28, 29])
	var wall0 := int(info.get("tuong_goc", 8))
	for y in Grid.H:
		for x in Grid.W:
			var t := g.tile(Vector2i(x, y))
			var px := float(x * T)
			var py := float(y * T)
			var fl := int(floor_tiles[int(floor_tab[floor_hash(x, y) % floor_tab.size()]) % floor_tiles.size()])
			match t:
				Grid.WALL, Grid.DOOR:
					var m := (1 if _is_wall(g, x, y - 1) else 0) | (2 if _is_wall(g, x + 1, y) else 0) \
						| (4 if _is_wall(g, x, y + 1) else 0) | (8 if _is_wall(g, x - 1, y) else 0)
					_tile(_legacy, wall0 + m, px, py)
				Grid.DEEP, Grid.SHALLOW, Grid.TIDE:
					if t == Grid.TIDE and _c3_room:
						_tile(_legacy, fl, px, py)   # chương 3: `t` là đất rễ (rễ trồi — _draw_c3), không phải nước
						continue
					if t != Grid.DEEP:
						_tile(_legacy, fl, px, py)
					_tile(_legacy, int(water[_water_frame % water.size()]), px, py, Color(1, 1, 1, 0.55 if t != Grid.DEEP else 1.0))
				Grid.SPIKE:
					_tile(_legacy, int(spikes[0]), px, py)
				_:
					_tile(_legacy, fl, px, py)


func _src(i: int) -> Rect2:
	return Rect2((i % _tile_cols) * T, (i / _tile_cols) * T, T, T)


func _tile(layer: CanvasItem, i: int, x: float, y: float, mod: Color = Color.WHITE) -> void:
	layer.draw_texture_rect_region(_tiles_tex, Rect2(x, y, T, T), _src(i), mod)


func _is_wall(g: Grid, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= Grid.W or y >= Grid.H:
		return true
	var t := g.tile(Vector2i(x, y))
	return t == Grid.WALL or t == Grid.DOOR


# ------------------------------------------------------------------ nước dâng / bùn đầm (chơi thử story 005, 29/10)

## Màu nước ngập lấy đúng từ tờ `nen_phong/c2_03/trieu.png` (ruộng ngập của cống làng — đã nướng giấy chương 2): nền, sóng, bọt viền, mực.
const RISE_FILL := Color("#5A6B82")
const RISE_WAVE := Color("#A19FB9")
const RISE_FOAM := Color("#A6A3BD")
const RISE_INK := Color("#1C182A")
const RISE_FADE_S := 0.35
## [ô kề, đầu cạnh, cuối cạnh] (px trong ô) — hằng, không cấp phát mỗi khung.
const RISE_EDGES: Array = [[Vector2i(0, -1), Vector2(0, 0), Vector2(T, 0)], [Vector2i(1, 0), Vector2(T, 0), Vector2(T, T)],
	[Vector2i(0, 1), Vector2(0, T), Vector2(T, T)], [Vector2i(-1, 0), Vector2(0, 0), Vector2(0, T)]]
## [bit cạnh, gốc, hướng nét đứt] của ô bùn.
const MUD_EDGES: Array = [[1, Vector2(0, 0), Vector2(1, 0)], [2, Vector2(T, 0), Vector2(0, 1)], [4, Vector2(0, T), Vector2(1, 0)],
	[8, Vector2(0, 0), Vector2(0, 1)]]

## Ô sàn `.` của lưới gốc nay là nước nông (Hồ Tinh pha 3 lấn cột; mọi cơ chế đổi sàn thành `,` lúc chạy). Tính lại khi `grid.version`
## đổi (không cấp phát mỗi khung). Ô triều `t` (ruộng cống làng) và ô `=` đã có hình nướng / sprite riêng nên không tính.
func _sync_risen(g: Grid) -> void:
	if g == _rise_grid and g.version == _rise_ver:
		return
	_rise_grid = g
	_rise_ver = g.version
	_rise_cells.clear()
	if _base_rows.is_empty():
		return
	for y in mini(Grid.H, _base_rows.size()):
		var row := str(_base_rows[y])
		for x in mini(Grid.W, row.length()):
			if row[x] != "." and row[x] != "P" and row[x] != "B":
				continue
			var c := Vector2i(x, y)
			if g.tile(c) == Grid.SHALLOW:
				_rise_cells.append(c)
				if not _rise_seen.has(c):
					_rise_seen[c] = _t


## Số ô nước dâng đang vẽ (test / kịch bản).
func risen_water_count() -> int:
	return _rise_cells.size()


## Cột báo trước nước dâng đang vẽ (cột trái; −1 = không) — test.
var flood_warn_drawn: int = -1


## Mỗi khung (trước khi vẽ): ô nước dâng theo `grid.version` + cột báo trước của Hồ Tinh (`HoTinhAI.flood_warn_col`).
func update_flood_state(w: World) -> void:
	flood_warn_drawn = -1
	if w == null or w.grid == null or _pending:
		return
	_sync_risen(w.grid)
	var b := w.get_boss()
	if b != null and b.alive and not b.ai.is_empty() and b.ai[0] is HoTinhAI:
		flood_warn_drawn = (b.ai[0] as HoTinhAI).flood_warn_col()


func _is_wet_or_wall(g: Grid, c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= Grid.W or c.y >= Grid.H:
		return true
	var t := g.tile(c)
	return g.is_shallow(c) or t == Grid.WALL or t == Grid.DEEP


## Nước dâng (Hồ Tinh pha 3): mỗi ô ngập = nền nước + một gợn sóng chữ S trôi chậm (như ruộng ngập c2_03); cạnh giáp sàn khô: vạch mực +
## bọt sáng. Cột sắp ngập (`HoTinhAI.flood_warn_col`, 0,5 s trước): bọt nhấp 4 Hz + nước mờ loang — báo trước như triều (THIET_KE_MAN §3.6).
func _draw_risen_water(g: Grid) -> void:
	var fl := _floor
	for c in _rise_cells:
		var a := clampf((_t - float(_rise_seen.get(c, 0.0))) / RISE_FADE_S, 0.0, 1.0)
		var r := Rect2(Vector2(c) * T, Vector2(T, T))
		fl.draw_rect(r, Color(RISE_FILL, 0.93 * a))
		var h := floor_hash(c.x, c.y)
		var ph := fmod(_t * 3.0 + float(h % 16), 16.0)
		var wy := r.position.y + 4.0 + float((h >> 4) % 8)
		var wx := r.position.x + ph - 4.0
		var wc := Color(RISE_WAVE, 0.9 * a)
		if wx > r.position.x - 1.0 and wx + 9.0 < r.end.x + 1.0:
			fl.draw_line(Vector2(wx, wy + 1.5), Vector2(wx + 5.0, wy - 0.5), wc, 1.0)
			fl.draw_arc(Vector2(wx + 6.5, wy + 0.5), 1.8, PI * 1.1, PI * 2.4, 6, wc, 1.0)
		if (h >> 7) % 3 == 0:
			fl.draw_circle(r.position + Vector2(3.0 + float((h >> 9) % 10), 12.0), 0.8, wc)
		for spec: Array in RISE_EDGES:
			if _is_wet_or_wall(g, c + (spec[0] as Vector2i)):
				continue
			var p0: Vector2 = r.position + (spec[1] as Vector2)
			var p1: Vector2 = r.position + (spec[2] as Vector2)
			var inward := -Vector2(spec[0] as Vector2i) * 1.5
			fl.draw_line(p0, p1, Color(RISE_INK, 0.85 * a), 1.0)
			fl.draw_line(p0 + inward, p1 + inward, Color(RISE_FOAM, (0.75 + 0.25 * sin(_t * 5.0 + float(c.y))) * a), 1.5)
	var col := flood_warn_drawn
	if col < 0:
		return
	var pulse := 0.5 + 0.5 * absf(sin(_t * TAU * 2.0))
	for x: int in [col, Grid.W - 1 - col]:
		for y in Grid.H:
			var c := Vector2i(x, y)
			if g.tile(c) != Grid.FLOOR:
				continue
			var r := Rect2(Vector2(c) * T, Vector2(T, T))
			fl.draw_rect(r, Color(RISE_FILL, 0.3 + 0.3 * pulse))
			# Story 007 (chơi thử chương 2 lượt 2 A lỗi 2: báo trước cột nước chỉ là vạch sáng mảnh): khung ô nhấp nháy như ô lau sắp cháy.
			fl.draw_rect(r.grow(-1.0), Color(RISE_FOAM, 0.35 + 0.65 * pulse), false, 1.5)
			var inner := x * 2 > Grid.W
			var ex := r.position.x if inner else r.end.x       # mép giáp sàn khô (phía giữa phòng)
			fl.draw_line(Vector2(ex, r.position.y), Vector2(ex, r.end.y), Color(RISE_FOAM, 0.4 + 0.6 * pulse), 2.0)
			fl.draw_circle(r.get_center() + Vector2(0, -3.0 + 2.0 * pulse), 1.2, Color(RISE_FOAM, 0.4 + 0.6 * pulse))


## Màu nhân của bẫy kẹp: giương (`armed`) và người chơi cách < TRAP_NEAR_PX → nhấp sáng (≤ ×1,6) theo TRAP_FLASH_HZ; còn lại trắng.
## Ví dụ: `trap_flash(true, 20.0, 0.04)` sáng hơn Color.WHITE; `trap_flash(true, 40.0, 0.04)` = Color.WHITE.
static func trap_flash(armed: bool, dist: float, t: float) -> Color:
	if not armed or dist >= TRAP_NEAR_PX:
		return Color.WHITE
	var k := 1.0 + 0.6 * absf(sin(t * PI * TRAP_FLASH_HZ))
	return Color(k, k, k * 0.85, 1.0)


## Bùn đầm chương 2 (ô `n`, chậm 25%): nền nướng chỉ là mảng tối, người chơi tưởng bóng ao (chơi thử 29/10 A lỗi 4). Vẽ thêm: bọt bùn
## (vòng nhỏ) + gốc sậy gãy (nét sáng ngắn) mỗi ô theo băm, viền đứt nét sáng ở cạnh không giáp bùn — đọc là "vùng sàn khác, lội chậm".
const MUD_LINE := Color("#A6A3BD")
func _draw_mud() -> void:
	if _mud_cells.is_empty():
		return
	var fl := _floor
	for c in _mud_cells:
		var r := Rect2(Vector2(c) * T, Vector2(T, T))
		var h := floor_hash(c.x, c.y)
		fl.draw_rect(r, Color(RISE_INK, 0.18))
		var b1 := r.position + Vector2(3.0 + float(h % 9), 3.0 + float((h >> 4) % 9))
		var bob := 0.5 if reduced_motion else 0.5 + 0.5 * sin(_t * 2.0 + float(h % 7))
		fl.draw_arc(b1, 1.4 + 0.5 * bob, 0.0, TAU, 8, Color(MUD_LINE, 0.65), 1.0)
		fl.draw_arc(r.position + Vector2(4.0 + float((h >> 8) % 8), 6.0 + float((h >> 12) % 8)), 0.9, 0.0, TAU, 6, Color(MUD_LINE, 0.5), 1.0)
		var sx := r.position.x + 2.0 + float((h >> 16) % 12)
		fl.draw_line(Vector2(sx, r.end.y - 2.0), Vector2(sx + 1.0, r.end.y - 7.0), Color(MUD_LINE, 0.8), 1.0)
		fl.draw_line(Vector2(sx + 2.5, r.end.y - 2.0), Vector2(sx + 2.0, r.end.y - 5.0), Color(MUD_LINE, 0.6), 1.0)
		var em := int(_mud_edge.get(c, 0))
		if em == 0:
			continue
		for spec: Array in MUD_EDGES:
			if em & int(spec[0]) == 0:
				continue
			var o: Vector2 = r.position + (spec[1] as Vector2)
			var d: Vector2 = spec[2]
			for k in 4:
				fl.draw_line(o + d * (float(k) * 4.0 + 0.5), o + d * (float(k) * 4.0 + 2.5), Color(MUD_LINE, 0.85), 1.0)


## Băm chọn sàn — đúng chuỗi `chon_san` của khung_hinh.json (seed 0).
static func floor_hash(x: int, y: int) -> int:
	return ((x * 73856093) ^ (y * 19349663)) & 0x7FFFFFFF


## Chưa có phòng: cả phòng là nước chàm, sóng chữ S có chấm (mô-típ Đông Sơn, 06 §0.2) in điệp, tối dần về mép — "nước dâng quanh".
func _draw_flood() -> void:
	_legacy.draw_rect(Rect2(-24, -64, ROOM_W + 48, ROOM_H + 208), UiKit.CHAM)
	var ph := _t * 4.0
	for row in range(-3, 30):
		var y := row * 16.0 + 6.0
		for col in range(-2, 18):
			var x := col * 16.0 + (8.0 if row % 2 == 0 else 0.0) + fmod(ph, 16.0)
			var c := Vector2(x, y)
			var d := (c - Vector2(ROOM_W, ROOM_H) / 2.0).length() / 260.0
			var a := clampf(0.55 - 0.4 * d, 0.1, 0.55)
			_legacy.draw_arc(c, 5.0, PI * 1.1, PI * 1.9, 8, Color(UiKit.TRANG, a), 1.0)
			_legacy.draw_circle(c + Vector2(0, -1), 0.9, Color(UiKit.TRANG, a))


## Lớp sàn: lưới (nguyên / rách), bóng Ngư Tinh cắt theo ô nước.
func _draw_floor() -> void:
	if _pending or _grid_ref == null:
		return
	var g := _grid_ref
	_draw_mud()
	_draw_risen_water(g)
	if not _net_cells.is_empty():
		var ntex := _load_tex(KEY_NET)
		if ntex != null:
			var meta: Dictionary = frames.get(KEY_NET, {})
			var kp := UiKit.khung_px(meta, Vector2i(64, 64))
			for c in _net_cells:
				var torn := g.tile(c) != Grid.NET
				var m := int(_net_mask.get(c, 0))
				var src := Rect2(float(m * kp.x), float((1 if torn else 0) * kp.y), float(kp.x), float(kp.y))
				_floor.draw_texture_rect_region(ntex, Rect2(Vector2(c) * T, Vector2(T, T)), src)
	if not _ghost.is_empty():
		var tex: Texture2D = _ghost["tex"]
		var k := float(_ghost["k"])
		var vung: Rect2 = _ghost["vung"]
		var sz := tex.get_size() * k
		var amp := clampf((vung.size.y - sz.y) / 2.0 + 24.0, 0.0, 8.0 * float(_ghost["period"]) / TAU)
		var c := vung.get_center() if reduced_motion else vung.get_center() + Vector2(sin(_t * TAU / float(_ghost["period"]) * 0.5) * 3.0,
			sin(_t * TAU / float(_ghost["period"])) * amp)
		var dest := Rect2(c - sz / 2.0, sz)
		for wr: Rect2 in _ghost["water"]:
			var part := dest.intersection(wr)
			if part.size.x <= 0.0 or part.size.y <= 0.0:
				continue
			var src := Rect2((part.position - dest.position) / k, part.size / k)
			_floor.draw_texture_rect_region(tex, part, src)


func _draw_shadows() -> void:
	if rc == null or rc.world == null or _pending:
		return
	var w := rc.world
	var p := w.player
	_draw_boss_ink()
	var feet := _player.position
	var player_on := p.state != Player.State.DEAD and (p.state != Player.State.DRAGON or p.is_au_co())
	if player_on:
		# Đế giấy sáng dưới chân (GĐMT lượt 3 T5: trên mỏm đá sọc mực Long Quân lẫn vào đá) — giấy điệp phẳng, dưới bóng + vòng nghệ.
		var pad := PackedVector2Array()
		for i in 16:
			var t := TAU * float(i) / 16.0
			pad.append(feet + Vector2(cos(t) * 12.0, sin(t) * 4.6 - 0.5))
		_shadows.draw_colored_polygon(pad, Color(UiKit.TRANG, 0.55))
		_shadow(1, feet + Vector2(0, -0.5))
	# Story 007 (draw call ≤ 60): bóng quái vẽ NGAY SAU bóng người chơi — cùng texture fx/bong.png nên gom MỘT lô (trước đây xen giữa là vòng
	# nghệ / Long Khí / rễ / vệt độc → mỗi lần đổi texture một draw call). Quầng Ma Trơi (hình không texture) dồn xuống cuối.
	var wisps: Array[int] = []
	for i in _drawn_enemies.size():
		var s := _enemy_sprites[i]
		if not s.visible:
			continue
		var info := _info_for(_drawn_enemies[i].kind)
		var foot := s.position
		if bool(info.get("flying", false)):
			foot += Vector2(0, FLYING_SHADOW_DROP)
		var wpx := int(info["w"])
		_shadow(0 if wpx <= 100 else (1 if wpx <= 160 else 2), foot)
		if _drawn_enemies[i].kind == "ma_troi":
			wisps.append(i)
	if player_on:
		# Vòng nghệ + 4 thoi dưới chân (HUONG §6.4): tìm ra nhân vật trong 0,2 s trên mọi nền.
		if _ring_tex != null:
			var rm: Dictionary = frames.get(KEY_RING, {})
			var rk := UiKit.ti_le(rm) if rm.has("ti_le") else 0.25
			var tam := _vec(rm.get("tam_px", [56, 24]))
			var sz := _ring_tex.get_size() * rk
			_shadows.draw_texture_rect(_ring_tex, Rect2(feet - tam * rk, sz), false)
	if p.is_au_co() and p.state == Player.State.DRAGON:
		_draw_ao_long_aura(p)
	_draw_chum_lit(w)
	_draw_tre_lit(w)
	# Long Khí đầy: vòng sóng xoáy chàm quanh tâm hitbox (gợi ý chạm đúp).
	if _lk_tex != null and p.state != Player.State.DEAD and p.state != Player.State.DRAGON and LongKhi.is_full(p):
		var lm: Dictionary = frames.get(KEY_LONG_KHI, {})
		var kp := Vector2(UiKit.khung_px(lm, Vector2i(160, 160)))
		var lk := UiKit.ti_le(lm) if lm.has("ti_le") else 0.25
		var fi := int(_t * float(lm.get("fps_goi_y", 8))) % maxi(1, int(lm.get("cot", 4)))
		_shadows.draw_texture_rect_region(_lk_tex, Rect2(_player_base - kp * lk / 2.0, kp * lk), Rect2(fi * kp.x, 0, kp.x, kp.y),
			Color(1, 1, 1, 0.8))
	_draw_tree_roots(w)
	_draw_poison_trail(w)
	for e in w.enemies:
		if e.alive and e.chain != null and e.chain.size() > 0 and not e.chain.any_enabled():
			if burrows_in_soil(e.kind):
				_draw_burrow(e)
			else:
				_draw_dive_shadow(e)
	for i in wisps:
		_draw_wisp_glow(_enemy_center(i), _enemy_sprites[i].modulate.a)


## Quầng lửa ma dưới Ma Trơi (chơi thử 29/10 B lỗi 6: quái nhạt nhất trên sàn chàm): 3 đĩa đồng tâm màu thân Ma Trơi (#70C8B8, kg_quai_c2
## MA_TROI — ΔE00 tới lõi B 31,3, lõi A > 50) alpha 0,10–0,22 + vành mực mảnh, nhấp chậm 1,5 Hz; nhân alpha của hình (mờ đi / hiện ra).
const WISP_GLOW := Color("#70C8B8")
func _draw_wisp_glow(c: Vector2, a: float) -> void:
	if a <= 0.02:
		return
	var pul := 1.0 if reduced_motion else 1.0 + 0.08 * sin(_t * TAU * 1.5)
	# Story 007 (draw call): 3 đĩa + 1 vòng = 4 polygon = 4 draw call mỗi Ma Trơi → MỘT texture dựng sẵn cùng hình (wisp_glow_texture),
	# mọi quầng gom một lô với bóng quái.
	var half := WISP_TEX_R * pul
	_shadows.draw_texture_rect(wisp_glow_texture(), Rect2(c - Vector2(half, half), Vector2(half, half) * 2.0), false, Color(1, 1, 1, a))


const WISP_TEX_R := 15.5     # px logic: bán kính texture (vòng mực 14 + nửa nét + lề lọc)
const WISP_TEX_K := 4        # px texture / px logic (như tờ HD ×4)
var _wisp_tex: Texture2D


## Quầng Ma Trơi dựng sẵn (một lần): 3 đĩa WISP_GLOW alpha 0,10 / 0,14 / 0,22 (bán kính 14 / 10,5 / 7,5) chồng nhau + vòng mực 0,45 nét 1 px
## tại 14 — đúng thứ tự / alpha của bản vẽ polygon cũ, khử răng 1 texel.
func wisp_glow_texture() -> Texture2D:
	if _wisp_tex != null:
		return _wisp_tex
	var n := int(ceil(WISP_TEX_R * 2.0 * WISP_TEX_K))
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var ctr := float(n) / 2.0
	# Hồ sơ theo bán kính (đối xứng tròn): bảng màu theo khoảng cách (bước 1/16 texel), rồi tô một góc phần tư và lật ra 4 góc.
	const STEPS := 16
	var prof: Array[Color] = []
	for j in int(ceil(ctr * 1.5)) * STEPS:
		var d := float(j) / float(STEPS) / WISP_TEX_K
		var col := Color(WISP_GLOW, 0.0)
		for disc: Vector2 in [Vector2(14.0, 0.10), Vector2(10.5, 0.14), Vector2(7.5, 0.22)]:
			col = _over(col, Color(WISP_GLOW, disc.y * clampf((disc.x - d) * WISP_TEX_K + 0.5, 0.0, 1.0)))
		col = _over(col, Color(UiKit.MUC, 0.45 * clampf((0.5 - absf(d - 14.0)) * WISP_TEX_K + 0.5, 0.0, 1.0)))
		prof.append(col)
	var h := n / 2
	for y in h:
		for x in h:
			var j := mini(prof.size() - 1, int(Vector2(float(x) + 0.5 - ctr, float(y) + 0.5 - ctr).length() * STEPS))
			var col := prof[j]
			img.set_pixel(x, y, col)
			img.set_pixel(n - 1 - x, y, col)
			img.set_pixel(x, n - 1 - y, col)
			img.set_pixel(n - 1 - x, n - 1 - y, col)
	_wisp_tex = ImageTexture.create_from_image(img)
	return _wisp_tex


## Trộn "src over dst" (alpha thẳng).
static func _over(dst: Color, src: Color) -> Color:
	var a := src.a + dst.a * (1.0 - src.a)
	if a <= 0.0:
		return Color(src, 0.0)
	var rgb := (Vector3(src.r, src.g, src.b) * src.a + Vector3(dst.r, dst.g, dst.b) * dst.a * (1.0 - src.a)) / a
	return Color(rgb.x, rgb.y, rgb.z, a)


## Trùm chui ĐẤT (tờ trum/<kind>.png có `lan` = "dat" — Rết Tinh, 03 §5.2 B): không bóng nước.
func burrows_in_soil(kind: String) -> bool:
	return str((frames.get("trum/%s.png" % kind.trim_suffix("_gia"), {}) as Dictionary).get("lan", "")) == "dat"


## Rễ Mộc Tinh (03 §5.3; lõi `src/core/boss/moc_tinh.gd`, chỉ ĐỌC): (1) rễ vừa trồi của đòn A / A3 dọc các vạch đã báo (`burst_lines`, từ
## bước `burst_step`, hiện `BURST_S` 0,6 s: vọt lên 0,12 s rồi lụi dần); (2) vệt rễ gai pha 3 (`root_cells` = ô `^` tạm, `root_until`): mọc lên
## 0,2 s, đứng, rút xuống 0,3 s cuối. Mảnh `re_0..2` của tờ `trum/moc_tinh.png` (gốc mảnh = chân rễ, neo dưới đất); thiếu tờ thì vẽ gai mực.
## Lớp Shadows (dưới Long Quân và quái). Báo trước của đòn A là vạch đỏ của lớp báo trước (0,8 s); vệt gai hiện ngay khi thành gai.
func _draw_tree_roots(w: World) -> void:
	var b := w.get_boss()
	if b == null or b.ai.is_empty() or b.ai[0].get("root_cells") == null:
		return
	var ai: Object = b.ai[0]
	var rel := "trum/%s.png" % b.kind
	var tex := _load_tex(rel)
	var meta: Dictionary = frames.get(rel, {})
	var manh: Dictionary = meta.get("manh", {})
	var k := UiKit.ti_le(meta) if meta.has("ti_le") else 0.25
	var cells: Array = ai.get("root_cells")
	var until: PackedInt32Array = ai.get("root_until")
	var life := World.steps(4.0)
	var ve: Variant = b.row.get("ve_re") if b.row != null else null
	if ve is Dictionary:
		life = World.steps(float((ve as Dictionary).get("song", 4.0)))
	for i in cells.size():
		var c: Vector2i = cells[i]
		var left := float(until[i] - w.step_index) * World.DT if i < until.size() else 1.0
		var age := float(life) * World.DT - left
		var g := clampf(age / 0.2, 0.0, 1.0) * clampf(left / 0.3, 0.0, 1.0)
		var base := Grid.cell_center(c) + Vector2(0, 6)
		_draw_root_piece(tex, manh, k, (c.x * 7 + c.y * 3) % 3, base, g, (c.x + c.y) % 2 == 0)
	var bl: Variant = ai.get("burst_lines")
	if bl is Array and not (bl as Array).is_empty():
		var since := float(w.step_index - int(ai.get("burst_step"))) * World.DT
		var dur := float(ai.get("BURST_S")) if ai.get("BURST_S") != null else 0.6
		if since >= 0.0 and since < dur:
			var g2 := clampf(since / 0.12, 0.0, 1.0) * clampf((dur - since) / 0.25, 0.0, 1.0)
			for ln: Variant in bl:
				var a: Array = ln
				var p0: Vector2 = a[0]
				var dv: Vector2 = a[1]
				var n := maxi(1, int(float(a[2]) / 14.0))
				for j in n + 1:
					var at: Vector2 = p0 + dv * (float(a[2]) * float(j) / float(n)) + Vector2(0, 5)
					_draw_root_piece(tex, manh, k * 0.8, (j * 5 + int(p0.x + p0.y)) % 3, at, g2, j % 2 == 0)


func _draw_root_piece(tex: Texture2D, manh: Dictionary, k: float, idx: int, base: Vector2, grow: float, flip: bool) -> void:
	if grow <= 0.01:
		return
	var m: Dictionary = manh.get("re_%d" % idx, {})
	if tex == null or m.is_empty():
		var h := 10.0 * grow
		var pts := PackedVector2Array([base + Vector2(-4, 0), base + Vector2(0, -h), base + Vector2(4, 0)])
		_shadows.draw_colored_polygon(pts, UiKit.MUC)
		_shadows.draw_polyline(PackedVector2Array([base + Vector2(-1, -1), base + Vector2(0, -h * 0.8)]), UiKit.GIAY_TOI, 1.0)
		return
	var kk: Array = m.get("khung", [64, 64])
	var tm: Array = m.get("tam", [32, 32])
	_shadows.draw_set_transform(base, 0.0, Vector2(k * (-1.0 if flip else 1.0), k * grow))
	_shadows.draw_texture_rect_region(tex, Rect2(-Vector2(float(tm[0]), float(tm[1])), Vector2(float(kk[0]), float(kk[1]))),
		Rect2(float(m.get("x", 0)), float(m.get("y", 0)), float(kk[0]), float(kk[1])))
	_shadows.draw_set_transform(Vector2.ZERO)


## Rết Tinh đang chui: vết nứt mực răng cưa (lõi giấy) từ `crack_from` tới chỗ ụ đất + ụ đất nứt `u_dat` của tờ ở enemy.pos — lớp Shadows,
## DƯỚI Long Quân (vết nứt chạy tới chân người chơi; vòng đỏ trồi lên ở lớp báo trước). Không quầng.
func _draw_burrow(e: Enemy) -> void:
	var c := e.pos - e.vel * _lag
	var from := c
	for a in e.ai:
		if a != null and a.get("crack_from") is Vector2:
			from = a.get("crack_from")
	var d := c - from
	var n := clampi(int(d.length() / 6.0), 1, 64)
	if d.length() > 4.0:
		var side := Vector2(-d.y, d.x).normalized()
		var pts := PackedVector2Array()
		for i in n + 1:
			var t := float(i) / float(n)
			var j := 0.0 if i == 0 or i == n else (2.2 if i % 2 == 0 else -2.2) * (0.6 + 0.4 * sin(float(i) * 1.7))
			pts.append(from + d * t + side * j)
		_shadows.draw_polyline(pts, Color(UiKit.MUC, 0.85), 2.4)
		_shadows.draw_polyline(pts, Color(UiKit.GIAY_TOI, 0.6), 0.7)
	var rel := "trum/%s.png" % e.kind.trim_suffix("_gia")
	var tex := _load_tex(rel)
	var m: Dictionary = ((frames.get(rel, {}) as Dictionary).get("manh", {}) as Dictionary).get("u_dat", {})
	if tex == null or m.is_empty():
		_shadows.draw_circle(c, 9.0, Color(UiKit.MUC, 0.8))
		return
	var kk: Array = m.get("khung", [64, 64])
	var tm: Array = m.get("tam", [32, 32])
	var k := UiKit.ti_le(frames.get(rel, {}))
	var wob := 1.0 + 0.04 * sin(_t * 18.0)
	_shadows.draw_set_transform(c, 0.0, Vector2(k * wob, k / wob))
	_shadows.draw_texture_rect_region(tex, Rect2(-Vector2(float(tm[0]), float(tm[1])), Vector2(float(kk[0]), float(kk[1]))),
		Rect2(float(m.get("x", 0)), float(m.get("y", 0)), float(kk[0]), float(kk[1])))
	_shadows.draw_set_transform(Vector2.ZERO)


## Bóng trùm đang lặn (đòn B Thuồng Luồng, 03 §3.2 "bóng đen"): mảng mực bầu dục 68% mép sần, 4 nét dao chừa giấy (gạch khắc), viền
## son run; vây `fx/bong_lan.png` nổi giữa. Lớp Shadows — DƯỚI Long Quân (bóng đuổi tới đúng chân; vòng đỏ trồi lên ở lớp báo trước
## trên cùng). Có báo trước của chính trùm (vòng đỏ 0,6 s cuối) thì mực đậm 80% và mép son dày lên.
func _draw_dive_shadow(e: Enemy) -> void:
	var c := e.pos - e.vel * _lag
	var ang := e.facing.angle() if e.facing.length_squared() > 0.01 else 0.0
	var arming := false
	for t in rc.world.telegraphs:
		if t.owner_uid == e.uid and not t.soft:
			arming = true
			break
	var pts := dive_outline(c, ang, _t)
	var ink := 0.8 if arming else DIVE_INK
	_shadows.draw_colored_polygon(pts, Color(UiKit.MUC, ink))
	# nét dao: 4 vạch giấy xiên 45° trong lòng bóng (chừa giấy — khắc, không quầng)
	var ax := Vector2.RIGHT.rotated(ang)
	var ay := Vector2.DOWN.rotated(ang)
	for j in 4:
		var u := -0.55 + 0.37 * float(j)
		var a := c + ax * (u * DIVE_RX - 3.0) + ay * (-DIVE_RY * 0.45)
		var b := c + ax * (u * DIVE_RX + 3.0) + ay * (DIVE_RY * 0.45)
		_shadows.draw_line(a, b, Color(UiKit.GIAY_TOI, 0.32), 1.0)
	var loop := pts.duplicate()
	loop.append(pts[0])
	_shadows.draw_polyline(loop, Color(UiKit.SON, 0.95), 2.0 if arming else 1.25)
	if _dive_tex != null:
		var m: Dictionary = frames.get(KEY_DIVE, {})
		var kp := Vector2(UiKit.khung_px(m, Vector2i(160, 72)))
		var kk := (UiKit.ti_le(m) if m.has("ti_le") else 0.25) * 0.8
		var fi := int(_t * float(m.get("fps_goi_y", 4))) % 2
		_shadows.draw_set_transform(c, ang, Vector2(kk, kk))
		_shadows.draw_texture_rect_region(_dive_tex, Rect2(-kp / 2.0, kp), Rect2(fi * kp.x, 0, kp.x, kp.y))
		_shadows.draw_set_transform(Vector2.ZERO)


## Vệt in nghệ sau mỗi Lao Đồng (chơi thử lượt 1: "lao là vạch mảnh, khó thấy"): tam giác mực rồi tam giác nghệ thon dần, nối đuôi
## lao (tâm khung = giữa thân, dài 13 px logic). draw_primitive 3 đỉnh — gom một lô cho mọi lao (07 §10).
const SPEAR_TRAIL := 16.0
const SPEAR_TRAIL_W := 4.5
func _draw_spear_trails() -> void:
	if rc == null or rc.world == null or _pending:
		return
	var pb := rc.world.player_bullets
	var cm := Color(UiKit.MUC, 0.85)
	var cn := Color(UiKit.NGHE, 0.95)
	var nul := PackedVector2Array()
	for i in pb.count:
		var v := pb.vel[i]
		if v.length_squared() < 1.0:
			continue
		var d := v.normalized()
		var n := Vector2(-d.y, d.x)
		var root := pb.pos[i] - v * _lag - d * 4.0
		var tip := root - d * SPEAR_TRAIL
		_player_bullets.draw_primitive(PackedVector2Array([root + n * (SPEAR_TRAIL_W * 0.5 + 0.8), root - n * (SPEAR_TRAIL_W * 0.5 + 0.8),
			tip - d * 1.0]), PackedColorArray([cm, cm, cm]), nul)
		_player_bullets.draw_primitive(PackedVector2Array([root + n * SPEAR_TRAIL_W * 0.5, root - n * SPEAR_TRAIL_W * 0.5,
			tip + d * 1.5]), PackedColorArray([cn, cn, cn]), nul)


## Viền bầu dục mép sần (lệch ±1 px theo góc, nhấp chậm 3 Hz) của bóng lặn, xoay theo hướng đuổi.
static func dive_outline(c: Vector2, ang: float, t: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	const N := 22
	for i in N:
		var a := TAU * float(i) / N
		var j := 1.0 + 0.07 * sin(a * 5.0 + t * 3.0) + 0.05 * sin(a * 3.0 + 1.3)
		pts.append(c + Vector2(cos(a) * DIVE_RX * j, sin(a) * DIVE_RY * j).rotated(ang))
	return pts


func _shadow(region_idx: int, feet: Vector2) -> void:
	if _shadow_tex == null:
		return
	var meta: Dictionary = frames.get(KEY_SHADOW, {})
	var regions: Array = meta.get("vung", [[4, 4, 40, 16], [52, 4, 64, 24]])
	var k := UiKit.ti_le(meta) if meta.has("ti_le") else 0.25
	var r: Array = regions[clampi(region_idx, 0, regions.size() - 1)]
	var src := Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))
	var size := src.size * k
	_shadows.draw_texture_rect_region(_shadow_tex, Rect2(feet - size / 2.0, size), src, Color(1, 1, 1, float(meta.get("alpha", 0.3))))


## Vỏ sò trên sàn / đang bay về (API.md §11): `vat_pham/vo_so.png` 2 khung lấp lánh, lệch nhịp theo id.
func _draw_pickups() -> void:
	if rc == null or rc.world == null or _shell_tex == null or _pending:
		return
	var pk := rc.world.pickups
	if pk == null:
		return
	var meta: Dictionary = frames.get(KEY_SHELL, {})
	var kp := Vector2(UiKit.khung_px(meta, Vector2i(56, 56)))
	var k := UiKit.ti_le(meta) if meta.has("ti_le") else 0.25
	var sz := kp * k
	for i in pk.count:
		var fi := int(_t * float(meta.get("fps_goi_y", 3)) + float(pk.ids[i]) * 0.41) % 2
		var at := pk.pos[i]
		var lift := Vector2(0, -3) if pk.flying(i) else Vector2.ZERO
		_pickups.draw_texture_rect_region(_shell_tex, Rect2(at - sz / 2.0 + lift, sz), Rect2(fi * kp.x, 0, kp.x, kp.y))


func _draw_overlay() -> void:
	if rc == null or rc.world == null:
		return
	var w := rc.world
	if _door_hint_on:
		_draw_door_hint()
	# Story 007 (draw call ≤ 60; soak 29/10: phòng 9–12 quái tới 70–120 draw call): hai lượt — khiên của MỌI quái trước (vạch thẳng = primitive,
	# gom một lô), rồi dấu trạng thái (một texture, một lô). Trước đây xen khiên / dấu từng quái → mỗi quái 3–4 lần đổi lô.
	for i in _drawn_enemies.size():
		var e := _drawn_enemies[i]
		if e.anim != "an":
			_draw_shield(e, _enemy_center(i))
	for i in _drawn_enemies.size():
		var e := _drawn_enemies[i]
		var s := _enemy_sprites[i]
		var c := _enemy_center(i)
		if e.anim == "an":
			continue        # Ma Trơi đang ẩn: không thân, không dấu trạng thái
		if not s.visible and e.chain == null:
			_overlay.draw_circle(c, e.radius, UiKit.SON)
			_overlay.draw_arc(c, e.radius, 0.0, TAU, 16, UiKit.MUC, 1.0)
		_draw_status_marks(e, c)
		_draw_lob_fruit(e)
	_draw_bark_break(w)
	_draw_hinh_rong(w)
	_draw_tre_nga(w)
	# Thanh máu nhỏ trên đầu Long Quân 16 × 2 khi máu < 100% (05 §3): khung mực, ruột son.
	var pl := w.player
	if pl.state != Player.State.DEAD and pl.state != Player.State.DRAGON and pl.hp < pl.hp_max and pl.hp_max > 0 and not _pending:
		var top := _player_base + Vector2(-8, -PLAYER_BAR_RISE)
		_overlay.draw_rect(Rect2(top - Vector2(1, 1), Vector2(18, 4)), UiKit.MUC)
		var k := float(pl.hp) / float(pl.hp_max)
		var col := UiKit.SON
		if k <= Juice.NEAR_DEATH_RATIO and int(_t * 6.0) % 2 == 0:
			col = UiKit.SON_NHAT
		_overlay.draw_rect(Rect2(top, Vector2(16.0 * k, 2)), col)
	_draw_shrine_hint(w)
	_draw_sluice_cue(w)
	if _lk_tip_left > 0.0 and pl.state != Player.State.DEAD and pl.state != Player.State.DRAGON and not _pending:
		_paper_tag(_player_base + Vector2(0, -PLAYER_POPUP_RISE - 10.0), lk_tip_text(), 9, UiKit.MUC)
	_draw_boss_stamp()
	# Long Khí (ngọc sò tai tượng) bay về thanh trên HUD
	for o in _orbs:
		var kk := clampf(float(o["t"]) / ORB_S, 0.0, 1.0)
		var to := Vector2(70, 23 + safe_top) - room_offset
		var from: Vector2 = o["from"]
		var mid := (from + to) / 2.0 + Vector2(0, -40)
		var p := from.lerp(mid, kk).lerp(mid.lerp(to, kk), kk)
		_overlay.draw_circle(p, 3.2, Color(UiKit.TRANG, 0.9))
		_overlay.draw_circle(p, 2.2, UiKit.CHAM_SANG)


## Cửa cống còn đứng (chơi thử 29/10 A lỗi 5: "không gì gợi ý bắn được"). Còn nguyên: mỗi `SLUICE_GLINT_S` một vệt sáng quét chéo qua mặt
## ván (vật tương tác, như ánh lấp lánh ngọc trai). Đã trúng ≥ 1 đòn: vết nứt trắng viền mực trên ván + 2 tia nước rỉ nhỏ giọt (khung
## `hp2`/`hp1` của tờ đã có nứt, nhưng nhỏ ở cỡ máy) — "bắn tiếp thì vỡ". Trả số cống đang có dấu (test).
const SLUICE_GLINT_S := 2.4
var sluice_cue_count: int = 0
func _draw_sluice_cue(w: World) -> void:
	sluice_cue_count = 0
	if _pending or w.grid == null or w.props == null:
		return
	var pr := w.props
	for c: Vector2i in _props:
		var it: Dictionary = _props[c]
		if str(it["kind"]) != "cong" or w.grid.tile(c) != Grid.SLUICE:
			continue
		var i := c.y * Grid.W + c.x
		var hp := int(pr.hp[i]) if i < pr.hp.size() else pr.sluice_hp
		var base := Vector2((c.x + 0.5) * T, (c.y + 1) * T - 2)
		var face := Rect2(base + Vector2(-7, -22), Vector2(14, 18))
		sluice_cue_count += 1
		if hp >= pr.sluice_hp:
			var k := fmod(_t + float(c.x) * 0.37, SLUICE_GLINT_S) / 0.45
			if k < 1.0:
				var x := face.position.x + face.size.x * (k * 1.4 - 0.2)
				var a := sin(k * PI) * 0.8
				_overlay.draw_line(Vector2(x, face.end.y), Vector2(x + 6.0, face.position.y), Color(UiKit.TRANG, a), 2.0)
			continue
		var pts := PackedVector2Array([face.position + Vector2(9, 0), face.position + Vector2(6, 5), face.position + Vector2(9, 9),
			face.position + Vector2(5, 14), face.position + Vector2(7, 18)])
		if hp <= 1:
			pts.append(face.position + Vector2(3, 18))
		_overlay.draw_polyline(pts, UiKit.MUC, 2.4)
		_overlay.draw_polyline(pts, UiKit.TRANG, 1.0)
		for j in 2:
			var tt := fmod(_t * 1.6 + float(j) * 0.5, 1.0)
			var sx := face.position.x + 5.0 + float(j) * 5.0
			var drop := Vector2(sx + tt * 3.0, face.end.y - 2.0 + tt * tt * 8.0)
			_overlay.draw_circle(drop, 1.1, Color(RISE_FOAM, 1.0 - tt))


## Miếu chưa dâng hương (chơi thử lượt 1: đứng chạm hình bàn thờ mà không kích hoạt, không gì báo phải đi thêm): người chơi trong
## SHRINE_HINT_RING px của tâm bàn thờ → vòng chấm nhũ đúng vùng kích hoạt (RoomRunner.shrine_radius quanh tâm khối M = mép mặt trống đồng)
## nhấp 2 Hz; ngoài vùng mà cách mép ≤ SHRINE_HINT_TEXT px thì thêm dòng "Lại gần để dâng hương" DƯỚI chân Long Quân (Pixel 3 lượt 3 §4 số 7:
## chữ trên đầu đè lên tranh bàn thờ). Trả chữ đang hiện ("" nếu không) — test.
const SHRINE_HINT_RING := 104.0
const SHRINE_HINT_TEXT := 28.0
var shrine_hint_text: String = ""
func _draw_shrine_hint(w: World) -> void:
	shrine_hint_text = ""
	if w.room == null or not w.room.is_shrine_room() or w.room.shrine_used or w.is_awaiting() or _pending or w.grid == null:
		return
	var pl := w.player
	if pl.state == Player.State.DEAD or pl.state == Player.State.DRAGON:
		return
	var best := w.room.shrine_pos
	if not best.is_finite():
		return
	var bd := best.distance_to(pl.pos)
	if bd > SHRINE_HINT_RING:
		return
	var r := RoomRunner.shrine_radius(w)
	var pulse := 0.5 + 0.5 * sin(_t * TAU * 2.0)
	# vòng chấm nhũ (in chấm, không quầng — 06 §0.1): 30 chấm vành mực theo mép vùng dâng hương
	for j in 30:
		var q := best + Vector2.RIGHT.rotated(TAU * float(j) / 30.0 + _t * 0.4) * r
		_overlay.draw_circle(q, 1.6 + 0.5 * pulse, Color(UiKit.MUC, 0.8))
		_overlay.draw_circle(q, 1.1 + 0.4 * pulse, UiKit.NHU_SANG)
	if bd <= r + SHRINE_HINT_TEXT and bd > r:
		shrine_hint_text = UiKit.tr_or("ui.mieu.lai_gan", "Lại gần để dâng hương")
		var f := UiKit.bold()
		if f == null:
			return
		const FS := 9
		var wdt := f.get_string_size(shrine_hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
		var at := _player_base + Vector2(-wdt / 2.0, 16.0)
		at.x = clampf(at.x, 2.0, ROOM_W - wdt - 2.0)
		f.draw_string_outline(_overlay.get_canvas_item(), at, shrine_hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, 4, UiKit.MUC)
		f.draw_string(_overlay.get_canvas_item(), at, shrine_hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, UiKit.NHU_SANG)


## Story 007 (chơi thử chương 2 lượt 2 B lỗi 1: hàng 2–4 biểu tượng mỗi quái + số nhỏ thành mảng trắng che vạch báo trước khi bầy dồn):
## mỗi quái tối đa MỘT dấu — trạng thái mạnh nhất theo STATUS_PRIORITY — và ẩn hẳn khi tâm quái cách người chơi < STATUS_HIDE_R px.
const STATUS_PRIORITY: PackedStringArray = ["choang", "troi", "chay", "doc", "cham"]
const STATUS_HIDE_R := 24.0


## Dấu trạng thái sẽ vẽ trên quái `e` khi người chơi ở `player_pos` (px phòng): id trong STATUS_PRIORITY hoặc "" (không có / quá gần).
## Ví dụ: quái vừa Cháy vừa Chậm, cách 60 px → "chay"; cách 20 px → "".
static func status_mark(e: Enemy, player_pos: Vector2) -> String:
	if player_pos.is_finite() and e.pos.distance_to(player_pos) < STATUS_HIDE_R:
		return ""
	for id in STATUS_PRIORITY:
		match id:
			"choang":
				if e.stun_steps > 0:
					return id
			"troi":
				if e.root_steps > 0:
					return id
			"chay":
				if e.burn_steps > 0:
					return id
			"doc":
				if e.poison_steps > 0:
					return id
			"cham":
				if e.slow_steps > 0:
					return id
	return ""


## Dấu trạng thái trên đầu quái (02 §4.4) — `fx/dau_trang_thai.png` (hàng = Cháy/Độc/Chậm/Trói/Choáng, 2 khung nhấp), 12 px logic,
## giữa đầu quái; một dấu mỗi quái (`status_mark`, story 007).
func _draw_status_marks(e: Enemy, c: Vector2) -> void:
	if _status_tex == null:
		return
	var meta: Dictionary = frames.get(KEY_STATUS, {})
	var order: Array = meta.get("thu_tu", ["chay", "doc", "cham", "troi", "choang"])
	var pp := rc.world.player.pos if rc != null and rc.world != null else Vector2.INF
	var mark := status_mark(e, pp)
	if mark == "":
		return
	var on := PackedStringArray([mark])
	var kp := Vector2(UiKit.khung_px(meta, Vector2i(48, 48)))
	var k := UiKit.ti_le(meta) if meta.has("ti_le") else 0.25
	var sz := kp * k
	var fi := int(_t * float(meta.get("fps_goi_y", 3))) % maxi(1, int(meta.get("cot", 2)))
	var head := c - Vector2(0, e.radius + 9.0)
	var x0 := -float(on.size() - 1) * (sz.x * 0.8) / 2.0
	for j in on.size():
		var row := order.find(on[j])
		if row < 0:
			continue
		var at := head + Vector2(x0 + j * sz.x * 0.8, 0)
		_overlay.draw_texture_rect_region(_status_tex, Rect2(at - sz / 2.0, sz), Rect2(fi * kp.x, row * kp.y, kp.x, kp.y))


# =====================================================================================================
# Sự kiện → juice, số nổi, hiệu ứng
# =====================================================================================================

func _on_events(events: Array[Dictionary]) -> void:
	for e in events:
		juice.react(e)
		var at: Vector2 = e.get("pos", Vector2.ZERO)
		match str(e["type"]):
			Events.ENEMY_HIT:
				var src := str(e.get("source", ""))
				var crit := bool(e.get("crit", false))
				var uid := int(e.get("uid", 0))
				if show_numbers:
					if src == "hoa_rong" or src == "song_rong":
						popup_dragon(int(e.get("amount", 0)), at, uid)
					else:
						var kind := "chi_mang" if crit else "thuong"
						if src == "chay":
							kind = "vang"
						popup_damage(int(e.get("amount", 0)), at, kind, uid)
				if src != "chay" and src != "doc" and src != "thuy_nuoc_xoay":
					fx_over.play("trung", at, "chi_mang" if crit else "chay", float(randi() % 4) * PI / 2.0, 1.05 if crit else 0.8)
					_squash[uid] = _t
			Events.NEAR_MISS:
				# Đề xuất lượt 3 T2 (hai người chơi thử chưa thấy "Né!"): chữ 16 px ngọc viền mực + chớp vòng ngọc 6 px trong 0,25 s.
				# Cả hai ở dưới lớp đạn (Popups / FxOver < LopDanDich, 02 §5.2). Không khựng hình.
				_popup_over_player(UiKit.tr_or("ui.so.ne", "Né!"), "ne")
				fx_over.ring(_player_base, NE_RING_R, NE_RING_R + NE_RING_GROW, NE_RING_S, UiKit.NGOC, NE_RING_W)
			Events.PLAYER_DODGED:
				if str(e.get("how", "")) == "dodge":
					_popup_over_player(UiKit.tr_or("ui.so.don", "Độn!"))
				else:
					fx_over.ring(_player_base, 6.0, 14.0, 0.25, UiKit.NGHE_NHAT, 1.5)
			Events.ENEMY_KILLED:
				_on_kill(e, at)
			Events.ENEMY_VANISHED:
				fx_over.play("chet", at, "", 0.0, 0.6)   # tờ chet đặc mọi khung (D lượt 2): không nhân alpha mờ
			Events.ENEMY_SPAWN_STARTED:
				fx_under.play("bao", at, "vong_hien", 0.0, 1.0, 0.9, SPAWN_STEPS_FULL / 60.0)
			Events.PLAYER_HIT:
				_player_hit_t = _t
				fx_over.play("trung", _player_base, "chi_mang", 0.0, 0.7, 0.9)
			Events.DRAGON_STARTED when str(e.get("kieu", "")) == LongKhi.KIEU_TIEN:
				# Áo Lông Tiên (1.1): áo lông xoè — vòng nghệ + vụn lông nghệ / mực quanh nàng (không sóng nước, không gầm rồng).
				_lk_tip_left = 0.0
				fx_over.ring(at, 6.0, 26.0, 0.35, Color(AO_LONG_RING, 0.95), 2.0, 2)
				fx_over.burst(at, [AO_LONG_RING, UiKit.NHU_SANG, UiKit.MUC], 14, 1.4, 0.5)
			Events.DRAGON_WAVE when str(e.get("kieu", "")) == LongKhi.KIEU_TIEN:
				# Cánh Hạ: vạt áo lông đập xuống — vòng nghệ tỏa tới bán kính trong 0,35 s + vòng mực mảnh, lông tung (không sóng nước).
				var rr := float(e.get("radius", 72.0))
				fx_under.ring(at, 6.0, rr, 0.35, AO_LONG_RING, 4.0, 3)
				fx_under.ring(at, 4.0, rr * 0.8, 0.3, Color(UiKit.MUC, 0.8), 1.5, 2)
				fx_under.play("no", at, "than", 0.0, rr / 28.0)
				fx_over.burst(at, [AO_LONG_RING, UiKit.TRANG, UiKit.MUC], 22, 1.8, 0.5)
			Events.DRAGON_ENDED when str(e.get("kieu", "")) == LongKhi.KIEU_TIEN:
				pass   # Âu Cơ không hiện lại ở chỗ khác (đi bộ suốt) — không dấu chỗ đáp
			Events.DRAGON_STARTED when _giong_on():
				# Ngựa Sắt (1.2): lửa bùng quanh Gióng — vòng nghệ + vụn nghệ / nhũ / mực (không sóng nước, không gầm rồng).
				_lk_tip_left = 0.0
				fx_over.ring(at, 6.0, 30.0, 0.35, Color(TRE_NGA_COL, 0.95), 2.0, 2)
				fx_over.burst(at, [TRE_NGA_COL, UiKit.NHU_SANG, UiKit.MUC], 18, 1.6, 0.5)
				fx_under.play("no", at, "than", 0.0, 0.9)
			Events.DRAGON_WAVE when _giong_on():
				# Kết Ngựa Sắt = "Cú Đáp Rồng" ở lõi: vòng lửa nghệ tỏa tới bán kính + vòng mực mảnh (không sóng nước).
				var rg := float(e.get("radius", 40.0))
				fx_under.ring(at, 6.0, rg, 0.4, TRE_NGA_COL, 4.0, 3)
				fx_under.ring(at, 4.0, rg * 0.8, 0.3, Color(UiKit.MUC, 0.8), 1.5, 2)
				fx_under.play("no", at, "than", 0.0, rg / 24.0)
				fx_over.burst(at, [TRE_NGA_COL, UiKit.TRANG, UiKit.MUC], 24, 1.8, 0.5)
			Events.DRAGON_ENDED when _giong_on():
				_land_mark_until = _t + LAND_MARK_S
			Events.DRAGON_STARTED:
				fx_under.play("song", at, "", 0.0, 1.4, 0.9)
				fx_over.play("no", at, "than", 0.0, 0.9)
				_lk_tip_left = 0.0
				# Khoảnh khắc kích hoạt (GĐMT lượt 1 C2): vòng + vụn nhũ quanh Long Quân — nhỏ, ≤ 5% màn (06 §0.2).
				fx_over.ring(at, 6.0, 30.0, 0.35, Color(UiKit.NHU, 0.95), 2.0, 2)
				fx_over.burst(at, [UiKit.NHU, UiKit.NHU_SANG, UiKit.MUC], 16, 1.5, 0.5)
				_chains.dragon_roar_left = ChainView.ROAR_TIME
			Events.DRAGON_WAVE:
				var r := float(e.get("radius", 40.0))
				# "Cú Đáp Rồng": vòng nước (chàm sáng) tỏa tới bán kính sóng trong 0,4 s, nét 4 px (lượt 4 story 001: 0,25 s trắng 2 px mờ quá)
				fx_under.ring(at, 6.0, r, 0.4, UiKit.CHAM_SANG, 4.0, 3)
				fx_under.play("song", at, "", 0.0, r / 24.0, 0.9)
				# bông nổ sóng nằm DƯỚI Long Quân + trùm (bot lượt 3: bông nổ + hàm trùm ngay trên đầu người chơi lúc đáp)
				fx_under.play("no", at, "than", 0.0, r / 24.0)
				fx_over.burst(at, [UiKit.TRANG, UiKit.CHAM_SANG], 24, 1.8, 0.5)
				_chains.dragon_roar_left = ChainView.ROAR_TIME
			Events.DRAGON_ENDED:
				if not bool(e.get("wave", true)):
					fx_under.play("song", at)
				_land_mark_until = _t + LAND_MARK_S
			Events.LONG_KHI_FULL:
				if not _lk_tip_done:
					_lk_tip_done = true
					# Một lời nhắc thôi (duyệt RC 30/10 N7): HUD đang hiện dải Hóa Rồng / dải hướng dẫn phòng 0 thì không hiện mẩu giấy.
					var hud := rc.get_node_or_null("HUD") if rc != null else null
					if not (hud != null and hud.has_method("dragon_prompt_shown") and bool(hud.call("dragon_prompt_shown"))):
						_lk_tip_left = LK_TIP_S
			Events.BOSS_DEFEATED:
				_bd = {"pos": at, "t0": _t, "stamped": false, "center": boss_stamp_center(at)}
				_chains.shatter(int(e.get("uid", 0)))
			Events.PICKUP_COLLECTED:
				fx_over.play("nhat", at)
			Events.PHASE_CHANGED:
				_flash_until[int(e.get("uid", 0))] = _t + PHASE_FLASH_S
				var b := rc.world.find_enemy(int(e.get("uid", 0))) if rc != null and rc.world != null else null
				if b != null:
					fx_under.ring(b.pos, 8.0, 56.0, 0.5, Color(UiKit.SON, 0.9), 2.0, 2)
			Events.BOSS_ROAR:
				# Gầm (Thuồng Luồng mở đầu trận): sóng loang lớn + hai vòng son quanh đầu — ảnh 33% vẫn thấy con trùm trồi lên.
				var rb := rc.world.find_enemy(int(e.get("uid", 0))) if rc != null and rc.world != null else null
				if rb != null:
					fx_under.play("song", rb.pos, "", 0.0, 2.2, 0.95)
					fx_under.ring(rb.pos, 10.0, 64.0, 0.6, Color(UiKit.SON, 0.9), 2.0, 2)
			Events.SKILL_PROC:
				_on_skill_proc(e, at)
			Events.ENEMY_ACTION:
				if str(e.get("action", "")) == "lo_ren_bat":
					_on_forges_lit()
			"iron_picked":
				# Nhặt sắt (Ngư Tinh pha 3): bùng nghệ ở lò + vòng nghệ quanh Long Quân
				fx_over.burst(at, [UiKit.NGHE, UiKit.SON, UiKit.MUC], 10, 1.1, 0.4)
				fx_under.ring(_player_base, 6.0, 20.0, 0.3, UiKit.NGHE, 2.5)
			"iron_thrown":
				fx_over.burst(at + Vector2(0, -ForgeView.CARRY_RISE), [UiKit.NGHE, UiKit.MUC], 6, 0.9, 0.3)
			"iron_hit":
				# Trúng miệng: nổ lửa lớn + vòng son–nghệ + vụn nhũ (khựng/rung: Juice). Số 240 + chớp trắng: enemy_hit của lõi.
				fx_over.play("no", at, "chay", 0.0, 1.6)
				fx_over.burst(at, [UiKit.NGHE, UiKit.SON, UiKit.NHU_SANG, UiKit.MUC], 22, 1.7, 0.55)
				fx_under.ring(at, 8.0, 44.0, 0.45, Color(UiKit.NGHE, 0.95), 3.0, 2)
				_flash_until[int(e.get("uid", 0))] = _t + PHASE_FLASH_S
			"iron_miss":
				_forge_over.miss_at(at)
				fx_over.burst(at, [UiKit.MUC, UiKit.SON], 6, 0.8, 0.35)
			Events.SKILL_TAKEN, Events.RELIC_GAINED:
				# Khoảnh khắc "đã" in nhũ (06 §0.2): chỉ bậc Thần / Song Kỹ / Thần khí — nổ nhũ quanh Long Quân.
				if str(e.get("type", "")) == Events.RELIC_GAINED or str(e.get("tier", "")) == "than":
					fx_over.play("no", _player_base, "than", 0.0, 0.8)
			Events.PROP_HIT:
				var c: Variant = e.get("cell", null)
				if c is Vector2i:
					_prop_hit_t[c] = _t
					fx_over.play("trung", Vector2(c) * T + Vector2(8, 6), "chay", float(randi() % 4) * PI / 2.0, 0.55, 0.9)
			Events.PROP_BROKEN:
				var kind := str(e.get("kind", ""))
				if kind == "luoi":
					fx_under.play("song", at, "", 0.0, 0.5, 0.6)
				else:
					fx_over.burst(at, [UiKit.GIAY_TOI, UiKit.MUC], 8, 1.0, 0.4)
			Events.PROP_EXPLODED:
				var rr := float(e.get("radius", 28.0))
				# D lượt 3 (GĐMT T4): tờ nổ riêng 6 khung 0,6 s phủ kín vòng báo r 28 + vết cháy sém dưới đất 4 s
				fx_under.play("sem", at, "", randf() * TAU, rr / 28.0)
				if not fx_over.play("no_vo", at, "", 0.0, rr / 28.0):
					fx_over.play("no", at, "chay", 0.0, rr / 24.0)
				fx_over.burst(at, [UiKit.NGHE, UiKit.SON], 14, 1.4, 0.45)
				fx_under.ring(at, 6.0, rr, 0.3, Color(UiKit.NGHE, 0.9), 2.0, 1)
			Events.CLAM_PEARL:
				fx_over.play("nhat", at, "", 0.0, 1.2)
				if str(e.get("kind", "")) == "long_chim":
					# Thả chim (chương 2): đàn vụn giấy trắng bay lên
					fx_over.burst(at + Vector2(0, -10), [UiKit.TRANG, UiKit.GIAY, UiKit.MUC], 10, 1.2, 0.6)
				_orbs.append({"from": at, "t": 0.0})
			Events.REED_BURNING:
				var rcell: Variant = e.get("cell", null)
				if rcell is Vector2i:
					_reed_burning(rcell)
			Events.REED_BURNT:
				var bcell: Variant = e.get("cell", null)
				if bcell is Vector2i:
					_reed_burnt(bcell)
			Events.DOOR_OPENED:
				_door_open_t = _t
				_preload_room_art(str(e.get("next_map", "")))
				_preload_boss_sheet(str(e.get("next_boss", "")))
			Events.ROOM_STARTED:
				_door_open_t = -1.0
				_bd = {}
				_land_mark_until = -1.0
				_grid_ref = null
				fx_under.clear()
				fx_over.clear()
				_flash_until.clear()
				_squash.clear()
				_orbs.clear()
				_forge_over.clear()


func _on_skill_proc(e: Dictionary, at: Vector2) -> void:
	match str(e.get("id", "")):
		"hoa_lua_lan":
			# Nổ Lửa Lan đúng tầm (bán kính trong sự kiện, mặc định 24 = cỡ thật của fx/no.png) — bậc Quý: hàng nghệ, không nhũ.
			var r := float(e.get("radius", 24.0))
			fx_over.play("no", at, "chay", 0.0, r / 24.0)
			fx_over.burst(at, [UiKit.NGHE, UiKit.MUC], 10, 1.2, 0.4)
		"tk_trong_dong":
			# Vòng sóng trống do GuardView vẽ theo `visuals` (bán kính thật); thêm sóng mực mảnh ngoài cùng.
			var r2 := float(e.get("radius", 64.0))
			fx_under.ring(at, r2 * 0.6, r2, 0.35, Color(UiKit.NGHE_NHAT, 0.8), 1.0, 1)
		"hoa_sat_nung":
			fx_over.play("trung", at, "chay", 0.0, 0.6, 0.9)
		_:
			pass   # thuy_nuoc_xoay: GuardView vẽ xoáy theo visuals; không vẽ vòng mỗi nhịp


## Lò rèn bật lửa (Ngư Tinh vào pha 3): bùng lửa ở miệng mỗi lò + vòng nghệ ở chỗ nhặt.
func _on_forges_lit() -> void:
	if rc == null or rc.world == null or rc.world.grid == null:
		return
	for c in rc.world.grid.forge_cells:
		var at := Grid.cell_center(c)
		var side := -1.0 if c.x < Grid.W / 2 else 1.0
		var m := at + Vector2(ForgeView.MOUTH_OFF.x * side, ForgeView.MOUTH_OFF.y)
		fx_over.play("no", m + Vector2(0, -4), "chay", 0.0, 0.9)
		fx_over.burst(m, [UiKit.NGHE, UiKit.SON, UiKit.MUC], 12, 1.3, 0.5)
		fx_under.ring(at, 4.0, 22.0, 0.5, UiKit.NGHE, 2.5, 2)


## Hạ quái (02 §12): mực loang + 6–10 mảnh màu quái; Tinh Anh nổ nghệ ×1 + 14 mảnh; trùm phụ / trùm: nổ ×2 + mực loang lớn + 40 mảnh.
func _on_kill(e: Dictionary, at: Vector2) -> void:
	var kind := str(e.get("kind", ""))
	var cols := _colors_for(kind)
	if bool(e.get("boss", false)):
		fx_over.play("chet", at, "", 0.0, 2.0)
		fx_over.play("no", at + Vector2(-6, -4), "chay", 0.0, 1.4)
		fx_over.play("no", at + Vector2(7, 5), "chay", 0.0, 1.1)
		fx_over.burst(at, cols, 40, 1.6, 0.7)
		fx_under.ring(at, 8.0, 72.0, 0.6, Color(UiKit.SON, 0.9), 2.0, 3)
	elif bool(e.get("elite", false)):
		fx_over.play("chet", at, "", 0.0, 1.0)
		fx_over.play("no", at, "chay", 0.0, 0.9)
		fx_over.burst(at, cols, 14, 1.3)
	else:
		fx_over.play("chet", at, "", 0.0, 0.75 if bool(e.get("minion", false)) else 0.95)
		fx_over.burst(at, cols, 6 if bool(e.get("minion", false)) else 9)


func _update_orbs(delta: float) -> void:
	var i := 0
	while i < _orbs.size():
		_orbs[i]["t"] = float(_orbs[i]["t"]) + delta
		if float(_orbs[i]["t"]) >= ORB_S:
			_orbs.remove_at(i)
		else:
			i += 1


## Số sát thương trên quái `uid`. Cùng quái + cùng kiểu đã có số mới hiện < POPUP_MERGE_S → CỘNG vào số đó (đòn nhiều tia / nhiều
## đốt rồng trúng một lượt không còn "15" đè "15"); chí mạng gộp thì dập lại. Trả về ô pool.
## Cửa sổ gộp số (giây) cho một đòn `amount`: số nhỏ (< POPUP_SMALL) gộp trong POPUP_MERGE_SMALL_S (story 007: chơi thử chương 2 lượt 2
## B lỗi 1 — số Cháy / Độc / tia nhỏ chồng nhau che vạch báo trước), số thường trong POPUP_MERGE_S.
static func merge_window(amount: int) -> float:
	return POPUP_MERGE_SMALL_S if amount < POPUP_SMALL else POPUP_MERGE_S


func popup_damage(amount: int, at: Vector2, kind: String, uid: int) -> int:
	if uid >= 0:
		for j in POPUP_POOL:
			if _popup_age[j] < merge_window(amount) and _popup_uid[j] == uid and _popup_kind[j] == kind:
				_popup_amount[j] += amount
				_relabel_popup(j, str(_popup_amount[j]))
				if kind == "chi_mang":
					_popup_age[j] = 0.0
				return j
	var i := _popup(str(amount), at, kind, uid)
	_popup_amount[i] = amount
	return i


## Số Hóa Rồng trên quái `uid` (mockup_trum "450"): mọi đòn rồng / sóng rồng trong DRAGON_MERGE_S kể từ lúc số sinh cộng vào một
## số mộc son (kiểu chí mạng) ×DRAGON_NUM_SCALE; mỗi lần cộng dập lại và giữ số chưa thu nhỏ. Trả về ô pool.
func popup_dragon(amount: int, at: Vector2, uid: int) -> int:
	for j in POPUP_POOL:
		if _popup_big[j] == 1 and _popup_uid[j] == uid and _popup_age[j] < POPUP_LIFE and _t - _popup_born[j] < DRAGON_MERGE_S:
			_popup_amount[j] += amount
			_popup_age[j] = minf(_popup_age[j], CRIT_PUNCH_S)
			_relabel_popup(j, str(_popup_amount[j]))
			return j
	var i := _popup(str(amount), at, "chi_mang", uid)
	var l := _popup_labels[i]
	var sz := l.get_minimum_size() * DRAGON_NUM_SCALE
	_popup_scale[i] = DRAGON_NUM_SCALE
	_popup_size[i] = sz
	_popup_big[i] = 1
	_popup_born[i] = _t
	_popup_amount[i] = amount
	_popup_from[i] = _stack_above_alive(i, at + Vector2(-sz.x / 2.0, -sz.y - 6.0), sz, popup_punch(0.0, "chi_mang"))
	l.position = _popup_from[i]
	return i


## Ô pool `i` có phải số Hóa Rồng (test).
func popup_is_dragon(i: int) -> bool:
	return i >= 0 and i < POPUP_POOL and _popup_big[i] == 1


## Lỗ nhạt của lớp trước quanh Long Quân (tâm thân; Hóa Rồng / chết thì tắt).
func _update_front_hole(w: World) -> void:
	if _front_mat == null or not _front.visible:
		return
	var on := w.player.state != Player.State.DEAD and _player.visible
	var lo := (_player_base + Vector2(0, -8.0) - _front.position) / maxf(0.001, _k) if on else Vector2(-9999, -9999)
	_front_mat.set_shader_parameter("lo", lo)
	_front_mat.set_shader_parameter("r", FRONT_HOLE_R / maxf(0.001, _k))


## Độ đậm lớp trước tại điểm `p` (px phòng) với tâm lỗ hiện tại — test (cùng công thức shader).
func front_alpha_at(p: Vector2) -> float:
	if _front_mat == null:
		return 1.0
	var lo: Vector2 = _front_mat.get_shader_parameter("lo")
	var r := float(_front_mat.get_shader_parameter("r"))
	var d := ((p - _front.position) / maxf(0.001, _k)).distance_to(lo)
	return FRONT_FADE if d < r * 0.7 else (0.7 if d < r else 1.0)


## Tâm triện "TRỪ YÊU": chỗ trùm gục, kéo vào trong phòng để cả triện nằm trong khung.
static func boss_stamp_center(at: Vector2) -> Vector2:
	var h := BD_STAMP_SIZE / 2.0 + 8.0
	return Vector2(clampf(at.x, h, ROOM_W - h), clampf(at.y, h + 18.0, ROOM_H - h))


## Giây kể từ lúc hạ trùm (−1 = không có khoảnh khắc nào) — test.
func boss_death_elapsed() -> float:
	return _t - float(_bd["t0"]) if not _bd.is_empty() else -1.0


func boss_stamp_visible() -> bool:
	var el := boss_death_elapsed()
	return el >= BD_STAMP_AT and el < BD_LIFE


func _update_boss_death() -> void:
	if _bd.is_empty():
		return
	var el := _t - float(_bd["t0"])
	if el >= BD_LIFE:
		_bd = {}
		return
	if not bool(_bd["stamped"]) and el >= BD_STAMP_AT + BD_STAMP_IN:
		_bd["stamped"] = true
		juice.shake_level(Juice.Level.VUA)
		var c: Vector2 = _bd["center"]
		fx_under.ring(c, BD_STAMP_SIZE * 0.45, BD_STAMP_SIZE * 1.1, 0.4, Color(UiKit.MUC, 0.8), 2.0, 2)


## Mực loang trên hồ chỗ trùm gục (lớp Shadows, dưới người chơi): loang ra trong 0,6 s, đậm 70% rồi lắng còn 35%. Phẳng từng lớp.
func _draw_boss_ink() -> void:
	if _bd.is_empty():
		return
	var el := _t - float(_bd["t0"])
	var c: Vector2 = _bd["pos"]
	var g := 1.0 - pow(1.0 - clampf(el / 0.6, 0.0, 1.0), 3.0)
	var a := 0.7 if el < 1.2 else lerpf(0.7, 0.35, clampf((el - 1.2) / 1.0, 0.0, 1.0))
	if el > BD_LIFE - 0.5:
		a *= clampf((BD_LIFE - el) / 0.5, 0.0, 1.0)
	for layer_i in 2:
		var rr := BD_INK_R * g * (1.0 if layer_i == 0 else 0.55)
		if rr < 1.0:
			continue
		var pts := PackedVector2Array()
		for i in 28:
			var t := TAU * float(i) / 28.0
			pts.append(c + Vector2(cos(t), sin(t) * 0.62) * rr * (1.0 + 0.13 * sin(float(i) * 2.3) + 0.06 * sin(float(i) * 5.1)))
		_shadows.draw_colored_polygon(pts, Color(UiKit.MUC, a * (1.0 if layer_i == 0 else 0.9)))
	for d in 6:
		var t2 := TAU * (float(d) + 0.3 * sin(float(d) * 1.7)) / 6.0
		_shadows.draw_circle(c + Vector2(cos(t2), sin(t2) * 0.62) * BD_INK_R * g * 1.18, 1.5 + float(d % 3) * 0.6, Color(UiKit.MUC, a))


## Triện son "TRỪ YÊU" (lớp Overlay): đập từ ×1,9 xuống ×1 trong BD_STAMP_IN, xoay −8°, mép sần như dấu đóng tay, chữ trắng điệp.
func _draw_boss_stamp() -> void:
	if not boss_stamp_visible():
		return
	var el := boss_death_elapsed()
	var c: Vector2 = _bd["center"]
	var k := clampf((el - BD_STAMP_AT) / BD_STAMP_IN, 0.0, 1.0)
	var sc := lerpf(1.9, 1.0, k * k)
	var a := 1.0 if el < BD_LIFE - 0.4 else clampf((BD_LIFE - el) / 0.4, 0.0, 1.0)
	var h := BD_STAMP_SIZE / 2.0
	_overlay.draw_set_transform(c, -0.14, Vector2(sc, sc))
	var pts := PackedVector2Array()
	var n := 10
	for side in 4:
		for i in n:
			var u := float(i) / float(n)
			var q: Vector2
			match side:
				0:
					q = Vector2(-h + 2.0 * h * u, -h)
				1:
					q = Vector2(h, -h + 2.0 * h * u)
				2:
					q = Vector2(h - 2.0 * h * u, h)
				_:
					q = Vector2(-h, h - 2.0 * h * u)
			var j := 1.3 * sin(float(side * n + i) * 2.9) + 0.7 * sin(float(side * n + i) * 7.3)
			pts.append(q + q.normalized() * j)
	_overlay.draw_colored_polygon(pts, Color(UiKit.SON, a))
	_overlay.draw_rect(Rect2(-h + 6.0, -h + 6.0, 2.0 * h - 12.0, 2.0 * h - 12.0), Color(UiKit.TRANG, a), false, 2.5)
	var f := UiKit.bold()
	if f != null:
		var lines := UiKit.tr_or("ui.hoa_rong.trien", "TRỪ\nYÊU").split("\n")
		const FS := 22
		for li in lines.size():
			var lw := f.get_string_size(lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x
			f.draw_string(_overlay.get_canvas_item(), Vector2(-lw / 2.0, -4.0 + 24.0 * float(li)), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1,
				FS, Color(UiKit.TRANG, a))
	_overlay.draw_set_transform(Vector2.ZERO)


## Mẩu giấy gợi ý (in: giấy dó mép răng cưa nhỏ, vành mực, chữ mực) căn giữa `center` (px phòng), kéo vào trong phòng. Trả ô đã vẽ.
func _paper_tag(center: Vector2, text: String, fs: int, col: Color = UiKit.MUC) -> Rect2:
	var f := UiKit.bold()
	if f == null or text == "":
		return Rect2()
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(center - Vector2(tw / 2.0 + 5.0, float(fs) * 0.5 + 3.0), Vector2(tw + 10.0, float(fs) + 6.0))
	r.position.x = clampf(r.position.x, 1.0, ROOM_W - r.size.x - 1.0)
	r.position.y = clampf(r.position.y, 1.0, ROOM_H - r.size.y - 1.0)
	var n := maxi(2, int(r.size.x / 5.0))
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(Vector2(r.position.x + r.size.x * float(i) / float(n), r.position.y + (0.0 if i % 2 == 0 else 1.2)))
	for i in range(n, -1, -1):
		pts.append(Vector2(r.position.x + r.size.x * float(i) / float(n), r.end.y - (0.0 if i % 2 == 1 else 1.2)))
	_overlay.draw_colored_polygon(pts, UiKit.GIAY)
	pts.append(pts[0])
	_overlay.draw_polyline(pts, UiKit.MUC, 1.0)
	f.draw_string(_overlay.get_canvas_item(), Vector2(r.position.x + 5.0, r.position.y + 3.0 + float(fs) * 0.82), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	return r


## Chữ mẩu giấy "Chạm đúp để Hóa Rồng" đang hiện ("" nếu không) — test.
func lk_tip_text() -> String:
	if _lk_tip_left <= 0.0:
		return ""
	var p := rc.world.player if rc != null and rc.world != null else null
	if p != null and p.is_au_co():
		return UiKit.tr_or("au_co.goi_y.cham_dup", "Chạm đúp để khoác Áo Lông Tiên")
	if p != null and p.is_thanh_giong():
		return UiKit.tr_or("thanh_giong.goi_y.cham_dup", "Chạm đúp để cưỡi Ngựa Sắt")
	return UiKit.tr_or("ui.goi_y.cham_dup", "Chạm đúp để Hóa Rồng")


## Chum đang sáng (trận Giao Long): vòng in nghệ nhấp 2 Hz đúng bán kính chạm (`chum_r`, 18 px) dưới chân chum + 4 thoi chỉ vào — chỗ cần
## đi tới phải đọc được giữa đạn (docs/10 §5). Chỉ hình — luật ở src/core/boss/giao_long.gd.
func _draw_chum_lit(w: World) -> void:
	var a := giao_long_ai(w)
	if a == null:
		return
	var lit := int(a.get("chum_lit"))
	var cells: Array = a.get("drum_cells")
	if lit < 0 or lit >= cells.size():
		return
	var c := Grid.cell_center(cells[lit])
	var r := float(a.get("chum_r"))
	var k := 0.5 + 0.5 * absf(sin(_t * TAU))
	_shadows.draw_arc(c, r, 0.0, TAU, 40, Color(UiKit.MUC, 0.85), 3.5)
	_shadows.draw_arc(c, r, 0.0, TAU, 40, Color(AO_LONG_RING, 0.6 + 0.4 * k), 2.0)
	for i in 4:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / 4.0 + PI / 4.0)
		var q := c + d * (r + 4.0 + 3.0 * k)
		_shadows.draw_colored_polygon(PackedVector2Array([q - d * 4.0, q + d.orthogonal() * 2.0, q + d * 1.0, q - d.orthogonal() * 2.0]),
			AO_LONG_RING)


## Lượt đang chơi Thánh Gióng (1.2) — chọn hiệu ứng lửa thay sóng nước cho sự kiện Hóa Rồng (lõi chung).
func _giong_on() -> bool:
	return rc != null and rc.world != null and rc.world.player != null and rc.world.player.is_thanh_giong()


## Bụi tre đang sáng (1.2 trận Yêu Khói Binh): vòng in nghệ nhấp 2 Hz đúng bán kính nhổ tre (`chum_r` / `tre_r` của AI, 18 px) dưới
## gốc bụi + 4 thoi chỉ vào (như chum mực). Chỉ hình — luật ở AI trùm của luồng A.
func _draw_tre_lit(w: World) -> void:
	var a := tre_ai(w)
	if a == null or tre_nga_on(w):
		return
	var lit := tre_lit_index(a)
	var cells: Array = a.get("drum_cells")
	if lit < 0 or lit >= cells.size():
		return
	var c := Grid.cell_center(cells[lit])
	var r := float(a.get("tre_r") if a.get("tre_r") != null else (a.get("chum_r") if a.get("chum_r") != null else 18.0))
	var k := 0.5 + 0.5 * absf(sin(_t * TAU))
	_shadows.draw_arc(c, r, 0.0, TAU, 40, Color(UiKit.MUC, 0.85), 3.5)
	_shadows.draw_arc(c, r, 0.0, TAU, 40, Color(TRE_NGA_COL, 0.6 + 0.4 * k), 2.0)
	for i in 4:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / 4.0 + PI / 4.0)
		var q := c + d * (r + 4.0 + 3.0 * k)
		_shadows.draw_colored_polygon(PackedVector2Array([q - d * 4.0, q + d.orthogonal() * 2.0, q + d * 1.0, q - d.orthogonal() * 2.0]),
			TRE_NGA_COL)


var _tn_total: float = 0.0   # Tre Ngà: giây còn lại lớn nhất từ lúc bật (cung thời gian)


## Tre Ngà (1.2, docs/11 §2 #9): Gióng vác cây tre ngà — một thân tre nghệ chéo sau lưng (đốt khắc mực, ngọn lá) + cung thời gian còn
## lại nghệ quanh người. Trên lớp Overlay (trên nhân vật), nét phẳng, không quầng.
func _draw_tre_nga(w: World) -> void:
	if not tre_nga_on(w) or w.player.state == Player.State.DEAD:
		_tn_total = 0.0
		return
	var secs := tre_nga_left(w)
	_tn_total = maxf(_tn_total, secs)
	var left := clampf(secs / maxf(0.1, _tn_total), 0.0, 1.0) if _tn_total > 0.0 else 1.0
	var c := _player_base + Vector2(0, -6)
	var sway := sin(_t * 5.0) * 0.08
	var d := Vector2(0.55, -1.0).normalized().rotated(sway)
	var a0 := c - d * 9.0
	var a1 := c + d * 17.0
	_overlay.draw_line(a0, a1, UiKit.MUC, 3.4)
	_overlay.draw_line(a0, a1, TRE_NGA_COL, 2.0)
	for i in 4:
		var q := a0.lerp(a1, 0.2 + 0.2 * float(i))
		_overlay.draw_line(q - d.orthogonal() * 1.8, q + d.orthogonal() * 1.8, UiKit.MUC, 1.0)
	for j in 3:
		var la := d.rotated(-0.9 + 0.9 * float(j)) * 5.0
		_overlay.draw_line(a1, a1 + la, UiKit.MUC, 1.6)
	_overlay.draw_arc(c, 16.0, -PI / 2.0, -PI / 2.0 + TAU * left, 32, Color(TRE_NGA_COL, 0.9), 1.6)


## Hình Rồng (trận Giao Long): vân mực chàm xoắn quanh người chơi (hai cung xoay ngược + 3 lọn xoắn) và cung thời gian còn lại — "mực
## châm hình rồng lên mình" (LNCQ). Trên lớp Overlay (trên nhân vật), nét mảnh để không che hình.
func _draw_hinh_rong(w: World) -> void:
	var a := giao_long_ai(w)
	if a == null or not bool(a.call("hinh_rong_active", w)) or w.player.state == Player.State.DEAD:
		_hr_total = 0.0
		return
	var c := _player_base + Vector2(0, -6)
	var secs := float(a.call("hinh_rong_left", w))
	_hr_total = maxf(_hr_total, secs)   # thời lượng = giây còn lại lớn nhất từ lúc bật (không đọc dữ liệu trùm ở view)
	var left := clampf(secs / maxf(0.1, _hr_total), 0.0, 1.0)
	for j in 2:
		var a0 := _t * (2.2 if j == 0 else -1.8) + float(j) * PI
		_overlay.draw_arc(c, 11.0 + float(j) * 2.5, a0, a0 + PI * 0.7, 14, Color(HINH_RONG_COL, 0.9), 1.6)
	for i in 3:
		var ang := _t * 1.2 + TAU * float(i) / 3.0
		var q := c + Vector2(cos(ang), sin(ang) * 0.8) * 9.0
		var pts := PackedVector2Array()
		for s in 7:
			var u := float(s) / 6.0
			pts.append(q + Vector2.RIGHT.rotated(ang + u * TAU * 0.8) * (0.6 + 2.4 * u))
		_overlay.draw_polyline(pts, HINH_RONG_COL, 1.2)
	_overlay.draw_arc(c, 16.0, -PI / 2.0, -PI / 2.0 + TAU * left, 32, Color(HINH_RONG_COL, 0.8), 1.4)


## Áo Lông Tiên (1.1): vòng nghệ mảnh quanh Âu Cơ co lại theo thời gian còn lại + 6 lông nhỏ xoay quanh (≤ 5% màn, 06 §0.2) — báo
## "đang bất tử, sắp nổ Cánh Hạ". Nét phẳng, không quầng sáng.
func _draw_ao_long_aura(p: Player) -> void:
	var total := maxf(1.0, float(p.stats.get("dragon_steps", 180)))
	var left := clampf(float(p.dragon_steps) / total, 0.0, 1.0)
	var c := _player_base + Vector2(0, -6)
	var r := 14.0 + 6.0 * left
	_shadows.draw_arc(c, r, 0.0, TAU * left, 32, Color(AO_LONG_RING, 0.85), 1.5)
	for i in 6:
		var a := _t * 3.0 + TAU * float(i) / 6.0
		var q := c + Vector2(cos(a), sin(a) * 0.6) * (r + 3.0)
		var d := Vector2(cos(a + PI / 2.0), sin(a + PI / 2.0) * 0.6) * 2.5
		_shadows.draw_line(q - d, q + d, Color(UiKit.MUC, 0.9), 2.0)
		_shadows.draw_line(q - d * 0.8, q + d * 0.8, AO_LONG_RING, 1.0)


## Đổi chữ của số đang sống, giữ TÂM (số gộp rộng thêm thì nở đều hai bên), rồi đẩy lên nếu giờ chạm nhãn khác.
func _relabel_popup(j: int, text: String) -> void:
	var l := _popup_labels[j]
	var old := _popup_size[j]
	l.text = text
	var sz := l.get_minimum_size() * _popup_scale[j]
	var from := _popup_from[j] + (old - sz) / 2.0
	_popup_size[j] = sz
	_popup_from[j] = _stack_above_alive(j, from, sz, popup_punch(_popup_age[j], _popup_kind[j]))


## Chữ của số nổi ở ô pool `i` (test).
func popup_text(i: int) -> String:
	return _popup_labels[i].text if i >= 0 and i < POPUP_POOL else ""


## Nhãn trạng thái của người chơi ("Né!" kiểu `ne`, "Độn!" kiểu `vang`): TRÊN ĐẦU (trên thanh máu nhỏ), không ở tâm, để không che
## sprite; chỉ một nhãn mỗi lúc — nhãn cũ còn sống thì dùng lại ô đó.
func _popup_over_player(text: String, kind: String = "vang") -> void:
	var at := _player_base + Vector2(0, -PLAYER_POPUP_RISE + 6.0)
	if _player_popup >= 0 and _popup_age[_player_popup] < POPUP_LIFE:
		_popup(text, at, kind, -2, _player_popup)
	else:
		_player_popup = _popup(text, at, kind, -2)


## Hiện số nổi có đáy cách `at` 6 px; trả về ô pool đã dùng. `kind`: thuong / chi_mang (mộc son) / vang. `uid` ≥ 0: tối đa
## POPUP_PER_UID nhãn sống cho quái đó (vượt thì dùng lại ô cũ nhất của nó), số kế tiếp lệch ngang ±5 px. `slot` ≥ 0: ghi đè ô đó.
func _popup(text: String, at: Vector2, kind: String = "thuong", uid: int = -1, slot: int = -1) -> int:
	var i := slot
	var same := 0
	if i < 0 and uid >= 0:
		var oldest := -1
		for j in POPUP_POOL:
			if _popup_age[j] < POPUP_LIFE and _popup_uid[j] == uid:
				same += 1
				if oldest < 0 or _popup_age[j] > _popup_age[oldest]:
					oldest = j
		if same >= POPUP_PER_UID:
			i = oldest
			same -= 1
	if i < 0:
		i = _popup_next
		_popup_next = (_popup_next + 1) % POPUP_POOL
		if i == _player_popup:
			_player_popup = -1
	var l := _popup_labels[i]
	l.text = text
	var ls := UiKit.number_settings(kind)
	if ls != null:
		l.label_settings = ls
	l.scale = Vector2.ONE
	var sz := l.get_minimum_size()
	var side := 0.0
	if uid >= 0 and same > 0:
		side = POPUP_SIDE * (1.0 if same % 2 == 1 else -1.0)
	_popup_from[i] = _stack_above_alive(i, at + Vector2(side - sz.x / 2.0, -sz.y - 6.0), sz, popup_punch(0.0, kind))
	_popup_size[i] = sz
	_popup_scale[i] = 1.0
	_popup_age[i] = 0.0
	_popup_uid[i] = uid
	_popup_kind[i] = kind
	_popup_amount[i] = 0
	_popup_big[i] = 0
	_popup_born[i] = _t
	l.position = _popup_from[i]
	l.modulate = Color.WHITE
	_popup_draw.queue_redraw()   # số hiện ngay khung này kể cả khi được gọi sau _process (lớp SoNoi chỉ vẽ lại khi có số sống)
	return i


## Hai số trúng cùng chỗ trong 0,5 s không được đè nhau: ô mới chạm nhãn còn sống thì đẩy lên ngay trên nhãn đó, lặp tới khi trống.
## `peak`: tỉ lệ lớn nhất nhãn mới sẽ có quanh tâm (chí mạng dập ×1,6 trong 0,1 s đầu — `popup_punch`); nhãn đang sống cũng tính theo
## tỉ lệ lớn nhất còn lại của nó (`_popup_reach`), nên lúc dập số chí mạng không lấn sang số bên cạnh.
func _stack_above_alive(slot: int, from: Vector2, sz: Vector2, peak: float) -> Vector2:
	var pos := from
	for _pass in POPUP_POOL:
		var moved := false
		var r := _ink_box(pos + sz * (1.0 - peak) / 2.0, sz * peak, peak)
		for j in POPUP_POOL:
			if j == slot or _popup_age[j] >= POPUP_LIFE:
				continue
			var o := _popup_reach(j)
			if r.intersects(o):
				pos.y = o.position.y - sz.y * (1.0 + peak) / 2.0 - 1.0
				r = _ink_box(pos + sz * (1.0 - peak) / 2.0, sz * peak, peak)
				moved = true
		if not moved:
			break
	return pos


## Ô lớn nhất nhãn ở ô pool `j` còn chiếm được từ giờ tới lúc tắt: tỉ lệ hiện tại, hoặc tỉ lệ dập chí mạng còn lại (quanh tâm) nếu lớn hơn.
## Nhãn vừa sinh chưa qua `_update_popups` có `scale` = 1 nhưng sắp dập ×1,6 — tính theo mức dập.
func _popup_reach(j: int) -> Rect2:
	var l := _popup_labels[j]
	var base := l.get_minimum_size()
	var cur := l.scale.x
	var reach := maxf(cur, popup_punch(_popup_age[j], _popup_kind[j]) * _popup_scale[j])
	var center := l.position + base * cur / 2.0
	return _ink_box(center - base * reach / 2.0, base * reach, reach)


## Ô (px logic) đang chiếm của nhãn số nổi ở ô pool `i` — dùng để xếp chồng và cho test.
func popup_rect(i: int) -> Rect2:
	var l := _popup_labels[i]
	return _ink_box(l.position, l.get_minimum_size() * l.scale, l.scale.x)


static func _ink_box(pos: Vector2, sz: Vector2, scale_k: float) -> Rect2:
	var pad := POPUP_INK_PAD * scale_k
	return Rect2(pos - Vector2(pad, 0.0), sz + Vector2(2.0 * pad, 0.0))


## Ô pool đang sống (tuổi < 0,5 s).
func popup_alive(i: int) -> bool:
	return i >= 0 and i < POPUP_POOL and _popup_age[i] < POPUP_LIFE


## Số nhãn đang sống của một quái (test giới hạn cột số).
func popups_alive_for(uid: int) -> int:
	var n := 0
	for j in POPUP_POOL:
		if _popup_age[j] < POPUP_LIFE and _popup_uid[j] == uid:
			n += 1
	return n


## Số nổi lên 12 px trong 0,5 s (02 §12). 25% cuối thu nhỏ về tâm (không tối thành ô đen che quái).
func _update_popups(delta: float) -> void:
	for i in POPUP_POOL:
		if _popup_age[i] >= POPUP_LIFE:
			continue
		_popup_age[i] += delta
		var k := clampf(_popup_age[i] / POPUP_LIFE, 0.0, 1.0)
		var l := _popup_labels[i]
		var s := popup_scale(k) * _popup_scale[i] * popup_punch(_popup_age[i], _popup_kind[i])
		var full := _popup_size[i]
		var center := _popup_from[i] + full / 2.0 - Vector2(0, POPUP_RISE * k)
		l.scale = Vector2(s, s)
		l.position = center - full * (s / maxf(0.001, _popup_scale[i])) / 2.0
		l.modulate = popup_tint(k)


## Vẽ mọi số nổi đang sống theo LƯỢT chung cho mọi kiểu: mộc son (chí mạng) → bóng → viền mực → chữ. Cùng một lượt các nhãn dùng
## chung tờ MSDF nên gom một lô (đo: 13 → ~5 draw call cho 20 số trộn kiểu). Số không chồng nhau (`_stack_above_alive`) nên mộc son
## nằm dưới mọi chữ không che số nào. Tọa độ / tỉ lệ lấy từ Label ẩn của ô pool; vẽ như Label tự vẽ (chân chữ = đỉnh + ascent),
## nhân `modulate` (popup_tint). Trong mỗi lượt đi theo POPUP_KINDS để nhãn cùng cỡ viền liền nhau.
## Làm nóng shader (perf/giat-khung): Compatibility biên dịch shader lúc vật đầu tiên dùng nó được VẼ — lần đầu quái Tinh Anh hiện, lần trúng
## đòn đầu (chớp trắng), lần đầu nhìn xuyên đạo cụ… khựng 10–60 ms (nặng nhất ở lần mở đầu sau khi cài). Dựng view: vẽ 3 khung một chấm gần
## như trong suốt với từng material rồi bỏ — biên dịch xong lúc màn đang dựng.
var _warm_node: Node2D = null
var _warm_frames: int = 0


func _warm_shaders() -> void:
	var mats: Array = [_flash_mat, _elite_mat, _xuyen_mat, _front_mat, _player_top_mat, muc_tan_material(0.0)]
	var tex := _shadow_tex if _shadow_tex != null else _ring_tex
	if tex == null:
		return
	_warm_node = Node2D.new()
	_warm_node.name = "LamNongShader"
	add_child(_warm_node)
	for m: Variant in mats:
		if not m is Material:
			continue
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.material = m as Material
		sp.centered = false
		sp.position = Vector2(8, 8)
		sp.scale = Vector2(0.02, 0.02)
		sp.modulate = Color(1, 1, 1, 0.01)
		_warm_node.add_child(sp)
	_warm_frames = 3


## Làm nóng phông số nổi (perf/giat-khung, Pixel 3 16/11): lần ĐẦU mỗi kiểu số / chữ hiện giữa trận (số sát thương đầu, "Né!", chí mạng)
## nạp LabelSettings + phông, dựng hình glyph và viền glyph trên luồng chính — 20–35 ms một lần. Dựng view: nạp mọi kiểu, đo chữ qua Label
## (dựng glyph) và khung vẽ đầu vẽ chữ + viền + bóng ở ngoài màn (dựng glyph viền) — sau đó số đầu tiên không còn khựng.
var _warm_text: bool = true


func _warm_popup_fonts() -> void:
	var sample := "0123456789+-%s%s" % [UiKit.tr_or("ui.so.ne", "Né!"), UiKit.tr_or("ui.so.don", "Độn!")]
	if _popup_labels.is_empty():
		return
	var l := _popup_labels[0]
	var keep := l.label_settings
	for kind: String in POPUP_KINDS:
		var ls := UiKit.number_settings(kind)
		if ls == null:
			continue
		l.label_settings = ls
		l.text = sample
		l.get_minimum_size()
	l.text = ""
	l.label_settings = keep
	_popup_draw.queue_redraw()


func _draw_warm_text(rid: RID) -> void:
	_warm_text = false
	var sample := "0123456789+-%s%s" % [UiKit.tr_or("ui.so.ne", "Né!"), UiKit.tr_or("ui.so.don", "Độn!")]
	var far := Vector2(-4096, -4096)
	var col := Color(1, 1, 1, 0.004)
	for kind: String in POPUP_KINDS:
		var ls := UiKit.number_settings(kind)
		if ls == null or ls.font == null:
			continue
		if ls.shadow_size > 0:
			ls.font.draw_string_outline(rid, far, sample, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size, ls.shadow_size, col)
		if ls.outline_size > 0:
			ls.font.draw_string_outline(rid, far, sample, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size, ls.outline_size, col)
		ls.font.draw_string(rid, far, sample, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size, col)


func _draw_popups() -> void:
	var ci := _popup_draw
	var rid := ci.get_canvas_item()
	if _warm_text:
		_draw_warm_text(rid)
	var ids := PackedInt32Array()
	var sets: Array[LabelSettings] = []
	for kind in POPUP_KINDS:
		var ls := UiKit.number_settings(kind)
		if ls == null or ls.font == null:
			continue
		for i in POPUP_POOL:
			if _popup_age[i] < POPUP_LIFE and _popup_kind[i] == kind and _popup_labels[i].text != "":
				ids.append(i)
				sets.append(ls)
	if ids.is_empty():
		return
	for n in ids.size():
		if _popup_kind[ids[n]] == "chi_mang":
			_draw_popup_plate(ids[n])
	# Lượt bóng
	for n in ids.size():
		var ls := sets[n]
		if ls.shadow_color.a <= 0.0:
			continue
		var l := _popup_labels[ids[n]]
		var asc := ls.font.get_ascent(ls.font_size)
		var sc := ls.shadow_color * l.modulate
		ci.draw_set_transform(l.position + ls.shadow_offset * l.scale, 0.0, l.scale)
		if ls.shadow_size > 0:
			ls.font.draw_string_outline(rid, Vector2(0, asc), l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size, ls.shadow_size, sc)
		ls.font.draw_string(rid, Vector2(0, asc), l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size, sc)
	# Lượt viền mực
	for n in ids.size():
		var ls := sets[n]
		if ls.outline_size <= 0:
			continue
		var l := _popup_labels[ids[n]]
		ci.draw_set_transform(l.position, 0.0, l.scale)
		ls.font.draw_string_outline(rid, Vector2(0, ls.font.get_ascent(ls.font_size)), l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size,
			ls.outline_size, ls.outline_color * l.modulate)
	# Lượt chữ
	for n in ids.size():
		var ls := sets[n]
		var l := _popup_labels[ids[n]]
		ci.draw_set_transform(l.position, 0.0, l.scale)
		ls.font.draw_string(rid, Vector2(0, ls.font.get_ascent(ls.font_size)), l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, ls.font_size,
			ls.font_color * l.modulate)
	ci.draw_set_transform(Vector2.ZERO)


## Mộc son dưới số chí mạng ở ô `i` (mockup_tran "142"): tứ giác son lệch, vành mực — in, không phát sáng.
func _draw_popup_plate(i: int) -> void:
	var l := _popup_labels[i]
	_popup_draw.draw_set_transform(Vector2.ZERO)
	var r := Rect2(l.position, l.get_minimum_size() * l.scale)
	var g := r.grow_individual(-1.0 * l.scale.x, -3.0 * l.scale.y, -1.0 * l.scale.x, -3.5 * l.scale.y)
	var t := popup_tint(clampf(_popup_age[i] / POPUP_LIFE, 0.0, 1.0)).r
	var o := 2.0 * l.scale.x
	var outer := PackedVector2Array([g.position + Vector2(-o * 1.6, -o * 0.4), Vector2(g.end.x + o * 1.6, g.position.y - o * 0.9),
		g.end + Vector2(o * 1.2, o * 0.6), Vector2(g.position.x - o * 1.2, g.end.y + o * 1.0)])
	var inner := PackedVector2Array([g.position + Vector2(-o * 0.7, o * 0.3), Vector2(g.end.x + o * 0.7, g.position.y - o * 0.1),
		g.end + Vector2(o * 0.4, -o * 0.1), Vector2(g.position.x - o * 0.4, g.end.y + o * 0.2)])
	# draw_primitive (4 đỉnh) gom lô được; draw_colored_polygon thì mỗi tứ giác một draw call (đo: ~11 cho 5 số chí mạng).
	var cm := Color(UiKit.MUC * t, 1.0)
	var cs := Color(UiKit.SON * t, 1.0)
	_popup_draw.draw_primitive(outer, PackedColorArray([cm, cm, cm, cm]), PackedVector2Array())
	_popup_draw.draw_primitive(inner, PackedColorArray([cs, cs, cs, cs]), PackedVector2Array())


## Màu nhân cho số nổi theo tiến độ k ∈ [0, 1]: 75% đầu giữ nguyên, sau đó tối nhẹ về 70% — alpha luôn 1 (dưới alpha 1 viền chung giữa
## hai chữ số bị vẽ hai lần thành vạch tối), và không tối hơn 70%. Pha tắt chủ yếu bằng thu nhỏ (`popup_scale`).
static func popup_tint(k: float) -> Color:
	var v := 1.0 if k < POPUP_FADE_FROM else lerpf(1.0, POPUP_MIN_TINT, clampf((k - POPUP_FADE_FROM) / (1.0 - POPUP_FADE_FROM), 0.0, 1.0))
	return Color(v, v, v, 1.0)


## Chí mạng "đóng triện" (chơi thử lượt 1: số chí mạng không nổi bật): 0,1 s đầu dập từ ×1,6 về ×1 — số thường không dập.
const CRIT_PUNCH := 1.6
const CRIT_PUNCH_S := 0.1
static func popup_punch(age: float, kind: String) -> float:
	if kind != "chi_mang" or age >= CRIT_PUNCH_S:
		return 1.0
	return lerpf(CRIT_PUNCH, 1.0, clampf(age / CRIT_PUNCH_S, 0.0, 1.0))


## Tỉ lệ nhân của số nổi theo k: giữ 1 tới 75%, rồi thu về POPUP_MIN_SCALE quanh tâm.
static func popup_scale(k: float) -> float:
	if k < POPUP_FADE_FROM:
		return 1.0
	return lerpf(1.0, POPUP_MIN_SCALE, clampf((k - POPUP_FADE_FROM) / (1.0 - POPUP_FADE_FROM), 0.0, 1.0))


# ------------------------------------------------------------------ chương 3 (story 006 — THIET_KE_MAN §4.1, §4.4)

## Lớp sàn chương 3 (dưới nhân vật): ô `t` đất rễ (vân rễ mờ; vạch nứt nhấp lúc báo trước 0,8 s; tường rễ lúc trồi), mây độc tím xanh
## (Props.clouds — Telegraph soft nên TelegraphView không vẽ), chiêng rừng `G` (giá gỗ + chiêng đồng; mờ + cung hồi khi đang nghỉ, sóng âm
## 0,4 s sau khi đánh), vật chương 3 chưa có tờ (gốc cây mục / nấm phấn / tổ ong mật — `_c3_props`). Không cấp phát lớn mỗi khung.
func _draw_c3() -> void:
	if rc == null or rc.world == null or _pending:
		return
	var w := rc.world
	var g := w.grid
	var pr := w.props
	if g == null or pr == null:
		return
	if (_c3_room or pr.root_walls) and not _has_root_art():
		_draw_c3_roots(g, pr)
	for c: Vector2i in _c3_props:
		_draw_c3_prop(c, str(_c3_props[c]), g, pr)
	for k in g.gong_cells.size():
		_draw_gong(g.gong_cells[k], pr, k)
	for cl: Array in pr.clouds:
		_draw_cloud(Vector2(float(cl[0]), float(cl[1])), float(cl[2]), int(cl[3]))


## Khung chiêng rừng k (chỉ số trong grid.gong_cells): 0,4 s đầu sau khi đánh → "danh"; còn nghỉ → "nghi"; sẵn sàng → "san_sang".
static func gong_state(pr: Props, k: int) -> String:
	if pr == null or k < 0 or k >= pr.gong_cd.size():
		return "san_sang"
	var cd := pr.gong_cd[k]
	if cd <= 0:
		return "san_sang"
	if float(pr.gong_rest_steps - cd) * World.DT < 0.4:
		return "danh"
	return "nghi"


## Khung rễ trồi của ô `t` c: "tuong" khi ô là ROOT (tường rễ), "nut" khi rễ sắp trồi (tide WARN của root_walls), "" = ẩn (đất rễ nướng).
static func root_state(pr: Props, g: Grid, c: Vector2i) -> String:
	if g.tile(c) == Grid.ROOT:
		return "tuong"
	if pr != null and pr.root_walls and pr.tide_state == Props.Tide.WARN:
		return "nut"
	return ""


func _draw_c3_roots(g: Grid, pr: Props) -> void:
	var warn := pr.root_walls and pr.tide_state == Props.Tide.WARN
	var pulse := 0.55 + 0.45 * absf(sin(_t * TAU * 3.0))
	for c in g.tide_cells:
		var o := Vector2(c.x * T, c.y * T)
		if g.tile(c) == Grid.ROOT:
			# Tường rễ tạm: khối gỗ nâu viền mực + ba rễ cuộn sáng.
			_c3_layer.draw_rect(Rect2(o + Vector2(0.5, 0.5), Vector2(T - 1, T - 1)), C3_WOOD)
			_c3_layer.draw_rect(Rect2(o + Vector2(0.5, 0.5), Vector2(T - 1, T - 1)), UiKit.MUC, false, 1.5)
			for j in 3:
				var x := o.x + 3.0 + 5.0 * float(j)
				_c3_layer.draw_line(Vector2(x, o.y + T - 2), Vector2(x + 2.0, o.y + 2), C3_WOOD_DARK, 2.0)
			continue
		# Đất rễ: vân rễ mờ (biết chỗ nào rễ sẽ trồi); báo trước: vạch nứt mực + lõi giấy trắng nhấp 3 Hz.
		var a := 0.35
		var col := Color(C3_WOOD_DARK, a)
		var p0 := o + Vector2(2, 9)
		var p1 := o + Vector2(7, 6)
		var p2 := o + Vector2(10, 11)
		var p3 := o + Vector2(14, 7)
		if warn:
			_c3_layer.draw_polyline(PackedVector2Array([p0, p1, p2, p3]), Color(UiKit.MUC, 0.9), 2.4)
			_c3_layer.draw_polyline(PackedVector2Array([p0, p1, p2, p3]), Color(UiKit.TRANG, pulse), 1.0)
		else:
			_c3_layer.draw_polyline(PackedVector2Array([p0, p1, p2, p3]), col, 1.2)


func _draw_c3_prop(c: Vector2i, kind: String, g: Grid, pr: Props) -> void:
	var at := Grid.cell_center(c)
	var i := c.y * Grid.W + c.x
	match kind:
		"vo":
			if g.tile(c) != Grid.CRATE:
				_c3_layer.draw_circle(at + Vector2(0, 3), 4.0, Color(C3_WOOD_DARK, 0.5))   # mùn gỗ
				return
			var hp := int(pr.hp[i]) if i < pr.hp.size() else 3
			_c3_layer.draw_circle(at + Vector2(1, 3), 7.0, Color(UiKit.MUC, 0.35))
			_c3_layer.draw_circle(at, 6.5, C3_WOOD)
			_c3_layer.draw_arc(at, 6.5, 0.0, TAU, 18, UiKit.MUC, 2.0)
			_c3_layer.draw_arc(at, 3.5, 0.0, TAU, 12, C3_WOOD_DARK, 1.0)
			if hp < pr.crate_hp:
				_c3_layer.draw_line(at + Vector2(-2, -6), at + Vector2(1, 0), UiKit.MUC, 1.4)
			if hp <= 1:
				_c3_layer.draw_line(at + Vector2(1, 0), at + Vector2(4, 5), UiKit.MUC, 1.4)
		"vo_dau":
			var lit := i < pr.fuse.size() and pr.fuse[i] > 0
			if g.tile(c) != Grid.OIL_JAR and not lit:
				return
			var cap := C3_SPORE if not lit or int(_t * 10.0) % 2 == 0 else UiKit.TRANG
			_c3_layer.draw_rect(Rect2(at + Vector2(-1.5, -1), Vector2(3, 7)), UiKit.GIAY)
			_c3_layer.draw_circle(at + Vector2(0, -2), 6.0, cap)
			_c3_layer.draw_arc(at + Vector2(0, -2), 6.0, PI, TAU, 10, UiKit.MUC, 1.6)
			_c3_layer.draw_line(at + Vector2(-6, -2), at + Vector2(6, -2), UiKit.MUC, 1.4)
			for d: Vector2 in [Vector2(-3, -4), Vector2(2, -5), Vector2(0, -3)]:
				_c3_layer.draw_circle(at + d, 0.9, UiKit.TRANG)
		"so":
			var used := i < pr.clam_used.size() and pr.clam_used[i] != 0
			if used:
				_c3_layer.draw_circle(at + Vector2(0, 4), 3.0, Color(C3_HONEY, 0.4))   # tổ đã rơi: vệt mật
				return
			var hexv := PackedVector2Array()
			for j in 7:
				hexv.append(at + Vector2.RIGHT.rotated(TAU * float(j) / 6.0 + PI / 6.0) * 6.0)
			_c3_layer.draw_colored_polygon(hexv.slice(0, 6), C3_HONEY)
			_c3_layer.draw_polyline(hexv, UiKit.MUC, 1.6)
			_c3_layer.draw_line(at + Vector2(-3, 0), at + Vector2(3, 0), C3_WOOD_DARK, 1.0)
			# Lấp lánh 2,4 s một lần: "bắn được" (như cửa cống chương 2).
			var k := fmod(_t + float(c.x) * 0.37, 2.4) / 0.4
			if k < 1.0:
				_c3_layer.draw_circle(at + Vector2(-2, -2), 1.5 * sin(k * PI), UiKit.TRANG)


func _has_root_art() -> bool:
	for c: Vector2i in _props:
		if str((_props[c] as Dictionary)["kind"]) == "re":
			return true
	return false


func _draw_gong(c: Vector2i, pr: Props, k: int) -> void:
	var at := Grid.cell_center(c)
	var ready := pr.gong_ready(k)
	var a := 1.0 if ready else 0.5
	if _props.has(c):
		_draw_gong_rings(at + Vector2(0, -3.5), pr, k, ready, 12.5)   # chiêng + giá: sprite c3_chieng.png xếp theo y (cung hồi ngoài mặt chiêng)
		return
	# Giá gỗ: hai cột + xà.
	_c3_layer.draw_line(at + Vector2(-7, 7), at + Vector2(-7, -8), Color(C3_WOOD_DARK, 1.0), 2.0)
	_c3_layer.draw_line(at + Vector2(7, 7), at + Vector2(7, -8), Color(C3_WOOD_DARK, 1.0), 2.0)
	_c3_layer.draw_line(at + Vector2(-8, -8), at + Vector2(8, -8), Color(C3_WOOD_DARK, 1.0), 2.0)
	_c3_layer.draw_circle(at + Vector2(0, 0.5), 5.5, Color(C3_BRONZE, a))
	_c3_layer.draw_arc(at + Vector2(0, 0.5), 5.5, 0.0, TAU, 16, UiKit.MUC, 1.6)
	_c3_layer.draw_circle(at + Vector2(0, 0.5), 1.8, Color(UiKit.NHU_SANG if ready else C3_WOOD_DARK, a))
	_draw_gong_rings(at, pr, k, ready)


## Cung hồi quanh chiêng đang nghỉ, vòng sóng âm 0,4 s sau khi đánh, nhấp nhũ "tới gần để đánh" khi sẵn sàng (vẽ trên sprite / hình thay).
func _draw_gong_rings(at: Vector2, pr: Props, k: int, ready: bool, r_cung: float = 7.5) -> void:
	if k >= pr.gong_cd.size():
		return
	var cd := pr.gong_cd[k]
	if cd > 0:
		var frac := 1.0 - float(cd) / float(maxi(1, pr.gong_rest_steps))
		_c3_layer.draw_arc(at + Vector2(0, 0.5), r_cung, -PI / 2.0, -PI / 2.0 + TAU * frac, 20, Color(UiKit.TRANG, 0.8), 1.2)
		var since := float(pr.gong_rest_steps - cd) * World.DT
		if since < 0.4:
			var rr := lerpf(8.0, pr.gong_radius, since / 0.4)
			_c3_layer.draw_arc(at, rr, 0.0, TAU, 32, Color(UiKit.TRANG, 1.0 - since / 0.4), 2.0)
	elif ready and int(_t * 2.0) % 2 == 0:
		_c3_layer.draw_arc(at, r_cung + 1.5, 0.0, TAU, 16, Color(UiKit.NHU_SANG, 0.6), 1.0)   # sẵn sàng: nhấp nhũ "tới gần để đánh"


func _draw_cloud(at: Vector2, r: float, steps_left: int) -> void:
	var fade := clampf(float(steps_left) * World.DT / 0.5, 0.0, 1.0)
	_c3_layer.draw_circle(at, r, Color(C3_CLOUD, 0.32 * fade))
	for j in 5:
		var ang := TAU * float(j) / 5.0 + _t * 0.6
		var off := Vector2.RIGHT.rotated(ang) * r * 0.5
		_c3_layer.draw_circle(at + off, r * 0.42, Color(C3_CLOUD_TEAL if j % 2 == 0 else C3_CLOUD, 0.28 * fade))
	_c3_layer.draw_arc(at, r, 0.0, TAU, 28, Color(C3_CLOUD, 0.85 * fade), 1.5)


## Quả Khỉ Ném Quả đang bay (LobAI NEM): vòng cung từ tay Khỉ tới tâm vòng đỏ, quả nâu xanh viền mực (không màu đạn) — trên mọi lớp (Overlay).
func _draw_lob_fruit(e: Enemy) -> void:
	for a in e.ai:
		if a is LobAI:
			var la := a as LobAI
			var k := la.throw_progress()
			if k < 0.0 or la.targets.is_empty():
				return
			for tgt: Vector2 in la.targets:
				var p := e.pos.lerp(tgt, k) + Vector2(0, -36.0 * sin(k * PI))
				_overlay.draw_circle(p + Vector2(0, 1), 3.4, UiKit.MUC)
				_overlay.draw_circle(p, 2.6, Color("#7E8A2E"))
				_overlay.draw_circle(p + Vector2(-0.8, -0.8), 0.9, UiKit.TRANG)
			return


# ------------------------------------------------------------------ trùm chương 3: vệt độc Rết Tinh, phá giáp Mộc Tinh (story 006)

const POISON_COL := Color("#7B5FA6")      # = C3_CLOUD: tím của mây độc (03 §5.2 "màu tím xanh như mây độc") — vùng hại, không phải đạn
const BARK_CLOSE_S := 0.6                 # hoạt cảnh vỏ khép lại (giap_lai)
var _bark_was_broken: Dictionary = {}     # uid → bool
var _bark_close_t: Dictionary = {}        # uid → _t lúc giáp liền lại


## Rết Tinh Ác Mộng D (gắn vào A): mỗi chấm `poison_pts` (sống `poison_life_steps`) là một VŨNG ĐỘC trên sàn (lớp Shadows, dưới Long
## Quân): mảng tím in phẳng bán kính `D.ban_kinh` + đốm xanh ngọc + bọt giấy nổi, viền mực đứt — đọc là "vùng đất độc" (to, bẹt, mờ dần),
## không bao giờ giống đạn (đạn: đĩa nhỏ lõi hồng / chanh + vòng sáng). Vũng mới 0,12 s đầu nở ra, 0,4 s cuối nhạt dần.
## Vũng độc đang sống: mảng [vị trí, bán kính, k (0..1 nở / nhạt), chỉ số] cho _draw_poison_trail (tách ra để test được không cần vẽ).
static func poison_blobs(w: World) -> Array:
	var out: Array = []
	for e in w.enemies:
		if not e.alive or e.chain == null:
			continue
		var a: Object = ChainView.boss_ai_with(e, "poison_pts")
		if a == null:
			continue
		var pts: PackedVector2Array = a.get("poison_pts")
		var born: PackedInt32Array = a.get("poison_born")
		var life := maxi(1, int(a.get("poison_life_steps")))
		var r := 8.0
		if a.has_method("num"):
			r = float(a.call("num", "D", "ban_kinh", 8.0))
		for i in pts.size():
			var age := float(w.step_index - (born[i] if i < born.size() else w.step_index)) * World.DT
			var left := float(life) * World.DT - age
			var k := clampf(age / 0.12, 0.3, 1.0) * clampf(left / 0.4, 0.0, 1.0)
			if k > 0.0:
				# vẽ rộng hơn bán kính chạm 3,5 px: vệt sống 1,5 s ≈ đúng chiều dài thân bò 100 px/s nên nằm DƯỚI thân — mép tím phải
				# thò ra hai bên thân để thấy được (vùng chạm thật = r + hitbox người chơi 4, nên vẽ r + 3,5 vẫn trung thực)
				out.append([pts[i], (r + 3.5) * (0.75 + 0.25 * k), k, i])
	return out


func _draw_poison_trail(w: World) -> void:
	var blobs := poison_blobs(w)
	for pass_i in 2:
		for bl: Array in blobs:
			var c: Vector2 = bl[0]
			var rr := float(bl[1])
			var k := float(bl[2])
			var i := int(bl[3])
			if pass_i == 0:
				_shadows.draw_circle(c, rr + 1.4, Color(UiKit.MUC, 0.75 * k))
				_shadows.draw_circle(c, rr, Color(POISON_COL, 0.92 * k))
			else:
				var h := (i * 37) % 7
				_shadows.draw_circle(c + Vector2(float(h) - 3.0, float((h * 3) % 5) - 2.0), rr * 0.32, Color(C3_CLOUD_TEAL, 0.75 * k))
				var bub := fmod(_t * 1.6 + float(i) * 0.37, 1.0)
				_shadows.draw_arc(c + Vector2(float((h * 5) % 7) - 3.0, -1.5), 0.8 + bub * 1.6, 0.0, TAU, 8, Color(UiKit.GIAY, (1.0 - bub) * k), 0.8)
				var a0 := float(h) * 0.9
				_shadows.draw_arc(c, rr * 0.7, a0, a0 + 2.6, 8, Color(UiKit.GIAY, 0.5 * k), 1.0)   # gợn bọt đứt — vũng lỏng, không phải đĩa đạn


## Mộc Tinh phá giáp (`armour_broken(world)`, `break_left(world)`; events pha_giap / giap_lai): (1) VẾT NỨT VỎ — 5 khe nứt toả từ giữa thân,
## viền mực, lõi nhũ sáng nhấp 3 Hz (như vỏ nứt lộ lõi gỗ sáng — bản in, không quầng); (2) vòng ĐẾM GIỜ phá giáp quanh thân (cung nhũ
## = break_left / pha_giap); (3) Choáng: 3 sao nhũ viền mực xoay trên tán; (4) giáp LIỀN LẠI: 8 mảnh vỏ gỗ bay vào khép quanh thân 0,6 s.
## Trên lớp Overlay (trên thân trùm). Chỉ hình — luật ở src/core/boss/moc_tinh.gd.
func _draw_bark_break(w: World) -> void:
	var b := w.get_boss()
	if b == null or not b.alive or b.chain == null or b.chain.size() == 0:
		return
	var a: Object = ChainView.boss_ai_with(b, "drum_until")
	if a == null or not a.has_method("armour_broken"):
		return
	var body := b.chain.pos[b.chain.main_index] - b.vel * _lag
	var mid := body + Vector2(0, -14)
	var broken := bool(a.call("armour_broken", w))
	var was := bool(_bark_was_broken.get(b.uid, false))
	if was and not broken:
		_bark_close_t[b.uid] = _t
	_bark_was_broken[b.uid] = broken
	if broken:
		var pulse := 0.55 + 0.45 * absf(sin(_t * TAU * 1.5))
		for j in 5:
			var g := -PI / 2.0 + (float(j) - 2.0) * 0.62 + 0.15 * sin(float(j) * 2.3)
			var pts := PackedVector2Array([mid])
			var p := mid
			for s in 4:
				var gg := g + (0.35 if s % 2 == 0 else -0.35)
				p += Vector2.RIGHT.rotated(gg) * (6.0 + float(s) * 1.5)
				pts.append(p)
			_overlay.draw_polyline(pts, UiKit.MUC, 3.2)
			_overlay.draw_polyline(pts, Color(UiKit.NHU_SANG, pulse), 1.4)
		var tong := 6.0
		var prm: Variant = a.get("params")
		if prm is Dictionary and (prm as Dictionary).get("trong") is Dictionary:
			tong = maxf(0.1, float(((prm as Dictionary)["trong"] as Dictionary).get("pha_giap", 6.0)))
		var bl := float(a.call("break_left", w))
		var frac := clampf(bl / tong, 0.0, 1.0)
		_overlay.draw_arc(mid, 40.0, 0.0, TAU, 48, Color(UiKit.MUC, 0.55), 3.4)
		_overlay.draw_arc(mid, 40.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 48, UiKit.NHU_SANG, 2.0)
	if b.is_stunned():
		var top := body + Vector2(0, -44)   # quanh trán mặt quỷ — dưới dải chữ "Phá giáp!" của HUD
		for j in 3:
			var ang := _t * 2.4 + float(j) * TAU / 3.0
			var c := top + Vector2(cos(ang) * 16.0, sin(ang) * 5.0)
			var star := PackedVector2Array()
			for q in 10:
				var rq := 4.2 if q % 2 == 0 else 1.8
				star.append(c + Vector2.RIGHT.rotated(-PI / 2.0 + float(q) * TAU / 10.0 + _t) * rq)
			_overlay.draw_colored_polygon(star, UiKit.NHU_SANG)
			star.append(star[0])
			_overlay.draw_polyline(star, UiKit.MUC, 1.0)
	if _bark_close_t.has(b.uid):
		var k := (_t - float(_bark_close_t[b.uid])) / BARK_CLOSE_S
		if k >= 1.0 or broken:
			_bark_close_t.erase(b.uid)
		else:
			var ease := 1.0 - pow(1.0 - k, 3.0)
			for j in 8:
				var g2 := float(j) * TAU / 8.0 + 0.2
				var rr := lerpf(46.0, 20.0, ease)
				var c2 := mid + Vector2(cos(g2) * rr, sin(g2) * rr * 0.9)
				var t2 := Vector2.RIGHT.rotated(g2 + PI / 2.0)
				var n2 := Vector2.RIGHT.rotated(g2)
				var plate := PackedVector2Array([c2 - t2 * 5.0 - n2 * 2.0, c2 + t2 * 5.0 - n2 * 2.0, c2 + t2 * 4.0 + n2 * 2.5, c2 - t2 * 4.0 + n2 * 2.5])
				_overlay.draw_colored_polygon(plate, Color(C3_WOOD, 1.0 - k * 0.5))
				plate.append(plate[0])
				_overlay.draw_polyline(plate, Color(UiKit.MUC, 1.0 - k * 0.5), 1.2)
			_overlay.draw_arc(mid, lerpf(46.0, 22.0, ease), 0.0, TAU, 40, Color(C3_WOOD_DARK, 0.8 * (1.0 - k)), 2.4)
