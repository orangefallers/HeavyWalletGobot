extends "res://ui/view.gd"

signal back_requested
signal changed


func display() -> void:
	screen("遊戲設定", "變更立即生效，設定自動儲存在本機", back_requested.emit)
	var i := 0
	for key in SETTINGS:
		var state := "開啟" if profile.enabled(key) else "關閉"
		var area := Rect2(316, 231 + i * 74, 648, 60)
		button(tr(SETTINGS[key]) + "    " + tr(state), area, toggle.bind(key), profile.enabled(key))
		i += 1
	var english := profile.language() == "en"
	button("繁體中文" if english else "✓  繁體中文", Rect2(316, 461, 316, 60), choose_language.bind("zh_TW"), not english)
	button("✓  English" if english else "English", Rect2(648, 461, 316, 60), choose_language.bind("en"), english)


func choose_language(locale: String) -> void:
	if profile.language() == locale:
		return
	profile.set_language(locale)
	TranslationServer.set_locale(locale)
	changed.emit()
	display()


func toggle(key: String) -> void:
	profile.toggle(key)
	changed.emit()
	display()
