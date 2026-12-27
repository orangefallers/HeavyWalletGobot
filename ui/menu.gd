extends Control

const Game = preload("res://core/round.gd")
const Profile = preload("res://ui/profile.gd")
const Typeface = preload("res://assets/fonts/NotoSansTC.ttf")
const MainMenu = preload("res://scenes/menu/main_menu.tscn")
const StageSelect = preload("res://scenes/menu/stage_select.tscn")
const Settings = preload("res://scenes/menu/settings.tscn")
const Leaderboard = preload("res://scenes/menu/leaderboard.tscn")
const Guide = preload("res://scenes/tutorial/guide.tscn")
const Gameplay = preload("res://scenes/game/gameplay.tscn")

var profile := Profile.new()
var page: Control
var entering := false


func _ready() -> void:
	preload("res://core/english.gd").install(profile.language())
	fit_desktop_window()
	theme = Theme.new()
	var face := FontVariation.new()
	face.base_font = preload("res://assets/fonts/fusion/fusion-pixel-12px-proportional-zh_tw.ttf")
	face.fallbacks = [Typeface]
	theme.default_font = face
	apply_audio()
	home()


# Resize the native window only. The canvas and Web layout keep the same aspect.
func fit_desktop_window() -> void:
	if not OS.has_feature("pc") or OS.has_feature("web"):
		return
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED or window.is_embedded():
		return
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	var available := usable.size - Vector2i(32, 64)
	if available.x <= 0 or available.y <= 0:
		return
	var units := floori(minf(available.x / 16.0, available.y / 9.0))
	if window.size.x > available.x or window.size.y > available.y:
		window.size = Vector2i(16, 9) * maxi(1, units)
		window.position = usable.position + (usable.size - window.size) / 2


func apply_audio() -> void:
	GameAudio.configure(profile.enabled("music"), profile.enabled("effects"))


func clear_page() -> void:
	if page:
		remove_child(page)
		page.queue_free()
		page = null


func switch_to(scene: PackedScene):
	clear_page()
	var view = scene.instantiate()
	view.profile = profile
	page = view
	add_child(view)
	return view


func home() -> void:
	show_main_menu(false)


func show_main_menu(enter_guest: bool) -> void:
	GameAudio.select_stage(1)
	var view = switch_to(MainMenu)
	view.choose_difficulty.connect(difficulty)
	view.request_tutorial.connect(tutorial)
	view.open_ranks.connect(leaderboard)
	view.open_settings.connect(settings)
	if enter_guest:
		view.start_pressed()
	else:
		view.home()


func difficulty() -> void:
	GameAudio.select_stage(1)
	var view = switch_to(StageSelect)
	view.go_home.connect(home)
	view.selected.connect(enter)
	view.difficulty()


func enter(number: int, hard: bool) -> void:
	if hard and not profile.hard_unlocked():
		difficulty()
		return
	if entering or number < 1 or number > profile.unlocked():
		return
	entering = true
	var session := Game.new()
	var error := session.start(number, hard)
	entering = false
	if error != OK:
		difficulty()
		page.call("failed", hard)
	else:
		GameAudio.select_stage(number)
		var view = switch_to(Gameplay)
		view.settings_changed.connect(apply_audio)
		view.leave_requested.connect(leave_market.bind(number, hard))
		view.select_requested.connect(difficulty)
		view.next_requested.connect(enter.bind(number + 1, hard))
		view.configure(session, number, hard)


func leave_market(retry: bool, number: int, hard: bool) -> void:
	if retry:
		enter(number, hard)
	else:
		home()


func settings() -> void:
	var view = switch_to(Settings)
	view.back_requested.connect(home)
	view.changed.connect(apply_audio)
	view.display()


func leaderboard() -> void:
	var view = switch_to(Leaderboard)
	view.go_home.connect(home)
	view.leaderboard()


func tutorial(from_prompt: bool) -> void:
	if from_prompt:
		profile.acknowledge_prompt()
	var view = switch_to(Guide)
	view.go_home.connect(home)
	view.choose_difficulty.connect(after_tutorial.bind(from_prompt))
	view.begin(from_prompt)


func after_tutorial(from_prompt: bool) -> void:
	if from_prompt:
		difficulty()
	else:
		# Direct tutorial entry skipped the guest form.
		show_main_menu(true)
