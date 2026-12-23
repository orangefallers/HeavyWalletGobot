extends "res://ui/view.gd"

signal back_requested
signal changed


func display() -> void:
	screen("遊戲設定", "變更立即生效，自動儲存在此瀏覽器", back_requested.emit)
	var i := 0
	for key in SETTINGS:
		var state := "開啟" if profile.enabled(key) else "關閉"
		var area := Rect2(316, 252 + i * 88, 648, 66)
		button(SETTINGS[key] + "　　 " + state, area, toggle.bind(key), profile.enabled(key))
		i += 1


func toggle(key: String) -> void:
	profile.toggle(key)
	changed.emit()
	display()
