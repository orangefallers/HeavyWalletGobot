extends Node2D

const Snack = preload("res://ui/snack_icon.gd")
const Product = preload("res://ui/product_icon.gd")
const TILES = preload("res://assets/pixel/tiles.png")
@onready var face: Font = (get_parent() as Control).get_theme_default_font()
const DARK := Color("17152c")
const GOLD := Color("ffcf69")
const PAPER := Color("fff1cf")
const AWNINGS := ["cc4257", "247d83", "a45277", "ca623e", "4766a1"]
const THEMES := [
	["211c37","514361","423b55"],
	["1b1836","60487b","393456"],
	["283246","a67568","68535b"],
	["081529","176071","12344d"],
]
const SIGNS := [
	AWNINGS, ["e05299","36b8c7","9264dc","dc6785"],
	["c44544","415c93","d47376","9b534c"],
	["12baa6","608afb","b365db","dc8158"],
]
var lanes
var stalls: Array
var prices := true
var icons := {}


func _ready() -> void:
	# Reuse the payment illustrations at 40 world pixels on every sign.
	for index in lanes.shops:
		var icon = Snack.new() if lanes.stage == 1 else Product.new()
		if lanes.stage != 1:
			icon.stage = lanes.stage
		icon.index = index
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.position = lanes.shops[index].position + Vector2(14, 14)
		icon.scale = Vector2(0.625, 0.625)
		add_child(icon)
		icons[index] = icon


func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func caption(x: float, baseline: float, w: float, title: String, size: int, color: Color) -> void:
	var caption_text := tr(title)
	while size > 14 and face.get_string_size(caption_text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > w:
		size -= 1
	draw_string(face, Vector2(x, baseline), caption_text, HORIZONTAL_ALIGNMENT_CENTER, w, size, color)


func lamp(x: float, y: float) -> void:
	draw_circle(Vector2(x, y), 34, Color("fc67411b"))
	rect(x - 8, y - 20, 16, 40, DARK)
	rect(x - 12, y - 14, 24, 28, Color("e54442"))
	rect(x - 8, y - 14, 16, 28, Color("ff9751"))
	rect(x - 4, y - 14, 8, 28, GOLD)
	rect(x - 2, y + 20, 4, 10, GOLD)


func _draw() -> void:
	var palette: Array = THEMES[lanes.stage - 1]
	var padding: Vector2 = (lanes.VIEW - lanes.bounds).max(Vector2.ZERO) * 0.5
	draw_rect(Rect2(-padding, lanes.bounds + 2.0 * padding), Color(palette[0]))
	match lanes.stage:
		2: city_blocks()
		3: riverbanks()
		4: circuits()
	for edge in lanes.edges:
		var a: Vector2 = lanes.graph.get_point_position(edge.x)
		var b: Vector2 = lanes.graph.get_point_position(edge.y)
		var road := Rect2(a, b - a).grow(74 if lanes.stage == 1 else 56)
		draw_rect(road, Color(palette[1]))
		draw_rect(road.grow(-8), Color(palette[2]))
	for edge in lanes.edges:
		var a: Vector2 = lanes.graph.get_point_position(edge.x)
		var b: Vector2 = lanes.graph.get_point_position(edge.y)
		for j in range(0, int(a.distance_to(b)), 32):
			var center := a.move_toward(b, j)
			var tile := Rect2((lanes.stage - 1) * 32, 0, 32, 32)
			draw_texture_rect_region(TILES, Rect2(center - Vector2(16, 16), Vector2(32, 32)), tile)
	match lanes.stage:
		1: courtyards()
		2: plaza()
		3: bridges()
		4: portal()
	for index in lanes.shops:
		draw_shop(index, lanes.shops[index])


func courtyards() -> void:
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


func draw_shop(index: int, area: Rect2) -> void:
	var x := area.position.x
	var y := area.position.y
	var stall: Dictionary = stalls[index]
	var signs: Array = SIGNS[lanes.stage - 1]
	var style_index: int = floori(index / 5.0) if lanes.stage == 4 else index % signs.size()
	var accent := Color(signs[style_index])
	rect(x, y + 8, 268, 152, Color("100e23"))
	rect(x, y, 268, 148, DARK)
	rect(x + 6, y + 6, 256, 136, accent)
	rect(x + 10, y + 10, 248, 48, DARK)
	caption(x + 54, y + 42, 200, stall.product, 21, PAPER)
	match lanes.stage:
		1:
			for k in 10:
				rect(x + 4 + 26 * k, y + 60, 26, 26, PAPER if k % 2 else accent)
				rect(x + 6 + 26 * k, y + 86, 22, 6, Color("c8a181") if k % 2 else accent.darkened(0.3))
		2:
			rect(x + 10, y + 61, 248, 30, accent.darkened(0.65))
			for k in 12:
				rect(x + 20 + k * 19, y + 68, 12, 16, accent.lightened(0.38) if k % 3 else accent)
		3:
			for k in 6:
				rect(x + 11 + k * 41, y + 61, 38, 30, Color("293760"))
				rect(x + 27 + k * 41, y + 70, 7, 10, PAPER)
			rect(x + 4, y - 6, 260, 8, Color("60414b"))
		4:
			rect(x + 10, y + 62, 248, 28, DARK)
			for k in 19:
				rect(x + 20 + k * 12, y + 69, 8, 14, accent if k % 3 else accent.lightened(0.6))
	rect(x + 10, y + 94, 248, 44, DARK)
	caption(x + 12, y + 125, 58, "%02d" % (index + 1), 20, GOLD)
	var label := str(stall.label) if prices else "點擊選購"
	caption(x + 66, y + 126, 180, label, 26, PAPER)
	if stall.sold:
		draw_rect(area, Color("19152de6"))
		caption(x, y + 84, 268, "✓  已購買", 24, GOLD)


func city_blocks() -> void:
	for y in range(0, 2464, 48):
		for x in range(0, 2592, 96):
			rect(x, y, 92, 44, Color("25203e") if (x + y) % 5 else Color("2c2346"))
	for y in [470, 1500, 1820]:
		for x in [260, 1412]:
			rect(x, y, 920, 132, DARK)
			for i in 18:
				var h: int = 32 + i * 73 % 72
				rect(x + 22 + i * 49, y + 114 - h, 24, h, Color("774a89"))
				rect(x + 22 + i * 49, y + 114 - h, 24, 6, Color("ee79bc"))
	for i in 4:
		var y: int = [360, 936, 1704, 2280][i]
		caption(828, y - 136, 400, ["城市紀念品","街頭穿搭","文創選物","電子與運動"][i], 26, Color("69f7eb"))


func plaza() -> void:
	for x in [144, 1296, 2448]:
		for y in [360, 936, 1320, 1704, 2280]:
			for j in 5:
				rect(x - 44 + j * 19, y - 25, 10, 50, Color("8579a1"))
	rect(1358, 1169, 315, 80, Color("42ced3"))
	rect(1364, 1175, 303, 68, DARK)
	caption(1364, 1220, 303, "M   捷運出口", 26, PAPER)
	caption(850, 1210, 336, "台 北 商 圈", 30, Color("ff91ca"))


func riverbanks() -> void:
	rect(1090, 0, 220, 2304, Color("125273"))
	for n in 94:
		rect(1100 + n * 37 % 144, n * 25, 28 + n % 32, 4, Color("398da3"))
	for x in [1072, 1312]:
		rect(x, 0, 16, 2304, Color("896769"))
	for y in range(90, 2304, 128):
		for x in [1080, 1320]:
			lamp(x, y)
	for x in [516, 1780]:
		for y in [320, 760, 1056, 1390, 1930]:
			rect(x + 44, y + 36, 16, 70, Color("835253"))
			for j in 4:
				rect(x + j * 16, y + j * 9, 58, 48, Color("c15c7d"))
				rect(x + j * 16, y + j * 9, 46, 30, Color("f695ab"))
			rect(x + 36, y - 8, 38, 27, Color("ffbbbf"))


func bridges() -> void:
	for y in [576, 1728]:
		var tint := Color("e24640") if y == 576 else Color("bd7e54")
		for k in 17:
			rect(1064 + k * 16, y - 55, 14, 110, tint.darkened(0.32))
		for dy in [-60, 50]:
			rect(1056, y + dy, 288, 10, tint)
			for x in [1056, 1192, 1328]:
				rect(x, y + dy - 4, 16, 18, GOLD)
		caption(1096, y - 82, 208, "朱 橋" if y == 576 else "木 橋", 20, PAPER)
	for x in [908, 1072]:
		rect(x, 2180, 16, 100, Color("ea5146"))
	rect(872, 2176, 256, 16, Color("ea5146"))
	rect(856, 2164, 288, 12, DARK)


func circuits() -> void:
	for i in 400:
		rect(i * 137 % 2592, i * 247 % 2784, 3, 3, Color("406680"))
	for i in 4:
		var x: int = 400 + (i % 2) * 1120
		var y: int = 272 + (1344 if i >= 2 else 0)
		var neon := Color(SIGNS[3][i])
		rect(x + 56, y + 56, 560, 784, neon.darkened(0.83))
		for j in 8:
			rect(x + 98 + j * 24, y + 294, 4, 306, neon.darkened(0.55))
			rect(x + 94 + j * 24, y + 290 + j * 6, 12, 12, neon)
		rect(x + 72, y + 385, 232, 114, DARK)
		caption(x + 72, y + 435, 232, ["能源零件","未來裝備","補給導航","星艦機庫"][i], 25, neon)
		caption(x + 72, y + 474, 232, "SECTOR  0%d" % (i + 1), 19, PAPER)


func portal() -> void:
	for radius in [100, 84, 56]:
		draw_circle(lanes.spawn, radius, Color("5cead6"), false, 4)
	caption(1170, 1264, 252, "中央傳送台", 19, PAPER)
