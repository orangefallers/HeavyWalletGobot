extends Control

const SHEETS := [
	preload("res://assets/pixel/goods1.png"),
	preload("res://assets/pixel/goods2.png"),
	preload("res://assets/pixel/goods3.png"),
	preload("res://assets/pixel/goods4.png"),
]
var stage := 1
var index := 0


func _draw() -> void:
	var cell := Vector2(index % 5, floori(index / 5.0)) * 64
	draw_texture_rect_region(SHEETS[stage - 1], Rect2(0, 0, 64, 64), Rect2(cell, Vector2(64, 64)))
