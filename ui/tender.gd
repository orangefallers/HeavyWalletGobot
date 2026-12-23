extends Control

# One slot represents one denomination. Only a completed gesture changes the offer.
signal moved(coin: int, amount: int)

const FACE = preload("res://assets/fonts/NotoSansTC.ttf")
const INK := Color("171630")
const GOLD := Color("ffca63")
const MINT := Color("7ee6ce")
var denomination: int
var quantity := 0
var in_tray := false
var drop_area: Rect2
var held := false
var dragging := false
var origin: Vector2
var ghost: Label


func configure(coin: int, slot: Rect2, tray: bool, target: Rect2) -> void:
	denomination = coin
	position = slot.position
	size = slot.size
	in_tray = tray
	drop_area = target
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func update_count(count: int) -> void:
	quantity = count
	visible = not in_tray or count > 0
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if count > 0 else CURSOR_ARROW
	queue_redraw()


func release_hold() -> void:
	held = false
	dragging = false
	if ghost:
		ghost.queue_free()
		ghost = null
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if event.pressed:
			held = quantity > 0
			origin = event.position
			queue_redraw()
		elif held:
			var valid := drop_area.has_point(position + event.position) if dragging else Rect2(Vector2.ZERO, size).has_point(event.position)
			release_hold()
			if valid:
				moved.emit(denomination, -1 if in_tray else 1)
	elif event is InputEventMouseMotion and held and not in_tray:
		if not dragging and event.position.distance_to(origin) >= 6:
			dragging = true
			ghost = Label.new()
			ghost.text = "  $%d  " % denomination
			ghost.mouse_filter = MOUSE_FILTER_IGNORE
			ghost.z_index = 2
			var bg := StyleBoxFlat.new()
			bg.bg_color = GOLD
			ghost.add_theme_stylebox_override("normal", bg)
			ghost.add_theme_color_override("font_color", INK)
			ghost.add_theme_font_size_override("font_size", 24)
			add_child(ghost)
		if dragging:
			ghost.position = event.position - Vector2(30, 22)


func _draw() -> void:
	var hot := quantity > 0 and (held or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()))
	var tint := MINT if denomination >= 100 else GOLD
	if quantity == 0:
		tint = Color("807997")
	draw_rect(Rect2(Vector2.ZERO, size), Color("43395e") if hot else Color("302b49"))
	if hot:
		draw_rect(Rect2(Vector2.ZERO, size), tint, false, 2)
	var x := floorf(size.x / 2)
	if denomination >= 100:
		draw_rect(Rect2(x - 43, 11, 86, 44), tint.darkened(0.3))
		draw_rect(Rect2(x - 43, 8, 86, 43), tint)
		draw_rect(Rect2(x - 39, 12, 78, 35), INK, false, 1)
	else:
		draw_circle(Vector2(x, 32), 25, tint.darkened(0.35), true, -1, false)
		draw_circle(Vector2(x, 29), 25, tint, true, -1, false)
		draw_circle(Vector2(x, 29), 21, INK, false, 1, false)
	draw_string(FACE, Vector2(0, 37), str(denomination), HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, INK)
	draw_string(FACE, Vector2(0, 79), "× %d" % quantity, HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, tint)
