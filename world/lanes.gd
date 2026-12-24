extends RefCounted

# North to south, one-based product numbers from STAGE_MAPS.svg.
const WEST := [1, 6, 4, 9, 15, 17, 5, 2, 14, 16]
const EAST := [3, 12, 19, 13, 18, 10, 7, 20, 8, 11]
const START := Vector2(752, 2100)
const SIZE := Vector2(1504, 2392)
# The market is clipped between the two HUD bars. All routes stay in world units.
const VIEW := Vector2(1600, 720)
const FOLLOW_ANCHOR := VIEW * 0.5 + Vector2(0, 20)
const TEMP := 1000
var stage: int
var spawn := START
var bounds := SIZE
var directions := {}
var nodes := {}
var graph := AStar2D.new()
var edges: Array[Vector2i] = []
var stops := {}
var shops := {}


func _init(number := 1) -> void:
	stage = number
	match stage:
		1: night_market()
		2: shopping_district()
		3: summer_festival()
		4: space_station()


func camera_origin(requested: Vector2) -> Vector2:
	var span := bounds - VIEW
	var centered := span.min(Vector2.ZERO) * 0.5
	return requested.clamp(centered, span.max(centered)).round()


func night_market() -> void:
	for side in 2:
		var order: Array = WEST if side == 0 else EAST
		for row in 11:
			var id: int = side * 11 + row
			var pos := Vector2(424 + side * 656, 180 + row * 192)
			graph.add_point(id, pos)
			if row > 0:
				link(id - 1, id)
			if row < 10:
				var index: int = order[row] - 1
				stops[index] = id
				directions[index] = Vector2.LEFT if side == 0 else Vector2.RIGHT
				shops[index] = Rect2(116 if side == 0 else 1120, pos.y - 98, 268, 152)
	for row in [0, 5, 10]:
		link(row, row + 11)


# Shared pixel coordinates are shared nodes, including crossroads.
func point(pos: Vector2) -> int:
	if not nodes.has(pos):
		var id := nodes.size()
		nodes[pos] = id
		graph.add_point(id, pos)
	return nodes[pos]


func street(origin: Vector2, axis: Vector2, offsets: Array) -> void:
	var last := -1
	for distance in offsets:
		var id := point(origin + axis * distance)
		if last >= 0:
			link(last, id)
		last = id


func shop(number: int, stop: Vector2, facing: Vector2) -> void:
	var index := number - 1
	stops[index] = point(stop)
	directions[index] = facing
	var center := stop + facing * (150 if facing.x == 0 else 208)
	shops[index] = Rect2(center - Vector2(134, 76), Vector2(268, 152))


func shopping_district() -> void:
	# Shift the counters clear of the three vertical streets.
	bounds = Vector2(2592, 2464)
	var origin := Vector2(144, 360)
	spawn = origin + Vector2(1152, 960)
	var products := [[1,2,3,4,5], [6,7,8,9,10], [11,12,13,14,20], [15,16,19,17,18]]
	var columns := [208, 576, 1360, 1728, 2096]
	var rows := [0, 576, 1344, 1920]
	for i in rows.size():
		var start := origin + Vector2(0, rows[i])
		street(start, Vector2.RIGHT, [0,208,576,1152,1360,1728,2096,2304])
		for j in columns.size():
			shop(products[i][j], start + Vector2(columns[j], 0), Vector2.UP)
	street(origin + Vector2(0, 960), Vector2.RIGHT, [0,1152,2304])
	for x in [0,1152,2304]:
		street(origin + Vector2(x, 0), Vector2.DOWN, [0,576,960,1344,1920])


func summer_festival() -> void:
	bounds = Vector2(2400, 2304)
	spawn = Vector2(1000, 2112)
	var products := [[1,2,3,4,5], [6,7,8,9,10], [11,12,13,14,16], [15,17,18,19,20]]
	var columns := [400, 1000, 1400, 2000]
	for i in columns.size():
		var x: int = columns[i]
		street(Vector2(x, 192), Vector2.DOWN, [0,192,384,576,960,1344,1536,1728,1920])
		for j in 5:
			shop(products[i][j], Vector2(x, 384 + 384 * j), Vector2.LEFT if i < 2 else Vector2.RIGHT)
	for y in [192,2112]:
		street(Vector2(400, y), Vector2.RIGHT, [0,600])
		street(Vector2(1400, y), Vector2.RIGHT, [0,600])
	for y in [576,1728]:
		street(Vector2(400, y), Vector2.RIGHT, [0,600,1000,1600])


func space_station() -> void:
	bounds = Vector2(2592, 2784)
	spawn = Vector2(1296, 1392)
	var origin := Vector2(400, 272)
	for x in [0,672,896,1120,1792]:
		street(origin + Vector2(x, 0), Vector2.DOWN, [0,448,896,1120,1344,1792,2240])
	for y in [0,896,1344,2240]:
		street(origin + Vector2(0, y), Vector2.RIGHT, [0,196,476,672,896,1120,1316,1596,1792])
	street(origin + Vector2(0, 1120), Vector2.RIGHT, [0,672,896,1120,1792])
	for i in 4:
		var corner := origin + Vector2(1120 * (i % 2), 1344 if i >= 2 else 0)
		var first: int = 1 + i * 5
		shop(first, corner + Vector2(196, 0), Vector2.DOWN)
		shop(first + 1, corner + Vector2(476, 0), Vector2.DOWN)
		shop(first + 2, corner + Vector2(672, 448), Vector2.LEFT)
		shop(first + 3, corner + Vector2(476, 896), Vector2.UP)
		shop(first + 4, corner + Vector2(196, 896), Vector2.UP)


func link(a: int, b: int) -> void:
	graph.connect_points(a, b)
	edges.append(Vector2i(a, b))


func route(origin: Vector2, index: int) -> PackedVector2Array:
	# Split the current road temporarily. Snapping to the nearest junction
	# on a retarget would allow cutting through a shop or backtracking.
	var nearest := graph.get_closest_point(origin)
	if graph.get_point_position(nearest).is_equal_approx(origin):
		return graph.get_point_path(nearest, stops[index])
	for edge in edges:
		var a := graph.get_point_position(edge.x)
		var b := graph.get_point_position(edge.y)
		var projection := Geometry2D.get_closest_point_to_segment(origin, a, b)
		if projection.distance_to(origin) > 0.01:
			continue
		graph.add_point(TEMP, origin)
		graph.connect_points(TEMP, edge.x)
		graph.connect_points(TEMP, edge.y)
		var path := graph.get_point_path(TEMP, stops[index])
		graph.remove_point(TEMP)
		return path
	return PackedVector2Array()
