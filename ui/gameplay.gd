extends "res://ui/view.gd"

signal leave_requested(retry: bool)
signal settings_changed
signal select_requested
signal next_requested

const Result = preload("res://scenes/game/result.tscn")
const Market = preload("res://world/market.gd")
const Hud = preload("res://scenes/game/hud.tscn")
const Payment = preload("res://scenes/game/payment.tscn")
const PauseMenu = preload("res://scenes/game/pause_menu.tscn")

var market := Market.new()
var hud = Hud.instantiate()
var popup
var pause_layer
var session
var stage_number: int
var hard: bool
var bonus := 0
var current_stall := -1
var cleared := false
var record := false
var ended := false


func configure(game, number: int, difficult: bool) -> void:
	stage_number = number
	hard = difficult
	session = game
	add_child(market)
	market.mount(session, profile.enabled("prices"), number)
	market.arrived.connect(show_stall)
	add_child(hud)
	hud.recenter.connect(market.recenter)
	hud.pause_requested.connect(pause_game)
	hud.configure(number, difficult, session)


func _process(delta: float) -> void:
	if session == null:
		return
	var paying: bool = not ended and not session.paused and session.active >= 0
	var seconds: float = session.remaining if paying else 0.0
	GameAudio.update_countdown(seconds, delta)
	hud.animate_clock(seconds)


func _exit_tree() -> void:
	GameAudio.music.pitch_scale = 1.0


func show_stall(index: int) -> void:
	current_stall = index
	hud.center_button.hide()
	hud.set_inventory_visible(false)
	popup = Payment.instantiate()
	add_child(popup)
	popup.closed.connect(finish_close)
	popup.pause_requested.connect(pause_game)
	popup.clock_changed.connect(hud.refresh_clock.bind(session))
	popup.committed.connect(on_transaction)
	popup.timed_out.connect(show_result)
	popup.display(index, session, stage_number)


func on_transaction(time_bonus: int) -> void:
	hud.refresh(session)
	if cleared or session.completed != session.stalls.size():
		return
	# Commit once before the final animation, even if the player closes the tab.
	cleared = true
	bonus = time_bonus
	var prior := profile.ranks(stage_number, hard)
	record = prior.is_empty() or session.score > prior[0].points
	profile.record_clear(stage_number, hard, session.score, session.remaining)


func finish_close() -> void:
	if cleared:
		show_result()
		return
	popup.queue_free()
	popup = null
	market.art.icons[current_stall].visible = not session.stalls[current_stall].sold
	current_stall = -1
	market.art.queue_redraw()
	hud.center_button.show()
	hud.set_inventory_visible(true)
	market.set_blocked(false)
	hud.refresh(session)


func show_result() -> void:
	if ended:
		return
	ended = true
	GameAudio.play_effect("win" if cleared else "lose")
	market.set_blocked(true)
	if popup:
		popup.hide()
		popup.queue_free()
		popup = null
	# Expiry can also occur while focus loss synchronizes the clock.
	display_result.call_deferred()


func display_result() -> void:
	if not is_inside_tree():
		return
	var result = Result.instantiate()
	result.profile = profile
	add_child(result)
	result.retry.connect(leave_requested.emit.bind(true))
	result.home.connect(leave_requested.emit.bind(false))
	result.select_stage.connect(select_requested.emit)
	result.next_stage.connect(next_requested.emit)
	result.display(stage_number, hard, session, bonus, record)


func _input(event: InputEvent) -> void:
	if ended or session == null or session.paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_P]:
			get_viewport().set_input_as_handled()
			pause_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and session != null:
		pause_game()


func pause_game() -> void:
	if ended or session.paused:
		return
	if popup:
		popup.freeze(true)
		if ended:
			return
	session.paused = true
	market.set_blocked(true)
	# Focus notifications traverse the tree. Freeze now, attach UI after traversal.
	show_pause_layer.call_deferred()


func show_pause_layer() -> void:
	if not is_inside_tree() or ended or not session.paused or is_instance_valid(pause_layer):
		return
	pause_layer = PauseMenu.instantiate()
	add_child(pause_layer)
	pause_layer.profile = profile
	pause_layer.resume_requested.connect(resume_game)
	pause_layer.leave_requested.connect(leave_requested.emit)
	pause_layer.settings_changed.connect(update_settings)
	pause_layer.show_pause()


func update_settings() -> void:
	settings_changed.emit()
	hud.refresh(session)
	if popup:
		popup.refresh_paid_label()
	market.art.prices = profile.enabled("prices")
	market.art.queue_redraw()


func resume_game() -> void:
	if not session.paused or not is_instance_valid(pause_layer):
		return
	pause_layer.hide()
	pause_layer.queue_free()
	pause_layer = null
	session.paused = false
	market.set_blocked(popup != null)
	if popup:
		popup.freeze(false)
