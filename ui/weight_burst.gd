extends Control

# Separate random stream so cosmetics never affect prices or change.
const COLORS := [Color("ffcc65"), Color("77ebd0"), Color("ff789b"), Color("86caff"), Color("fff1cf")]
var pieces: Array[Dictionary] = []
var age := 0.0


func _init(reduced: int, perfect := false) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for side in [-1, 1]:
		for i in (46 if perfect else mini(16 + 3 * reduced, 46)):
			var origin := Vector2(640 + side * 286, rng.randf_range(364, 465))
			var velocity := Vector2(side * rng.randf_range(68, 340), -rng.randf_range(380, 790))
			if perfect and i % 2 == 0:
				origin = Vector2(rng.randf_range(0, 1280), 70)
				velocity = Vector2(side * 58, rng.randf_range(15, 205))
			pieces.append({
				"origin": origin,
				"velocity": velocity,
				"spin": rng.randf_range(7, 17) * side,
				"delay": rng.randf_range(0, 0.15),
				"color": COLORS[i % COLORS.size()],
				"star": i % 5 == 0,
			})


func advance(delta: float) -> void:
	if age < 1.5:
		age += delta
		queue_redraw()


func _draw() -> void:
	for piece in pieces:
		var t: float = age - piece.delay
		if t < 0 or age >= 1.5:
			continue
		var angle: float = t * piece.spin
		var pos: Vector2 = piece.origin + piece.velocity * t + Vector2(10 * sin(angle), 560 * t * t)
		if pos.y < 84 or pos.y > 710:
			continue
		var tint: Color = piece.color
		tint.a = clampf((1.5 - age) * 3, 0, 1)
		if pos.x > 350 and pos.x < 930:
			tint.a *= 0.25
		if piece.star:
			var arm := roundf(5 + 3 * absf(cos(angle)))
			draw_rect(Rect2(pos.round() - Vector2(2, arm), Vector2(4, arm * 2)), tint)
			draw_rect(Rect2(pos.round() - Vector2(arm, 2), Vector2(arm * 2, 4)), tint)
		else:
			draw_set_transform(pos.round(), snappedf(angle, PI / 4))
			var half := roundf(1 + 3 * absf(cos(angle)))
			draw_rect(Rect2(-half, -6, half * 2, 12), tint)
			draw_set_transform(Vector2.ZERO)
