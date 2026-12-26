extends Control

# One slot represents one denomination. Only a completed gesture changes the offer.
signal moved(coin: int, amount: int)

const FACE = preload("res://assets/fonts/NotoSansTC.ttf")
const INK := Color("171630")
const COLORS := {
	1: "d2d9eb", 5: "ffa169", 8: "b4eb54", 10: "ffda46",
	16: "f78ade", 50: "64dbff", 80: "ff9977", 100: "ff676f", 200: "65de87",
	500: "bc91ff", 800: "e5bf78", 1000: "719eff", 1600: "82ebbb",
	2000: "49e0ce", 5000: "ff84b6", 10000: "fff1c7",
}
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
			bg.bg_color = Color(COLORS[denomination])
			ghost.add_theme_stylebox_override("normal", bg)
			ghost.add_theme_color_override("font_color", INK)
			ghost.add_theme_font_size_override("font_size", 24)
			add_child(ghost)
		if dragging:
			ghost.position = event.position - Vector2(30, 22)


static func texture_for(coin: int) -> Texture2D:
	if coin >= 100:
		return preload("res://assets/pixel/note.png")
	return preload("res://assets/pixel/coin.png")


func _draw() -> void:
	var hot := quantity > 0 and (held or Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()))
	var tint := Color(COLORS[denomination])
	draw_rect(Rect2(Vector2.ZERO, size), Color("43395e") if hot else Color("302b49"))
	if hot:
		draw_rect(Rect2(Vector2.ZERO, size), tint, false, 2)
	var title_color := tint if quantity > 0 else Color("968da9")
	draw_string(FACE, Vector2(0, 24), str(denomination), HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, title_color)
	if quantity == 0:
		return
	var texture := texture_for(denomination)
	var shape := texture.get_size()
	var area := size - Vector2(8, 31)
	# Choose the largest non-overlapping grid for this denomination.
	var columns := 1
	var factor := 0.0
	for n in range(1, quantity + 1):
		var rows := ceili(float(quantity) / n)
		var fit := minf(area.x / (n * shape.x), area.y / (rows * shape.y))
		if fit > factor:
			factor = fit
			columns = n
	var cell := (shape * minf(factor, 1.0)).floor()
	var top := 26.0 + (area.y - ceili(float(quantity) / columns) * cell.y) / 2.0
	for i in quantity:
		var row := floori(float(i) / columns)
		var used := mini(columns, quantity - row * columns)
		var x := (size.x - used * cell.x) / 2.0 + (i % columns) * cell.x
		var pos := Vector2(x, top + row * cell.y).floor()
		draw_texture_rect(texture, Rect2(pos, cell), false, tint)
		var digits := str(denomination)
		var pixels := mini(18, floori(minf(cell.y * 0.46, cell.x * 1.05 / digits.length())))
		if pixels >= 10:
			draw_string(FACE, pos + Vector2(0, floorf(cell.y * 0.47 + pixels * 0.35)),
					digits, HORIZONTAL_ALIGNMENT_CENTER, cell.x, pixels, INK)
