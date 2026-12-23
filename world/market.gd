extends Control

signal arrived(index: int)
signal pause_requested

const Lanes = preload("res://world/lanes.gd")
const Walker = preload("res://world/walker.gd")
const Artwork = preload("res://world/market_art.gd")
const SPEED := 240.0
var lanes: Lanes
var art := Artwork.new()
var actor := Walker.new()
var session
var camera_offset := Vector2.ZERO
var following := true
var dragging := false
var drag_origin := Vector2.ZERO
var camera_origin := Vector2.ZERO
var pressed_shop := -1
var hover := -1
var target := -1
var blocked := false
var path := PackedVector2Array()
var waypoint := 0
var distance_walked := 0.0
var animation_time := 0.0


func mount(game, show_prices: bool, stage: int) -> void:
	lanes = Lanes.new(stage)
	session = game
	size = Lanes.VIEW
	clip_contents = true
	art.lanes = lanes
	art.stalls = session.stalls
	art.prices = show_prices
	art.show_behind_parent = true
	add_child(art)
	actor.position = lanes.spawn
	art.add_child(actor)
	recenter()
	# Frame the northern pair of station bays at spawn instead of empty corridors.
	if stage == 4:
		move_camera(actor.position - Vector2(640, 560))
	mouse_exited.connect(clear_pointer)


func set_blocked(value: bool) -> void:
	blocked = value
	dragging = false
	pressed_shop = -1
	clear_pointer()


func clear_pointer() -> void:
	hover = -1
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	queue_redraw()


func recenter() -> void:
	following = true
	move_camera(actor.position - Vector2(640, 380))


func move_camera(offset: Vector2) -> void:
	camera_offset = offset.clamp(Vector2.ZERO, lanes.bounds - Lanes.VIEW).round()
	art.position = -camera_offset
	queue_redraw()


func shop_at(point: Vector2) -> int:
	for index in lanes.shops:
		if lanes.shops[index].has_point(point + camera_offset) and not session.stalls[index].sold:
			return index
	return -1


func _gui_input(event: InputEvent) -> void:
	if blocked or session.paused:
		return
	if event is InputEventMouseMotion:
		if dragging:
			if event.position.distance_to(drag_origin) >= 4.0 or not following:
				following = false
				move_camera(camera_origin + drag_origin - event.position)
			return
		update_hover(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var index := shop_at(event.position)
		if event.pressed:
			pressed_shop = index
			dragging = index < 0
			drag_origin = event.position
			camera_origin = camera_offset
		else:
			var selected := not dragging and index >= 0 and index == pressed_shop
			dragging = false
			pressed_shop = -1
			if selected:
				go_to(index)
		accept_event()


func update_hover(point: Vector2) -> void:
	hover = shop_at(point)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hover >= 0 else Control.CURSOR_ARROW
	queue_redraw()


func go_to(index: int) -> void:
	var route := lanes.route(actor.position, index)
	if route.is_empty():
		return
	path = route
	waypoint = 1
	target = index
	recenter()
	if waypoint >= path.size():
		finish_walk()


func finish_walk() -> void:
	var index := target
	target = -1
	actor.pose(lanes.directions[index], 0)
	recenter()
	set_blocked(true)
	arrived.emit(index)


func _process(delta: float) -> void:
	if blocked or target < 0 or session.paused:
		return
	animation_time += delta
	var budget := SPEED * delta
	while budget > 0 and waypoint < path.size():
		var destination := path[waypoint]
		var direction := actor.position.direction_to(destination)
		var step := minf(budget, actor.position.distance_to(destination))
		actor.position = actor.position.move_toward(destination, step)
		budget -= step
		distance_walked += step
		actor.pose(direction, floori(distance_walked / 24.0) % 4)
		if actor.position.is_equal_approx(destination):
			actor.position = destination
			waypoint += 1
	if waypoint == path.size():
		finish_walk()
		return
	if following:
		move_camera(actor.position - Vector2(640, 380))
	if not dragging:
		update_hover(get_local_mouse_position())
	queue_redraw()


func _draw() -> void:
	if hover >= 0:
		var area: Rect2 = lanes.shops[hover]
		area.position -= camera_offset
		draw_rect(area.grow(3), Color("80ffe5"), false, 5)
	if target >= 0:
		var area: Rect2 = lanes.shops[target]
		var tip := area.get_center() - camera_offset - Vector2(0, 82 + sin(animation_time * 6) * 6)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-18, -20), tip + Vector2(18, -20)]), Color("ffdc48"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and session != null:
		pause_requested.emit()
