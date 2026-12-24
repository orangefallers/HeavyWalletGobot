extends Control

var target: Control
var time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	time += delta
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	var area := get_global_transform().affine_inverse() * target.get_global_rect()
	var yellow := Color("ffda53")
	draw_rect(area.grow(5), yellow, false, 3)
	var edge := area.position + Vector2(area.size.x / 2, -10 - 4 * sin(time * 6))
	draw_colored_polygon(PackedVector2Array([edge, edge + Vector2(-13, -14), edge + Vector2(13, -14)]), yellow)
