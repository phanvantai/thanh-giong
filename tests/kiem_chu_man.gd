extends SceneTree
## Soát chữ vừa khung trên các màn meta + mọi thẻ kỹ năng (story 007 AC3; docs/05 §1, §9, §10): dựng màn trong cây thật, CHỜ khung cho
## Container xếp xong (run_tests không await được nên phần bố cục nằm ở đây), rồi với mỗi nhãn / nút đang hiện:
##   - không tràn bề ngang màn, không tràn đáy màn (trừ nội dung trong ScrollContainer);
##   - nằm gọn trong vùng cắt gần nhất (clip_contents) và trong nút chứa nó (chữ vẽ tay trong nút, thẻ kỹ năng);
##   - nhãn có cắt chữ (clip_text / overrun) mà chữ dài hơn ô → "chữ bị cắt";
##   - cùng các lỗi chữ của tests/test_ngon_ngu.gd::text_problems (khóa thô, chữ Việt trong bản en).
## Nút bấm < 36 × 36 px logic (05 §1) in riêng thành dòng NHỎ (không tính lỗi — một số là nút biểu tượng có vùng chạm rộng hơn hình).
## Khung: 270 × 480 (gốc) và 270 × 584 (iPhone 1170 × 2532 qua phóng lẻ: s = 1170/270 = 4,33 → 270 × 584; docs/05 §10 ghi 292 × 633 theo
## phóng nguyên ×4 cũ — bề ngang logic luôn 270 vì main.gd::_apply_pixel_scale lấy s = min(rộng/270, cao/480)).
## Chạy (Mac, chỉ headless): GODOT --headless --path . -s res://tests/kiem_chu_man.gd [-- --khung=480|584 --ngon-ngu=vi|en]
## In "KIEM_CHU: N lỗi, M nút nhỏ"; mã thoát 1 nếu N > 0.

const T := preload("res://tests/test_ngon_ngu.gd")
const MIN_TAP := 36.0

var errors := PackedStringArray()
var small := {}


func _init() -> void:
	var heights: Array[int] = [480, 584]
	var langs: Array[String] = ["vi", "en"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--khung="):
			heights = [int(a.substr(8))]
		elif a.begins_with("--ngon-ngu="):
			langs = [a.substr(11)]
	await process_frame
	var old := T.with_full_profile()
	Lich.ngay_gia = "20261029"
	var data_texts := T.data_text_set()
	for h in heights:
		for _i in 2:
			root.size = Vector2i(1080, h * 4)
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
			root.content_scale_size = Vector2i(270, h)
			await process_frame
		var view := root.get_visible_rect().size
		print("== khung %d × %d" % [roundi(view.x), roundi(view.y)])
		for lang in langs:
			TranslationServer.set_locale(lang)
			UiKit.clear_cache()
			for spec: Array in T.screens():
				var n: Control = (spec[1] as Callable).call()
				root.add_child(n)
				await _settle()
				var tag := "%d/%s/%s" % [h, lang, spec[0]]
				_check(n, tag, lang, data_texts, view)
				await T.walk_substates(n, func(sub: String) -> void:
					await _settle()
					_check(n, tag + "/" + sub, lang, data_texts, view))
				root.remove_child(n)
				n.free()
			# Thẻ kỹ năng / Song Kỹ / Thần khí: từng thẻ đặt giữa màn như CardPick.
			var host := Control.new()
			host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			root.add_child(host)
			for id in T.card_ids():
				var card := CardPick.make_card(id, null)
				card.position = Vector2(roundf((view.x - CardPick.CARD_SIZE.x) / 2.0), 120)
				host.add_child(card)
				await _settle()
				_check(card, "%d/%s/the/%s" % [h, lang, id], lang, data_texts, view)
				host.remove_child(card)
				card.free()
			root.remove_child(host)
			host.free()
	T.restore(old)
	for k: String in small:
		print("NHỎ ", k, " ", small[k])
	for e in errors:
		print("LỖI ", e)
	print("KIEM_CHU: %d lỗi, %d nút nhỏ" % [errors.size(), small.size()])
	quit(1 if not errors.is_empty() else 0)


func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func _check(n: Control, tag: String, lang: String, data_texts: Dictionary, view: Vector2) -> void:
	for p in T.text_problems(n, lang, data_texts):
		errors.append("%s: %s" % [tag, p])
	for c0 in n.find_children("*", "Control", true, false):
		var c := c0 as Control
		if c == null or not c.is_visible_in_tree():
			continue
		var r := c.get_global_rect()
		if c is Button and not (c as Button).disabled and (r.size.x < MIN_TAP - 0.5 or r.size.y < MIN_TAP - 0.5):
			var label := (c as Button).text if (c as Button).text != "" else (c as Button).tooltip_text
			var key := "%s/%s '%s'" % [tag.get_slice("/", 2), c.name, label.substr(0, 24)]
			if not small.has(key):
				small[key] = "%.0f × %.0f" % [r.size.x, r.size.y]
		var s := T.shown_text(c).strip_edges()
		if s == "" or r.size.x <= 0.0:
			continue
		r = ink_rect(c, r)
		var where := "%s '%s'" % [c.name, s.substr(0, 40).replace("\n", " ")]
		var in_scroll := false
		var p: Node = c.get_parent()
		var clip_checked := false
		var btn_checked := false
		while p != null and p is Control:
			var pc := p as Control
			if pc is ScrollContainer:
				in_scroll = true
			if not clip_checked and pc.clip_contents:
				clip_checked = true
				var pr := pc.get_global_rect()
				if r.position.x < pr.position.x - 0.5 or r.end.x > pr.end.x + 0.5:
					errors.append("%s: chữ ra ngoài vùng cắt %s (x %.0f–%.0f / %.0f–%.0f): %s" % [tag, pc.name, r.position.x, r.end.x,
						pr.position.x, pr.end.x, where])
			if not btn_checked and pc is Button:
				btn_checked = true
				var br := pc.get_global_rect()
				if r.position.x < br.position.x - 0.5 or r.end.x > br.end.x + 0.5 or r.end.y > br.end.y + 0.5:
					errors.append("%s: chữ tràn khỏi nút %s (%s ngoài %s): %s" % [tag, pc.name, _rs(r), _rs(br), where])
			p = p.get_parent()
		# Băng chuyền (Chọn chương: thẻ chương bên cạnh ló một phần ra ngoài màn là cố ý): chỉ báo khi khung cha nằm trọn trong màn.
		var pr0 := (c.get_parent() as Control).get_global_rect() if c.get_parent() is Control else Rect2(Vector2.ZERO, view)
		var parent_on := pr0.position.x >= -0.5 and pr0.end.x <= view.x + 0.5
		if parent_on and (r.position.x < -0.5 or r.end.x > view.x + 0.5):
			errors.append("%s: tràn bề ngang màn (x %.0f–%.0f / %.0f): %s" % [tag, r.position.x, r.end.x, view.x, where])
		if not in_scroll and (r.position.y < -0.5 or r.end.y > view.y + 0.5):
			errors.append("%s: tràn đáy / đỉnh màn (y %.0f–%.0f / %.0f): %s" % [tag, r.position.y, r.end.y, view.y, where])
		# Chữ tự xuống dòng mà một từ dài hơn bề ngang lòng ô → Godot ngắt GIỮA từ ("Abando / n run").
		var wrap_on := (c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF) \
			or (c is Button and (c as Button).autowrap_mode != TextServer.AUTOWRAP_OFF)
		if wrap_on:
			var wf: Font = c.get_theme_font("font")
			var wfs: int = c.get_theme_font_size("font_size")
			var inner := c.size.x
			if c is Button:
				var sb := c.get_theme_stylebox("normal")
				if sb != null:
					inner -= sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
			if wf != null:
				for word in s.replace("\n", " ").split(" ", false):
					var ww := wf.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, wfs).x
					if ww > inner + 0.5:
						errors.append("%s: từ '%s' (%.0f px) dài hơn lòng ô %.0f px — bị ngắt giữa từ: %s" % [tag, word, ww, inner, where])
		if c is Label:
			var l := c as Label
			var font := l.get_theme_font("font")
			var fs := l.get_theme_font_size("font_size")
			var cuts := l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
			if font != null and cuts and l.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var w := 0.0
				for line in l.text.split("\n"):
					w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
				if w > r.size.x + 0.5:
					errors.append("%s: chữ bị cắt (%.0f > %.0f px): %s" % [tag, w, r.size.x, where])
			if font != null and l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.max_lines_visible > 0 \
					and l.get_line_count() > l.max_lines_visible:
				errors.append("%s: chữ quá %d dòng (%d): %s" % [tag, l.max_lines_visible, l.get_line_count(), where])


## Vùng chữ thật sự vẽ của nhãn một dòng (Label tự nới hộp theo cỡ tối thiểu lúc dựng ngoài cây — hộp to hơn chữ, chữ vẫn vẽ theo
## căn lề từ góc hộp): đo chữ bằng phông + cỡ của nhãn, đặt theo căn lề ngang / dọc. Nhãn tự xuống dòng và nút: giữ nguyên hộp.
static func ink_rect(c: Control, r: Rect2) -> Rect2:
	if not c is Label:
		return r
	var l := c as Label
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if l.label_settings != null:
		font = l.label_settings.font if l.label_settings.font != null else font
		fs = l.label_settings.font_size
	if font == null:
		return r
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
		# Bề ngang giữ nguyên hộp; chiều cao = số dòng thật × cao dòng (hộp có thể to hơn chữ khi dựng ngoài cây với phông mặc định 16 px).
		var lh := font.get_height(fs) + float(l.get_theme_constant("line_spacing"))
		var hh := minf(r.size.y, lh * float(l.get_line_count()))
		var yy := r.position.y
		if l.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
			yy += (r.size.y - hh) / 2.0
		elif l.vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
			yy += r.size.y - hh
		return Rect2(r.position.x, yy, r.size.x, hh)
	var lines := l.text.split("\n")
	var w := 0.0
	for line in lines:
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var h := font.get_height(fs) * lines.size()
	var x := r.position.x
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			x += (r.size.x - w) / 2.0
		HORIZONTAL_ALIGNMENT_RIGHT:
			x += r.size.x - w
	var y := r.position.y
	match l.vertical_alignment:
		VERTICAL_ALIGNMENT_CENTER:
			y += (r.size.y - h) / 2.0
		VERTICAL_ALIGNMENT_BOTTOM:
			y += r.size.y - h
	return Rect2(x, y, w, h)


static func _rs(r: Rect2) -> String:
	return "%.0f,%.0f %.0f×%.0f" % [r.position.x, r.position.y, r.size.x, r.size.y]
