extends RefCounted

# North to south, one-based product numbers from STAGE_MAPS.svg.
const WEST := [1, 6, 4, 9, 15, 17, 5, 2, 14, 16]
const EAST := [3, 12, 19, 13, 18, 10, 7, 20, 8, 11]
const START := Vector2(752, 2100)
const SIZE := Vector2(1504, 2392)
const VIEW := Vector2(1280, 720)
const TEMP := 22
var graph := AStar2D.new()
var edges: Array[Vector2i] = []
var stops := {}
var shops := {}


func _init() -> void:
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
				shops[index] = Rect2(116 if side == 0 else 1120, pos.y - 98, 268, 152)
	for row in [0, 5, 10]:
		link(row, row + 11)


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
