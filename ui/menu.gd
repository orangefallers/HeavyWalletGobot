extends Control

signal stage_started(stage_number: int, difficult: bool, session: RefCounted)
signal tutorial_started(from_prompt: bool)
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
	theme = Theme.new()
	theme.default_font = Typeface
	apply_audio()
	home()


func apply_audio() -> void:
	for key in ["music", "effects"]:
		var index := AudioServer.get_bus_index(key)
		if index < 0:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, key)
		AudioServer.set_bus_mute(index, not profile.enabled(key))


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
	var view = switch_to(MainMenu)
	view.choose_difficulty.connect(difficulty)
	view.request_tutorial.connect(tutorial)
	view.open_ranks.connect(leaderboard)
	view.open_settings.connect(settings)
	view.home()


func difficulty() -> void:
	var view = switch_to(StageSelect)
	view.go_home.connect(home)
	view.selected.connect(enter)
	view.difficulty()


func enter(number: int, hard: bool) -> void:
	if entering or number < 1 or number > profile.unlocked():
		return
	entering = true
	var session := Game.new()
	var preview := number != 1 and not stage_started.has_connections()
	var error := session.start(number, hard, preview)
	entering = false
	if error != OK:
		difficulty()
		page.call("failed", hard)
	elif number == 1:
		var view = switch_to(Gameplay)
		view.settings_changed.connect(apply_audio)
		view.leave_requested.connect(leave_market.bind(number, hard))
		view.select_requested.connect(difficulty)
		view.next_requested.connect(enter.bind(number + 1, hard))
		view.configure(session, number, hard)
	elif preview:
		var preview_view = switch_to(StageSelect)
		preview_view.go_home.connect(home)
		preview_view.selected.connect(enter)
		preview_view.preview(number, hard, session)
	else:
		clear_page()
		stage_started.emit(number, hard, session)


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
		profile.mark_tutorial(false)
	if tutorial_started.has_connections():
		clear_page()
		tutorial_started.emit(from_prompt)
		return
	var view = switch_to(Guide)
	view.go_home.connect(home)
	view.choose_difficulty.connect(difficulty)
	view.guide(0, from_prompt)


func finish_tutorial() -> void:
	profile.mark_tutorial(true)
	difficulty()
