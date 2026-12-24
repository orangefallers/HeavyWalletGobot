extends Control

const Stages = preload("res://core/stages.gd")
const Profile = preload("res://ui/profile.gd")
const GOLD := Color("ffcc65")
const PAPER := Color("fff1cf")
const MINT := Color("77ebd0")
const INK := Color("15142e")
const MUTED := Color("bfb9d6")
const SETTINGS := {"prices": "地圖上顯示商品金額", "music": "背景音樂", "effects": "遊戲音效"}

var profile: Profile


func clear_view() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func box(fill: Color, edge: Color, width := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(6)
	style.shadow_color = Color("090a20ad")
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 5)
	return style


func panel(area: Rect2, fill := Color("171630f7"), edge := Color("625075")) -> void:
	var node := Panel.new()
	node.position = area.position
	node.size = area.size
	node.add_theme_stylebox_override("panel", box(fill, edge))
	add_child(node)


func text_line(content: String, area: Rect2, pixels := 24, tint := PAPER) -> Label:
	var node := Label.new()
	node.text = content
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", pixels)
	node.add_theme_color_override("font_color", tint)
	node.position = area.position
	node.size = area.size
	add_child(node)
	return node


# Godot translates plain labels automatically. Reformat live values on locale
# changes without rebuilding the payment screen or restarting its animations.
func formatted_line(pattern: String, values: Array, area: Rect2, pixels: int, tint := PAPER) -> Label:
	var label := text_line("", area, pixels, tint)
	label.set_meta("pattern", pattern)
	label.set_meta("values", values)
	update_line(label)
	return label


func update_line(label: Label) -> void:
	var args: Array = label.get_meta("values").duplicate()
	for i in args.size():
		if args[i] is String:
			args[i] = tr(args[i])
	label.text = tr(label.get_meta("pattern")) % args


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		for child in get_children():
			if child is Label and child.has_meta("pattern"):
				update_line(child)


func button(title: String, area: Rect2, action: Callable, primary := false) -> Button:
	var node := Button.new()
	node.text = title
	node.position = area.position
	node.size = area.size
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 23)
	node.add_theme_stylebox_override("normal", box(GOLD, PAPER) if primary else box(Color("302a50"), Color("78668e")))
	node.add_theme_stylebox_override("hover", box(MINT, PAPER))
	node.add_theme_stylebox_override("pressed", box(Color("49bfb3"), MINT))
	node.add_theme_stylebox_override("disabled", box(Color("24213b"), Color("423958")))
	node.add_theme_color_override("font_color", INK if primary else PAPER)
	node.add_theme_color_override("font_hover_color", INK)
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	node.pressed.connect(GameAudio.play_effect.bind("click"))
	node.pressed.connect(action)
	add_child(node)
	return node


func screen(title: String, subtitle: String, back: Callable) -> void:
	clear_view()
	panel(Rect2(126, 92, 1028, 548))
	text_line(title, Rect2(150, 113, 980, 66), 38, GOLD)
	text_line(subtitle, Rect2(150, 184, 980, 38), 20, MUTED)
	button("‹  返回", Rect2(177, 548, 150, 56), back)


static func score_color(points: int) -> Color:
	if points >= 100:
		return MINT
	if points >= 90:
		return GOLD
	if points >= 60:
		return Color("84bdff")
	if points > 50:
		return Color("ffa064")
	if points > 0:
		return Color("ff646d")
	return Color("aaa9b6") if points == 0 else Color("ff3249")


func mode_name(difficult: bool) -> String:
	return "困難" if difficult else "基本"
