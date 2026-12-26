extends Control

# The payment window advances this clock so pause and skip also stop the badge.
var count: int
var age := 0.0
var label := Label.new()
var tint: Color


func _init(combo: int) -> void:
	count = combo
	mouse_filter = MOUSE_FILTER_IGNORE
	position = Vector2(365, 133)
	size = Vector2(550, 41)
	tint = Color("77ebd0")
	if count >= 15:
		tint = Color("ffcc65")
	elif count >= 10:
		tint = Color("ce9cff")
	elif count >= 5:
		tint = Color("86caff")
	if count < 2:
		return
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.text = "%d COMBO" % count
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(317, 0)
	label.size = Vector2(205, 40)
	label.pivot_offset = label.size / 2
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", tint)
	if count >= 10:
		label.add_theme_color_override("font_shadow_color", Color(tint, 0.55))
		label.add_theme_constant_override("shadow_outline_size", 5)
	add_child(label)


func advance(delta: float) -> void:
	age += delta
	if count >= 2:
		var pulse := 0.08 * sin(age * 10) if count >= 10 else 0.0
		label.scale = Vector2.ONE * (1.0 + pulse + 0.23 * sin(14 * age) * exp(-6 * age))
		if count == 20:
			label.add_theme_color_override("font_color", Color.from_hsv(fposmod(age, 1.0), 0.56, 1.0))
	queue_redraw()


func _draw() -> void:
	var sparks := 4 if count < 5 else (10 if count < 15 else 18)
	for i in sparks:
		var side := -1 if i % 2 == 0 else 1
		var angle := age * 4 + i * 2.4
		var x := 275 + side * ((250 if count >= 2 else 165) + 18 * cos(angle))
		var y := 20 + 17 * sin(angle)
		var radius := roundf(2 + 4 * absf(sin(age * 7 + i)))
		var color := Color("ffcc65") if count < 5 or i % 3 == 0 else tint
		draw_rect(Rect2(x - radius, y - 1, radius * 2, 2), color)
		draw_rect(Rect2(x - 1, y - radius, 2, radius * 2), color)
