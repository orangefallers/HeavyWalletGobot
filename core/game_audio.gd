extends Node

const TRACKS := [
	preload("res://assets/audio/stage1.ogg"),
	preload("res://assets/audio/stage2.ogg"),
	preload("res://assets/audio/stage3.ogg"),
	preload("res://assets/audio/stage4.ogg"),
]
const SOUNDS := {
	"click": preload("res://assets/audio/click.ogg"),
	"step": preload("res://assets/audio/step.ogg"),
	"put": preload("res://assets/audio/put.ogg"),
	"take": preload("res://assets/audio/take.ogg"),
	"pay": preload("res://assets/audio/pay.ogg"),
	"change": preload("res://assets/audio/change.ogg"),
	"score": preload("res://assets/audio/score.ogg"),
	"tick": preload("res://assets/audio/tick.ogg"),
	"win": preload("res://assets/audio/win.ogg"),
	"lose": preload("res://assets/audio/lose.ogg"),
}

var music := AudioStreamPlayer.new()
var voices: Array[AudioStreamPlayer] = []
var cursor := 0
var unlocked := false
var music_enabled := false
var effects_enabled := false


func _ready() -> void:
	for bus in ["music", "effects"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	music.bus = &"music"
	music.volume_db = -10
	add_child(music)
	for i in 8:
		var voice := AudioStreamPlayer.new()
		voice.bus = &"effects"
		add_child(voice)
		voices.append(voice)


func configure(background: bool, effects: bool) -> void:
	music_enabled = background
	effects_enabled = effects
	if not effects:
		for voice in voices:
			voice.stop()
	sync_music()


func _input(event: InputEvent) -> void:
	if event.is_pressed() and (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch):
		unlocked = true
		set_process_input(false)
		sync_music()


func select_stage(number: int) -> void:
	music.pitch_scale = 1.0
	var track: AudioStreamOggVorbis = TRACKS[number - 1]
	if music.stream != track:
		track.loop = true
		music.stream = track
	sync_music()


func sync_music() -> void:
	if not music_enabled:
		music.stop()
	elif unlocked and music.stream and not music.playing:
		music.play()


# Change playback speed in place, preserving the current track and playhead.
func update_countdown(seconds: float, delta: float) -> void:
	var speed := 1.0
	if seconds > 0 and seconds <= 30:
		speed = 1.04 + 0.08 * (1.0 - seconds / 30.0)
		if seconds <= 10:
			speed += 0.08 * (1.0 - seconds / 10.0)
	music.pitch_scale = move_toward(music.pitch_scale, speed, delta * 0.45)


func play_effect(key: String, pitch := 1.0) -> void:
	if not unlocked or not effects_enabled:
		return
	var voice := voices[cursor]
	cursor = (cursor + 1) % voices.size()
	voice.stream = SOUNDS[key]
	voice.pitch_scale = pitch
	voice.volume_db = -10 if key == "step" else -2
	voice.play()
