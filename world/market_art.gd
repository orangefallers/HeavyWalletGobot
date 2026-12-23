extends Node2D

const FACE = preload("res://assets/fonts/NotoSansTC.ttf")
const DARK := Color("17152c")
const GOLD := Color("ffcf69")
const PAPER := Color("fff1cf")
const AWNINGS := ["cc4257", "247d83", "a45277", "ca623e", "4766a1"]
var lanes
var stalls: Array
var prices := true


func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func caption(x: float, baseline: float, w: float, title: String, size: int, color: Color) -> void:
	draw_string(FACE, Vector2(x, baseline), title, HORIZONTAL_ALIGNMENT_CENTER, w, size, color)


func lamp(x: float, y: float) -> void:
	draw_circle(Vector2(x, y), 34, Color("fc67411b"))
	rect(x - 8, y - 20, 16, 40, DARK)
	rect(x - 12, y - 14, 24, 28, Color("e54442"))
	rect(x - 8, y - 14, 16, 28, Color("ff9751"))
	rect(x - 4, y - 14, 8, 28, GOLD)
	rect(x - 2, y + 20, 4, 10, GOLD)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, lanes.SIZE), Color("211c37"))
	for edge in lanes.edges:
		var a: Vector2 = lanes.graph.get_point_position(edge.x)
		var b: Vector2 = lanes.graph.get_point_position(edge.y)
		var road := Rect2(a, b - a).grow(74)
		draw_rect(road, Color("514361"))
		draw_rect(road.grow(-8), Color("423b55"))
	for edge in lanes.edges:
		var a: Vector2 = lanes.graph.get_point_position(edge.x)
		var b: Vector2 = lanes.graph.get_point_position(edge.y)
		for j in range(0, int(a.distance_to(b)), 32):
			var center := a.move_toward(b, j)
			draw_rect(Rect2(center - Vector2(3, 3), Vector2(6, 6)), Color("8c728177"))
	for y in [180, 1140, 2100]:
		for x in range(512, 1000, 60):
			lamp(x, y - 68)
	# Dining courtyards occupy only the two blocks between cross streets.
	for y in [300, 1260]:
		rect(540, y, 424, 720, Color("16172e"))
		rect(552, y + 12, 400, 696, Color("302742"))
		for k in 14:
			rect(552, y + 12 + k * 50, 400, 2, Color("473454"))
		caption(552, y + 66, 400, "寧 夏 夜 市" if y == 300 else "雙 街 燈 籠 巷", 29, GOLD)
		for x in [644, 860]:
			for offset in [180, 376, 572]:
				var cy: int = y + offset
				for dy in [-76, 56]:
					rect(x - 34, cy + dy, 68, 20, Color("a04a52"))
				rect(x - 52, cy - 42, 104, 96, DARK)
				rect(x - 48, cy - 44, 96, 84, Color("925345"))
				rect(x - 48, cy - 44, 96, 8, Color("c57955"))
				for dx in [-24, 24]:
					draw_circle(Vector2(x + dx, cy), 14, PAPER)
					draw_circle(Vector2(x + dx, cy), 10, Color("e69754"))
		for x in [552, 952]:
			for k in 5:
				lamp(x, y + 76 + k * 143)
	for x in [512, 960]:
		rect(x, 2192, 32, 188, Color("b53246"))
	rect(464, 2188, 576, 28, DARK)
	rect(492, 2176, 520, 18, Color("357578"))
	rect(620, 2196, 264, 64, GOLD)
	rect(624, 2200, 256, 56, DARK)
	caption(624, 2241, 256, "寧 夏 夜 市", 30, GOLD)
	for index in lanes.shops:
		draw_shop(index, lanes.shops[index])


func draw_shop(index: int, area: Rect2) -> void:
	var x := area.position.x
	var y := area.position.y
	var stall: Dictionary = stalls[index]
	var accent := Color(AWNINGS[index % AWNINGS.size()])
	rect(x, y + 8, 268, 152, Color("100e23"))
	rect(x, y, 268, 148, DARK)
	rect(x + 6, y + 6, 256, 136, accent)
	rect(x + 10, y + 10, 248, 48, DARK)
	caption(x + 10, y + 43, 248, stall.product, 22, PAPER)
	for k in 10:
		rect(x + 4 + 26 * k, y + 60, 26, 26, PAPER if k % 2 else accent)
		rect(x + 6 + 26 * k, y + 86, 22, 6, Color("c8a181") if k % 2 else accent.darkened(0.3))
	rect(x + 10, y + 94, 248, 44, DARK)
	caption(x + 12, y + 125, 58, "%02d" % (index + 1), 20, GOLD)
	var label := str(stall.label) if prices else "點擊選購"
	caption(x + 66, y + 126, 180, label, 24, PAPER)
	if stall.sold:
		draw_rect(area, Color("19152de6"))
		caption(x, y + 84, 268, "✓  已購買", 24, GOLD)
