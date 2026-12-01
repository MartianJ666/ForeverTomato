extends Node

const TRACKS := {
	"repeating": preload("res://audio/repeating_motif.ogg"),
	"accents": preload("res://audio/deadpan_accents.ogg"),
	"wrong": preload("res://audio/familiar_wrong.ogg"),
	"askew": preload("res://audio/familiar_askew.ogg"),
	"home": preload("res://audio/four_note_motif.ogg"),
	"courtyard": preload("res://audio/four_note_motif_variant.ogg"),
	"street": preload("res://audio/stop_go_groove.ogg"),
	"urban": preload("res://audio/urban_evening.ogg"),
}
const CROSSFADE_SECONDS := 1.5
var players: Dictionary = {}
var weights: Dictionary = {}
var positions: Dictionary = {}
var current_track := ""
var level := 0.0
var cue_remaining := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id in TRACKS:
		var player := AudioStreamPlayer.new()
		player.stream = TRACKS[id]
		player.volume_db = -80.0
		add_child(player)
		players[id] = player
		weights[id] = 0.0
		positions[id] = 0.0

func stop() -> void:
	set_process(false)
	for player in players.values():
		player.stop()
		player.stream = null

func cue(seconds: float) -> void:
	cue_remaining = maxf(cue_remaining, seconds)

func choose_track(game) -> String:
	if game.title_screen: return "repeating"
	match game.room:
		game.MANAGER:
			return "accents" if game.flag("battle_started") and not game.flag("boss_win") else "repeating"
		5:
			return "accents" if game.flag("rat_awake") and not game.flag("rat_win") else "askew"
		1, 2: return "wrong"
		3, 4: return "askew"
		game.GARAGE, 6: return "urban"
		7: return "courtyard"
		8: return "street"
		9: return "home"
		10: return "askew" if game.ward_alpha > 0.05 else "home"
	return "repeating"

func _process(delta: float) -> void:
	var game = get_parent()
	current_track = choose_track(game)
	cue_remaining = maxf(0.0, cue_remaining - delta)
	var target_db := -7.0
	if game.title_screen:
		target_db = -10.0
	elif game.room == 8 and not game.flag("green"):
		target_db = -20.0
		if cue_remaining > 0.0 or (game.flags.get("road_method") == "tunnel" and not game.flag("torch")):
			target_db = -26.0
	elif game.room == 10:
		target_db = -13.0 - 6.0 * game.ward_alpha
	elif game.modal or not game.dialogue.frame.is_empty() or (game.room == 6 and game.count_of("ad_phase") < 5):
		target_db = -13.0
	if game.print_ui.splash.visible or game.quit_dialog.visible:
		target_db = minf(target_db, -16.0)
	var target := db_to_linear(target_db)
	var smoothing := 0.04 if cue_remaining > 0.0 else 0.16 if target < level else 0.4
	level = lerpf(level, target, 1.0 - exp(-delta / smoothing))

	for id in players:
		var player: AudioStreamPlayer = players[id]
		var selected: bool = id == current_track
		if selected and not player.playing:
			player.play(float(positions[id]))
		# Interpolate power so multiple fading tracks retain a balanced total level.
		weights[id] = move_toward(float(weights[id]), 1.0 if selected else 0.0, delta / CROSSFADE_SECONDS)
		player.volume_db = linear_to_db(maxf(0.0001, level * sqrt(float(weights[id]))))
		if not selected and is_zero_approx(float(weights[id])) and player.playing:
			positions[id] = fposmod(player.get_playback_position(), TRACKS[id].get_length())
			player.stop()
