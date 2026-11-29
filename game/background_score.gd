extends Node

const MOTIF := preload("res://audio/repeating_motif.ogg")
const ACCENTS := preload("res://audio/deadpan_accents.ogg")
const CROSSFADE_SECONDS := 1.5

var motif := AudioStreamPlayer.new()
var accents := AudioStreamPlayer.new()
var blend := 0.0
var level := 0.0
var motif_position := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	motif.stream = MOTIF
	accents.stream = ACCENTS
	for player in [motif, accents]:
		player.volume_db = -80.0
		add_child(player)
	motif.play()

func stop() -> void:
	set_process(false)
	for player in [motif, accents]:
		player.stop()
		player.stream = null

func _process(delta: float) -> void:
	var game = get_parent()
	var encounter: bool = not game.title_screen and (
		(game.room == game.MANAGER and game.flag("battle_started") and not game.flag("boss_win"))
		or (game.room == 5 and game.flag("rat_awake") and not game.flag("rat_win")))
	if encounter and not accents.playing:
		accents.play()
	elif not encounter and not motif.playing:
		motif.play(motif_position)

	blend = move_toward(blend, 1.0 if encounter else 0.0, delta / CROSSFADE_SECONDS)
	var target_db := -7.0
	if game.title_screen:
		target_db = -10.0
	elif game.room == 8 and not game.flag("green"):
		target_db = -26.0
	elif game.room == 10:
		target_db = -13.0 - 12.0 * game.ward_alpha
	elif game.modal or not game.dialogue.frame.is_empty() or (game.room == 6 and game.count_of("ad_phase") < 5):
		target_db = -13.0
	if game.print_ui.splash.visible or game.quit_dialog.visible:
		target_db = minf(target_db, -16.0)
	var target := db_to_linear(target_db)
	var smoothing := 0.16 if target < level else 0.4
	level = lerpf(level, target, 1.0 - exp(-delta / smoothing))

	motif.volume_db = linear_to_db(maxf(0.0001, level * cos(blend * PI / 2.0)))
	accents.volume_db = linear_to_db(maxf(0.0001, level * sin(blend * PI / 2.0)))
	if encounter and blend >= 1.0 and motif.playing:
		motif_position = fposmod(motif.get_playback_position(), MOTIF.get_length())
		motif.stop()
	elif not encounter and blend <= 0.0 and accents.playing:
		accents.stop()
