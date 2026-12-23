extends Control

# One byte per row of an 8x8 silhouette, ordered by product ID.
const DESIGNS := [
	[ # Taipei
		"3c7e66667e3c2466", "1824183c7e3c3418", "00ff81a5bbff8100",
		"3c4281999981423c", "081c367eff7e3c00", "003c7c7eff030000",
		"666666667f3b0000", "008181ff66660000", "1824247e7e667e7e",
		"183c7eff18185830", "183cdbffe7ff6666", "183c7eff183c3c18",
		"3c7effe7e7ff7e3c", "0038ffbd9999bdff", "3c428181e7e76600",
		"0000ff81bd81ff00", "606078787eff00ff", "0000817e00240000",
		"7e425a427e526a7e", "101838bebeffffff",
	],
	[ # Summer festival
		"1824187e665a7e7e", "183c7e7e18101810", "81c3ffbd5a3c1800",
		"3c7effdb663c1800", "245a3c5a24902040", "3c7e7e5a7e7e3c18",
		"7e66667e66667e42", "183c7e5affbdff7e", "182442ffbd99ff7e",
		"00639c1818181800", "030f1e3c78f04080", "0038fdff7f3d0000",
		"18243c7effff7e00", "183c7eff7e3c183c", "187effbb7e3c0000",
		"0066ff66ff667e00", "244824817eff7e3c", "00666666777f3300",
		"81c37e3c7eff6666", "183c187e3cff6666",
	],
	[ # Digital world
		"0066ffffffff7e3c", "183c24243c3c3c3c", "247edbffdb7e2400",
		"0000ffadb5ff5500", "3c5a9da5b9d25a3c", "3c428199423c007e",
		"183cdbffe7c3ff00", "24567e7eff7e3c3c", "8080f8b87eff007e",
		"183c24667ec3e781", "060f1f3e7cf87000", "3c181824427e7e3c",
		"187effdb7e7e3c18", "3c42858d99a1423c", "70888870180c0e05",
		"1820107eff5aaa00", "e70766ff3c246600", "81ff99db7e3c3c24",
		"040a44907838183c", "183c66dbdb663c18",
	],
]
const PALETTES := [
	["ff73bf", "6fe6ed", "a995ff", "ffd265"],
	["ff836f", "ffbfce", "ffe7a6", "97ceba"],
	["4dfad6", "82a6ff", "c797ff", "ff9a72"],
]
var stage: int
var index: int


func _draw() -> void:
	var design: String = DESIGNS[stage - 2][index]
	var tint := Color(PALETTES[stage - 2][floori(index / 5.0)])
	for y in 8:
		var bits := design.substr(y * 2, 2).hex_to_int()
		for x in 8:
			if bits & (128 >> x):
				var pos := Vector2(4 + x * 7, 3 + y * 7)
				var color := tint.lightened(0.4) if y < 2 else tint
				draw_rect(Rect2(pos, Vector2(7, 7)), color)
				draw_rect(Rect2(pos + Vector2(0, 5), Vector2(7, 2)), tint.darkened(0.24))
