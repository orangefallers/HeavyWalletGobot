extends Control

# Tiny pixel menu illustrations for Ningxia's twenty stalls.
const TYPES := ["cup","cake","roll","cake","cake","cup","bowl","cube","ball","leg",
	"shell","stick","leg","bowl","ball","bowl","stick","stick","leg","bowl"]
const COLORS := ["a7d977","f68c52","dd6451","cb8346","eead59","ff8b56","b56541",
	"e7a656","c48bc0","e69749","99b3bb","fff4d7","ce7236","e0a46d","ffb733",
	"9eb766","fff1cc","b8573f","f9ae51","ae6440"]
var index := 0


func _draw() -> void:
	var food := Color(COLORS[index])
	var light := food.lightened(0.33)
	var dark := food.darkened(0.4)
	var white := Color("fff2d7")
	draw_set_transform(Vector2.ZERO, 0, Vector2(4, 4))
	draw_rect(Rect2(2, 14, 12, 2), Color("121326"))
	match TYPES[index]:
		"cup":
			draw_rect(Rect2(9, 0, 1, 7), white)
			draw_rect(Rect2(4, 5, 8, 9), food)
			draw_rect(Rect2(6, 6, 1, 6), light)
			draw_rect(Rect2(3, 4, 10, 2), white)
		"stick", "leg":
			draw_rect(Rect2(7, 5, 2, 11), white)
			if TYPES[index] == "stick":
				for y in [1, 5, 9]:
					draw_rect(Rect2(5, y, 6, 4), dark)
					draw_rect(Rect2(4, y, 6, 3), food)
			else:
				draw_rect(Rect2(4, 2, 8, 10), dark)
				draw_rect(Rect2(2, 3, 12, 6), food)
				draw_rect(Rect2(4, 1, 8, 9), food)
				draw_rect(Rect2(5, 3, 3, 2), light)
		"roll", "cake":
			draw_rect(Rect2(1, 6, 14, 6), dark)
			draw_rect(Rect2(2, 4, 12, 6), food)
			draw_rect(Rect2(4, 3, 8, 2), light)
			draw_rect(Rect2(3, 8, 10, 1), white)
		_:
			for i in 3:
				draw_rect(Rect2(2 + i * 4, 5 - i % 2, 4, 5), food)
				draw_rect(Rect2(2 + i * 4, 5 - i % 2, 2, 2), light)
			draw_rect(Rect2(1, 9, 14, 2), white)
			draw_rect(Rect2(3, 11, 10, 3), Color("e65457"))
			draw_rect(Rect2(5, 14, 6, 1), white)
