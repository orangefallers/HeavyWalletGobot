extends "res://ui/view.gd"

signal accepted
signal back

const PlayerName = preload("res://core/player_name.gd")
const ERROR_COLOR := Color("ff8e86")

var segments: Array[ColorRect] = []
var field := LineEdit.new()
var meter: Label
var hint: Label
var start: Button


func display() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel(Rect2(0, 0, 1280, 720), Color("0b0a2380"), INK)
	panel(Rect2(226, 106, 828, 508))
	text_line("訪客模式", Rect2(270, 130, 740, 62), 36, GOLD)
	text_line("免登入，成績只保存在這個瀏覽器。", Rect2(266, 196, 748, 40), 21, MUTED)
	var caption := text_line("玩家暱稱（選填）", Rect2(294, 255, 490, 36), 21)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	meter = text_line("", Rect2(785, 255, 200, 36), 21, MINT)
	meter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	field.position = Vector2(290, 302)
	field.size = Vector2(700, 68)
	field.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	field.placeholder_text = tr("留空將以「訪客」署名")
	field.text = profile.nickname()
	field.clear_button_enabled = true
	field.keep_editing_on_text_submit = true
	field.add_theme_font_size_override("font_size", 27)
	field.add_theme_color_override("font_color", PAPER)
	field.add_theme_color_override("font_placeholder_color", MUTED)
	field.add_theme_color_override("caret_color", MINT)
	var border := box(INK, Color("625075"))
	border.content_margin_left = 18
	border.content_margin_right = 18
	field.add_theme_stylebox_override("normal", border)
	field.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, MINT, 3))
	add_child(field)
	hint = text_line("", Rect2(258, 384, 764, 40), 19)
	text_line("中文每字 3 格，英文字母和數字各 1 格。", Rect2(245, 425, 790, 38), 18, MUTED)
	button("‹  返回", Rect2(290, 498, 202, 65), back.emit)
	start = button("訪客遊玩", Rect2(515, 498, 475, 65), confirm, true)
	for i in PlayerName.LIMIT:
		var segment := ColorRect.new()
		segment.position = Vector2(291 + i * 23, 378)
		segment.size = Vector2(20, 4)
		segment.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(segment)
		segments.append(segment)
	field.text_changed.connect(refresh)
	refresh(field.text)
	field.grab_focus()
	field.edit()
	field.select_all()


func refresh(raw: String) -> void:
	var parsed := PlayerName.inspect(raw)
	meter.text = "%d / %d" % [parsed.units, PlayerName.LIMIT]
	start.disabled = not parsed.valid
	var tint := MINT if parsed.valid else ERROR_COLOR
	meter.add_theme_color_override("font_color", tint)
	for i in segments.size():
		segments[i].color = tint if i < parsed.units else Color("453c62")
	hint.add_theme_color_override("font_color", PAPER if parsed.valid else ERROR_COLOR)
	if parsed.invalid:
		hint.text = "只接受中文、英文字母和數字，請移除空格或符號。"
	elif not parsed.valid:
		hint.text = "暱稱超過 30 格，請縮短後再試。"
	else:
		hint.text = "最多 10 個中文字或 30 個英數字，可混合使用。"


# Deliberately use a button for submission. Enter belongs to the IME.
func confirm() -> void:
	if field.has_ime_text():
		return
	if profile.set_nickname(field.text):
		start.disabled = true
		accepted.emit()
	else:
		refresh(field.text)
