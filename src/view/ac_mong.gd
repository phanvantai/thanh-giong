class_name AcMong
extends Node
## Bảng màu đêm Ác Mộng (docs/02 §6 "bảng màu đêm (shader)", docs/06 §2 dòng 117: `ac_mong.gdshader` — lớp nền: giảm bão hòa 30%,
## nhân `#6E7FB0`; **không** áp lên đạn và HUD). Con của WorldView trong `scenes/run.tscn`; chỉ đọc `rc.world.state`.
##
## Cách gắn (không thêm lượt vẽ, không đọc lại màn): MỘT ShaderMaterial đặt lên chính WorldView (WorldView không tự vẽ gì), rồi các lớp
## NỀN và mọi con cháu không có material riêng bật `use_parent_material` → dùng chung material đó (cùng material nên vẫn gộp lô).
##   Nhuộm (LOP_NEN): Backdrop, Legacy (tile dự phòng), RoomArt (nền + triều), Floor (lưới, mảnh vò, vết cháy, bóng Ngư Tinh),
##     Entities (quái, vò, sò, cửa, lửa, mảnh đạo cụ — TRỪ Long Quân + lao cầm tay), Chains (trùm/đốt), VachDuoi.
##   Không nhuộm: Telegraphs / TelegraphsTop (báo trước), FxUnder (vòng hiện quái, sóng), Shadows (vòng chân, vòng Long Khí),
##     LoRen / SatNung (than hồng, Khối Sắt Nung — nguy hiểm), Pickups (vỏ sò), PlayerBullets, Guards, NguoiChoiTren, VoDauChay,
##     Overlay, FxOver, Popups; đạn địch (CanvasLayer 4 `LopDanDich`), giấy (CanvasLayer 3), HUD (CanvasLayer 5) — CanvasLayer
##     không phải CanvasItem nên không bao giờ kế thừa material.
##   Nút có material riêng (chớp trắng `chop_trang`, xuyên đạo cụ, lá trước) giữ material đó: `use_parent_material` chỉ bật khi
##     `material == null` (Godot: use_parent_material ĐÈ material riêng). Bể sprite quái đổi material mỗi khung (chớp) → kiểm lại mỗi
##     khung sau WorldView._process (nút con xử lý sau cha). Tinh Anh: tinh_anh.gdshader nhuộm phần hình bằng `ac_mong_giam`/`ac_mong_nhan`,
##     viền son/khe/mực giữ nguyên (06 §2: viền Tinh Anh "giữ nguyên").
## Thường: không gắn gì → từng pixel như trước. Thông số theo chương: `assets/data/chuong.json › ac_mong {giam_bao_hoa, nhan, ap_quai}`.
## **1.1 Nhuộm chương** (docs/10 §4 #14): chương có `nhuom {giam_bao_hoa, nhan, ap_quai}` (chương 4 Phong Châu mượn nền / vật chương 3)
##   được nhuộm bằng CÙNG shader ở độ Thường. Ác Mộng dùng `ac_mong` của chương (A đã chọn số đêm cho nền c4 — không chồng hai lượt nhuộm:
##   shader nhân một lần, chồng hai lần làm nền tối gấp đôi và lệch luật màu kiem_mau). `che_do(row, do_kho)` chọn khóa.
## `ap_quai: false` (chương 2, duyệt mỹ thuật 28/10 mục 1, 06 §0.2 "ánh sáng chỉ nhân vào nền"): CHỈ nhuộm nền — sprite quái, lớp Chains
##   (trùm) và Tinh Anh giữ màu in (thân Hồ Tinh giữ ngà); vật trên sàn trong Entities (mảnh đạo cụ, vò, cửa, lửa) vẫn nhuộm cùng nền.

const SHADER_PATH := "res://assets/shaders/ac_mong.gdshader"
const DO_KHO := "ac_mong"
## Lớp nền con trực tiếp của WorldView (tên nút do WorldView._build_layers đặt).
const LOP_NEN: PackedStringArray = ["Backdrop", "Legacy", "RoomArt", "Floor", "Entities", "Chains", "VachDuoi"]
## Không nhuộm dù nằm trong lớp nền: Long Quân (con của Entities) và mọi con của nó; lửa cáo sau lưng bản thật Hồ Tinh (ChainView `LuaThat` —
## dấu phân biệt bản thật phải giữ màu lửa cáo cả ở Ác Mộng, 07 §9.5).
const BO_QUA: PackedStringArray = ["Entities/Player", "Chains/LuaThat"]
## Mặc định = 06 §2 (cũng là tools/kiem_mau.py AC_MONG_GIAM_BAO_HOA / AC_MONG_NHAN) khi chuong.json thiếu khóa.
const GIAM_MAC_DINH := 0.30
const NHAN_MAC_DINH := "#6E7FB0"

var wv: WorldView
var bat: bool = false                    # đang nhuộm
var chuong: int = 0
var khoa: String = ""                    # khóa thông số đang áp: "ac_mong" | "nhuom" | "" (tắt)
var ap_quai: bool = true                 # thông số chương: nhuộm cả quái / trùm (false = chỉ nền)
var material: ShaderMaterial              # material gắn lên WorldView khi bật
var _bo_qua: Array[Node] = []


func _ready() -> void:
	if wv == null:
		wv = get_parent() as WorldView
	if is_inside_tree() and not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if is_inside_tree() and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


## {giam_bao_hoa: float, nhan: Color, ap_quai: bool} của chương từ hàng chuong.json (thiếu khóa → giá trị 06 §2, ap_quai = true).
static func thong_so(chapter_row: Dictionary, p_khoa: String = "ac_mong") -> Dictionary:
	var am: Variant = chapter_row.get(p_khoa, {})
	var d: Dictionary = am if am is Dictionary else {}
	return {"giam_bao_hoa": float(d.get("giam_bao_hoa", GIAM_MAC_DINH)), "nhan": Color(str(d.get("nhan", NHAN_MAC_DINH))),
		"ap_quai": bool(d.get("ap_quai", true))}


## Khóa thông số nhuộm của lượt: Ác Mộng → "ac_mong"; Thường mà hàng chương có `nhuom` (Dictionary) → "nhuom"; còn lại "" (không nhuộm).
## Ví dụ: `AcMong.che_do(rules.chapters[4], "thuong")` → "nhuom"; `(rules.chapters[1], "thuong")` → "".
static func che_do(chapter_row: Dictionary, do_kho: String) -> String:
	if do_kho == DO_KHO:
		return DO_KHO
	return "nhuom" if chapter_row.get("nhuom") is Dictionary else ""


func _process(_delta: float) -> void:
	if wv == null or wv.rc == null or wv.rc.world == null or wv.rc.world.state == null:
		return
	var st := wv.rc.world.state
	var row: Dictionary = wv.rc.world.rules.chapters.get(st.chapter, {}) if wv.rc.world.rules != null else {}
	var muon_khoa := che_do(row, st.difficulty)
	if muon_khoa != khoa or (muon_khoa != "" and st.chapter != chuong):
		ap_dung(muon_khoa != "", st.chapter, row, muon_khoa if muon_khoa != "" else DO_KHO)
	if bat:
		for s in wv._enemy_sprites:
			s.use_parent_material = ap_quai and s.material == null


## Bật / tắt bảng màu đêm cho chương `n` (hàng chuong.json `row`; `p_khoa` = "ac_mong" | "nhuom"). Gọi được trực tiếp trong test.
func ap_dung(on: bool, n: int, row: Dictionary = {}, p_khoa: String = DO_KHO) -> void:
	bat = on
	chuong = n if on else 0
	khoa = p_khoa if on else ""
	if wv == null:
		return
	var ts := thong_so(row, p_khoa)
	ap_quai = bool(ts["ap_quai"]) or not on
	_bo_qua.clear()
	for p in BO_QUA:
		var b := wv.get_node_or_null(p)
		if b != null:
			_bo_qua.append(b)
	if not ap_quai:
		var ch := wv.get_node_or_null("Chains")
		if ch != null:
			_bo_qua.append(ch)
	if on:
		if material == null:
			material = ShaderMaterial.new()
			material.shader = load(SHADER_PATH) as Shader
		material.set_shader_parameter("giam_bao_hoa", ts["giam_bao_hoa"])
		material.set_shader_parameter("nhan", ts["nhan"])
		wv.material = material
	elif wv.material == material:
		wv.material = null
	for ten in LOP_NEN:
		var l := wv.get_node_or_null(ten)
		if l != null:
			_danh_dau(l, on)
	if not ap_quai:
		_bo_mau(wv.get_node_or_null("Chains"))
	for s in wv._enemy_sprites:
		s.use_parent_material = on and ap_quai and s.material == null
	if wv._elite_mat != null:
		var nhuom := on and ap_quai
		var c: Color = ts["nhan"] if nhuom else Color.WHITE
		wv._elite_mat.set_shader_parameter("ac_mong_giam", float(ts["giam_bao_hoa"]) if nhuom else 0.0)
		wv._elite_mat.set_shader_parameter("ac_mong_nhan", c)


func _danh_dau(n: Node, on: bool) -> void:
	if _bo_qua.has(n):
		return
	if n is CanvasItem:
		var ci := n as CanvasItem
		ci.use_parent_material = on and ci.material == null
	for c in n.get_children():
		_danh_dau(c, on)


## Tắt kế thừa material cho cả nhánh `n` (lớp Chains khi chương chỉ nhuộm nền — có thể đã bật từ lần gắn trước).
func _bo_mau(n: Node) -> void:
	if n == null:
		return
	if n is CanvasItem:
		(n as CanvasItem).use_parent_material = false
	for c in n.get_children():
		_bo_mau(c)


## Nút mới trong lớp nền (mảnh đạo cụ, sprite sàn dựng lúc vào phòng) → đánh dấu như các nút cũ.
func _on_node_added(n: Node) -> void:
	if not bat or wv == null or not (n is CanvasItem) or not wv.is_ancestor_of(n):
		return
	if la_lop_nen(n):
		var ci := n as CanvasItem
		ci.use_parent_material = ci.material == null


## `n` nằm trong một lớp nền (LOP_NEN) và không thuộc nhánh BO_QUA.
func la_lop_nen(n: Node) -> bool:
	var p := n
	while p != null and p.get_parent() != wv:
		if _bo_qua.has(p):
			return false
		p = p.get_parent()
	return p != null and not _bo_qua.has(p) and LOP_NEN.has(String(p.name))
