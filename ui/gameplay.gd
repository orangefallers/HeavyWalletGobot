extends "res://ui/view.gd"

signal leave_requested(retry: bool)
signal settings_changed

const Market = preload("res://world/market.gd")
const Hud = preload("res://scenes/game/hud.tscn")
const Payment = preload("res://scenes/game/payment.tscn")
const PauseMenu = preload("res://scenes/game/pause_menu.tscn")

var market := Market.new()
var hud = Hud.instantiate()
var popup
var pause_layer
var session


func configure(game, difficult: bool) -> void:
	session = game
	add_child(market)
	market.mount(session, profile.enabled("prices"))
	market.arrived.connect(show_stall)
	market.pause_requested.connect(pause_game)
	add_child(hud)
	hud.recenter.connect(market.recenter)
	hud.pause_requested.connect(pause_game)
	hud.configure(1, difficult, session)


func show_stall(index: int) -> void:
	popup = Payment.instantiate()
	add_child(popup)
	popup.closed.connect(finish_close)
	popup.pause_requested.connect(pause_game)
	popup.display(index, session.stalls[index])


func finish_close() -> void:
	popup.queue_free()
	popup = null
	market.set_blocked(false)
	hud.refresh(session)


func _input(event: InputEvent) -> void:
	if session == null or session.paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_P]:
			get_viewport().set_input_as_handled()
			pause_game()


func pause_game() -> void:
	if session.paused:
		return
	session.paused = true
	market.set_blocked(true)
	if popup:
		popup.freeze(true)
	pause_layer = PauseMenu.instantiate()
	add_child(pause_layer)
	pause_layer.profile = profile
	pause_layer.resume_requested.connect(resume_game)
	pause_layer.leave_requested.connect(leave_requested.emit)
	pause_layer.settings_changed.connect(update_settings)
	pause_layer.show_pause()


func update_settings() -> void:
	settings_changed.emit()
	market.art.prices = profile.enabled("prices")
	market.art.queue_redraw()


func resume_game() -> void:
	pause_layer.queue_free()
	pause_layer = null
	session.paused = false
	market.set_blocked(popup != null)
	if popup:
		popup.freeze(false)
