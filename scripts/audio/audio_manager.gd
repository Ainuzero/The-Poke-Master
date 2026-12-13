extends Node

const SOUNDS := {
	"ui_click": preload("res://assets/audio/kenney_ui_audio/click.ogg"),
	"confirm": preload("res://assets/audio/kenney_ui_audio/confirm.ogg"),
	"cancel": preload("res://assets/audio/kenney_ui_audio/cancel.ogg"),
	"rollover": preload("res://assets/audio/kenney_ui_audio/rollover.ogg"),
	"footstep": preload("res://assets/audio/kenney_rpg_audio/footstep.ogg"),
	"base_occupied": preload("res://assets/audio/kenney_rpg_audio/door_open.ogg"),
	"panel_open": preload("res://assets/audio/kenney_rpg_audio/book_open.ogg"),
	"panel_close": preload("res://assets/audio/kenney_rpg_audio/book_close.ogg")
}

const SFX_PLAYER_COUNT := 8
const SETTINGS_PATH := "user://audio_settings.cfg"

var _sfx_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer
var _active_sfx: Dictionary = {}
var _next_player := 0

func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	var config := ConfigFile.new()
	var load_error := config.load(SETTINGS_PATH)
	if load_error == OK:
		GameState.settings.music = int(config.get_value("audio", "music", GameState.settings.music))
		GameState.settings.sfx = int(config.get_value("audio", "sfx", GameState.settings.sfx))
	elif load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not load audio settings: %s" % error_string(load_error))
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	add_child(_music_player)
	for _index in range(SFX_PLAYER_COUNT):
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_sfx_players.append(player)
	apply_settings(GameState.settings)

func apply_settings(settings: Dictionary) -> void:
	_set_bus_volume("Music", int(settings.get("music", 70)))
	_set_bus_volume("SFX", int(settings.get("sfx", 80)))

func save_settings(settings: Dictionary) -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", clampi(int(settings.get("music", 70)), 0, 100))
	config.set_value("audio", "sfx", clampi(int(settings.get("sfx", 80)), 0, 100))
	var save_error := config.save(SETTINGS_PATH)
	if save_error != OK:
		push_error("Could not save audio settings: %s" % error_string(save_error))

func play_sfx(sound_id: String) -> void:
	if not SOUNDS.has(sound_id):
		push_warning("Unknown sound effect: %s" % sound_id)
		return
	var active: AudioStreamPlayer = _active_sfx.get(sound_id)
	if active != null and active.playing:
		return
	var player := _next_available_player()
	player.stream = SOUNDS[sound_id]
	_active_sfx[sound_id] = player
	player.finished.connect(func():
		if _active_sfx.get(sound_id) == player:
			_active_sfx.erase(sound_id)
	, CONNECT_ONE_SHOT)
	player.play()

func play_music(stream: AudioStream, restart: bool = false) -> void:
	if stream == null:
		push_error("Cannot play a null music stream")
		return
	if _music_player.stream == stream and _music_player.playing and not restart:
		return
	_music_player.stream = stream
	_music_player.play()

func stop_music() -> void:
	_music_player.stop()

func _next_available_player() -> AudioStreamPlayer:
	for offset in range(_sfx_players.size()):
		var index := (_next_player + offset) % _sfx_players.size()
		if not _sfx_players[index].playing:
			_next_player = (index + 1) % _sfx_players.size()
			return _sfx_players[index]
	var player := _sfx_players[_next_player]
	player.stop()
	_next_player = (_next_player + 1) % _sfx_players.size()
	return player

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")

func _set_bus_volume(bus_name: String, percentage: int) -> void:
	var clamped_percentage := clampi(percentage, 0, 100)
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_error("Missing audio bus: %s" % bus_name)
		return
	AudioServer.set_bus_mute(bus_index, clamped_percentage == 0)
	AudioServer.set_bus_volume_db(
		bus_index,
		linear_to_db(maxf(float(clamped_percentage) / 100.0, 0.001))
	)
