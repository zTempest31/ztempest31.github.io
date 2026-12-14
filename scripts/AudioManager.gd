extends Node

var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var current_track_key: String = ""

const TRACK_PATHS := {
	"ost1": "res://OST/ost.mp3",
	"phonk": "res://OST/Phonk.mp3",
	"ost2": "res://OST/ost2.mp3",
	"ost3": "res://OST/ost3.mp3",
	"phonkcalm": "res://OST/Phonkcalm.mp3",
	"lounge": "res://OST/Lounge.mp3",
	"tg1": "res://OST/TG1.mp3",
	"tg2": "res://OST/TG2.mp3",
	"tg3": "res://OST/TG3.mp3",
}

func _ready() -> void:
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Master"
	music_player.volume_db = -4.0
	music_player.finished.connect(_on_music_finished)
	add_child(music_player)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "Master"
	sfx_player.volume_db = -6.0
	add_child(sfx_player)

func _on_music_finished() -> void:
	if GameState.state.get("musicEnabled", true) and music_player.stream != null:
		music_player.play()

func sync_music_for_tab(active_tab: String) -> void:
	if not GameState.state.get("musicEnabled", true):
		music_player.stop()
		current_track_key = ""
		return

	var global_mode = str(GameState.state.get("ostPlayMode", "dynamic"))
	var target_key = "ost1"
	if global_mode != "dynamic" and TRACK_PATHS.has(global_mode):
		target_key = global_mode
	else:
		var overrides = GameState.state.get("tabOstOverrides", {})
		var tab_ov = str(overrides.get(active_tab, "auto")) if typeof(overrides) == TYPE_DICTIONARY else "auto"
		if tab_ov != "auto" and TRACK_PATHS.has(tab_ov):
			target_key = tab_ov
		else:
			match active_tab:
				"battle":
					if GameState.is_overcharged() or GameState.state.get("invasionActive", false):
						target_key = "phonk"
					elif GameState.state.get("reiatsuSuppressed", false):
						target_key = "phonkcalm"
					else:
						target_key = "ost1"
				"lounge":
					target_key = "lounge"
				"business":
					target_key = "phonkcalm"
				"relics", "lore":
					target_key = "ost2"
				"prestige":
					target_key = "ost3"
				_:
					target_key = "ost2"

	if target_key == current_track_key and music_player.playing:
		return

	var path = TRACK_PATHS.get(target_key, "res://OST/ost.mp3")
	if ResourceLoader.exists(path):
		var stream = load(path)
		if stream != null:
			current_track_key = target_key
			music_player.stream = stream
			music_player.play()

func play_sfx(kind: String) -> void:
	if GameState.state.get("muted", true):
		return
	if AudioServer.get_bus_index("Master") < 0:
		return
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = 44100.0
	gen.buffer_length = 0.12
	sfx_player.stream = gen
	sfx_player.play()
	var pb = sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		return
	var frames = int(gen.mix_rate * 0.08)
	var freq = 520.0
	match kind:
		"upgrade":
			freq = 760.0
		"boss":
			freq = 220.0
		"overcharge":
			freq = 940.0
		_:
			freq = 440.0
	for i in range(frames):
		var t = float(i) / gen.mix_rate
		var env = maxf(0.0, 1.0 - (float(i) / float(frames)))
		var sample = sin(TAU * freq * t) * 0.22 * env
		pb.push_frame(Vector2(sample, sample))
