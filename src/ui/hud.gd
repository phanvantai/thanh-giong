class_name Hud
extends CanvasLayer
## HUD trong lượt (docs/05 §3) theo mockup Khắc gỗ & Mực (`bao-cao/phong-cach/khac-go-muc/mockup_tran.png`, 06 §0):
## dải trên 40 px + đệm vùng an toàn là **xà mực mép răng cưa** (`ui/hud_dai.png`, đáy răng cưa ở y = safe_top + 44) — tai thỏ / đảo động
## chìm vào nền mực (HUONG §8). Toạ độ theo mockup (px logic = px máy 1080 ÷ 4):
##   Trái, hàng 1: tim (`ui/hud.png › tim`) + thanh máu 82 × 9,5 (`ui/thanh.png`: khung 9-slice mực + ruột son, phần vừa mất là vệt giấy ố
##     nhạt dần) + số "96/120" phông vector có viền NẰM TRONG đầu phải thanh (mockup; 05 §3 cũ ghi "cạnh thanh"). Máu ≤ 25%: ruột nhấp.
##   Trái, hàng 2: xoáy Long Khí + thanh 82 × 5,5 (ruột chàm); đầy thì nhấp sáng + rồng nhỏ "×2" (gợi ý chạm đúp). Chạm đúp khi chưa đầy
##     (`ultimate_denied`): thanh rung ngang 0,15 s, ửng son. Đang Hóa Rồng: thanh là thời gian rồng còn lại.
##   Giữa: "Phòng 7/20" (Be Vietnam Pro đậm 10 px, giấy) + tên chương (nghệ 7 px), giữa khoảng trống từ thanh máu tới vỏ sò.
##   Phải: ốc tiền (`ui/tien.png`) + số vỏ sò trong lượt (nảy khi nhặt) + nút con dấu ≡ (`ui/nut_nho.png › ba_vach`, 29 px; vùng chạm 36 × 36,
##     nằm trong `rc.touch.excluded_rects`).
## Ngoài dải: thanh máu trùm đè **hàng tường 0** của phòng (05 §3: dải 16 px — tên 10 px + thanh 240 × 6, nền mực 50%, mốc nghệ ở ngưỡng
## pha thật, vệt máu, chớp khi trùm bất tử); dải chữ thông báo (không chặn chạm): tên trùm to (30% chiều cao), tên pha / Thần khí / gợi ý
## nhỏ ở dải đáy phòng — hàng tường đáy + chân tranh (story 007: hàng 1–2 cũ đè đạn trùm và che trùm ở hàng trên; `banner_y`).
## Gợi ý (05 §7.3): mỗi gợi ý MỘT lần — nhớ trong hồ sơ (`goi_y_da_hien`) khi lượt có lưu; lượt kiểm thử nhớ trong lượt.
## Lớp phủ màn (đọc `WorldView.juice`): tối mực 30% khi Hóa Rồng, viền son khi trúng đòn, viền son cận chết nhấp nhịp tim, chớp trắng điệp
## khi trùm chết — vẽ bằng dải bậc (không gradient mịn).
## Cần điều khiển nổi (JoystickView) là con của lớp này để không rung theo màn.

signal pause_pressed

const BAND_H := 40.0
const HP_BAR := Rect2(28, 5.5, 82, 9.5)
const LK_BAR := Rect2(28, 21.5, 82, 5.5)
const HEART := Rect2(8, 0.5, 19, 19)
const LK_ICON := Rect2(10.25, 16.75, 14.5, 14.5)
const GAP := 4.0
const BANNER_TIME := 2.5
const BANNER_BIG_TIME := 2.0
## Gợi ý cần đọc lâu hơn BANNER_TIME (giây) — mẹo phòng 1 (lượt 4 story 001: 2,5 s rồi "sau_da" xếp sau đè mất, chưa kịp đọc).
const HINT_TIME := {"phong_1": 5.0, "sat_nung": 3.0}   # sat_nung: "dải chữ 3 s" (03 §3.3)
const DENY_TIME := 0.15
## Chương có dòng phụ riêng ở băng tuyệt chiêu (`ui.hoa_rong.phu_c<n>` / `phu_trum_c<n>`); chương khác dùng khóa gốc (subtitle_key).
const SUBTITLE_CHAPTERS: Array[int] = [2, 3, 4, 5]
## Id nhân vật Thánh Gióng (bản 1.2, `RunState.nhan_vat` của Agent B).
const THANH_GIONG := "thanh_giong"
## Gợi ý theo ngữ cảnh (05 §7.3) — khóa dịch + chữ dự phòng; Tạm dừng › Gợi ý liệt kê lại những gợi ý đã hiện theo bảng này.
const HINT_TEXTS := {
	"phong_1": ["ui.goi_y.phong_1", "Thả tay là phóng lao. Kéo để chạy, né đạn hồng."],
	"sau_da": ["ui.goi_y.sau_da", "Đứng sau đá để chặn đạn"],
	"hoa_rong": ["ui.goi_y.hoa_rong", "Long Khí đầy — chạm nhanh hai lần để Hóa Rồng"],
	"vach_do": ["ui.huong_dan.vach_do", "Vạch đỏ là đòn sắp tới — chạy khỏi vạch!"],
	"mieu": ["ui.goi_y.mieu", "Miếu — đi tới bàn thờ để dâng hương"],
	"tinh_anh": ["ui.goi_y.tinh_anh", "Quái viền son là Tinh Anh: khỏe hơn, rơi nhiều sò hơn"],
	"trum_phu": ["ui.goi_y.trum_phu", "Trùm phụ: né vạch son, đánh lúc nó trồi lên"],
	"sat_nung": ["ui.goi_y.sat_nung", "Nhặt sắt nung ở lò, ném vào miệng Ngư Tinh!"],
	"trum_ngu_tinh": ["ui.goi_y.trum_ngu_tinh", "Ngư Tinh hở đầu khi trườn lên bờ hay há miệng — đánh vào miệng há gấp ba"],
	"trum_ngu_tinh_pha_2": ["ui.goi_y.trum_ngu_tinh_pha_2", "Sàn đỏ chừa một khe xanh — vào khe trước khi sóng quét; tù và rúc là Cá Kiếm tới"],
	"trum_cao_ba_duoi": ["ui.goi_y.trum_cao_ba_duoi", "Bản thật có lửa ở 3 chóp đuôi — đánh bản giả là nổ lửa"],
	"trum_ho_tinh": ["ui.goi_y.trum_ho_tinh", "Lửa cáo đuổi theo nhưng quay chậm — chạy vòng, dụ nó đâm cột"],
	"trum_ho_tinh_pha_2": ["ui.goi_y.trum_ho_tinh_pha_2", "Bản thật có lửa cáo sau lưng — áp sát nó; bắn bản giả là hồi máu cho Hồ Tinh"],
	"trum_ho_tinh_pha_3": ["ui.goi_y.trum_ho_tinh_pha_3", "Đứng trong nước đánh nhanh hơn — dụ Hồ Tinh xuống nước: nó chậm và nhận thêm đòn"],
	"trum_ret_tinh": ["ui.goi_y.trum_ret_tinh", "Rết rẽ là 3 đốt cuối bắn ngang — đứng dọc theo thân; thấy vòng đỏ thì chạy ra"],
	"trum_moc_tinh": ["ui.goi_y.trum_moc_tinh", "Đánh đủ bốn trống đồng để phá giáp Mộc Tinh!"],
	"trum_moc_tinh_pha_3": ["ui.goi_y.trum_moc_tinh_pha_3", "Mộc Tinh đuổi theo — chạy vòng quanh trống; đủ bốn trống nó choáng 3 s"],
	"trum_giao_long": ["ui.goi_y.trum_giao_long", "Giao Long lặn chỉ chịu nửa đòn — chạm chum mực đang sáng để mang Hình Rồng!"],
	"trum_giao_long_pha_3": ["ui.goi_y.trum_giao_long_pha_3", "Rắn Suối kéo tới — chum mực sáng lại nhanh hơn, giữ Hình Rồng"],
	"trum_yeu_khoi_binh": ["ui.goi_y.trum_yeu_khoi_binh", "Tới bụi tre đang sáng để nhổ Tre Ngà — có Tre Ngà, Yêu Khói Binh chịu đòn gấp rưỡi!"],
	"trum_yeu_khoi_binh_pha_2": ["ui.goi_y.trum_yeu_khoi_binh_pha_2", "Khói dày — Yêu Khói Binh chỉ chịu nửa đòn, trừ khi có Tre Ngà"],
	"trum_yeu_khoi_binh_pha_3": ["ui.goi_y.trum_yeu_khoi_binh_pha_3", "Lốc Lửa kéo tới — bụi tre sáng lại nhanh hơn, giữ Tre Ngà"],
	"cong": ["ui.goi_y.cong", "Bắn vỡ cống để nước tràn ruộng — đứng ruộng ngập đánh nhanh hơn"],
}
## Story 007 (chơi thử chương 2 lượt 2 A lỗi 1): gợi ý pha 2 Hồ Tinh "Bản thật có lửa cáo sau lưng…" xếp sau dải "Hồ Tinh nổi giận!"
## nên hiện lúc bản giả đã tan. Gợi ý trong HINT_ON_ACTION hiện ở `enemy_action` đó (bản giả vừa hiện) thay vì lúc đổi pha; gợi ý trong
## HINT_NEEDS_KIND đang hiện mà không còn quái loại đó thì tắt sớm.
const HINT_ON_ACTION := {"trum_ho_tinh_pha_2": "hoa_nguoi"}
const HINT_NEEDS_KIND := {"trum_ho_tinh_pha_2": "ho_tinh_gia"}
## Gợi ý theo trùm (05 §7.3; chơi thử story 005: Cáo Ba Đuôi hiện câu "trồi lên" của Thuồng Luồng): `assets/data/meo.json` › `goi_y_trum`
## › <loại trùm> › `mo_dau` (trùm hiện) / `pha_<N>` (sang pha N) = id trong HINT_TEXTS. Trùm không có mục thì không gợi ý.
const TIPS_PATH := "res://assets/data/meo.json"
## Phòng 0 đã dạy điều gì thì gợi ý cùng nội dung ở lượt sau coi như đã hiện (05 §7.3: "Đứng sau đá" chỉ khi phòng 0 bị bỏ qua; mẹo phòng 1
## không lặp lại bước kéo / thả tay). Bước lõi → id gợi ý.
const TUTORIAL_TAUGHT := {"di": ["phong_1"], "ban": ["phong_1", "sau_da"], "vach_do": ["vach_do"], "hoa_rong": ["hoa_rong"]}
const CHIP_DELAY := 0.35            # vệt máu đứng yên rồi mới tụt
const CHIP_SPEED := 0.9             # tỉ lệ thanh / giây
const BOSS_BAND_H := 16.0
const BAND_PAPER_PX := Vector2(104, 152)   # px texture của hud_dai: hàng nét/chấm đục (dưới là răng cưa hở)
const BOSS_NAME_PX := 10
const BOSS_BAR_W := 240.0
const BOSS_BAR_H := 6.0
const BOSS_SEAL := 14.0
const PAUSE_ICON := 29.0
const KEY_TIEN := "res://assets/ui/tien.png"
const KEY_HUD := "res://assets/ui/hud.png"
const KEY_NUT := "res://assets/ui/nut_nho.png"
const KEY_BAND := "res://assets/ui/hud_dai.png"
const KEY_BAR := "res://assets/ui/thanh.png"
const KEY_TITLE := "res://assets/ui/bang_tieu_de.png"
## Story 007 vòng 2 (07 §10 draw call ≤ 60): atlas xà HUD (tools/sinh_hinh/kgd_hud_atlas.py) — dải, thanh, biểu tượng hud.png, ốc tiền,
## nút con dấu và một ô trắng trong MỘT texture: cả xà (hình chữ nhật trơn + tờ) và nút ≡ là một lô vẽ thay 6–7. Từng tờ chép nguyên
## pixel nên hình không đổi. Thiếu atlas (chưa sinh) → vẽ bằng tờ gốc như cũ.
const KEY_ATLAS := "res://assets/ui/hud_atlas.png"
## Băng "HÓA RỒNG" (mockup_trum: dải giấy mép rách ở đáy màn, chữ mực, dòng phụ son, triện son "TRỪ YÊU" bên phải). Cao tối thiểu
## DRAGON_BAND_H; màn dài hơn 480 logic thì mép trên neo ở ĐÁY PHÒNG và băng phủ hết chân tranh tới mép màn — vừa ở đáy màn như mockup
## (GĐMT lượt 2), vừa liền với trận, không lơ lửng trong dải tối (Q / nc2 lượt 2).
const DRAGON_BAND_H := 52.0
const DRAGON_BAND_IN := 0.08        # trồi lên
const DRAGON_BAND_OUT := 0.12       # tụt xuống (không mờ alpha: chữ viền dưới alpha 1 bị vạch tối)
const DRAGON_TEXT_PX := 26        # Pixel 3 19/10: 22 px còn nhỏ so mockup_trum
const DRAGON_SEAL := 34.0
const DRAGON_SUB_PX := 10           # dòng phụ đỏ son dưới chữ (mockup_trum "chém Ngư Tinh làm ba khúc")
const DRAGON_ROOM_OVERLAP := 3.0    # mép rách ăn 3 px vào hàng đá đáy phòng

var rc: RunController
var world_view: WorldView
var safe_top: float = 0.0
var room_total: int = 0                   # mẫu số "Phòng x/N": > 0 = lát cắt (main.gd `--het-sau`, M1 = 10); 0 = `so_phong` của luật (20)

var _root: Control
var _screen_fx: Control
var _bars: Control
var _boss: Control
var _hp_label: Label
var _room_label: Label
var _chapter_label: Label
var _shell_label: Label
var _lk_hint: Label
## 1.2 Thánh Gióng (docs/11 §2 #4): "Lớn Bổng +N" (N = `RunState.lon_bong`, máu tối đa đã thêm) cùng hàng chữ vùng, sát trái nút ≡.
var _lon_bong_label: Label
var _pause_btn: Button
var _edge: Control
var _dragon_band: Control
var _banner: Control
var _banner_label: Label
var joystick_view: JoystickView
var _t: float = 0.0

var _hp_chip: float = 1.0           # tỉ lệ vệt máu (nhạt dần về tỉ lệ thật)
var _hp_chip_hold: float = 0.0
var _hp_last: float = -1.0          # -1 = chưa có khung nào (lượt mở lại với máu thiếu không vẽ vệt từ 100%)
var _boss_uid: int = 0
var _boss_chip: float = 1.0
var _boss_chip_hold: float = 0.0
var _boss_last: float = 1.0
var _deny_left: float = 0.0
var _shell_pop: float = 0.0
var _banners: Array[Dictionary] = []    # hàng đợi {text, big, hint}
var _banner_left: float = 0.0
var _banner_total: float = 0.0
var _banner_big: bool = false
var _banner_hint: String = ""           # id gợi ý đang hiện ("" = không phải gợi ý)
var _hints_shown: Dictionary = {}       # gợi ý đã hiện (lượt này; lượt có lưu thì cả hồ sơ)
var _bar_meta: Dictionary = {}
## Dải chữ phòng 0 hướng dẫn (05 §7.1, src/ui/tutorial_strip.gd).
var tutorial_strip: TutorialStrip


func _ready() -> void:
	layer = 5
	if rc == null:
		rc = get_parent() as RunController
	if world_view == null and rc != null:
		world_view = rc.get_node_or_null("WorldView") as WorldView
	boss_hint_id("", "")   # đọc meo.json (56 KB) lúc dựng màn, không phải lúc trùm hiện (perf/giat-khung)
	_bar_meta = UiKit.meta_of(KEY_BAR)
	_atlas = UiKit._res(KEY_ATLAS) as Texture2D
	_atlas_vung = UiKit.meta_of(KEY_ATLAS).get("vung", {}) as Dictionary if _atlas != null else {}
	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)
	# Lớp phủ màn dưới dải HUD (tối khi Hóa Rồng, viền son cận chết): vẽ trước dải để chữ HUD vẫn rõ.
	_screen_fx = _full_rect_control("ScreenFx")
	_screen_fx.draw.connect(_draw_screen_fx)
	_bars = _full_rect_control("Bars")
	_bars.draw.connect(_draw_bars)
	# Thứ tự nút gom lô theo texture/phông (draw call): nút ≡ (nut_nho) → chữ đậm → chữ thường → số MSDF.
	_pause_btn = Button.new()
	_pause_btn.name = "NutTamDung"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	_pause_btn.custom_minimum_size = Vector2(36, 36)
	_pause_btn.size = Vector2(36, 36)
	_pause_btn.flat = true
	for st: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		_pause_btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_pause_btn.tooltip_text = "≡"
	_pause_btn.draw.connect(_draw_pause_icon)
	_pause_btn.pressed.connect(func() -> void:
		UiKit.ui_sound(self)
		pause_pressed.emit())
	_root.add_child(_pause_btn)
	_room_label = UiKit.label("", 10, UiKit.GIAY, true)
	_room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_room_label)
	_shell_label = UiKit.label("0", 9, UiKit.GIAY, true)
	_root.add_child(_shell_label)
	_chapter_label = UiKit.label("", 7, UiKit.NGHE)
	_chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_chapter_label)
	_hp_label = UiKit.number_label("", UiKit.TRANG, "hud")
	if _hp_label.label_settings != null:
		_hp_label.label_settings.font_size = 8
		_hp_label.label_settings.outline_size = 2
	_root.add_child(_hp_label)
	_lk_hint = UiKit.number_label("×2", UiKit.NGHE, "vang")
	_root.add_child(_lk_hint)
	_lon_bong_label = UiKit.label("", 7, UiKit.NGHE)
	_lon_bong_label.visible = false
	_root.add_child(_lon_bong_label)
	# Thanh máu trùm vẽ SAU xà HUD (đè lên răng cưa; tên trùm có dấu không bị xà che).
	_boss = _full_rect_control("BossBar")
	_boss.draw.connect(_draw_boss)
	_banner = Control.new()
	_banner.name = "Banner"
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.draw.connect(_draw_banner_bg)
	_banner_label = UiKit.label("", 12, UiKit.GIAY, true)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_banner.add_child(_banner_label)
	_banner.visible = false
	_root.add_child(_banner)
	tutorial_strip = TutorialStrip.new()
	_root.add_child(tutorial_strip)
	_dragon_band = _full_rect_control("BangHoaRong")
	_dragon_band.draw.connect(_draw_dragon_band)
	_edge = _full_rect_control("Edge")
	_edge.draw.connect(_draw_edge)
	joystick_view = JoystickView.new()
	joystick_view.name = "Joystick"
	joystick_view.rc = rc
	add_child(joystick_view)
	if rc != null:
		rc.events_emitted.connect(SpikeTrace.wrap("ev_hud", _on_events))
	_load_hint_memory()
	_layout()


func _full_rect_control(n: String) -> Control:
	var c := Control.new()
	c.name = n
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(c)
	return c


## Ô của nút ≡ (px logic) — main.gd đưa vào `rc.touch.excluded_rects`.
func pause_rect() -> Rect2:
	return Rect2(_pause_btn.position, _pause_btn.size)


## Tâm nút ≡ (mockup: 29 px, sát mép phải).
static func pause_icon_center(view_w: float) -> Vector2:
	return Vector2(view_w - 36.0 + PAUSE_ICON / 2.0, PAUSE_ICON / 2.0 - 0.5)


## Tâm biểu tượng vỏ sò (px logic, chưa cộng đệm an toàn).
static func shell_icon_center(view_w: float) -> Vector2:
	return Vector2(view_w - 67.0, 11.0)


## Tâm ngang của cụm "Phòng N/20": giữa khoảng trống từ thanh máu tới ốc tiền.
static func room_center_x(view_w: float) -> float:
	return (HP_BAR.end.x + 2.0 + shell_icon_center(view_w).x - 8.0) / 2.0


func _layout() -> void:
	var vp := UiKit.view_size(_root)
	var top := safe_top
	# Số máu: phải-căn trong đầu phải thanh, cùng tâm dọc.
	var hp_sz := _hp_label.get_minimum_size()
	_hp_label.position = Vector2(HP_BAR.end.x - 2.0 - hp_sz.x, top + HP_BAR.get_center().y - hp_sz.y / 2.0)
	var hz := _lk_hint.get_minimum_size()
	# "×2" nằm TRONG đầu phải thanh Long Khí, ngay trái rồng nhỏ (như số máu trong thanh máu) — Pixel 3 lượt 0 / lượt 2: đặt sau rồng
	# thì sát chữ vùng "Biển Đông" của hàng 2.
	_lk_hint.position = Vector2(LK_BAR.end.x - 3.0 - hz.x, top + LK_BAR.get_center().y - hz.y / 2.0)
	var cx := room_center_x(vp.x)
	var room_w := _text_w(_room_label)
	_room_label.position = Vector2(cx - room_w / 2.0, top + 3.0)
	_room_label.size = Vector2(room_w, 14)
	var ch_w := _text_w(_chapter_label)
	_chapter_label.position = Vector2(cx - ch_w / 2.0, top + 17.5)
	_chapter_label.size = Vector2(ch_w, 10)
	var pc := pause_icon_center(vp.x)
	_pause_btn.position = Vector2(pc.x - 18.0, top + pc.y - 18.0)
	if _lon_bong_label.visible:
		_layout_lon_bong(vp, top, cx + ch_w / 2.0)
	var sc := 1.0 + 0.35 * _shell_pop
	var sh := shell_icon_center(vp.x)
	_shell_label.pivot_offset = Vector2(0, 6)
	_shell_label.scale = Vector2(sc, sc)
	_shell_label.position = Vector2(sh.x + 10.5, top + sh.y - 7.0)
	if _banner.visible:
		_layout_banner(vp)


## Khoảng chữ Lớn Bổng: từ sau chữ vùng + LON_BONG_GAP tới trước nút ≡ − LON_BONG_GAP (cùng hàng chữ vùng, y + 17,5).
const LON_BONG_GAP := 6.0


## Chữ Lớn Bổng (chỉ khi chơi Gióng): "<tên> +N" phải-căn sát trái nút ≡; không đủ chỗ (bản en "Growing Mighty") thì chỉ "+N".
## Chữ do `_process` đặt ở dạng dài; ở đây rút gọn khi cần rồi đặt chỗ.
func _layout_lon_bong(vp: Vector2, top: float, chapter_end: float) -> void:
	var right := vp.x - 36.0 + PAUSE_ICON / 2.0 - 18.0 - LON_BONG_GAP   # mép trái nút ≡ (pause_icon_center − 18) − khe
	var room := right - (chapter_end + LON_BONG_GAP)
	if _text_w(_lon_bong_label) > room:
		_lon_bong_label.text = "+%d" % _lon_bong_n
	var w := _text_w(_lon_bong_label)
	_lon_bong_label.position = Vector2(right - w, top + 17.5)
	_lon_bong_label.size = Vector2(w, 10)


## Ô chữ Lớn Bổng (test bố cục); rỗng khi không hiện.
func lon_bong_rect() -> Rect2:
	if not _lon_bong_label.visible:
		return Rect2()
	return Rect2(_lon_bong_label.position, Vector2(_text_w(_lon_bong_label), 9))


## Chữ đầy đủ của Lớn Bổng: "Lớn Bổng +N" (`thanh_giong.lon_bong.ten`).
static func lon_bong_text(n: int) -> String:
	return "%s +%d" % [UiKit.tr_or("thanh_giong.lon_bong.ten", "Lớn Bổng"), n]


var _lon_bong_n: int = 0


## Story 007 (chơi thử trọn game 29/10 lỗi 7): dải "Vào Biển Đông" (bước `ra_cua`, hàng ≈ 92 px của phòng) đè lên Long Quân khi người chơi
## đi lên cửa. Người chơi lên quá STRIP_LOW_ENTER px phòng thì dải hạ xuống STRIP_LOW_Y (dưới người chơi; mũi tên vẫn chỉ lên cửa), xuống
## lại dưới STRIP_LOW_LEAVE thì về chỗ cũ (trễ hai ngưỡng để không nhảy qua lại). Chỉ dời độ lệch phòng truyền cho TutorialStrip.
const STRIP_LOW_ENTER := 170.0
const STRIP_LOW_LEAVE := 260.0
const STRIP_LOW_Y := 300.0
var _strip_low: bool = false
## Story 007 (W1 bàn giao): cài đặt "Giảm chuyển động" (`Profile.reduced_motion`) — nhịp TRANG TRÍ của HUD đứng yên ở độ sáng giữa
## (Long Khí đầy "×2" + ruột nhũ, thanh máu thấp, thanh thời gian rồng, nhịp tim cận chết). Giữ nguyên: chớp thanh trùm lúc bất tử chuyển pha
## (báo trùm không nhận đòn), rung thanh khi chạm đúp chưa đầy (phản hồi thao tác), mọi báo trước đòn (TelegraphView). Đọc mỗi khung.
var _calm: bool = false


func strip_offset(room_offset: Vector2, w: World) -> Vector2:
	if tutorial_strip.step() != "ra_cua" or w == null:
		_strip_low = false
		return room_offset
	var py := w.player.pos.y
	if py < STRIP_LOW_ENTER:
		_strip_low = true
	elif py > STRIP_LOW_LEAVE:
		_strip_low = false
	return room_offset + Vector2(0, STRIP_LOW_Y - TutorialStrip.DOOR_GAP) if _strip_low else room_offset


## Dải thông báo: rộng theo chữ (tối đa 240 px, quá thì xuống dòng), giữa ngang. Tên trùm (to) ở 30% chiều cao; còn lại ở dải đáy phòng
## (`banner_y`, story 007).
func _layout_banner(vp: Vector2) -> void:
	var size := 24 if _banner_big else 11
	var f := _banner_label.get_theme_font("font")
	var natural := 120.0
	if f != null:
		natural = f.get_string_size(_banner_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 28.0
	var w := ceilf(minf(minf(vp.x - 20.0, 240.0), natural))
	_banner_label.custom_minimum_size = Vector2(w - 22.0, 0)
	_banner_label.size = Vector2(w - 22.0, 0)
	_banner_label.reset_size()
	var h := maxf(_banner_label.size.y, float(size) + 4.0) + (14.0 if _banner_big else 8.0)
	_banner.size = Vector2(w, h)
	_banner_label.position = Vector2(11.0, (h - _banner_label.size.y) / 2.0)
	var top := world_view.room_offset.y if world_view != null else safe_top + BAND_H
	var dr := Rect2()
	if world_view != null and world_view.juice != null:
		dr = dragon_band_rect(vp, world_view.juice.dragon_band_left, room_bottom())
	_banner.position = Vector2(roundf((vp.x - w) / 2.0), banner_y(_banner_big, vp, top, h, dr.position.y if dr.size.y > 0.0 else -1.0))


## Mép trên dải thông báo (px logic màn). Tên trùm (to): 30% chiều cao. Dải nhỏ (tên pha, "Phá giáp!", gợi ý trùm, Thần khí…): story 007 —
## trước ở hàng 1–2 phòng thì đè đạn trùm (kiem_doc_duoc trượt `mt_pha_giap`) và che trùm ở hàng trên; nay ở **dải không có đạn**: mép
## trên = hàng tường đáy phòng (đạn tan ở tường, người chơi không vào được), kéo dài xuống chân tranh dưới phòng. Màn thấp quá thì đẩy lên cho
## vừa màn; băng HÓA RỒNG đang hiện (`dragon_top` ≥ 0) thì nằm ngay trên băng. Ví dụ: `banner_y(false, Vector2(270, 540), 40, 20)` → 441.
static func banner_y(big: bool, vp: Vector2, room_top: float, h: float, dragon_top: float = -1.0) -> float:
	if big:
		return roundf(vp.y * 0.30)
	var y := room_top + float(WorldView.ROOM_H) - float(Grid.TILE) + 1.0
	y = minf(y, vp.y - h - 1.0)
	if dragon_top >= 0.0:
		y = minf(y, dragon_top - h - 2.0)
	return roundf(y)


## Bề rộng chữ đo bằng chính phông + cỡ của nhãn (đúng cả khi nhãn ngoài cây cảnh).
static func _text_w(l: Label) -> float:
	var f := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if f == null:
		return l.get_minimum_size().x
	return ceilf(f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)


## Ô (px logic) chữ thật của số máu và chữ phòng — test kiểm không chạm nhau / không tràn khỏi thanh.
func hp_label_rect() -> Rect2:
	return Rect2(_hp_label.position, _hp_label.get_minimum_size())


func room_label_rect() -> Rect2:
	return Rect2(_room_label.position, Vector2(_text_w(_room_label), 12))


## Ô chữ "×2" (gợi ý chạm đúp) và chữ tên vùng ("Biển Đông") — test kiểm cách nhau.
func lk_hint_rect() -> Rect2:
	return Rect2(_lk_hint.position, _lk_hint.get_minimum_size())


func chapter_label_rect() -> Rect2:
	return Rect2(_chapter_label.position, Vector2(_text_w(_chapter_label), 9))


func _process(delta: float) -> void:
	_t += delta
	if rc == null or rc.world == null:
		return
	var w := rc.world
	var p := w.player
	_deny_left = maxf(0.0, _deny_left - delta)
	_shell_pop = maxf(0.0, _shell_pop - delta * 5.0)
	var lk_max := float(p.stats.get("lk_max", 100.0))
	var full := p.long_khi >= lk_max - 0.001 and p.state != Player.State.DRAGON
	_lk_hint.visible = full
	# Nhấp nháy bằng độ sáng, alpha giữ 1 (alpha < 1 làm viền chung giữa "×" và "2" thành vạch tối).
	_calm = Profile.reduced_motion()
	var v := 1.0 if _calm else 0.55 + 0.45 * absf(sin(_t * 5.0))
	_lk_hint.modulate = Color(v, v, v, 1.0)
	var total := room_total if room_total > 0 else int(w.rules.b("so_phong", 20.0))
	var lb_on := is_thanh_giong(w.state.nhan_vat)
	# Perf: chữ HUD (định dạng + tra bản dịch) chỉ dựng lại khi số / ngôn ngữ đổi; đổi chữ thì đặt lại bố cục.
	var tkey := [p.hp, p.hp_max, w.state.room_index, total, w.state.chapter, w.state.shells, lb_on, w.state.lon_bong,
		TranslationServer.get_locale()]
	var relayout := false
	if tkey != _text_key:
		_text_key = tkey
		relayout = true
		_hp_label.text = "%d/%d" % [maxi(0, p.hp), p.hp_max]
		if w.state.room_index == 0:
			_room_label.text = UiKit.tr_or("ui.hud.phong_0", "Bãi Biển")   # phòng 0 hướng dẫn (05 §7.1), không trong 20 phòng
		else:
			_room_label.text = UiKit.trf("ui.hud.phong", "Phòng %d/%d", [mini(w.state.room_index, total), total])
		_chapter_label.text = UiKit.tr_or("ui.hud.chuong_%d" % w.state.chapter, "Chương %d" % w.state.chapter)
		_shell_label.text = str(w.state.shells)
	_lon_bong_label.visible = lb_on
	if _lon_bong_label.visible:
		_lon_bong_n = w.state.lon_bong
	_update_chips(delta, w)
	_update_banner(delta)
	sync_tutorial()
	if tutorial_strip.visible:
		tutorial_strip.safe_top = safe_top
		tutorial_strip.room_offset = strip_offset(world_view.room_offset if world_view != null else Vector2(7.0, safe_top + BAND_H), w)
		tutorial_strip.lk_center = Vector2(LK_BAR.get_center().x, safe_top + LK_BAR.get_center().y)
	# Perf: bố cục chỉ khi chữ / màn / đệm an toàn / nhịp ốc tiền đổi (dải thông báo đang hiện: mỗi khung như cũ — nó bám băng Hóa Rồng).
	var lkey := [UiKit.view_size(_root), safe_top, _shell_pop, _lk_hint.text, lb_on]
	if relayout or _banner.visible or lkey != _layout_key:
		_layout_key = lkey
		if _lon_bong_label.visible:
			_lon_bong_label.text = lon_bong_text(_lon_bong_n)   # _layout_lon_bong rút gọn lại khi không đủ chỗ (như trước: đặt dạng dài rồi bố cục)
		_layout()
	_redraw_bars_if_changed(p, lk_max)
	var j: Juice = world_view.juice if world_view != null else null
	_boss_drew = _redraw_if(_boss, current_boss() != null and world_view != null, _boss_drew)
	_edge_drew = _redraw_if(_edge, j != null and (j.red_edge_left > 0.0 or j.white_left > 0.0), _edge_drew)
	_fx_drew = _redraw_if(_screen_fx, j != null and (j.dark_left > 0.0 or j.near_death_k > 0.01), _fx_drew)
	_band_drew = _redraw_if(_dragon_band, j != null and j.dragon_band_left > 0.0, _band_drew)
	if _banner.visible:
		_banner.queue_redraw()


var _text_key: Array = []
var _layout_key: Array = []
var _bars_key: Array = []
var _bars_anim: bool = true
var _boss_drew: bool = true
var _edge_drew: bool = true
var _fx_drew: bool = true
var _band_drew: bool = true


## Vẽ lại `ci` khi khung này có thể vẽ gì (`need`) hoặc khung trước đã vẽ (`had` — vẽ lại để xoá). Trả `need`.
static func _redraw_if(ci: CanvasItem, need: bool, had: bool) -> bool:
	if need or had:
		ci.queue_redraw()
	return need


## Xà HUD (_draw_bars): nhịp sáng (cận chết, thời gian rồng, Long Khí đầy, rung từ chối) → vẽ lại mỗi khung như cũ; còn lại chỉ khi
## số đầu vào của hình đổi (máu, vệt máu, Long Khí, trạng thái, cỡ màn, đệm an toàn, Giảm chuyển động).
func _redraw_bars_if_changed(p: Player, lk_max: float) -> void:
	var dragon := p.state == Player.State.DRAGON
	var hk := clampf(float(p.hp) / maxf(1.0, float(p.hp_max)), 0.0, 1.0)
	var animated := _deny_left > 0.0 or (not _calm and ((hk <= Juice.NEAR_DEATH_RATIO and p.hp > 0) or dragon
		or p.long_khi / maxf(1.0, lk_max) >= 0.999))
	var key := [_bars.size, safe_top, p.hp, p.hp_max, p.long_khi, lk_max, p.state, p.dragon_steps, p.stats.get("dragon_steps", 120),
		_hp_chip, _calm, _deny_left > 0.0]
	if animated or _bars_anim or key != _bars_key:
		_bars_key = key
		_bars.queue_redraw()
	_bars_anim = animated


## Vệt máu (người chơi, trùm): phần vừa mất đứng 0,35 s rồi tụt dần về tỉ lệ thật; hồi máu thì vệt theo ngay.
func _update_chips(delta: float, w: World) -> void:
	var p := w.player
	var k := clampf(float(p.hp) / maxf(1.0, float(p.hp_max)), 0.0, 1.0)
	if _hp_last < 0.0:
		_hp_last = k
		_hp_chip = k
	if k < _hp_last:
		_hp_chip_hold = CHIP_DELAY
		_hp_chip = maxf(_hp_chip, _hp_last)
	_hp_last = k
	_hp_chip_hold = maxf(0.0, _hp_chip_hold - delta)
	if _hp_chip < k:
		_hp_chip = k
	elif _hp_chip_hold <= 0.0:
		_hp_chip = move_toward(_hp_chip, k, CHIP_SPEED * delta)
	var b := w.get_boss()
	if b == null or not b.alive:
		_boss_uid = 0
		return
	var bk := clampf(b.hp / maxf(1.0, b.hp_max), 0.0, 1.0)
	if b.uid != _boss_uid:
		_boss_uid = b.uid
		_boss_chip = bk
		_boss_last = bk
	if bk < _boss_last:
		_boss_chip_hold = CHIP_DELAY
		_boss_chip = maxf(_boss_chip, _boss_last)
	_boss_last = bk
	_boss_chip_hold = maxf(0.0, _boss_chip_hold - delta)
	if _boss_chip_hold <= 0.0:
		_boss_chip = move_toward(_boss_chip, bk, CHIP_SPEED * 0.6 * delta)


# =====================================================================================================
# Sự kiện → thông báo, gợi ý, rung thanh
# =====================================================================================================

func _on_events(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e["type"]):
			Events.ULTIMATE_DENIED:
				_deny_left = DENY_TIME
			Events.PICKUP_COLLECTED:
				_shell_pop = 1.0
			Events.TUTORIAL_HINT:
				_on_tutorial_hint(e)
			Events.LONG_KHI_FULL:
				# Phòng 0: dải hướng dẫn bước 4 đã nói chạm đúp.
				if not _in_tutorial():
					hint_once("hoa_rong", ultimate_full_hint())
			Events.DRAGON_STARTED:
				_drop_hint("hoa_rong")
			Events.BOSS_APPEARED:
				show_banner(UiKit.monster_name(str(e.get("kind", ""))).to_upper(), true)
				_boss_hint(str(e.get("kind", "")), "mo_dau")
			Events.PHASE_CHANGED:
				show_banner(_phase_text(e))
				var ph_id := boss_hint_id(str(e.get("kind", "")), "pha_%d" % int(e.get("phase", 0)))
				if not HINT_ON_ACTION.has(ph_id):
					_boss_hint(str(e.get("kind", "")), "pha_%d" % int(e.get("phase", 0)))
			Events.ENEMY_ACTION:
				# Ngư Tinh vào pha 3, lò rèn bật lửa (03 §3.3 "Gợi ý lần đầu vào pha 3", 05 §7.3): xếp sau dải tên pha.
				if str(e.get("action", "")) == "lo_ren_bat":
					hint_once("sat_nung", UiKit.tr_or("ui.goi_y.sat_nung", "Nhặt sắt nung ở lò, ném vào miệng Ngư Tinh!"))
				elif str(e.get("action", "")) == "pha_giap":
					# Mộc Tinh: đủ 4 trống đồng (03 §5.3).
					show_banner(UiKit.tr_or("ui.thong_bao.pha_giap", "Phá giáp!"))
				elif str(e.get("action", "")) == "hoa_nguoi":
					# Hồ Tinh hóa người (bản giả hiện): gợi ý pha 2 nói về bản giả — hiện lúc này, không lúc đổi pha (story 007).
					for hid: String in HINT_ON_ACTION:
						if HINT_ON_ACTION[hid] == "hoa_nguoi" and boss_hint_id(str(e.get("kind", "")), "pha_2") == hid:
							hint_once(hid, hint_text(hid))
				elif str(e.get("action", "")) == "dang_nuoc":
					# Hồ Tinh vào pha 3 (03 §4.3 "Bắt đầu pha: dải chữ"): mỗi lần vào pha, sau dải tên pha.
					show_banner(UiKit.tr_or("ui.thong_bao.dang_nuoc", "Long Quân dâng nước phá hang!"))
			Events.RELIC_GAINED:
				show_banner(UiKit.trf("ui.thong_bao.than_khi", "Thần khí: %s", [UiKit.skill_name(str(e.get("id", "")))]))
			Events.SKILL_TAKEN:
				if str(e.get("tier", "")) == "than":
					show_banner(UiKit.trf("ui.thong_bao.song_ky", "Song Kỹ: %s", [UiKit.skill_name(str(e.get("id", "")))]))
			Events.PLAYER_HIT:
				if _hit_by_elite(e):
					hint_once("tinh_anh", UiKit.tr_or("ui.goi_y.tinh_anh", "Quái viền son là Tinh Anh: khỏe hơn, rơi nhiều sò hơn"))
			Events.ROOM_STARTED:
				var rt := str(e.get("room_type", ""))
				if rt != "huong_dan":
					tutorial_strip.clear()
				# Mẹo phòng 1 (đề xuất lượt 3 T5b): chỉ lượt đầu đời hồ sơ (`luot_dau_tien`, main.gd), xếp trước "sau_da".
				if str(e.get("map_id", "")) == "c1_01" and rc != null and rc.world != null and rc.world.state != null \
						and bool(rc.world.state.rule_settings.get("luot_dau_tien", false)):
					hint_once("phong_1", UiKit.tr_or("ui.goi_y.phong_1", "Thả tay là phóng lao. Kéo để chạy, né đạn hồng."))
				if rt == "mieu":
					hint_once("mieu", UiKit.tr_or("ui.goi_y.mieu", "Miếu — đi tới bàn thờ để dâng hương"))
				elif rt == "chien_dau" and rc != null and rc.world != null and _has_inner_walls(rc.world.grid):
					hint_once("sau_da", UiKit.tr_or("ui.goi_y.sau_da", "Đứng sau đá để chặn đạn"))
				# Cửa cống `=` lần đầu (chơi thử story 005: cống không gợi ý bắn được; 05 §7.3 gợi ý theo ngữ cảnh, một lần).
				if rc != null and rc.world != null and rc.world.grid != null and rc.world.grid.cells.has(Grid.SLUICE):
					hint_once("cong", hint_text("cong"))


## Gợi ý của trùm `kind` lúc `moment` ("mo_dau" | "pha_<N>") theo `meo.json` › `goi_y_trum` — mỗi gợi ý một lần (hint_once).
func _boss_hint(kind: String, moment: String) -> void:
	var id := boss_hint_id(kind, moment)
	if id != "":
		hint_once(id, hint_text(id))


## Id gợi ý (khóa HINT_TEXTS) cho trùm `kind` lúc `moment`; "" nếu dữ liệu không có.
static func boss_hint_id(kind: String, moment: String) -> String:
	if _boss_hints.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(TIPS_PATH)) if FileAccess.file_exists(TIPS_PATH) else null
		_boss_hints = (parsed as Dictionary).get("goi_y_trum", {}) if parsed is Dictionary else {}
		if _boss_hints.is_empty():
			_boss_hints = {"_": {}}
	var row: Variant = _boss_hints.get(kind, {})
	var id := str((row as Dictionary).get(moment, "")) if row is Dictionary else ""
	return id if HINT_TEXTS.has(id) else ""


static var _boss_hints: Dictionary = {}


## Phòng 0 (05 §7.1): lõi báo bước → dải hướng dẫn; điều đã dạy ghi vào trí nhớ gợi ý (không lặp ở lượt sau, xem lại ở Tạm dừng › Gợi ý).
func _on_tutorial_hint(e: Dictionary) -> void:
	var step := str(e.get("step", ""))
	var hint := str(e.get("hint", ""))
	tutorial_strip.show_hint(step, hint)
	for id: Variant in TUTORIAL_TAUGHT.get(step, []):
		mark_hint_seen(str(id))
	if hint == "huong_dan_sau_da":
		mark_hint_seen("sau_da")


## Lõi sang bước mới mà chưa báo câu nhắc → tắt câu của bước cũ (gọi mỗi khung; `kiem dai_huong_dan` gọi trước khi đọc).
func sync_tutorial() -> void:
	if tutorial_strip == null or not tutorial_strip.visible or not _in_tutorial() or rc.world.room.tutorial == null:
		return
	var now := rc.world.room.tutorial.step_name()
	if now != tutorial_strip.step():
		tutorial_strip.hide_main(now)


func _in_tutorial() -> bool:
	return rc != null and rc.world != null and rc.world.room != null and rc.world.room.is_tutorial_room()


## Lần trúng đòn do một quái Tinh Anh đang sống gây ra (sự kiện không mang uid: so loại quái với Tinh Anh còn sống).
func _hit_by_elite(e: Dictionary) -> bool:
	var kind := str(e.get("owner_kind", ""))
	if kind == "" and str(e.get("source", "")).begins_with("cham:"):
		kind = str(e.get("source", "")).substr(5)
	if kind == "" or rc == null or rc.world == null:
		return false
	for en in rc.world.enemies:
		if en.alive and en.elite and en.kind == kind:
			return true
	return false


## Phòng có khối đá/tường trong lòng (không tính viền) — gợi ý "Đứng sau đá" (05 §7.3).
static func _has_inner_walls(g: Grid) -> bool:
	if g == null:
		return false
	for y in range(2, Grid.H - 2):
		for x in range(2, Grid.W - 2):
			if g.tile(Vector2i(x, y)) == Grid.WALL:
				return true
	return false


## Tên pha trùm (khóa dịch `phase_changed.name` của luồng B); chưa có khóa thì "<Tên trùm> nổi giận".
func _phase_text(e: Dictionary) -> String:
	var key := str(e.get("name", ""))
	if key != "":
		var s := TranslationServer.translate(key)
		if s != key:
			return s
	return UiKit.trf("ui.thong_bao.pha", "%s nổi giận!", [UiKit.monster_name(str(e.get("kind", "")))])


## Dải chữ thông báo giữa màn (05 §3): 11 px, nền mực, 2,5 s; `big` = tên trùm 24 px nghệ 2 s. Xếp hàng tối đa 3.
func show_banner(text: String, big: bool = false, hint_id: String = "") -> void:
	if text == "":
		return
	var item := {"text": text, "big": big, "hint": hint_id}
	if big:
		# Tên trùm chen lên đầu hàng và cắt ngay dải thường đang hiện (gợi ý / Thần khí hiện lại sau).
		if _banner.visible and not _banner_big and _banner_label.text != "":
			_banners.push_front({"text": _banner_label.text, "big": false, "hint": _banner_hint})
		_banners.push_front(item)
		_next_banner()
		return
	if _banners.size() >= 3:
		_banners.pop_front()
	_banners.append(item)
	if _banner_left <= 0.0:
		_next_banner()


## Gợi ý theo ngữ cảnh: mỗi loại MỘT lần (05 §7.3) — lượt có lưu ghi vào hồ sơ `goi_y_da_hien`.
func hint_once(id: String, text: String) -> void:
	if _hints_shown.has(id):
		return
	mark_hint_seen(id)
	show_banner(text, false, id)


## Ghi gợi ý `id` là đã hiện mà không hiện dải (phòng 0 đã dạy nội dung đó). Lượt có lưu: ghi hồ sơ `goi_y_da_hien`.
func mark_hint_seen(id: String) -> void:
	if _hints_shown.has(id):
		return
	_hints_shown[id] = true
	if rc != null and rc.save_enabled:
		var d := Profile.data()
		var arr: Array = d.get("goi_y_da_hien", [])
		if not arr.has(id):
			arr.append(id)
			d["goi_y_da_hien"] = arr
			Profile.save_async()


## Gợi ý đã hiện (theo thứ tự hiện) có trong `HINT_TEXTS` — Tạm dừng › Gợi ý (05 §7.3).
func seen_hints() -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in _hints_shown:
		if HINT_TEXTS.has(id):
			out.append(id)
	return out


static func hint_text(id: String) -> String:
	var pair: Array = HINT_TEXTS.get(id, [])
	return UiKit.tr_or(str(pair[0]), str(pair[1])) if not pair.is_empty() else id


func hint_seen(id: String) -> bool:
	return _hints_shown.has(id)


## Lời nhắc Hóa Rồng của HUD (dải "Long Khí đầy — chạm nhanh hai lần…" hoặc dải hướng dẫn phòng 0) đang / sắp hiện cho lần Long Khí đầy
## này? WorldView hỏi để KHÔNG hiện thêm mẩu giấy "Chạm đúp: Hóa Rồng" cùng lúc (duyệt RC 30/10 N7: hai lời nhắc chồng nhau). Đúng ở cả
## hai thứ tự xử lý sự kiện: trước khi HUD nhận LONG_KHI_FULL (chưa hiện lần nào) lẫn sau (dải đang hiện / còn trong hàng).
func dragon_prompt_shown() -> bool:
	if _in_tutorial():
		return true
	if not _hints_shown.has("hoa_rong"):
		return true
	if _banner.visible and _banner_hint == "hoa_rong":
		return true
	for b: Dictionary in _banners:
		if str(b.get("hint", "")) == "hoa_rong":
			return true
	return false


func _load_hint_memory() -> void:
	if rc == null or not rc.save_enabled:
		return
	for id: Variant in Profile.data().get("goi_y_da_hien", []):
		_hints_shown[str(id)] = true


## Bỏ gợi ý `id` khỏi hàng đợi / tắt ngay nếu đang hiện (vd. đã Hóa Rồng thì thôi nhắc chạm đúp).
func _drop_hint(id: String) -> void:
	var i := 0
	while i < _banners.size():
		if str(_banners[i].get("hint", "")) == id:
			_banners.remove_at(i)
		else:
			i += 1
	if _banner.visible and _banner_hint == id:
		_banner_left = minf(_banner_left, 0.12)


func _next_banner() -> void:
	if _banners.is_empty():
		_banner.visible = false
		_banner_left = 0.0
		_banner_hint = ""
		return
	var b: Dictionary = _banners.pop_front()
	_banner_big = bool(b["big"])
	_banner_hint = str(b.get("hint", ""))
	_banner_label.text = str(b["text"])
	_banner_label.add_theme_font_size_override("font_size", 24 if _banner_big else 11)
	_banner_label.add_theme_color_override("font_color", UiKit.MUC if _banner_big else UiKit.GIAY)
	_banner_total = BANNER_BIG_TIME if _banner_big else float(HINT_TIME.get(_banner_hint, BANNER_TIME))
	_banner_left = _banner_total
	_banner.visible = true
	_banner.modulate.a = 0.0
	_layout_banner(UiKit.view_size(_root))


func _update_banner(delta: float) -> void:
	if _banner_left <= 0.0:
		return
	if HINT_NEEDS_KIND.has(_banner_hint) and not _kind_alive(str(HINT_NEEDS_KIND[_banner_hint])):
		_banner_left = minf(_banner_left, 0.12)   # bản giả đã tan: gợi ý về bản giả thôi hiện (story 007)
	_banner_left -= delta
	if _banner_left <= 0.0:
		_next_banner()
		return
	var into := _banner_total - _banner_left
	_banner.modulate.a = clampf(minf(into / 0.15, _banner_left / 0.3), 0.0, 1.0)


## Chữ đang hiện trên dải thông báo ("" nếu không có) — test + kịch bản.
func _kind_alive(kind: String) -> bool:
	if rc == null or rc.world == null:
		return false
	for e in rc.world.enemies:
		if e.alive and e.kind == kind:
			return true
	return false


func banner_text() -> String:
	return _banner_label.text if _banner.visible else ""


# =====================================================================================================
# Vẽ
# =====================================================================================================

## Xà mực trên cùng (`ui/hud_dai.png`): tờ là mực đặc có các nét/chấm ĐỤC THỦNG (alpha 0) và răng cưa hở đáy. Dưới tờ: lấp mực từ mép
## màn tới mép trên tờ (đệm tai thỏ) và một dải giấy sau hàng chấm để nét đục hiện màu giấy (mockup_tran) — răng cưa vẫn hở xuống phòng.
## Vẽ trong `_draw_bars` theo LÔ (mọi hình chữ nhật trơn → tờ dải → ruột + khung thanh → biểu tượng `hud.png` → ốc tiền): mỗi lần đổi
## texture là một draw call (07 §10: ≤ 60 trong trận).
func _band_geom(vp: Vector2) -> Dictionary:
	var meta := UiKit.meta_of(KEY_BAND)
	var k := UiKit.ti_le(meta) if meta.has("ti_le") else 0.25
	var kp := Vector2(UiKit.khung_px(meta, Vector2i(1440, 176)))
	var bottom := safe_top + float(meta.get("day_rang_cua_px", kp.y)) * k
	var w := maxf(kp.x * k, vp.x)
	return {"k": k, "y0": bottom - kp.y * k, "rect": Rect2((vp.x - w) / 2.0, bottom - kp.y * k, w, kp.y * k)}


## Thanh HD (`ui/thanh.png`): lòng tối + vệt (giấy ố) → ruột theo tỉ lệ → khung 9-slice mực ngoài (lề 20 px texture = 5 px logic).
## Tách 3 bước để HUD gom lô theo texture (`_draw_bars`); thanh máu trùm gọi `_draw_bar` (đủ 3 bước).
func _draw_bar(c: CanvasItem, r: Rect2, k: float, ruot: String, mod: Color = Color.WHITE, chip: float = -1.0) -> void:
	_bar_back(c, r, k, chip)
	_bar_fill(c, r, k, ruot, mod)
	_bar_frame(c, r)


func _bar_back(c: CanvasItem, r: Rect2, k: float, chip: float = -1.0) -> void:
	_fill(c, r.grow(0.5), UiKit.C_DONG_TOI)
	if chip > k:
		_fill(c, Rect2(r.position, Vector2(r.size.x * clampf(chip, 0.0, 1.0), r.size.y)), Color(UiKit.GIAY_TOI, 0.85))


var _atlas: Texture2D
var _atlas_vung: Dictionary = {}


## (texture, ô nguồn px) của ô `src` trên tờ `path`: trong atlas xà HUD khi có (cùng một lô), không thì tờ gốc.
func _src(path: String, src: Rect2) -> Array:
	var v: Variant = _atlas_vung.get(path.trim_prefix("res://assets/"))
	if v is Array:
		return [_atlas, Rect2(src.position + Vector2(float(v[0]), float(v[1])), src.size)]
	return [UiKit._res(path) as Texture2D, src]


## Ô khung `i` của tờ lưới `path` (như UiKit.cell) → [texture, ô nguồn]; [null, …] nếu thiếu tờ.
func _cell_src(path: String, i: int) -> Array:
	var tex := UiKit._res(path) as Texture2D
	if tex == null:
		return [null, Rect2()]
	var meta := UiKit.meta_of(path)
	var kp := UiKit.khung_px(meta, Vector2i(tex.get_width(), tex.get_height()))
	var cols := maxi(1, int(meta.get("cot", 1)))
	return _src(path, Rect2((i % cols) * float(kp.x), (i / cols) * float(kp.y), float(kp.x), float(kp.y)))


func _draw_cell(c: CanvasItem, path: String, i: int, r: Rect2) -> bool:
	var ts := _cell_src(path, i)
	if ts[0] == null:
		return false
	c.draw_texture_rect_region(ts[0], r, ts[1])
	return true


## Hình chữ nhật trơn: lòng ô trắng của atlas nhuộm `col` (cùng lô với tờ của xà HUD); không có atlas → draw_rect.
func _fill(c: CanvasItem, r: Rect2, col: Color) -> void:
	var v: Variant = _atlas_vung.get("trang")
	if v is Array:
		c.draw_texture_rect_region(_atlas, r, Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3])), col)
	else:
		c.draw_rect(r, col)


func _bar_fill(c: CanvasItem, r: Rect2, k: float, ruot: String, mod: Color = Color.WHITE) -> void:
	var tex := UiKit._res(KEY_BAR) as Texture2D   # chỉ để biết tờ có không; vẽ qua `_src` (atlas)
	var vung: Dictionary = _bar_meta.get("vung", {})
	var wpx := r.size.x * clampf(k, 0.0, 1.0)
	if wpx <= 0.0:
		return
	if tex != null and vung.has(ruot):
		var v: Array = vung[ruot]
		var ts := _src(KEY_BAR, Rect2(float(v[0]), float(v[1]), float(v[2]) * clampf(k, 0.02, 1.0), float(v[3])))
		c.draw_texture_rect_region(ts[0], Rect2(r.position, Vector2(wpx, r.size.y)), ts[1], mod)
	else:
		c.draw_rect(Rect2(r.position, Vector2(wpx, r.size.y)), UiKit.SON if ruot == "ruot_mau" else UiKit.CHAM)


func _bar_frame(c: CanvasItem, r: Rect2) -> void:
	var tex := UiKit._res(KEY_BAR) as Texture2D
	var vung: Dictionary = _bar_meta.get("vung", {})
	if tex != null and vung.has("khung"):
		var kv: Array = vung["khung"]
		var m := float(_bar_meta.get("le_9_slice_px", 20))
		var ts := _src(KEY_BAR, Rect2(float(kv[0]), float(kv[1]), float(kv[2]), float(kv[3])))
		StyleBoxHD.draw_nine_on(c, ts[0], ts[1], r.grow(3.0), Vector4(m, m, m, m), UiKit.ti_le(_bar_meta), Color.WHITE, false)
	else:
		c.draw_rect(r.grow(1.0), UiKit.GIAY_TOI, false, 1.0)


func _draw_bars() -> void:
	var vp := _bars.size
	var top := Vector2(0, safe_top)
	# 1) hình chữ nhật trơn: xà mực, dải giấy sau nét đục, lòng thanh
	var bg := _band_geom(vp)
	var k := float(bg["k"])
	var y0 := float(bg["y0"])
	_fill(_bars, Rect2(0, 0, vp.x, y0 + 2.0), UiKit.MUC)
	_fill(_bars, Rect2(0, y0 + BAND_PAPER_PX.x * k, vp.x, (BAND_PAPER_PX.y - BAND_PAPER_PX.x) * k), UiKit.GIAY)
	var band := UiKit._res(KEY_BAND) as Texture2D
	var band_ts := _src(KEY_BAND, Rect2(Vector2.ZERO, band.get_size())) if band != null else []
	if rc == null or rc.world == null:
		if band != null:
			_bars.draw_texture_rect_region(band_ts[0], bg["rect"], band_ts[1])
		return
	var p := rc.world.player
	var hk := clampf(float(p.hp) / maxf(1.0, float(p.hp_max)), 0.0, 1.0)
	var hmod := Color.WHITE
	if hk <= Juice.NEAR_DEATH_RATIO and p.hp > 0:
		var pulse := 0.5 if _calm else 0.5 + 0.5 * sin(_t * 9.0)
		hmod = Color(1.0, 0.8 + 0.2 * pulse, 0.8 + 0.2 * pulse)
	var lk_max := float(p.stats.get("lk_max", 100.0))
	var lk := p.long_khi / maxf(1.0, lk_max)
	var lmod := Color.WHITE
	var lat := LK_BAR.position + top
	if p.state == Player.State.DRAGON:
		# Đang Hóa Rồng: thanh là thời gian rồng còn lại (cạn dần, nhấp điệp).
		lk = float(p.dragon_steps) / maxf(1.0, float(p.stats.get("dragon_steps", 120)))
		var f := 0.5 if _calm else 0.5 + 0.5 * sin(_t * 20.0)
		lmod = Color(1.0 + 0.4 * f, 1.0 + 0.4 * f, 1.0 + 0.3 * f)
	elif _deny_left > 0.0:
		lat.x += sin(_deny_left * 120.0) * 2.0
		lmod = Color(1.6, 0.7, 0.6)
	elif lk >= 0.999:
		var f2 := 1.0 if _calm else absf(sin(_t * 5.0))
		lmod = Color(1.0 + 0.5 * f2, 1.0 + 0.5 * f2, 1.0 + 0.4 * f2)
	var hp_r := Rect2(HP_BAR.position + top, HP_BAR.size)
	var lk_r := Rect2(lat, LK_BAR.size)
	_bar_back(_bars, hp_r, hk, _hp_chip)
	_bar_back(_bars, lk_r, lk)
	# 2) tờ dải HUD
	if band != null:
		_bars.draw_texture_rect_region(band_ts[0], bg["rect"], band_ts[1])
	# 3) ruột + khung thanh (cùng tờ thanh.png)
	_bar_fill(_bars, hp_r, hk, "ruot_mau", hmod)
	_bar_fill(_bars, lk_r, lk, "ruot_long_khi", lmod)
	if lk >= 0.999 and p.state != Player.State.DRAGON and _deny_left <= 0.0:
		# Long Khí đầy (nc lượt 3: ruột chàm trên lòng tối khó thấy): in nhũ phẳng đè ruột + vệt nhũ sáng nhấp 2 bậc — chỉ khi đầy.
		_fill(_bars, lk_r, UiKit.NHU)
		var hi := 1.0 if _calm or int(_t * 4.0) % 2 == 0 else 0.55
		_fill(_bars, Rect2(lk_r.position + Vector2(1.0, 1.0), Vector2(lk_r.size.x - 2.0, maxf(1.0, lk_r.size.y * 0.4))),
			Color(UiKit.NHU_SANG, hi))
	_bar_frame(_bars, hp_r)
	_bar_frame(_bars, lk_r)
	# 4) biểu tượng hud.png: tim, xoáy Long Khí, rồng nhỏ
	_draw_cell(_bars, KEY_HUD, 2, Rect2(HEART.position + top, HEART.size))
	_draw_cell(_bars, KEY_HUD, 3, Rect2(LK_ICON.position + top, LK_ICON.size))
	if lk >= 0.999 and p.state != Player.State.DRAGON:
		_draw_cell(_bars, KEY_HUD, 0, Rect2(Vector2(LK_BAR.end.x - 1.0, LK_BAR.position.y - 6.0) + top, Vector2(14, 14)))
	# 5) ốc tiền
	var c := shell_icon_center(vp.x) + top
	if not _draw_cell(_bars, KEY_TIEN, 0, Rect2(c - Vector2(8, 8), Vector2(16, 16))):
		_bars.draw_circle(c, 4.0, UiKit.GIAY)


## Thanh máu trùm (05 §3): đè hàng tường 0 — dải 16 px nền mực 50%, tên 10 px (y 0–10), thanh 240 × 6 (y 10–16), mốc nghệ ở ngưỡng pha.
func _draw_boss() -> void:
	var b := current_boss()
	if b == null or world_view == null:
		return
	var o := world_view.room_offset
	_draw_boss_paper(o)
	var bar := boss_bar_rect()
	var k := clampf(b.hp / maxf(1.0, b.hp_max), 0.0, 1.0)
	var mod := Color.WHITE
	if b.invuln_steps > 0:
		var pz := 0.5 + 0.5 * sin(_t * 30.0)
		mod = Color(1.0 + 0.6 * pz, 1.0 + 0.6 * pz, 1.0 + 0.6 * pz)
	_draw_bar(_boss, bar, k, "ruot_trum", mod, _boss_chip if _boss_uid == b.uid else -1.0)
	var tex := UiKit._res(KEY_BAR) as Texture2D
	var vung: Dictionary = _bar_meta.get("vung", {})
	for th in boss_marks(b):
		var x := bar.position.x + bar.size.x * th
		if tex != null and vung.has("moc_pha"):
			var v: Array = vung["moc_pha"]
			var sz := Vector2(float(v[2]), float(v[3])) * UiKit.ti_le(_bar_meta) * 0.6
			var ts := _src(KEY_BAR, Rect2(float(v[0]), float(v[1]), float(v[2]), float(v[3])))
			_boss.draw_texture_rect_region(ts[0], Rect2(Vector2(x - sz.x / 2.0, bar.get_center().y - sz.y / 2.0), sz), ts[1])
		else:
			_fill(_boss, Rect2(x, bar.position.y - 1.0, 1, bar.size.y + 2.0), UiKit.NGHE)
	# Tên trùm vẽ SAU thanh (chân chữ "g" không bị khung thanh che), viền mực.
	var f := UiKit.bold()
	var name := UiKit.monster_name(b.kind)
	if f != null:
		_boss.draw_string(f, Vector2(o.x + 8.0, o.y + 9.0), name.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, BOSS_NAME_PX, UiKit.MUC)
		var drum := boss_drum_text(b, rc.world if rc != null else null)
		if drum != "":
			# Bộ đếm trống Mộc Tinh (03 §5.3 "Trống 2/4" trên HUD): canh phải dải tên, trước triện.
			_boss.draw_string(f, Vector2(o.x + WorldView.ROOM_W - 6.0 - BOSS_SEAL - 4.0 - 96.0, o.y + 9.0), drum, HORIZONTAL_ALIGNMENT_RIGHT, 96, BOSS_NAME_PX,
				UiKit.SON if boss_armour_broken(b, rc.world) else UiKit.MUC)
	var seal := UiKit.cell(RunOverlay.SEAL_TEX, 0)
	if seal != null:
		var ss := Vector2(BOSS_SEAL, BOSS_SEAL)
		_boss.draw_set_transform(Vector2(o.x + WorldView.ROOM_W - 6.0 - ss.x / 2.0, o.y + 6.0), -0.08, Vector2.ONE)
		_boss.draw_texture_rect(seal, Rect2(-ss / 2.0, ss), false)
		_boss.draw_set_transform(Vector2.ZERO)


## Dải giấy tên trùm (GĐMT lượt 3 T6: hộp xám trong suốt trái luật in) — giấy dó phẳng, mép dưới xé răng không đều + nét mực, như băng
## HÓA RỒNG; thanh máu nằm trong dải, triện son vuông góc phải.
func _draw_boss_paper(o: Vector2) -> void:
	var w := float(WorldView.ROOM_W)
	var y1 := o.y + BOSS_BAND_H + 2.0
	var edge := PackedVector2Array()
	var x := 0.0
	var i := 0
	while x < w:
		edge.append(Vector2(o.x + x, y1 + 1.6 * sin(float(i) * 2.1) + 0.9 * sin(float(i) * 5.3)))
		x += 5.0
		i += 1
	edge.append(Vector2(o.x + w, y1))
	var poly := PackedVector2Array([Vector2(o.x, o.y), Vector2(o.x + w, o.y)])
	for j in range(edge.size() - 1, -1, -1):
		poly.append(edge[j])
	_boss.draw_colored_polygon(poly, UiKit.GIAY)
	_boss.draw_polyline(edge, UiKit.MUC, 1.5)


## Ô thanh máu trùm (px logic màn hình): y 10–16 của dải hàng tường 0.
func boss_bar_rect() -> Rect2:
	var o := world_view.room_offset if world_view != null else Vector2(7, BAND_H + safe_top)
	return Rect2(o.x + 8.0, o.y + BOSS_BAND_H - BOSS_BAR_H, BOSS_BAR_W, BOSS_BAR_H)


## Trùm đang có thanh máu (null nếu không có / đã chết).
func current_boss() -> Enemy:
	if rc == null or rc.world == null or rc.world.is_room_pending():
		return null
	var b := rc.world.get_boss()
	return b if b != null and b.alive else null


## Chữ bộ đếm trống của trùm có cơ chế trống đồng (Mộc Tinh — AI có `drums_lit_count`): "Trống n/4"; đang phá giáp → "Phá giáp N s".
## Trùm khác → "". Chỉ đọc World.
static func boss_drum_text(b: Enemy, w: World) -> String:
	if b == null or w == null:
		return ""
	for a in b.ai:
		if a.has_method("drums_lit_count"):
			if bool(a.call("armour_broken", w)):
				return UiKit.trf("ui.hud.pha_giap", "Phá giáp %.0f s", [ceilf(float(a.call("break_left", w)))])
			var n := (a.get("drum_cells") as Array).size()
			return UiKit.trf("ui.hud.trong", "Trống %d/%d", [int(a.call("drums_lit_count", w)), n]) if n > 0 else ""
	return ""


## Trùm có giáp phá được (Mộc Tinh) đang phá giáp.
static func boss_armour_broken(b: Enemy, w: World) -> bool:
	for a in b.ai:
		if a.has_method("armour_broken"):
			return bool(a.call("armour_broken", w))
	return false


## Vạch trên thanh máu trùm = ngưỡng pha thật của trùm (`phase_thresholds`, thường 66% / 33% — 05 §3). Trùm một pha (Thuồng Luồng)
## không có vạch: vạch giả sẽ khiến người chơi chờ một lần đổi pha không bao giờ tới (ghi chú luồng B M1).
## Vạch chia thanh máu trùm: AI trùm có `bar_marks()` (Hồ Tinh: 8 ranh của 9 đốt máu, 03 §4.3) thì dùng nó, không thì ngưỡng pha.
static func boss_marks(b: Enemy) -> PackedFloat32Array:
	for a in b.ai:
		if a.has_method("bar_marks"):
			return a.call("bar_marks")
	return b.phase_thresholds


## Không còn vẽ lại cửa trên dải HUD (cửa trống đồng HD đứng dưới dải; phần y < 0 nằm dưới xà mực — khung_hinh.json › cua_trong).
func door_top_rect() -> Rect2:
	return Rect2()


func _draw_pause_icon() -> void:
	var s := _pause_btn.size
	if _draw_cell(_pause_btn, KEY_NUT, 1, Rect2((s - Vector2(PAUSE_ICON, PAUSE_ICON)) / 2.0, Vector2(PAUSE_ICON, PAUSE_ICON))):
		return
	for i in 3:
		var y := s.y / 2.0 - 5.0 + i * 5.0
		_pause_btn.draw_rect(Rect2(s.x / 2.0 - 7.0, y, 14, 2), UiKit.GIAY)


## Nền dải thông báo: tên trùm trên dải giấy dó mép trên + dưới xé răng, nét mực, triện son đóng lấn góc phải (GĐMT lượt 3 T6: hộp xám
## trong suốt trái luật in — như băng HÓA RỒNG); chữ mực. Chữ thường trên mộc mực viền nghệ mảnh.
func _draw_banner_bg() -> void:
	var r := Rect2(Vector2.ZERO, _banner.size)
	if _banner_big:
		var pr := r.grow_individual(10, -2, 10, -2)
		var top := PackedVector2Array()
		var bot := PackedVector2Array()
		var x := pr.position.x
		var i := 0
		while x < pr.end.x:
			top.append(Vector2(x, pr.position.y + 1.8 * sin(float(i) * 2.3) + 0.9 * sin(float(i) * 4.7)))
			bot.append(Vector2(x, pr.end.y + 1.8 * sin(float(i) * 1.7 + 1.0) + 0.9 * sin(float(i) * 5.9)))
			x += 6.0
			i += 1
		top.append(Vector2(pr.end.x, pr.position.y))
		bot.append(Vector2(pr.end.x, pr.end.y))
		var poly := top.duplicate()
		for j in range(bot.size() - 1, -1, -1):
			poly.append(bot[j])
		_banner.draw_colored_polygon(poly, UiKit.GIAY)
		_banner.draw_polyline(top, UiKit.MUC, 2.0)
		_banner.draw_polyline(bot, UiKit.MUC, 2.0)
		# gạch nhũ mảnh dưới chữ (như băng HÓA RỒNG)
		_banner.draw_rect(Rect2(pr.position.x + 18.0, pr.end.y - 6.0, pr.size.x - 36.0, 1.5), UiKit.NHU)
		var seal := UiKit.cell(RunOverlay.SEAL_TEX, 0)
		if seal != null:
			var ss := Vector2(22, 22)
			_banner.draw_set_transform(Vector2(pr.end.x - 4.0, pr.position.y + 2.0), -0.1, Vector2.ONE)
			_banner.draw_texture_rect(seal, Rect2(-ss / 2.0, ss), false)
			_banner.draw_set_transform(Vector2.ZERO)
		return
	_banner.draw_rect(r, Color(UiKit.MUC, 0.86))
	_banner.draw_rect(r.grow(-1.5), Color(UiKit.NGHE, 0.8), false, 0.75)


## Viền son bậc thang vào trong: `layers` dải, dải ngoài đậm nhất (in từng lượt, không gradient mịn).
static func _vignette(c: CanvasItem, vp: Vector2, col: Color, depth: float, layers: int = 6) -> void:
	var step := depth / float(layers)
	for i in layers:
		var f := 1.0 - float(i) / float(layers)
		var a := col.a * f * (0.5 + 0.5 * f)
		var cc := Color(col, a)
		var d := step * i
		c.draw_rect(Rect2(0, d, vp.x, step), cc)
		c.draw_rect(Rect2(0, vp.y - d - step, vp.x, step), cc)
		c.draw_rect(Rect2(d, d + step, step, vp.y - 2.0 * (d + step)), cc)
		c.draw_rect(Rect2(vp.x - d - step, d + step, step, vp.y - 2.0 * (d + step)), cc)


## Ô (px logic) của băng "HÓA RỒNG" đang hiện với `left` giây còn lại (trồi lên / tụt xuống theo pha), rỗng khi tắt — test + vẽ.
static func dragon_band_rect(vp: Vector2, left: float, room_bottom: float = -1.0) -> Rect2:
	if left <= 0.0:
		return Rect2()
	var el := Juice.DRAGON_BAND_S - left
	var k := 1.0
	if el < DRAGON_BAND_IN:
		k = el / DRAGON_BAND_IN
	elif left < DRAGON_BAND_OUT:
		k = left / DRAGON_BAND_OUT
	k = clampf(k, 0.0, 1.0)
	var h := DRAGON_BAND_H
	if room_bottom > 0.0:
		h = maxf(h, vp.y - room_bottom + DRAGON_ROOM_OVERLAP)
	return Rect2(Vector2(0, vp.y - h * k), Vector2(vp.x, h))


## Đáy phòng trên màn (px logic, không tính rung) — mép neo của băng HÓA RỒNG và vệt son góc dưới; -1 khi chưa có WorldView.
func room_bottom() -> float:
	if world_view == null:
		return -1.0
	return world_view.room_offset.y + float(WorldView.ROOM_H)


## Dòng phụ son của băng HÓA RỒNG: có trùm thì "quật <trùm> giữa sóng", không thì "cuộn sóng <vùng>". Story 007 (chơi thử trọn game
## 29/10 lỗi 9: "quật Rết Tinh giữa sóng" giữa rừng): chương 2 / 3 có câu riêng (`ui.hoa_rong.phu_trum_c<n>`, `ui.hoa_rong.phu_c<n>`),
## chương 1 giữ câu sóng biển.
func dragon_subtitle() -> String:
	var b: Enemy = current_boss()
	var ch := rc.world.state.chapter if rc != null and rc.world != null else 1
	if b != null:
		return UiKit.trf(subtitle_key(ch, true), "quật %s giữa sóng", [UiKit.monster_name(b.kind)])
	return UiKit.trf(subtitle_key(ch, false), "cuộn sóng %s", [UiKit.tr_or("ui.hud.chuong_%d" % ch, "Biển Đông")])


## Khóa dịch dòng phụ băng HÓA RỒNG theo chương: chương 1 (và chương chưa có câu riêng) → khóa gốc; chương n ≥ 2 có trong
## SUBTITLE_CHAPTERS → khóa `_c<n>` (chương 4: Âu Cơ, lời Áo Lông Tiên — bản 1.1; chương 5: Gióng, lời Ngựa Sắt — bản 1.2, docs/11).
## Ví dụ: `subtitle_key(3, true)` → "ui.hoa_rong.phu_trum_c3"; `subtitle_key(9, false)` → "ui.hoa_rong.phu".
static func subtitle_key(chapter: int, boss: bool) -> String:
	var base := "ui.hoa_rong.phu_trum" if boss else "ui.hoa_rong.phu"
	return base + "_c%d" % chapter if SUBTITLE_CHAPTERS.has(chapter) else base


## Lượt đang chơi Thánh Gióng (bản 1.2, docs/11 §2 #2–#5) — tuyệt chiêu NGỰA SẮT (cùng cơ chế Hóa Rồng), thua ghi "Trận chưa thành".
## Đọc `RunState.nhan_vat` (Agent B thêm id "thanh_giong"); chuỗi id viết ở đây để HUD chịu được khi RunState chưa có hằng.
func _thanh_giong() -> bool:
	return rc != null and rc.world != null and rc.world.state != null and is_thanh_giong(rc.world.state.nhan_vat)


## Id nhân vật là Thánh Gióng.
static func is_thanh_giong(nhan_vat: String) -> bool:
	return nhan_vat == THANH_GIONG


## Lượt đang chơi Âu Cơ (bản 1.1, docs/10 §4 #2) — HUD đổi chữ Long Khí / HÓA RỒNG sang Tiên Khí / ÁO LÔNG TIÊN.
func _au_co() -> bool:
	return rc != null and rc.world != null and rc.world.player != null and rc.world.player.is_au_co()


## Tên tuyệt chiêu trên băng đáy màn: "HÓA RỒNG" (Long Quân) | "ÁO LÔNG TIÊN" (Âu Cơ, `au_co.ao_long_tien.ten`) | "NGỰA SẮT" (Thánh
## Gióng, `thanh_giong.ngua_sat.ten` của Agent B — chưa có khóa thì chữ dự phòng).
func ultimate_name() -> String:
	if _thanh_giong():
		return UiKit.tr_or("thanh_giong.ngua_sat.ten", "NGỰA SẮT")
	if _au_co():
		return UiKit.tr_or("au_co.ao_long_tien.ten", "ÁO LÔNG TIÊN")
	return UiKit.tr_or("ui.hoa_rong.ten", "HÓA RỒNG")


## Dải gợi ý lúc thanh tuyệt chiêu đầy: Long Khí (`ui.goi_y.hoa_rong`) | Tiên Khí (`au_co.goi_y.tien_khi_day`) | Gióng (`ui.goi_y.ngua_sat`).
func ultimate_full_hint() -> String:
	if _thanh_giong():
		return UiKit.tr_or("ui.goi_y.ngua_sat", "Đủ sức rồi — chạm nhanh hai lần để cưỡi Ngựa Sắt")
	if _au_co():
		return UiKit.tr_or("au_co.goi_y.tien_khi_day", "Tiên Khí đầy — chạm nhanh hai lần để khoác Áo Lông Tiên")
	return UiKit.tr_or("ui.goi_y.hoa_rong", "Long Khí đầy — chạm nhanh hai lần để Hóa Rồng")


## Băng "HÓA RỒNG" (mockup_trum): dải giấy điệp mép trên rách + nét mực, chữ khắc mực đậm, gạch nhũ mảnh dưới chữ (nhũ chỉ ở đây,
## ≪ 5% màn), dòng phụ đỏ son, triện son vuông "TRỪ YÊU" viền trắng điệp bên phải. Juice.DRAGON_BAND_S (1 s) từ lúc kích hoạt.
func _draw_dragon_band() -> void:
	if world_view == null or world_view.juice == null:
		return
	var vp := _dragon_band.size
	var r := dragon_band_rect(vp, world_view.juice.dragon_band_left, room_bottom())
	if r.size.y <= 0.0:
		return
	var c := _dragon_band
	# Phần thấy được của băng (trên mép màn): chữ + triện căn giữa phần này.
	var vis := Rect2(r.position, Vector2(r.size.x, minf(r.size.y, vp.y - r.position.y)))
	var edge := PackedVector2Array()
	var x := 0.0
	var i := 0
	while x <= vp.x:
		edge.append(Vector2(x, r.position.y + 2.5 * sin(float(i) * 2.1) + 1.2 * sin(float(i) * 5.3)))
		x += 6.0
		i += 1
	edge.append(Vector2(vp.x, r.position.y))
	var poly := edge.duplicate()
	poly.append(Vector2(vp.x, r.end.y + 8.0))
	poly.append(Vector2(0, r.end.y + 8.0))
	c.draw_colored_polygon(poly, UiKit.GIAY)
	c.draw_polyline(edge, UiKit.MUC, 2.0)
	var f := UiKit.bold()
	var text := ultimate_name()
	var seal_x := vp.x - DRAGON_SEAL - 12.0
	var sub := dragon_subtitle()
	var fr := UiKit.regular()
	var sub_h := float(DRAGON_SUB_PX) + 3.0 if fr != null and sub != "" else 0.0
	if f != null:
		var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, DRAGON_TEXT_PX).x
		var tx := maxf(10.0, (seal_x - 8.0 - tw) / 2.0)
		# khối chữ (tiêu đề + dòng phụ) căn giữa phần băng thấy được
		var block := float(DRAGON_TEXT_PX) * 0.8 + sub_h
		var base := vis.position.y + (vis.size.y - block) / 2.0 + float(DRAGON_TEXT_PX) * 0.78
		c.draw_string(f, Vector2(tx, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, DRAGON_TEXT_PX, UiKit.MUC)
		if sub_h > 0.0:
			var sw := fr.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, DRAGON_SUB_PX).x
			var sx := tx + (tw - sw) / 2.0
			c.draw_string(fr, Vector2(maxf(6.0, sx), base + sub_h + 1.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, DRAGON_SUB_PX, UiKit.SON)
		else:
			c.draw_rect(Rect2(tx + 2.0, base + 4.0, tw - 4.0, 1.5), UiKit.NHU)
	var sr := Rect2(Vector2(seal_x, vis.position.y + (vis.size.y - DRAGON_SEAL) / 2.0), Vector2(DRAGON_SEAL, DRAGON_SEAL))
	c.draw_set_transform(sr.get_center(), -0.05, Vector2.ONE)
	var lr := Rect2(-sr.size / 2.0, sr.size)
	c.draw_rect(lr, UiKit.SON)
	c.draw_rect(lr.grow(-3.0), UiKit.TRANG, false, 1.5)
	if f != null:
		var lines := UiKit.tr_or("ui.hoa_rong.trien", "TRỪ\nYÊU").split("\n")
		for li in lines.size():
			var lw := f.get_string_size(lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			c.draw_string(f, Vector2(-lw / 2.0, -2.0 + 11.0 * float(li)), lines[li], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiKit.TRANG)
	c.draw_set_transform(Vector2.ZERO)


## Vệt son / mực loang góc màn: tâm ở góc `corner`, quạt 90° bắt đầu từ góc `start` (0 = góc trên-trái hướng vào phải-xuống, PI = góc
## dưới-phải), bán kính `r` với mép sần (bướu tầng thấp + răng mịn, tất định theo `salt`) + 4 giọt rời. Lõi sẫm hơn bằng 55% bán kính.
## Vẽ phẳng từng lớp (in), không dốc mờ. Vài draw call — chỉ khi cận chết.
static func draw_ink_blot(c: CanvasItem, corner: Vector2, start: float, r: float, col: Color, salt: int) -> void:
	for layer_i in 2:
		var k := 1.0 if layer_i == 0 else 0.55
		var cc := col if layer_i == 0 else Color(col.darkened(0.35), minf(1.0, col.a * 1.1))
		var pts := PackedVector2Array([corner])
		var n := 36
		for i in n + 1:
			var t := float(i) / float(n)
			var ang := start + t * PI / 2.0
			var bump := 0.16 * sin(t * 7.0 + float(salt)) + 0.08 * sin(t * 17.0 + float(salt) * 2.3)
			var grit := 0.035 * (float(posmod((i + salt * 7) * 2654435761, 1000)) / 1000.0 - 0.5)
			pts.append(corner + Vector2.RIGHT.rotated(ang) * r * k * (1.0 + bump + grit))
		c.draw_colored_polygon(pts, cc)
	for d in 4:
		var t := (float(d) + 0.5 + 0.3 * sin(float(salt + d))) / 4.0
		var ang := start + t * PI / 2.0
		var dist := r * (1.12 + 0.06 * float(d % 2))   # giọt sát mép vệt — xa hơn thì trông như đạn son lạc
		c.draw_circle(corner + Vector2.RIGHT.rotated(ang) * dist, 1.0 + 0.5 * float((d + salt) % 3), col)


## Mép dưới của vệt son góc (trúng đòn, cận chết): đáy PHÒNG chứ không phải đáy màn — màn 18:9 có chân tranh 60–85 px dưới phòng,
## vệt ở đáy màn nằm lạc trong lề tranh, tách khỏi trận (Q lượt 2).
func fx_bottom(vp: Vector2) -> float:
	var rb := room_bottom()
	return minf(vp.y, rb) if rb > 0.0 else vp.y


## Dưới dải HUD: tối mực 30% đầu Hóa Rồng (giữ 0,1 s rồi nhạt), viền son cận chết nhấp theo nhịp tim (≈ 80 nhịp/phút, nhịp đôi).
func _draw_screen_fx() -> void:
	if world_view == null or world_view.juice == null:
		return
	var j := world_view.juice
	var vp := _screen_fx.size
	if j.dark_left > 0.0:
		_screen_fx.draw_rect(Rect2(Vector2.ZERO, vp), Color(UiKit.MUC, Juice.DRAGON_DARK * j.dark_alpha()))
	if j.near_death_k > 0.01:
		var beat := fmod(_t * 1.35, 1.0)
		var pulse := 0.5 if _calm else maxf(exp(-beat * 9.0), 0.7 * exp(-absf(beat - 0.22) * 14.0))
		var a := j.near_death_k * (0.55 + 0.35 * pulse)
		# GĐMT lượt 1 T7: không viền đỏ mờ toàn màn (gradient) — hai vệt son loang mép sần ở hai góc chéo (dưới xà HUD bên trái, đáy
		# bên phải), một lớp son + lõi son sẫm, phình theo nhịp tim.
		var top := safe_top + BAND_H + 4.0
		# Cỡ ~1/5 cạnh ngắn (Pixel 3: vệt 1/3 cạnh che quái ở góc — quá to), alpha ≤ 0,55: chỉ là lời nhắc ở rìa mắt, không che trận.
		var rr := minf(vp.x, vp.y) * (0.2 + 0.03 * pulse) * (0.75 + 0.25 * j.near_death_k)
		draw_ink_blot(_screen_fx, Vector2(0, top), 0.0, rr, Color(UiKit.SON, a * 0.6), 3)
		draw_ink_blot(_screen_fx, Vector2(vp.x, fx_bottom(vp)), PI, rr * 1.1, Color(UiKit.SON, a * 0.6), 11)


## Trên cùng: viền son mép màn 0,2 s khi trúng đòn (02 §12), chớp trắng điệp khi trùm chết.
func _draw_edge() -> void:
	if world_view == null or world_view.juice == null:
		return
	var j := world_view.juice
	var vp := _edge.size
	if j.red_edge_left > 0.0:
		# GĐMT lượt 1 T4: không viền đỏ gradient toàn màn — vệt son loang mép sần ở bốn góc (như cận chết, cỡ nhỏ hơn), co theo thời gian.
		var k := j.red_edge_left / j.red_edge_total
		var top := safe_top + BAND_H + 4.0
		var rr := minf(vp.x, vp.y) * (0.11 + 0.05 * k)
		var col := Color(UiKit.SON, 0.7 * k)
		draw_ink_blot(_edge, Vector2(0, top), 0.0, rr, col, 5)
		draw_ink_blot(_edge, Vector2(vp.x, top), PI / 2.0, rr, col, 8)
		var yb := fx_bottom(vp)
		draw_ink_blot(_edge, Vector2(vp.x, yb), PI, rr, col, 13)
		draw_ink_blot(_edge, Vector2(0, yb), PI * 1.5, rr, col, 17)
	if j.white_left > 0.0:
		_edge.draw_rect(Rect2(Vector2.ZERO, vp), Color(UiKit.TRANG, 0.5 * j.white_left / j.white_total))
