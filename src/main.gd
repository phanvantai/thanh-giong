extends Control
## Bộ điều hướng màn hình + cờ dòng lệnh (docs/07 §3.3, §9.4, §9.5). Một Control gốc thay cảnh con và xếp lớp phủ.
## M1: lượt chơi (`scenes/run.tscn`: HUD, chọn thẻ, Miếu, Tạm dừng, Hồi sinh, Kết quả) + màn kiểm phông chữ + cảnh trưng bày
## (`--canh=`, src/view/showcase.gd). Story 004 phần 1: Làng (`scenes/village.tscn`, src/ui/village.gd) + Chọn chương
## (`scenes/chapter_select.tscn`, src/ui/chapter_select.gd); luồng 05 §2: Làng → Chọn chương → lượt → Kết quả "Về Làng" → Làng;
## Tạm dừng › "Lưu và về Làng"; Làng › thẻ "Tiếp tục" / "Bỏ lượt" khi có lượt dở. Story 004 phần 2: Làng › Mặt Trống
## (`scenes/drum_tree.tscn`, src/ui/drum_tree.gd) và Lò Đúc (`scenes/forge.tscn`, src/ui/forge.gd); khắc / nâng ghi hồ sơ, lượt sau đọc qua
## `Profile.run_profile()`. Story 004 phần 4: Thư Tịch (`scenes/codex.tscn`, src/ui/codex.gd) và Cửa hàng Stub (`scenes/shop.tscn`,
## src/ui/shop.gd; Monetization Stub 07 §11). Story 006: Tranh truyện (src/ui/story_viewer.gd, luật TranhTruyen src/meta/tranh_truyen.gd;
## 05 §2, §4.13, §7.1): lần mở đầu → t1 (Bỏ qua) → phòng 0; Chọn chương › VÀO lần đầu vào chương → tranh mở chương; Kết quả › Về Làng
## sau lần thắng chương đầu (Thường) → tranh kết chương; thắng chương 3 → t6 → t7 → t8 → lời kết gặp Âu Cơ (nhạc kết) → Làng; xem lại ở
## Thư Tịch. Lượt người chơi thật đi đủ 20 phòng (lát cắt M1 "hết sau phòng 10" chỉ còn ở lần chạy kiểm thử).
## Story 007: Làng › Thành tựu (`scenes/achievements.tscn`), Trang phục (`scenes/wardrobe.tscn`), Thử thách ngày (`scenes/daily_challenge.tscn`
## → lượt thử thách: ThuThach.header_patch), Rương ngày (`scenes/daily_chest.tscn`), Cài đặt (`scenes/settings.tscn`, bánh răng); Thư Tịch ›
## trang trùm › Luyện trùm (LuyenTrum.make_header → lượt → Kết quả "Về Thư Tịch"). Phần hồ sơ sau lượt: RunOverlay + KetThucLuot.
##
## Cờ (sau "--"):
##   --seed=N             seed lượt (mặc định ngẫu nhiên)
##   --do-kho=thuong|ac_mong, --vu-khi=<id>, --bat-tu (go_loi, đổi luật → nằm trong tiêu đề), --toc=N (tua ×N)
##   --kich-ban=<file>    kịch bản chạm (07 §9.4; res:// hoặc đường dẫn tuyệt đối); xong kịch bản thì thoát (mã 1 nếu có lỗi kịch bản)
##   --tu-dong[=mức]      máy tự chơi: BotInput của luồng C nếu có (`src/input/bot_input.gd`), không thì DemoPilot; kèm
##                        --write-movie (hoặc --thoat-sau-ket-qua) thì thoát 3 s sau màn Kết quả
##   --anh=<file.png> --cho=<giây>   chụp màn hình sau <giây> (mặc định 1,5) rồi thoát; tên tương đối → user://anh/, "/..." tuyệt đối
##   --moi                xóa hồ sơ + lượt đang lưu trước khi chạy (lần chạy kiểm thử: chỉ xóa thư mục kiểm thử)
##   --ho-so=<file.json>  nạp hồ sơ mẫu (vd. res://tests/ho_so/trong.json) cho RIÊNG lần chạy này (07 §9.5): hồ sơ + lượt nằm ở
##                        TEST_SAMPLE_DIR (xóa sạch đầu mỗi lần chạy), không đụng user://kiem_thu/ — `mo_lai` trong lần chạy vẫn đọc lại được
##   --do-hieu-nang [--khung=N] [--rong]   cảnh 256 đạn + 12 quái có vẽ (bất tử), in p99 thời gian khung (PerfProbe) rồi thoát;
##                        --rong: người chơi Hóa Rồng liên tục suốt lúc đo (Pixel 3 lượt 0: draw call 139–160 khi Hóa Rồng)
##   --menu               đi đường người chơi mở app dù có cờ kiểm thử (05 §2, §7.1): chưa chơi lượt nào và không có lượt dở → vào thẳng
##                        lượt (không menu); còn lại → Làng (có lượt dở thì thẻ "Tiếp tục")
##   --tiep-tuc           có lượt đang lưu thì tiếp tục ngay (không qua Làng; như bấm "Tiếp tục" ở Làng), không thì lượt mới
##   --lang               mở thẳng Làng (bỏ qua luật lần đầu 05 §7.1) — kịch bản lang_luot, ảnh chụp Làng
##   --kiem-chu           màn kiểm phông chữ (05 §8, tiêu chí M0b (6)): mẫu chữ có dấu ở 8 / 10 / 12 / 16 px
##   --ngon-ngu=vi|en
##   --chuong=N, --phong=N, --ky-nang=a,b, --than-khi=x, --long-khi=N   (07 §9.5; go_loi trong tiêu đề → nằm trong bản phát lại)
##   --vo-so=N            vỏ sò trong lượt lúc bắt đầu (go_loi.vo_so; kịch bản mieu_cho mua ở Chợ phòng 11 mà không phải đánh 10 phòng)
##   --the-tu-dong[=mức]  kèm --phong=N: vào phòng N sau N−2 lần chọn thẻ tự động (bộ chọn thẻ của bot mức `mức`, mặc định mức của
##                        --tu-dong rồi trung_binh; tất định theo seed — BotBrain.auto_picks); kết quả ghi vào go_loi.ky_nang
##   --het-sau=N          hết lát cắt sau phòng N (0 = chơi tiếp tới 20). Mặc định: lần chạy kiểm thử (TEST_FLAGS) 10 như M1 — giữ
##                        kịch bản / bản phát lại cũ; đường người chơi (không cờ kiểm thử, kể cả `--menu` trần) 0 — đủ 20 phòng (story 006 AC3)
##   --dem-an-toan=N      giả lập đệm vùng an toàn trên N px logic (tai thỏ / đảo động, như mockup 24) khi chạy trên Mac
##   --giay=0             tắt lượt nhân giấy toàn màn (so ảnh / chế độ tiết kiệm pin)
##   --thu-thach=YYYYMMDD vào thẳng lượt thử thách ngày của ngày đó (02 §9; ghim cả ngày hôm nay = ngày đó nếu không có --ngay)
##   --luyen-trum=<id>    vào thẳng Luyện trùm trùm <id> (thuong_luong, ngu_tinh, cao_ba_duoi, ho_tinh, ret_tinh, moc_tinh; 02 §9)
##   --ngay=YYYYMMDD      ghim "hôm nay" (Lich.ngay_gia): thử thách ngày, rương ngày, trần quảng cáo — kịch bản / ảnh tất định
##   --canh=<tên>         cảnh trưng bày cảm giác đánh / giao diện (tinh_anh, rong, trum, vo_so, can_chet, the, mieu, tam_dung, ket_qua)
## Không có cờ kiểm thử nào → đường người chơi như --menu (lần đầu: vào thẳng lượt; đã chơi / có lượt dở: Làng).
## Có cờ kiểm thử (TEST_FLAGS, kể cả khi kèm --menu) → hồ sơ + lượt lưu nằm ở TEST_SAVE_DIR, không chạm user://ho_so.json /
## user://luot_choi.txt của người chơi thật (bot, ảnh chụp, kịch bản không làm tăng `so_luot` hay trừ ngọc thật). Hai lần chạy
## kiểm thử liên tiếp (vd. chet_tat_app: kịch bản tới chết rồi `--menu --anh=`) dùng chung thư mục này. Có `--ho-so` thì thư mục riêng
## TEST_SAMPLE_DIR (save_dir_for) — hồ sơ mẫu không dính sang lần chạy sau.
## Phím: Esc tạm dừng, F12 chụp ảnh, WASD/mũi tên đi, Space Hóa Rồng, 1/2/3 chọn thẻ.

const RUN_SCENE := "res://scenes/run.tscn"
const VILLAGE_SCENE := "res://scenes/village.tscn"
const CHAPTER_SCENE := "res://scenes/chapter_select.tscn"
const DRUM_SCENE := "res://scenes/drum_tree.tscn"
const FORGE_SCENE := "res://scenes/forge.tscn"
const CODEX_SCENE := "res://scenes/codex.tscn"
const SHOP_SCENE := "res://scenes/shop.tscn"
const ACHIEVEMENTS_SCENE := "res://scenes/achievements.tscn"
const WARDROBE_SCENE := "res://scenes/wardrobe.tscn"
const DAILY_SCENE := "res://scenes/daily_challenge.tscn"
const CHEST_SCENE := "res://scenes/daily_chest.tscn"
const SETTINGS_SCENE := "res://scenes/settings.tscn"
const MENU_SCREENS: PackedStringArray = ["lang", "chon_chuong", "mat_trong", "lo_duc", "thu_tich", "cua_hang", "tranh", "thanh_tuu",
	"trang_phuc", "thu_thach", "ruong", "cai_dat"]
## Màn meta có nút quay lại về Làng (Back Android → Làng).
const BACK_TO_VILLAGE: PackedStringArray = ["chon_chuong", "mat_trong", "lo_duc", "cua_hang", "thanh_tuu", "trang_phuc", "thu_thach",
	"ruong", "cai_dat"]
const FADE_S := 0.2                 # chuyển màn: mờ đen 0,2 s (05 §2) — chỉ là hình, không giữ kịch bản
const BASE_SIZE := Vector2i(270, 480)
const TEST_FLAGS: PackedStringArray = ["seed", "kich-ban", "anh", "tu-dong", "do-hieu-nang", "bat-tu", "kiem-chu", "ho-so",
	"canh", "phong", "ky-nang", "than-khi", "chuong", "long-khi", "vo-so", "thu-thach", "luyen-trum", "ngay"]
const TEST_SAVE_DIR := "user://kiem_thu/"
const TEST_SAMPLE_DIR := "user://kiem_thu_ho_so/"   # lần chạy có --ho-so (xóa sạch đầu mỗi lần chạy)
const MAC_WINDOW_MSG := "LỖI: CẤM chạy game có cửa sổ trên Mac (luật chủ dự án 19/10). Trên Mac chỉ chạy --headless " \
	+ "(run_tests, phat_lai, mo_phong, bot). Muốn xem / chơi / chụp / quay: tools/pixel3.sh (bao-cao/choi-thu/PIXEL3.md)."

var args: Dictionary = {}
# Kiểu cơ sở (Node / CanvasLayer / RefCounted), KHÔNG ghi tên lớp của phần lượt (RunController, WorldView, Hud, RunOverlay, ScriptInput, …):
# ghi tên lớp là Godot biên dịch cả cây phụ thuộc (lõi World, view, HUD, bot — ~42 nghìn dòng) lúc nạp main.gd → khởi động lạnh 3,5 s
# trên Pixel 3 (07 §10: ≤ 3 s tới Làng; bao-cao/2026-10-29-hieu-nang-story007.md vòng 2). Lớp của phần lượt / màn meta nạp khi cần
# qua `lop()`; Làng hiện thì `_preload_run()` biên dịch run.tscn ở luồng nền.
var run: Node                      # RunController (scenes/run.tscn)
var world_view: Node2D             # WorldView
var hud: CanvasLayer               # Hud
var overlay: CanvasLayer           # RunOverlay
var script_input: RefCounted       # ScriptInput
var perf: Node                     # PerfProbe
var showcase: Node                 # Showcase
var _screen: String = ""            # "phong" (lượt) | "kiem_chu" | "lang" | "chon_chuong"
var _font_check: Control
var _quitting: bool = false
var _script_errors: PackedStringArray = PackedStringArray()
var _safe_top: float = 0.0
var _idle_acc: float = 0.0
var village: Village
var chapter_select: Control        # ChapterSelect (màn meta: kiểu Control, xem `run` ở trên)
var drum_tree: Control             # DrumTree
var forge: Control                 # Forge
var codex: Control                 # Codex
var shop: Control                  # Shop
var story_viewer: Control          # StoryViewer
var achievements: Control          # Achievements
var wardrobe: Control              # Wardrobe
var daily: Control                 # DailyChallenge
var chest: Control                 # DailyChest
var settings: Control              # Settings
var _ending_music: bool = false     # nhạc kết (nh_ket) đã bật trong chuỗi tranh này
var _choice: Dictionary = {"chuong": 5, "do_kho": "thuong", "vu_khi": "lao_dong"}   # lựa chọn ở Chọn chương (giữ khi về Làng); fork Gióng: chương duy nhất là 5
var _menu_acc: float = 0.0          # đồng hồ kịch bản ở màn ngoài lượt (giây × tốc)
var _fade: ColorRect
## Lượt kế bắt đầu ở phòng 0 hướng dẫn (05 §7.1): chỉ đặt ở đường mở app lần đầu (`_boot_player`), `_make_header` dùng rồi xóa.
var _tutorial_next: bool = false
var _run_preloading: bool = false   # run.tscn đang nạp ở luồng nền (`_preload_run`)


## true = phải thoát ngay: macOS + có cửa sổ (không phải --headless). Agent cứ chạy `GODOT --path .` / `--always-on-top` /
## `--write-movie` / nút Play của editor là cửa sổ bật lên trước mặt chủ dự án — game tự đóng lại (mã 4) thay vì chạy.
## `LLQ_CHO_CUA_SO_MAC=1` chỉ dành cho chủ dự án tự mở trên máy mình; agent KHÔNG được đặt biến này.
static func cam_cua_so_mac(os_name: String, display_server: String, cho_phep: String) -> bool:
	return os_name == "macOS" and display_server != "headless" and cho_phep != "1"


static var _lop_duong: Dictionary = {}   # tên lớp (class_name) → đường dẫn script


## Script của lớp `ten` (class_name), nạp lần đầu cần — main.gd không ghi thẳng tên lớp của phần lượt / bot / màn meta (xem `run`).
## Trả Variant để đọc hằng / gọi hàm tĩnh / `.new()` động: `lop("World").STEPS_PER_SECOND`, `lop("RunState").new()`.
static func lop(ten: String) -> Variant:
	if _lop_duong.is_empty():
		for c: Dictionary in ProjectSettings.get_global_class_list():
			_lop_duong[str(c["class"])] = str(c["path"])
	if not _lop_duong.has(ten):
		push_error("main.gd lop(): không có lớp " + ten)
		return null
	return load(str(_lop_duong[ten]))


## Lớp `ten` đã nạp chưa (không nạp) — dọn bộ đệm tĩnh lúc thoát chỉ khi phần lượt đã chạy.
static func lop_da_nap(ten: String) -> bool:
	if _lop_duong.is_empty():
		lop("RulesData")
	return _lop_duong.has(ten) and ResourceLoader.has_cached(str(_lop_duong[ten]))


## World.STEPS_PER_SECOND (đồng hồ kịch bản) — qua `lop` như mọi lớp của phần lượt.
static func _steps_per_second() -> int:
	return int(lop("World").STEPS_PER_SECOND)


func _ready() -> void:
	# LUẬT CHỦ DỰ ÁN 19/10: không chạy game có cửa sổ trên Mac (chỉ --headless; xem/chơi thì dùng Pixel 3, tools/pixel3.sh).
	if cam_cua_so_mac(OS.get_name(), DisplayServer.get_name(), OS.get_environment("LLQ_CHO_CUA_SO_MAC")):
		printerr(MAC_WINDOW_MSG)
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		set_process_unhandled_key_input(false)
		set_physics_process(false)
		get_tree().quit(4)
		return
	get_tree().quit_on_go_back = false
	# Đóng cửa sổ cũng đi qua _quit (nhả âm thanh, chờ 0,1 s) — không thì rò AudioStreamPlaybackWAV khi thoát.
	get_tree().auto_accept_quit = false
	var co_gop := CoThu.gop(OS.get_cmdline_user_args())   # + user://co_thu.txt ở bản debug trên điện thoại (src/co_thu.gd)
	TinhNangBeta.nap_co(co_gop)   # --beta / --beta=0 / --chuong=4 (docs/10 §11)
	args = parse_args(co_gop)
	Lich.ngay_gia = str(args.get("ngay", args.get("thu-thach", "")))
	if _is_test_run():
		prepare_save_dir(args, save_dir_for(args))   # trước mọi lần đọc Profile
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiKit.theme()
	_load_translations(str(args.get("ngon-ngu", "")))
	_apply_pixel_scale()
	get_window().size_changed.connect(_apply_pixel_scale)
	if args.has("moi"):
		SaveIO.clear_run()
		Profile.reset()
	if args.has("ho-so") and not Profile.load_sample(str(args["ho-so"])):
		var msg := "LỖI: không đọc được hồ sơ mẫu --ho-so=%s" % str(args["ho-so"])
		printerr(msg)
		_script_errors.append(msg)
	elif args.has("ho-so"):
		_load_translations(str(args.get("ngon-ngu", "")))   # ngôn ngữ của hồ sơ mẫu (lần nạp trên đọc hồ sơ trống → ngôn ngữ máy)
	# Chỉ khi có cờ id (RulesData.get_default() đọc mọi JSON luật — không làm ở đường khởi động thường).
	for bad in bad_debug_ids(args, RulesData.get_default()) if args.has("ky-nang") or args.has("than-khi") else PackedStringArray():
		var msg := "LỖI: id lạ (không có trong dữ liệu, lượt bỏ qua) %s" % bad
		printerr(msg)
		_script_errors.append(msg)
	_apply_audio_settings()
	_safe_top = _read_safe_top()
	if args.has("kiem-chu"):
		_show_font_check()
	elif args.has("lang"):
		_show_village()
	elif args.has("tiep-tuc"):
		_start_run(true)
	elif args.has("thu-thach"):
		_start_run(false, {"thu_thach": Lich.hom_nay(), "vu_khi": str(args.get("vu-khi", "lao_dong"))})
	elif args.has("luyen-trum"):
		_start_run(false, {"luyen_trum": str(args["luyen-trum"]), "vu_khi": str(args.get("vu-khi", "lao_dong"))})
	elif args.has("menu") or not _is_test_run():
		_boot_player()
	else:
		_start_run(false)
	if args.has("anh"):
		_screenshot_then_quit(str(args["anh"]), float(str(args.get("cho", "1.5"))))


static func parse_args(raw: PackedStringArray) -> Dictionary:
	var out := {}
	for a in raw:
		var s: String = a.trim_prefix("--")
		var i := s.find("=")
		if i >= 0:
			out[s.substr(0, i)] = s.substr(i + 1)
		else:
			out[s] = ""
	return out


## Thư mục lưu cho bộ cờ `a`: không cờ kiểm thử → "user://" (hồ sơ thật); có → TEST_SAVE_DIR; có `--ho-so` → TEST_SAMPLE_DIR riêng,
## để hồ sơ mẫu (và mọi thứ lần chạy đó lưu) không dính sang lần chạy kiểm thử sau (bẫy 28/10: --ho-so ghi đè user://kiem_thu/ho_so.json,
## lần chạy sau không --moi đọc phải mẫu).
static func save_dir_for(a: Dictionary) -> String:
	if a.has("ho-so"):
		return TEST_SAMPLE_DIR
	for f in TEST_FLAGS:
		if a.has(f):
			return TEST_SAVE_DIR
	return "user://"


## Id lạ trong `--ky-nang` / `--than-khi` (07 §9.5): "--ky-nang: <id>" mỗi id không có trong ky_nang.json / song_ky.json / than_khi.json.
## World._apply_debug_start bỏ qua id lạ không báo — lỗi 29/10: ô cờ `--ky-nang=<như trum_moc_tinh>` chép từ docs/TESTING.md làm
## ket_thuc.txt vào trận Mộc Tinh tay trắng, trùm mất 3,5 máu/s thay 22 và kẹt pha 1 mà không dòng nào chỉ ra cờ sai. _ready in LỖI, mã thoát 1.
static func bad_debug_ids(a: Dictionary, rules: RulesData) -> PackedStringArray:
	var out := PackedStringArray()
	for id: String in lop("World")._id_list(str(a.get("ky-nang", ""))):
		if not (rules.skills.has(id) or rules.twins.has(id)):
			out.append("--ky-nang: %s" % id)
	for id: String in lop("World")._id_list(str(a.get("than-khi", ""))):
		if not rules.relics.has(id):
			out.append("--than-khi: %s" % id)
	return out


## Lượt có ghi lưu / hồ sơ không: lượt MỚI của bot (`--tu-dong`), ảnh chụp (`--anh`), đo hiệu năng → không lưu. Lượt dở NẠP LẠI từ
## đĩa (`resuming`: Làng › Tiếp tục / Bỏ lượt, `mo_lai`) thuộc hồ sơ của thư mục lưu nên luôn lưu — không thì bỏ / thua / thắng xong
## RunController không xóa `luot_choi.txt` và Làng kẹt thẻ "Tiếp tục" (chơi thử story 005, người A lỗi 3).
static func run_saves(a: Dictionary, resuming: bool) -> bool:
	if resuming:
		return true
	return not (a.has("tu-dong") or a.has("anh") or a.has("do-hieu-nang"))


## Chuyển SaveIO sang `dir` trước mọi lần đọc Profile. Lần chạy có `--ho-so`: xóa sạch các file trong `dir` (mỗi lần chạy bắt đầu từ
## đúng hồ sơ mẫu, không lượt dở của lần trước). Không bao giờ xóa "user://".
static func prepare_save_dir(a: Dictionary, dir: String) -> void:
	SaveIO.base_dir = dir
	Profile.unload()
	if a.has("ho-so") and dir != "user://" and DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))


func _is_test_run() -> bool:
	for f in TEST_FLAGS:
		if args.has(f):
			return true
	return false


## Ngôn ngữ (bản dịch `localization/chuoi.csv` → chuoi.<ngôn ngữ>.translation, nạp qua project.godot › internationalization).
func _load_translations(lang: String) -> void:
	var l := lang if lang != "" else str(Profile.setting("ngon_ngu", Profile.default_language()))
	if lang == "" and _is_test_run() and not args.has("ho-so"):
		# Lần chạy kiểm thử không phụ thuộc ngôn ngữ máy (kịch bản bấm nút theo chữ tiếng Việt): mặc định vi, đổi bằng --ngon-ngu.
		l = "vi"
	TranslationServer.set_locale(l)


## Phóng LẺ dùng hết màn (06 §0.3, giao-viec A → F.1): s = min(rộng/270, cao/480) không làm tròn, vùng logic = màn / s (≥ 270 × 480;
## máy dài hơn thì thêm chiều cao, máy tính bảng thêm chiều rộng — aspect expand). Canvas vẽ ở độ phân giải máy: texture HD ×4 sắc nét.
func _apply_pixel_scale() -> void:
	var win := get_window()
	var screen := win.size
	if screen.x <= 0 or screen.y <= 0:
		return
	var s := minf(float(screen.x) / BASE_SIZE.x, float(screen.y) / BASE_SIZE.y)
	s = maxf(s, 0.01)
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	win.content_scale_size = Vector2i(roundi(screen.x / s), roundi(screen.y / s))


## Đệm vùng an toàn trên (px logic) — chỉ trên điện thoại (trên Mac vùng an toàn là của màn chứ không phải cửa sổ).
func _read_safe_top() -> float:
	if args.has("dem-an-toan"):
		return maxf(0.0, float(str(args["dem-an-toan"])))
	if not OS.has_feature("mobile"):
		return 0.0
	var safe := DisplayServer.get_display_safe_area()
	var win := get_window()
	var scale_y := float(win.size.y) / maxf(1.0, get_viewport_rect().size.y)
	return ceilf(float(safe.position.y) / maxf(1.0, scale_y))


func _audio() -> Node:
	return get_node_or_null("/root/AmThanh")


func _apply_audio_settings() -> void:
	var a := _audio()
	if a == null:
		return
	a.call("set_music_volume", float(Profile.setting("nhac", 0.7)))
	a.call("set_sfx_volume", float(Profile.setting("hieu_ung", 0.9)))


# =====================================================================================================
# Lượt chơi
# =====================================================================================================

func _make_header(choice: Dictionary = {}) -> Dictionary:
	var st: RefCounted = lop("RunState").new()
	if args.has("seed"):
		st.seed_value = int(str(args["seed"]))
	else:
		var r := RandomNumberGenerator.new()
		r.randomize()
		st.seed_value = r.randi()
	# Luyện trùm (02 §9): tiêu đề riêng — vào thẳng phòng trùm, build theo seed, không thưởng (LuyenTrum, RunOverlay).
	if choice.has("luyen_trum"):
		_tutorial_next = false
		var w := str(choice.get("vu_khi", "lao_dong"))
		if Unlocks.weapon_level(Profile.data(), w) <= 0:
			w = "lao_dong"
		return lop("LuyenTrum").make_header(Profile.run_profile(), str(choice["luyen_trum"]), st.seed_value, w,
			bool(Profile.setting("hoa_rong_tu_dong", false)))
	# Chọn chương (choice) thắng cờ dòng lệnh; không qua Chọn chương thì theo cờ như cũ.
	st.difficulty = str(choice.get("do_kho", args.get("do-kho", "thuong")))
	st.weapon_id = str(choice.get("vu_khi", args.get("vu-khi", "lao_dong")))
	st.profile = Profile.run_profile()
	# Lượt đầu tiên đời người chơi (02 §8 bảng độ khó, §7.1): quái −20% máu/sát thương, phòng 2 có thẻ Quý. Lượt kiểm thử chỉ bật khi có
	# cờ --luot-dau (giữ kịch bản/ảnh cũ tất định với hồ sơ trống); bot mô phỏng không bật (02 §13 "không tính giảm lượt đầu").
	var first_run := int(Profile.data().get("so_luot", 0)) == 0 and (args.has("luot-dau") or not _is_test_run() or _tutorial_next)
	st.rule_settings = {"hoa_rong_tu_dong": bool(Profile.setting("hoa_rong_tu_dong", false)), "luot_dau_tien": first_run}
	# Phòng 0 hướng dẫn (05 §7.1): chỉ lượt mở từ đường "lần đầu" của `_boot_player` (cả kịch bản `--moi --menu`); cờ kiểm thử khác,
	# bot, mô phỏng không bao giờ có phòng 0 (tiêu đề không có khóa → lượt như cũ).
	if _tutorial_next:
		st.rule_settings["huong_dan"] = true
		_tutorial_next = false
	# Hết lát cắt M1 trong LÕI (A, chơi thử lượt 3 C2): hạ Thuồng Luồng ở phòng 10 là hết lượt `het_lat_cat` — không dựng phòng 11, không
	# hồi máu trùm phụ / mời thẻ. 0 = chơi tiếp tới 20 (không ghi khóa → tiêu đề như cũ).
	var slice_end := _slice_end()
	if slice_end > 0:
		st.rule_settings["het_sau"] = slice_end
	# --do-hieu-nang: cảnh đo phải sống suốt (chết → World chờ hồi sinh, đạn đứng im → số đo lạc quan).
	var dbg := {}
	if args.has("bat-tu") or args.has("do-hieu-nang"):
		dbg["bat_tu"] = true
	# Cờ 07 §9.5 → go_loi (API.md §6): vào thẳng phòng N, kỹ năng / Thần khí / Long Khí sẵn.
	if args.has("phong"):
		dbg["phong_dau"] = int(str(args["phong"]))
	if args.has("ky-nang"):
		dbg["ky_nang"] = str(args["ky-nang"])
	if args.has("than-khi"):
		dbg["than_khi"] = str(args["than-khi"])
	if args.has("long-khi"):
		dbg["long_khi"] = float(str(args["long-khi"]))
	if args.has("vo-so"):
		dbg["vo_so"] = int(str(args["vo-so"]))
	if choice.has("chuong") and not choice.has("thu_thach"):
		st.chapter = int(choice["chuong"])
	elif args.has("chuong") and not choice.has("thu_thach"):
		st.chapter = int(str(args["chuong"]))
	if args.has("canh"):
		dbg.merge(lop("Showcase").header_debug(str(args["canh"])), true)
	# Thử thách ngày (02 §9): seed = ngày, chương / luật / vũ khí theo ngày (ThuThach), `thu_thach` trong tiêu đề → lõi bỏ bảng Hồi sinh?;
	# Phúc trời: kỹ năng Quý khởi đầu qua go_loi.ky_nang (cùng đường cờ --ky-nang).
	if choice.has("thu_thach"):
		var tt: Dictionary = lop("ThuThach").header_patch(Profile.data(), str(choice["thu_thach"]), str(choice.get("vu_khi", "lao_dong")))
		st.seed_value = int(tt["seed"])
		st.challenge = str(tt["thu_thach"])
		st.chapter = int(tt["chuong"])
		st.difficulty = "thuong"
		st.weapon_id = str(tt["vu_khi"])
		st.rule_settings["thu_thach"] = tt["thu_thach_luat"]
		st.rule_settings["luot_dau_tien"] = false
		if tt.has("ky_nang"):
			var ks := PackedStringArray(tt["ky_nang"])
			if dbg.has("ky_nang"):
				ks.insert(0, str(dbg["ky_nang"]))
			dbg["ky_nang"] = ",".join(ks)
	st.debug = dbg
	# --the-tu-dong[=mức] kèm --phong=N: N−2 lần chọn thẻ tự động (bộ chọn của bot, World nháp cùng tiêu đề → tất định theo seed) nối sau
	# --ky-nang vào go_loi.ky_nang. Không có --phong thì bỏ qua; không có cờ thì --phong vẫn vào tay trắng như cũ (kịch bản, bản phát lại).
	if args.has("the-tu-dong"):
		if dbg.has("phong_dau"):
			var so_lan := maxi(0, int(dbg["phong_dau"]) - 2)
			var lv := str(args["the-tu-dong"]) if str(args["the-tu-dong"]) != "" else str(args.get("tu-dong", ""))
			var picks: PackedStringArray = lop("BotBrain").auto_picks(st.to_header(), so_lan, lv)
			var ds := PackedStringArray([str(dbg["ky_nang"])]) if dbg.has("ky_nang") else PackedStringArray()
			ds.append_array(picks)
			dbg["ky_nang"] = ",".join(ds)
			st.debug = dbg
			print("the-tu-dong: %d/%d lần chọn trước phòng %d (seed %d): %s" % [picks.size(), so_lan, int(dbg["phong_dau"]),
				st.seed_value, ",".join(picks)])
		else:
			print("the-tu-dong: bỏ qua — chỉ dùng kèm --phong=N")
	return st.call("to_header")


func _start_run(allow_resume: bool, choice: Dictionary = {}) -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "phong"
	var scene: PackedScene
	if _run_preloading:
		_run_preloading = false
		scene = ResourceLoader.load_threaded_get(RUN_SCENE) as PackedScene   # chờ nếu luồng nền chưa xong
	if scene == null:
		scene = load(RUN_SCENE) as PackedScene
	run = scene.instantiate()
	add_child(run)
	world_view = run.get_node("WorldView") as Node2D
	hud = run.get_node("HUD") as CanvasLayer
	overlay = run.get_node("Overlay") as CanvasLayer
	world_view.safe_top = _safe_top
	world_view.show_numbers = bool(Profile.setting("hien_so", true))
	# Giảm chuyển động (Cài đặt, story 007): rung màn tắt hẳn trong trận.
	world_view.juice.shake_scale = 0.0 if Profile.reduced_motion() else float(Profile.setting("rung_man", 1.0))
	world_view.juice.vibrate_enabled = bool(Profile.setting("rung", true))
	world_view.paper_enabled = bool(Profile.setting("giay", true)) and str(args.get("giay", "1")) != "0"
	hud.safe_top = _safe_top
	overlay.safe_top = _safe_top
	# Trang phục (04 §6, story 007): bảng màu của trang phục đang mặc. Móc cho luồng hình — WorldView có `costume_material` (gắn lên
	# người chơi + rồng) thì nhận; chưa có thì bỏ qua (lượt vẫn chạy, chỉ chưa đổi màu trong trận).
	if "costume_material" in world_view:
		world_view.set("costume_material", TrangPhuc.material(TrangPhuc.equipped(Profile.data())))
	run.touch.joystick.set_radius(float(Profile.setting("ban_kinh_can", 28)))
	wire_touch(run, hud, _safe_top)
	hud.joystick_view.hidden_by_setting = bool(Profile.setting("an_can", false))
	hud.pause_pressed.connect(overlay.open_pause)
	overlay.restart_requested.connect(func() -> void: _start_run(false))
	overlay.village_requested.connect(_on_results_village)
	overlay.slice_end_room = _slice_end()
	hud.room_total = overlay.slice_end_room   # chơi thử N4: bản M1 hết ở phòng 10 → "Phòng x/10", không "x/20"
	run.speed = maxf(0.1, float(str(args.get("toc", "1"))))
	if _is_test_run():
		run.record_to_disk = args.has("kich-ban")
	var resuming := allow_resume and SaveIO.has_run()
	run.save_enabled = run_saves(args, resuming) and not choice.has("luyen_trum")   # Luyện trùm không lưu lượt, không ghi hồ sơ (02 §9)
	if resuming:
		run.resume(SaveIO.load_run())
	else:
		run.start_new(_make_header(choice))
	# Luyện trùm: lát cắt của overlay/HUD phải theo đúng tiêu đề lượt (trùm chính không có `het_sau` → 0; trùm phụ `het_sau` =
	# phòng trùm phụ), không lấy mặc định M1 = 10 của `_slice_end()` — nếu không, ROOM_STARTED phòng 20 vượt 10 khiến overlay tưởng
	# hết lát cắt và bỏ lượt ngay ở 0:00 (lỗi Luyện trùm Hồ Tinh 24/11).
	if run.world != null and lop("LuyenTrum").is_practice(run.world.state.rule_settings):
		overlay.slice_end_room = run.world.state.slice_end_room()
		hud.room_total = overlay.slice_end_room
	if args.has("do-hieu-nang"):
		perf = lop("PerfProbe").new()
		perf.rc = run
		perf.frames_to_measure = int(str(args.get("khung", "600")))
		if args.has("an"):
			perf.hide_layers = str(args["an"]).split(",", false)
		perf.dragon = args.has("rong")
		add_child(perf)
		perf.setup_scene()
		perf.finished.connect(func(ok: bool) -> void:
			if not args.has("anh"):
				_quit(0 if ok else 1))
	elif args.has("canh"):
		showcase = lop("Showcase").new()
		showcase.rc = run
		showcase.overlay = overlay
		showcase.hud = hud
		showcase.scene_name = str(args["canh"])
		add_child(showcase)
		showcase.setup_scene()
	elif args.has("kich-ban"):
		if script_input == null:
			_attach_script(str(args["kich-ban"]))
		else:
			# Lượt mới giữa kịch bản (VÀO ở Chọn chương, Tiếp tục ở Làng, restart_requested): kịch bản đi tiếp trên lượt mới.
			script_input.release()
			run.override_source = script_input
	elif args.has("tu-dong"):
		run.override_source = _make_bot(str(args["tu-dong"]))
		if Engine.get_write_movie_path() != "" or args.has("thoat-sau-ket-qua"):
			# Bot + quay khung (--write-movie): Kết quả hiện 3 s rồi thoát — không để Movie Maker ghi mãi (chơi thử 19/10: 6 GB).
			run.run_finished.connect(func(_r: String, _rec: Dictionary) -> void: _quit_after_results(), CONNECT_ONE_SHOT)


## Vùng nhận chạm của lượt (02 §2.1): bỏ dải HUD (40 px + đệm an toàn) và ô nút ≡. Ô nút luôn ở `excluded_rects[0]`;
## gọi lại mỗi khung (sync_touch) vì nút dời khi cửa sổ đổi cỡ. ScriptInput chép bộ lọc này qua RunController.
static func wire_touch(rc: Node, p_hud: CanvasLayer, safe_top: float) -> void:
	rc.touch.set_safe_top(safe_top)
	rc.touch.excluded_rects.clear()
	rc.touch.excluded_rects.append(p_hud.pause_rect())


static func sync_touch(rc: Node, p_hud: CanvasLayer) -> void:
	if rc.touch.excluded_rects.is_empty():
		rc.touch.excluded_rects.append(p_hud.pause_rect())
	else:
		rc.touch.excluded_rects[0] = p_hud.pause_rect()


func _clear_run_scene() -> void:
	if run != null:
		remove_child(run)
		run.queue_free()
		run = null
	# Lớp con của lượt đi theo run (Làng / Chọn chương không còn HUD, lớp phủ): bỏ tham chiếu để `overlay != null` không trỏ vào nút đã giải phóng.
	world_view = null
	hud = null
	overlay = null
	if perf != null:
		perf.queue_free()
		perf = null
	if showcase != null:
		showcase.queue_free()
		showcase = null


## Phòng hết lát cắt (`--het-sau`): có cờ thì theo cờ; lần chạy kiểm thử 10 (M1, giữ kịch bản / bản phát lại cũ); người chơi 0 = đủ 20 phòng.
func _slice_end() -> int:
	return slice_end_for(args, _is_test_run())


static func slice_end_for(a: Dictionary, test_run: bool) -> int:
	if a.has("het-sau"):
		return int(str(a["het-sau"]))
	return int(lop("RunOverlay").SLICE_END_DEFAULT) if test_run else 0


func _make_bot(level: String) -> RefCounted:   # InputSource
	var lv := level if level != "" else "trung_binh"
	var path := "res://src/input/bot_input.gd"
	if ResourceLoader.exists(path):
		var scr := load(path) as GDScript
		if scr != null and scr.can_instantiate():
			# BotInput.for_world(world, mức) của luồng C — gọi động để main.gd chạy được cả khi chưa có bot.
			var has_factory := false
			for m: Dictionary in scr.get_script_method_list():
				has_factory = has_factory or str(m["name"]) == "for_world"
			var bot: Variant = scr.call("for_world", run.world, lv) if has_factory else scr.new()
			if bot is Object and is_instance_of(bot, lop("InputSource")):
				return bot as RefCounted
	return lop("DemoPilot").new()


func _attach_script(path: String) -> void:
	script_input = lop("ScriptInput").from_file(path, RulesData.get_default().player.get("can_dieu_khien", {}))
	script_input.handle_decisions = true
	script_input.host_command.connect(_on_host_command)
	script_input.gui_touch.connect(_on_script_gui_touch)
	if run != null:
		run.override_source = script_input


## `cham` / `cham_dup` của kịch bản lúc bảng Hồi sinh? đang mở (ScriptInput.gui_touch): chuột trái thật qua Viewport (px logic — như chuột
## giả Godot phát từ chạm trên điện thoại) → `_input` của lớp phủ (TapGuard) rồi nút bảng, đúng đường của ngón thật.
func _on_script_gui_touch(down: bool, pos: Vector2, target: String) -> void:
	if target != "":
		var b := find_button(target)
		if b == null:
			_script_error("LỖI kịch bản: cham @%s — không thấy nút" % target)
			return
		pos = b.get_global_rect().get_center()
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = down
	mb.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	mb.position = pos
	mb.global_position = pos
	get_viewport().push_input(mb, true)


func _process(delta: float) -> void:
	if _quitting:
		return
	if run == null and script_input != null and _screen in MENU_SCREENS:
		# Kịch bản ở Làng / Chọn chương: không có World — đồng hồ bước riêng theo thời gian thật × tốc (`cho GIAY`), lệnh giao diện.
		_menu_acc += delta * maxf(0.1, float(str(args.get("toc", "1"))))
		script_input.update_menu(floori(_menu_acc * _steps_per_second()))
		if script_input.is_finished():
			_finish_script()
		return
	if run == null or run.world == null:
		return
	# Ô nút ≡ có thể dời khi cửa sổ đổi cỡ: cập nhật tại chỗ (ScriptInput dùng chung mảng qua copy_filter_from).
	if hud != null:
		sync_touch(run, hud)
	if script_input != null:
		var idle: bool = run.paused or run.world.is_over() or run.world.is_awaiting()
		if idle:
			_idle_wait(delta)
		# RunController chỉ gọi kịch bản khi World chạy / chờ quyết định; lúc tạm dừng hoặc hết lượt main.gd tự đẩy.
		if run.paused or run.world.is_over():
			script_input.update(run.world)
		if script_input.is_finished():
			_finish_script()


## `cho GIAY` của ScriptInput đếm theo bước mô phỏng; khi World không tiến bước (đang chọn thẻ, tạm dừng, hết lượt) thì lệnh
## `cho` sẽ chờ mãi. Có giao diện thì cho `cho` trôi theo thời gian thật × tốc (để chụp màn chọn thẻ sau khi thẻ lật xong).
func _idle_wait(delta: float) -> void:
	if script_input.waiting_steps(run.world) <= 0:
		_idle_acc = 0.0
		return
	_idle_acc += delta * run.speed
	var n := floori(_idle_acc * _steps_per_second())
	if n > 0:
		_idle_acc -= float(n) / _steps_per_second()
		script_input.idle_advance(run.world, n)


func _finish_script() -> void:
	if _quitting:
		return
	for l: String in script_input.log_lines:
		print(l)
	_script_errors.append_array(script_input.errors)
	_quit(1 if not _script_errors.is_empty() else 0)


## Lệnh kịch bản cần giao diện (ScriptInput.host_command): anh, nut, kiem, thoat, chon.
func _on_host_command(cmd: String, a: PackedStringArray, line: int) -> void:
	match cmd:
		"anh":
			# Giữ kịch bản tới khi ảnh chụp xong (ảnh là khung vẽ cuối khung này) — lệnh sau `anh` không lọt vào ảnh.
			script_input.hold()
			await _capture(a[0] if a.size() > 0 else "kich_ban_dong_%d.png" % line)
			if script_input != null:
				script_input.release()
		"nut":
			var text := a[0] if a.size() > 0 else ""
			var b := find_button(text)
			if b == null:
				_script_error("LỖI kịch bản dòng %d: không thấy nút '%s'" % [line, text])
			elif story_viewer != null and story_viewer.press(b):
				pass
			elif overlay != null and (overlay.card_pick.card_index(b) >= 0 or overlay.shrine_pick.card_index(b) >= 0):
				await _press_card(b, text, line)
			elif overlay != null and overlay.market_pick.button_index(b) >= 0:
				await _press_market(b, text, line)
			elif overlay != null and b == overlay.card_pick.reroll_button():
				await _press_reroll(b, text, line)
			else:
				b.pressed.emit()
				await _wait_monetization()
		"kiem":
			var muc := a[0] if a.size() > 0 else ""
			print("KIỂM dòng %d: %s = %s" % [line, muc, check_value(muc)])
		"chon":
			var idx := int(a[0]) - 1 if a.size() > 0 else 0
			var ok := false
			if overlay != null and overlay.shrine_pick.visible:
				ok = overlay.shrine_pick.choose_value(overlay.shrine_pick.value_at(idx), true)
			elif overlay != null and overlay.market_pick.visible:
				ok = overlay.market_pick.choose_value(overlay.market_pick.value_at(idx), true)
			elif overlay != null:
				ok = overlay.card_pick.choose(idx, true)
			if not ok:
				_script_errors.append("LỖI kịch bản dòng %d: chon khi không có màn chọn thẻ / Miếu" % line)
		"thoat":
			_finish_script()
		"vuot":
			script_input.hold()
			await _gui_swipe(a, line)
			if script_input != null:
				script_input.release()
		"mo_lai":
			# Đang ở giữa `run.advance()` của lượt cũ: giữ kịch bản, dựng lại ở khung sau (call_deferred) rồi đi tiếp.
			script_input.hold()
			_reopen_app.call_deferred(line)


## Lệnh kịch bản `vuot X1 Y1 X2 Y2 [GIAY]` (ScriptInput): kéo chuột trái thật qua Viewport (px logic — như chuột giả Godot phát từ ngón trên
## điện thoại) trong GIAY giây thật, nhả, rồi chờ danh sách cuộn của màn đứng yên (quán tính ScrollContainer; tối đa 4 s).
func _gui_swipe(a: PackedStringArray, line: int) -> void:
	if a.size() < 4:
		_script_error("LỖI kịch bản dòng %d: vuot cần X1 Y1 X2 Y2 [GIAY]" % line)
		return
	var p0 := Vector2(a[0].to_float(), a[1].to_float())
	var p1 := Vector2(a[2].to_float(), a[3].to_float())
	var secs := a[4].to_float() if a.size() > 4 else 0.4
	var n := maxi(4, roundi(secs * 60.0))
	var prev := p0
	_on_script_gui_touch(true, p0, "")
	for k in range(1, n + 1):
		await get_tree().create_timer(secs / float(n), true, false, true).timeout
		var p := p0.lerp(p1, float(k) / float(n))
		var mm := InputEventMouseMotion.new()
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		mm.position = p
		mm.global_position = p
		mm.relative = p - prev
		get_viewport().push_input(mm, true)
		prev = p
	_on_script_gui_touch(false, p1, "")
	var sc := _active_scroll()
	if sc == null:
		return
	var last := -1
	var still_since := Time.get_ticks_msec()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		await get_tree().process_frame
		if not is_instance_valid(sc):
			return
		if sc.scroll_vertical != last:
			last = sc.scroll_vertical
			still_since = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - still_since >= 300:
			return


## Danh sách cuộn của màn meta đang mở (Cài đặt, Thành tựu, Trang phục, Thử thách ngày, Thư Tịch) — null nếu không có.
func _active_scroll() -> ScrollContainer:
	for n: Control in [settings, achievements, wardrobe, daily, codex]:
		if n != null and is_instance_valid(n) and n.is_visible_in_tree():
			var found := n.find_children("*", "ScrollContainer", true, false)
			for f: Node in found:
				if (f as Control).is_visible_in_tree():
					return f as ScrollContainer
	return null


## `kiem cuon`: "dau" | "giua" | "cuoi" + ",day=<tên nút thấp nhất nằm trọn trong khung cuộn>" (Cài đặt cuộn tới đáy: day=NutChinhSach).
func scroll_text() -> String:
	var sc := _active_scroll()
	if sc == null:
		return "-"
	var bar := sc.get_v_scroll_bar()
	var room := maxf(0.0, bar.max_value - bar.page)
	var pos := "dau" if sc.scroll_vertical <= 0 else ("cuoi" if float(sc.scroll_vertical) >= room - 1.0 else "giua")
	var view := sc.get_global_rect()
	var low := ""
	var low_y := -INF
	for n: Node in sc.find_children("*", "Button", true, false):
		var b := n as Button
		if b == null or not b.is_visible_in_tree():
			continue
		var r := b.get_global_rect()
		if view.encloses(r) and r.position.y > low_y:
			low_y = r.position.y
			low = str(b.name)
	return "%s,day=%s" % [pos, low if low != "" else "-"]


## Lệnh kịch bản `mo_lai`: giả lập tắt app (bị giết — không ghi gì thêm) rồi mở lại. Bỏ lượt đang chạy, bỏ hồ sơ trong bộ nhớ (đọc lại từ
## đĩa), rồi `_start_run(true)` — đường người chơi mở app: có lượt lưu thì `resume` (đầu phòng; chờ hồi sinh thì vào thẳng bảng Hồi sinh?).
## Kiểm thử thì vẫn trong `TEST_SAVE_DIR`. Không có lượt lưu thì vào lượt mới như mở app lần đầu (và ghi một dòng log).
func _reopen_app(line: int) -> void:
	if _quitting or script_input == null:
		return
	if _screen in MENU_SCREENS:
		# Ở Làng / Chọn chương: mở lại app theo đường người chơi (lần đầu → lượt; còn lại → Làng, có lượt dở thì thẻ Tiếp tục).
		script_input.log_lines.append("dòng %d: mo_lai — mở lại ở %s" % [line, _screen])
		script_input.reset_after_reopen()
		Profile.unload()
		_boot_player()
		await get_tree().process_frame
		if script_input != null:
			script_input.release()
		return
	var had_save := SaveIO.has_run()
	script_input.log_lines.append("dòng %d: mo_lai — %s" % [line, "tiếp tục lượt đã lưu" if had_save else "KHÔNG có lượt lưu, vào lượt mới"])
	script_input.reset_after_reopen()
	Profile.unload()
	_start_run(true)
	script_input.release()


## Giá trị cho lệnh `kiem` (07 §9.4): mục giao diện ở đây, mục lõi qua ScriptInput.check_value.
func check_value(muc: String) -> String:
	match muc:
		"man_hinh":
			if _screen == "tranh" and story_viewer != null:
				return story_viewer.screen_name()   # "tranh" | "ket" (lời kết)
			if _screen != "phong":
				return _screen
			return overlay.screen_name() if overlay != null else "phong"
		"lang":
			# Tính năng đang hiện ở Làng (05 §7.2) + "tiep_tuc" nếu có lượt dở; ngoài Làng: "-".
			return ",".join(village.visible_features()) if village != null else "-"
		"thong_bao":
			var tt := ""
			for n: Control in [village, shop, achievements, wardrobe, daily, chest, settings]:
				if n != null and is_instance_valid(n) and n.has_method("toast_text"):
					tt = str(n.call("toast_text"))
					break
			return tt if tt != "" else "-"
		"thanh_tuu":
			# Thành tựu trong hồ sơ: "xong:3/25,nhan:1,cho:tt02+tt16" (ThanhTuu.summary; đọc được ở mọi màn).
			return ThanhTuu.summary(Profile.data())
		"trang_phuc":
			# "dung=tp_dong_son,co=tp_dong_son" (TrangPhuc.summary); ở màn Trang phục thêm ",xem=<id đang xem thử>".
			var tp := TrangPhuc.summary(Profile.data())
			return tp + (",xem=" + wardrobe.selected_text() if wardrobe != null else "")
		"thu_thach":
			# Thử thách hôm nay (Lich.hom_nay): "ngay=20261029,chuong=2,luat=chi_riu+khoi_dau,thang=chua|da_nhan".
			return lop("ThuThach").summary(Profile.data(), Lich.hom_nay())
		"ruong":
			# Rương hôm nay: "thu5:vo_so=150+doi_the_du_tru=1,mo=chua|co".
			return RuongNgay.summary(Profile.data(), Lich.hom_nay())
		"cai_dat":
			# Cài đặt trong hồ sơ: "nhac=0.7,hieu_ung=0.9,rung=true,…,giam_chuyen_dong=false".
			return lop("Settings").summary()
		"luyen_trum":
			# Trùm Luyện được (đã gặp): "thuong_luong,ngu_tinh" | "-".
			var lt: PackedStringArray = lop("LuyenTrum").available(Profile.data())
			return ",".join(lt) if not lt.is_empty() else "-"
		"che_do":
			# Chế độ lượt đang chạy: "thuong" | "thu_thach:<ngày>" | "luyen_trum:<trùm>" | "-" ngoài lượt.
			if run == null or run.world == null:
				return "-"
			var rs: Object = run.world.state
			if lop("LuyenTrum").is_practice(rs.rule_settings):
				return "luyen_trum:" + str(rs.rule_settings["luyen_trum"])
			return "thu_thach:%s" % str(rs.challenge) if rs.challenge != null else "thuong"
		"lua_chon":
			if chapter_select != null:
				return chapter_select.choice_text()
			return "the=%d:%s,do_kho=%s,vu_khi=%s" % [int(_choice.get("chuong", 1)), Unlocks.chapter_state(Profile.data(),
				int(_choice.get("chuong", 1))), str(_choice.get("do_kho", "thuong")), str(_choice.get("vu_khi", "lao_dong"))]
		"tien":
			var d := Profile.data()
			return "vo_so=%d,ngoc_trai=%d" % [int(d.get("vo_so", 0)), int(d.get("ngoc_trai", 0))]
		"mat_trong":
			# Ô đã khắc trong hồ sơ: "mt_mau:1,mt_cong:2"; "-" khi chưa khắc ô nào (đọc được ở mọi màn).
			return lop("MatTrong").summary(Profile.data())
		"cuon":
			return scroll_text()
		"o_chon":
			return drum_tree.selected_text() if drum_tree != null else "-"
		"vu_khi_ho_so":
			# Cấp vũ khí trong hồ sơ: "lao_dong:2,no_dong:1".
			return lop("LoDuc").summary(Profile.data())
		"vk_chon":
			return forge.selected_text() if forge != null else "-"
		"thu_tich":
			# Trang Thư Tịch đã mở / chưa xem trong hồ sơ: "6/30,moi:6" (đọc được ở mọi màn).
			return ThuTich.summary(Profile.data())
		"trang_tt":
			# Trang đang mở ở Thư Tịch: "quai_tom_binh:mo,nhan=sang_tao" | "quai_cao_lua:khoa,nhan=chua_doi_chieu"; "-" ở lưới / ngoài Thư Tịch.
			return codex.selected_text() if codex != null else "-"
		"tranh":
			# Thẻ tranh đang hiện: "t1_len_bo:1/1,nhan=tuong_truyen,hinh=co"; "-" ngoài màn Tranh truyện.
			return story_viewer.state_text() if story_viewer != null else "-"
		"tranh_da_xem":
			# Tranh đã xem trong hồ sơ (03 §1.3; "ket" = lời kết): "t1_len_bo,t2_ba_khuc" | "-" (đọc được ở mọi màn).
			return TranhTruyen.summary(Profile.data())
		"nhac":
			# Bản nhạc đang phát (AmThanh.current_music): "nh_ket" | "nh_lang" | "-".
			var am := _audio()
			var cur := str(am.call("current_music")) if am != null and am.has_method("current_music") else ""
			return cur if cur != "" else "-"
		"quyen_mua":
			# Quyền không tiêu hao trong hồ sơ (bộ đệm store, 04 §8): "llq_an_thuy_phu" | "-".
			return CuaHang.summary(Profile.data())
		"quang_cao":
			# Quảng cáo thưởng đã xem hôm nay (trần 8/ngày, 04 §7.1): "hom_nay:N".
			var mon := get_node_or_null("/root/Monetization")
			var ads: Variant = mon.get("ads") if mon != null else null
			return "hom_nay:%d" % (int((ads as Object).call("watched_today")) if ads is Object else 0)
		"kiem_tien":
			# Provider đã chọn (KiemTien.chon, 07 §14): "ads=stub store=stub" | "ads=admob store=play_billing" (+ trạng thái AdMob).
			var mon2 := get_node_or_null("/root/Monetization")
			if mon2 == null:
				return "-"
			var a2: Variant = mon2.get("ads")
			var extra := (" | " + str((a2 as Object).call("mo_ta"))) if a2 is AdMobAds else ""
			return str(mon2.call("mo_ta")) + extra
		"dai_huong_dan":
			# Dải chữ phòng 0 (05 §7.1): "<khóa dải chính>[+<khóa dòng phụ>]" — vd. "huong_dan_tha_tay+huong_dan_sau_da"; "-" khi tắt.
			if hud != null:
				hud.sync_tutorial()
			if hud == null or hud.tutorial_strip == null or hud.tutorial_strip.hint_key() == "":
				return "-"
			var sub: String = hud.tutorial_strip.sub_key()
			return hud.tutorial_strip.hint_key() + ("+" + sub if sub != "" else "")
		"dai_thong_bao":
			# Chữ trên dải thông báo trong trận (05 §3; gợi ý 05 §7.3), "-" khi không hiện.
			var bt: String = hud.banner_text() if hud != null else ""
			return bt if bt != "" else "-"
		"the_hien":
			# Màn chọn thẻ đang hiện (CardPick, cả Hành Trang): "<loại quyết định>:<id1>,<id2>,<id3>" — vd. "start_bonus:tr_toc_danh,…"; "-" khi đóng.
			var cp: Object = overlay.card_pick if overlay != null else null
			if cp == null or not cp.visible or cp.card_ids().is_empty():
				return "-"
			return "%s:%s" % [cp.kind, ",".join(cp.card_ids())]
		"goi_y":
			# Gợi ý đã hiện / đã dạy (05 §7.3), theo thứ tự: "phong_1,hoa_rong"; "-" khi chưa có.
			if hud == null:
				return "-"
			var ids: PackedStringArray = hud.seen_hints()
			return ",".join(ids) if not ids.is_empty() else "-"
	if run == null or run.world == null:
		return "?"
	return lop("ScriptInput").check_value(run.world, muc)


func _script_error(msg: String) -> void:
	printerr(msg)
	_script_errors.append(msg)


## `nut` bấm vào quảng cáo giả lập (Monetization Stub, 07 §11): giữ kịch bản tới khi hộp "[Quảng cáo giả lập]" đóng (thưởng đã trả)
## — dòng sau thấy kết quả ở mọi `--toc`. Hộp "Giả lập mua" thì không chờ (kịch bản tự `nut Đồng ý` / `nut Hủy`).
func _wait_monetization() -> void:
	var mon := get_node_or_null("/root/Monetization")
	var ads: Variant = mon.get("ads") if mon != null else null
	if not (ads is Object) or not (ads as Object).has_method("is_showing") or not bool((ads as Object).call("is_showing")):
		return
	if script_input != null:
		script_input.hold()
	while bool((ads as Object).call("is_showing")) and not _quitting:
		await get_tree().process_frame
	await get_tree().process_frame   # tín hiệu thưởng → quyết định của World / hồ sơ đã áp
	if script_input != null:
		script_input.release()


## Nút đang hiện, bấm được, có đúng chữ (hoặc tooltip — nút biểu tượng như ≡, thẻ kỹ năng); null nếu không có. Tìm cả trong hộp giả lập
## của autoload Monetization (Stub: "Đồng ý" / "Hủy").
func find_button(text: String) -> Button:
	var found: Array[Node] = find_children("*", "Button", true, false)
	var mon := get_node_or_null("/root/Monetization")
	if mon != null:
		found.append_array(mon.find_children("*", "Button", true, false))
	for n in found:
		var b := n as Button
		if b == null or b.disabled or not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		if b.text == text or b.tooltip_text == text:
			return b
	return null


## Bấm nút có đúng chữ. Trả true nếu thấy nút (thẻ kỹ năng: chỉ true khi thẻ thật sự được chọn).
func press_button(text: String) -> bool:
	var b := find_button(text)
	if b == null:
		return false
	if overlay != null and overlay.card_pick.card_index(b) >= 0:
		return overlay.card_pick.choose(overlay.card_pick.card_index(b))
	if overlay != null and overlay.shrine_pick.card_index(b) >= 0:
		return overlay.shrine_pick.choose_value(overlay.shrine_pick.value_at(overlay.shrine_pick.card_index(b)))
	if overlay != null and overlay.market_pick.button_index(b) >= 0:
		return overlay.market_pick.choose_value(overlay.market_pick.value_at(overlay.market_pick.button_index(b)))
	b.pressed.emit()
	return true


## `nut <tên thẻ>` (thẻ kỹ năng hoặc thẻ Miếu): thẻ còn trong 0,3 s chống chạm nhầm thì giữ kịch bản tới khi hết (như người chờ
## thẻ lật xong) rồi chạm; thẻ vẫn không nhận → lỗi kịch bản (không để kịch bản "qua" khi chưa chọn được thẻ).
func _press_card(b: Button, text: String, line: int) -> void:
	var cp: Object = overlay.card_pick
	var sp: Object = overlay.shrine_pick
	var shrine: bool = sp.card_index(b) >= 0
	var wait: float = sp.time_until_ready() if shrine else cp.time_until_ready()
	if wait > 0.0 and script_input != null:
		script_input.hold()
		await get_tree().create_timer(wait + 0.02).timeout
		if script_input != null:
			script_input.release()
	var ok := false
	if shrine:
		var si: int = sp.card_index(b)
		ok = si >= 0 and sp.choose_value(sp.value_at(si))
	else:
		var idx: int = cp.card_index(b)
		ok = idx >= 0 and cp.choose(idx)
	if not ok:
		_script_error("LỖI kịch bản dòng %d: nut '%s' — thẻ không nhận lựa chọn (màn chọn thẻ đã đóng hoặc còn chống chạm nhầm)" % [line, text])


## `nut <tên món>` / `nut Đi tiếp` ở Chợ phiên: như thẻ — bảng còn chống chạm nhầm thì giữ kịch bản tới khi hết rồi bấm (World đứng yên
## lúc chờ Chợ nên bước mô phỏng không đổi theo `--toc`). Món tắt (đã mua / thiếu sò) không tìm thấy được (find_button bỏ nút tắt).
func _press_market(b: Button, text: String, line: int) -> void:
	var mp: Object = overlay.market_pick
	var wait: float = mp.time_until_ready()
	if wait > 0.0 and script_input != null:
		script_input.hold()
		await get_tree().create_timer(wait + 0.02).timeout
		if script_input != null:
			script_input.release()
	var i: int = mp.button_index(b)
	if not (i >= 0 and mp.choose_value(mp.value_at(i))):
		_script_error("LỖI kịch bản dòng %d: nut '%s' — Chợ không nhận (bảng đã đóng hoặc còn chống chạm nhầm)" % [line, text])


## `nut Đổi thẻ`: chạm như người (thẻ còn lật thì CardPick giữ lượt chạm, đổi ngay khi lật xong), giữ kịch bản tới khi World nhận
## reroll — dòng sau thấy bộ thẻ MỚI ở mọi `--toc`. Không đổi được (hết lượt, World từ chối) → lỗi kịch bản, không "qua" im lặng.
func _press_reroll(b: Button, text: String, line: int) -> void:
	var cp: Object = overlay.card_pick
	var used: int = run.world.state.rerolls_used if run != null and run.world != null else -1
	if script_input != null:
		script_input.hold()
	b.pressed.emit()
	var left: float = cp.reroll_wait() + 0.5
	while cp.reroll_pending() and left > 0.0 and not _quitting:
		await get_tree().process_frame
		left -= get_process_delta_time()
	await _wait_monetization()   # lượt đổi trả phí bằng quảng cáo giả lập: chờ hộp đóng, World đã nhận "ad"
	if script_input != null:
		script_input.release()
	if run == null or run.world == null or run.world.state.rerolls_used != used + 1:
		_script_error("LỖI kịch bản dòng %d: nut '%s' — World không nhận đổi thẻ (đã dùng %d lượt)" % [line, text, used])


# =====================================================================================================
# Ảnh chụp, thoát
# =====================================================================================================

func _screenshot_then_quit(name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await _capture(name)
	_quit(0)


## Chụp màn hình vào user://anh/<tên> (hoặc đường dẫn tuyệt đối) + <tên>.json vị trí đạn địch theo px ảnh (kiem_doc_duoc.py, 07 §9.5).
func _capture(name: String) -> void:
	# --headless (Mac): không có khung vẽ, frame_post_draw không bao giờ tới → kịch bản treo vô hạn. Bỏ qua ảnh, cảnh báo, chạy tiếp
	# để phần `kiem` của mọi kịch bản chạy được trên Mac mà không mở cửa sổ (Q 19/10).
	if DisplayServer.get_name() == "headless":
		push_warning("anh '%s': bỏ qua dưới --headless (không có khung vẽ)" % name)
		return
	var path := name
	if not name.begins_with("/"):
		DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir() + "/anh")
		path = OS.get_user_data_dir() + "/anh/" + name
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	var logical := get_viewport_rect().size
	var k := float(img.get_width()) / maxf(1.0, logical.x)
	var info := {"anh": path.get_file(), "rong": img.get_width(), "cao": img.get_height(), "ti_le": k, "dan": []}
	if run != null and run.world != null and world_view != null:
		var bm: Object = run.world.enemy_bullets
		var arr: Array = []
		for i: int in bm.count:
			# Đúng chỗ BulletView vẽ (nội suy + làm tròn), không phải bm.pos thô (lệch tới vel·DT).
			var p: Vector2 = (world_view.room_to_screen(world_view.enemy_bullet_draw_pos(i)) + world_view.juice.offset) * k
			arr.append([roundi(p.x), roundi(p.y), snappedf(bm.radius[i] * k, 0.01), bm.kind[i]])
		info["dan"] = arr
		var tr := _boss_sidecar(run.world, k)
		if not tr.is_empty():
			info["trum"] = tr
	var f := FileAccess.open(path.get_basename() + ".json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(info))
		f.close()
	print("Đã chụp: ", path)


## Trùm cáo chương 2 (AI có `fire_points` — Cáo Ba Đuôi, Hồ Tinh; src/core/boss/cao_chung.gd) cho `tools/kiem_doc_duoc.py --ho-tinh`:
## {kind, nguoi (đang hóa người), lua_duoi (bản thật có lửa cáo), that [x, y] (tâm bản thật), lua [[x, y]…] (chỗ lửa cáo: chóp đuôi /
## sau lưng), gia [[x, y]…] (bản giả)} — px ảnh, cùng phép đổi toạ độ với đạn (không nội suy). {} nếu không có trùm như thế.
func _boss_sidecar(w: Object, k: float) -> Dictionary:   # w: World
	var b: Object = w.get_boss()
	if b == null or not b.alive or b.ai.is_empty() or not b.ai[0].has_method("fire_points"):
		return {}
	var ai: Object = b.ai[0]
	var px := func(p: Vector2) -> Array:
		var q: Vector2 = (world_view.room_to_screen(p) + world_view.juice.offset) * k
		return [roundi(q.x), roundi(q.y)]
	var fires: Array = []
	for p: Vector2 in ai.call("fire_points", b):
		fires.append(px.call(p))
	var fakes: Array = []
	for u: int in PackedInt32Array(ai.get("decoys")):
		var e: Object = w.find_enemy(u)
		if e != null and e.alive:
			fakes.append(px.call(e.pos))
	return {"kind": b.kind, "nguoi": ai.get("tails_hidden") == true, "lua_duoi": ai.get("tail_fire") == true, "that": px.call(b.pos),
		"lua": fires, "gia": fakes}


func _quit_after_results() -> void:
	await get_tree().create_timer(3.0).timeout
	_quit(0)


func _quit(code: int) -> void:
	if _quitting:
		return
	_quitting = true
	SaveIO.flush()
	var a := _audio()
	set_process(false)
	if run != null:
		run.set_process(false)
	if a != null and a.has_method("shutdown"):
		# Thoát từ lệnh `thoat` của kịch bản chạy NGAY TRONG `run.advance()`: bước mô phỏng còn lại của khung này vẫn phát sự kiện (đòn
		# trúng → sfx_trung_quai), tween lật thẻ còn gọi âm. Nên: ngắt AmThanh khỏi RunController, dừng hết, chờ, dừng LẦN NỮA rồi chờ
		# luồng trộn nhả AudioStreamPlayback — không thì "ObjectDB instances were leaked" / "resources still in use"
		# (bot lượt 2: chon_the_som, hoa_rong_hoi_rong).
		if a.has_method("detach_run"):
			a.call("detach_run")
		# `true`: AmThanh chặn mọi lệnh phát sau đó (tween lật thẻ còn chạy trong lúc chờ — bot lượt 3, sửa bởi E)
		a.call("shutdown", true)   # nhả nhạc OGG trước khi thoát (ghi chú luồng E)
		await get_tree().create_timer(0.1).timeout
		a.call("shutdown", true)
		await get_tree().create_timer(0.1).timeout
	_release_static()
	get_tree().quit(code)


func _release_static() -> void:
	if _run_preloading:   # lấy kết quả nạp nền (chờ xong) để loader không còn giữ tài nguyên lúc thoát
		_run_preloading = false
		ResourceLoader.load_threaded_get(RUN_SCENE)
	UiKit.clear_cache()
	TranhTruyen.clear_cache()
	Profile.unload()
	RulesData.reset_default()
	if lop_da_nap("EnemyAI"):
		lop("EnemyAI").clear_cache()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			_quit(0)
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			# App xuống nền → tự mở Tạm dừng (05 §4.7). Chỉ trên điện thoại: trên Mac mất focus khi chạy kịch bản/ảnh chụp.
			if OS.has_feature("mobile"):
				# Quảng cáo thưởng thật (AdMob, 1.0.1) che app bằng Activity / ViewController riêng → app mất focus nhưng người chơi
				# không rời game: không bật Tạm dừng đè lên bảng Hồi sinh (thưởng về khi quảng cáo đóng).
				if overlay != null and not overlay.is_paused_open() and not _ad_dang_hien():
					overlay.open_pause()
				SaveIO.flush()
				Profile.save()


## Quảng cáo thưởng đang hiện (Monetization.ads.is_showing) — Stub: hộp giả lập; AdMob: quảng cáo toàn màn.
func _ad_dang_hien() -> bool:
	var mon := get_node_or_null("/root/Monetization")
	var ads: Variant = mon.get("ads") if mon != null else null
	return ads is Object and (ads as Object).has_method("is_showing") and bool((ads as Object).call("is_showing"))


## Nút Back Android (05 §2): Chọn chương → Làng; Làng → hỏi "Thoát game?"; trong lượt → Tạm dừng.
func _on_back() -> void:
	match _screen:
		_ when _screen in BACK_TO_VILLAGE:
			go_to("lang")
		"thu_tich":
			if codex != null:
				codex.go_back()   # đang mở trang → đóng trang; ở lưới → Làng
		"lang":
			if village != null:
				village.toggle_quit_dialog()
		"tranh":
			if story_viewer != null:
				story_viewer.skip()   # Back = Bỏ qua
		_:
			_toggle_pause()


func _toggle_pause() -> void:
	if overlay == null:
		return
	if overlay.is_paused_open():
		overlay.close_pause()
	else:
		overlay.open_pause()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_echo():
		return
	if ev.is_action_pressed("pause"):
		_toggle_pause()
	elif ev.is_action_pressed("screenshot"):
		_capture("f12_%s.png" % Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_"))


# =====================================================================================================
# Làng, Chọn chương (story 004 phần 1; 05 §2, §4.2, §4.3, §7.1)
# =====================================================================================================

## Đường người chơi mở app (05 §2, §7.1; 04 §8): lần đầu (chưa chơi lượt nào, không lượt dở) → vào thẳng lượt, không menu;
## còn lại → Làng (lượt dở → thẻ "Tiếp tục" ở Làng, kể cả lượt đang chờ hồi sinh).
func _boot_player() -> void:
	if Unlocks.boot_target(Profile.data(), SaveIO.has_run()) == "luot":
		_tutorial_next = Unlocks.tutorial_on_boot(Profile.data(), SaveIO.has_run())
		# 05 §7.1 bước 1: Khởi động → tranh t1 (có Bỏ qua) → phòng 0. Đã xem (mở lại app giữa chừng) thì vào thẳng.
		var first := TranhTruyen.chain(Profile.data(), "khoi_dong")
		if not first.is_empty():
			_show_story({"ids": first, "sau": "luot"})
			return
		_start_run(false)
	else:
		_show_village()


## Đổi màn theo yêu cầu của giao diện: "lang" | "chon_chuong" | "luot" (lượt mới theo `choice`) | "tiep_tuc" | "bo_luot".
## Đổi ở khung sau (call_deferred — nút có thể được bấm ngay trong `run.advance()` của lượt sắp bị bỏ). Kịch bản chạm bị giữ từ lúc bấm
## tới một khung sau khi màn mới dựng xong: lệnh `kiem` kế tiếp thấy màn mới ở mọi `--toc`.
func go_to(target: String, choice: Dictionary = {}) -> void:
	if script_input != null:
		script_input.hold()
	_do_go.call_deferred(target, choice)


func _do_go(target: String, choice: Dictionary) -> void:
	if _quitting:
		return
	match target:
		"lang":
			_show_village()
		"chon_chuong":
			_show_chapter_select()
		"mat_trong":
			_show_drum_tree()
		"lo_duc":
			_show_forge()
		"thu_tich":
			_show_codex()
		"cua_hang":
			_show_shop()
		"thanh_tuu":
			_show_menu_screen("thanh_tuu")
		"trang_phuc":
			_show_menu_screen("trang_phuc")
		"thu_thach":
			_show_menu_screen("thu_thach")
		"ruong":
			_show_menu_screen("ruong")
		"cai_dat":
			_show_menu_screen("cai_dat")
		"luot":
			_start_run(false, choice)
		"tiep_tuc":
			_start_run(true)
		"bo_luot":
			_abandon_saved_run()
		"tranh":
			_show_story(choice)
		"mo_app":
			_boot_player()
	_fade_in()
	if script_input != null:
		script_input.hold()
		await get_tree().process_frame
		if script_input != null:
			script_input.release()


## Làng › "Bỏ lượt" (hai lần chạm): nạp lượt dở rồi bỏ như Tạm dừng › Bỏ lượt (05 §4.2, §4.7: vẫn nhận vỏ sò như khi chết) → Kết quả → Làng.
func _abandon_saved_run() -> void:
	_start_run(true)
	if run != null and run.world != null and not run.world.is_over():
		run.submit_decision(lop("RunDecision").QUIT, "abandon")


func _show_village() -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "lang"
	_menu_acc = 0.0
	village = (load(VILLAGE_SCENE) as PackedScene).instantiate() as Village
	village.safe_top = _safe_top
	village.has_saved_run = SaveIO.has_run()
	if village.has_saved_run:
		var snap := SaveIO.load_run()
		village.saved_run_info = {"chuong": int(snap.get("chuong", 1)), "phong": int(snap.get("phong", 1))}
	village.chapter = int(_choice.get("chuong", 1))
	village.difficulty = str(_choice.get("do_kho", "thuong"))
	village.chapter_select_requested.connect(func() -> void: go_to("chon_chuong"))
	village.screen_requested.connect(func(id: String) -> void: go_to(id))
	village.continue_requested.connect(func() -> void: go_to("tiep_tuc"))
	village.abandon_requested.connect(func() -> void: go_to("bo_luot"))
	village.quit_requested.connect(func() -> void: _quit(0))
	add_child(village)
	if args.has("kich-ban") and script_input == null:
		_attach_script(str(args["kich-ban"]))
	_preload_run.call_deferred()


## Làng đã hiện: biên dịch + nạp `run.tscn` (lõi, view, HUD — phần lớn GDScript của game) ở luồng nền trong lúc người chơi ở Làng, để
## khởi động lạnh chỉ trả phần Làng (07 §10 ≤ 3 s; story 007 vòng 2). `_start_run` lấy kết quả (chờ nếu chưa xong).
func _preload_run() -> void:
	if _run_preloading or _quitting or ResourceLoader.has_cached(RUN_SCENE):
		return
	await get_tree().process_frame   # khung đầu của Làng vẽ trước
	if _run_preloading or _quitting or ResourceLoader.has_cached(RUN_SCENE) or not is_inside_tree():
		return
	_run_preloading = ResourceLoader.load_threaded_request(RUN_SCENE, "PackedScene") == OK


func _show_chapter_select() -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "chon_chuong"
	_menu_acc = 0.0
	chapter_select = (load(CHAPTER_SCENE) as PackedScene).instantiate() as Control
	chapter_select.safe_top = _safe_top
	chapter_select.choice = _choice.duplicate()
	chapter_select.back_requested.connect(func() -> void:
		_choice = chapter_select.choice.duplicate()
		go_to("lang"))
	chapter_select.start_requested.connect(func(c: Dictionary) -> void:
		_choice = c.duplicate()
		# Tranh mở chương, lần đầu (05 §2: Chọn chương → (Tranh mở chương) → Lượt): t3 trước chương 2, t5 trước chương 3.
		var pics := TranhTruyen.chain(Profile.data(), "truoc_chuong_%d" % int(c.get("chuong", 1)))
		if not pics.is_empty():
			go_to("tranh", {"ids": pics, "sau": "luot", "sau_choice": c.duplicate()})
		else:
			go_to("luot", c))
	add_child(chapter_select)


## Mặt Trống Đồng (05 §4.9) — quay lại → Làng.
func _show_drum_tree() -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "mat_trong"
	_menu_acc = 0.0
	drum_tree = (load(DRUM_SCENE) as PackedScene).instantiate() as Control
	drum_tree.safe_top = _safe_top
	drum_tree.back_requested.connect(func() -> void: go_to("lang"))
	add_child(drum_tree)


## Lò Đúc (05 §4.10) — quay lại → Làng.
func _show_forge() -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "lo_duc"
	_menu_acc = 0.0
	forge = (load(FORGE_SCENE) as PackedScene).instantiate() as Control
	forge.safe_top = _safe_top
	forge.selected = str(_choice.get("vu_khi", "lao_dong"))
	forge.back_requested.connect(func() -> void: go_to("lang"))
	add_child(forge)


## Thư Tịch (05 §4.11) — quay lại → Làng.
func _show_codex() -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "thu_tich"
	_menu_acc = 0.0
	codex = (load(CODEX_SCENE) as PackedScene).instantiate() as Control
	codex.safe_top = _safe_top
	codex.back_requested.connect(func() -> void: go_to("lang"))
	codex.story_requested.connect(func(id: String) -> void:
		go_to("tranh", {"ids": PackedStringArray([id]), "sau": "thu_tich", "xem_lai": true}))
	codex.practice_requested.connect(func(kind: String) -> void:
		go_to("luot", {"luyen_trum": kind, "vu_khi": str(_choice.get("vu_khi", "lao_dong"))}))
	add_child(codex)


## Cửa hàng (05 §4.12; Stub tới story 008) — quay lại → Làng.
func _show_shop() -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "cua_hang"
	_menu_acc = 0.0
	shop = (load(SHOP_SCENE) as PackedScene).instantiate() as Control
	shop.safe_top = _safe_top
	shop.back_requested.connect(func() -> void: go_to("lang"))
	add_child(shop)


## Màn meta story 007 (05 §4.11, §4.12, §5): Thành tựu, Trang phục, Thử thách ngày, Rương ngày, Cài đặt — quay lại → Làng.
func _show_menu_screen(id: String) -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = id
	_menu_acc = 0.0
	var scene_path: String = {"thanh_tuu": ACHIEVEMENTS_SCENE, "trang_phuc": WARDROBE_SCENE, "thu_thach": DAILY_SCENE,
		"ruong": CHEST_SCENE, "cai_dat": SETTINGS_SCENE}[id]
	var n := (load(scene_path) as PackedScene).instantiate() as Control
	n.set("safe_top", _safe_top)
	match id:
		"thanh_tuu":
			achievements = n
		"trang_phuc":
			wardrobe = n
		"thu_thach":
			daily = n
			daily.ngay = Lich.hom_nay()
			daily.weapon = str(_choice.get("vu_khi", "lao_dong"))
			daily.has_saved_run = SaveIO.has_run()
			daily.start_requested.connect(func(w: String) -> void:
				go_to("luot", {"thu_thach": daily.ngay, "vu_khi": w}))
		"ruong":
			chest = n
			chest.ngay = Lich.hom_nay()
		"cai_dat":
			settings = n
			settings.language_changed.connect(func(lang: String) -> void:
				_load_translations(lang)
				UiKit.clear_cache()
				go_to("cai_dat"))
			settings.data_cleared.connect(func() -> void:
				_choice = {"chuong": 5, "do_kho": "thuong", "vu_khi": "lao_dong"}
				go_to("mo_app"))
	n.connect("back_requested", func() -> void: go_to("lang"))
	add_child(n)
	if args.has("kich-ban") and script_input == null:
		_attach_script(str(args["kich-ban"]))


func _clear_menus() -> void:
	for n: Control in [village, chapter_select, drum_tree, forge, codex, shop, story_viewer, achievements, wardrobe, daily, chest, settings]:
		if n != null and is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	village = null
	chapter_select = null
	drum_tree = null
	forge = null
	codex = null
	shop = null
	story_viewer = null
	achievements = null
	wardrobe = null
	daily = null
	chest = null
	settings = null


## Kết quả › "Về Làng" (05 §2: Kết quả → (Tranh kết chương) → Làng): lần thắng chương n ở Thường của lượt có lưu → tranh kết chương
## chưa xem (`thang_chuong_<n>`; chương 3: t6 → t7 → t8 → lời kết) rồi Làng. Còn lại → Làng.
func _on_results_village() -> void:
	if run != null and run.world != null and lop("LuyenTrum").is_practice(run.world.state.rule_settings):
		go_to("thu_tich")   # Luyện trùm: thắng / thua về lại Thư Tịch (02 §9, 05 §2)
		return
	var pics := PackedStringArray()
	if run != null and run.world != null and run.save_enabled and overlay != null and not overlay.is_slice_done() \
			and run.world.result == "thang" and run.world.state.difficulty == "thuong":
		pics = TranhTruyen.chain(Profile.data(), "thang_chuong_%d" % run.world.state.chapter)
	if pics.is_empty():
		go_to("lang")
	else:
		go_to("tranh", {"ids": pics, "sau": "lang"})


## Màn Tranh truyện (05 §4.13). `opts`: ids (thứ tự hiện), sau (màn kế: "luot" | "lang" | "thu_tich"), sau_choice (lựa chọn chương
## cho "luot"), xem_lai (từ Thư Tịch: không ghi hồ sơ, nút cuối của lời kết là "Đóng").
func _show_story(opts: Dictionary) -> void:
	_clear_run_scene()
	_clear_menus()
	_screen = "tranh"
	_menu_acc = 0.0
	_ending_music = false
	var replay := bool(opts.get("xem_lai", false))
	var v: Control = lop("StoryViewer").new()
	v.ids = PackedStringArray(opts.get("ids", PackedStringArray()))
	v.safe_top = _safe_top
	v.replay = replay
	if not replay:
		v.seen.connect(func(id: String) -> void:
			if TranhTruyen.mark_seen(Profile.data(), id):
				Profile.save())
	v.card_shown.connect(_on_story_card)
	var next := str(opts.get("sau", "lang"))
	var next_choice: Dictionary = opts.get("sau_choice", {})
	v.finished.connect(func(_skipped: bool) -> void:
		if next == "thu_tich" and _ending_music:
			var am := _audio()
			if am != null and am.has_method("play_village_music"):
				am.call("play_village_music")
		go_to(next, next_choice), CONNECT_ONE_SHOT)
	story_viewer = v
	add_child(v)
	if next == "luot":
		# Tranh trước lượt (t1 lần mở app đầu, tranh mở chương): nạp run.tscn ở luồng nền trong lúc người chơi đọc — trước đây chỉ Làng
		# nạp trước, nên chạm qua t1 phải chờ ~3 s nạp đồng bộ (duyệt RC 30/10 N4).
		_preload_run.call_deferred()
	if args.has("kich-ban") and script_input == null:
		_attach_script(str(args["kich-ban"]))


## Nhạc tranh truyện (06 §7.2: `nh_ket` "Rồng Tiên" cho Tranh truyện và lời kết): bật một lần khi thẻ đầu hiện — AmThanh.play_ending_music
## (luồng E; lặp, không làm gì nếu đang phát). Hết chuỗi: Làng tự bật nhạc Làng, lượt tự chọn nhạc phòng, Thư Tịch → main bật nhạc Làng.
func _on_story_card(_id: String) -> void:
	if _ending_music:
		return
	var am := _audio()
	if am == null:
		return
	_ending_music = true
	if am.has_method("play_ending_music"):
		am.call("play_ending_music")
	elif am.has_method("play_music"):
		am.call("play_music", "nh_ket")


## Mờ đen 0,2 s khi đổi màn (05 §2): lớp đen trên cùng, alpha 1 → 0, không nhận chạm.
func _fade_in() -> void:
	if args.has("kich-ban") or args.has("anh"):
		return   # ảnh chụp của kịch bản / --anh không dính lớp mờ (bằng chứng phải thấy màn)
	if _fade == null:
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		_fade = ColorRect.new()
		_fade.name = "MoDen"
		_fade.color = Color.BLACK
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_fade)
	_fade.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, FADE_S)


# =====================================================================================================
# Màn kiểm phông chữ (05 §8 "Kiểm ngay ở M0", tiêu chí M0b (6))
# =====================================================================================================

func _show_font_check() -> void:
	_clear_run_scene()
	_screen = "kiem_chu"
	_font_check = Control.new()
	_font_check.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_font_check)
	var bg := ColorRect.new()
	bg.color = UiKit.C_DEN
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font_check.add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(8, 8)
	box.size = Vector2(get_viewport_rect().size.x - 16, 0)
	box.add_theme_constant_override("separation", 6)
	_font_check.add_child(box)
	box.add_child(UiKit.label(tr("ui.kiem_chu.tieu_de"), 12, UiKit.NGHE_NHAT, true))
	var sample := tr("ui.kiem_chu.mau")
	for spec: Array in [[8, false], [10, false], [8, true], [10, true], [12, true], [16, true]]:
		var tag := UiKit.label("%d px%s" % [spec[0], " đậm" if spec[1] else ""], 8, UiKit.GIAY_TOI)
		box.add_child(tag)
		var l := UiKit.label(sample, int(spec[0]), UiKit.C_GIAY, bool(spec[1]))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(box.size.x, 0)
		box.add_child(l)
	box.add_child(UiKit.label("Phông số:", 8, UiKit.C_XAM_SANG))
	var nums := HBoxContainer.new()
	nums.add_theme_constant_override("separation", 10)
	for spec: Array in [["0123456789", "thuong"], ["+-/%×.", "thuong"], ["142", "chi_mang"], ["Né!", "vang"], ["Độn!", "vang"], ["72/120", "hud"]]:
		nums.add_child(UiKit.number_label(str(spec[0]), UiKit.TRANG, str(spec[1])))
	box.add_child(nums)
