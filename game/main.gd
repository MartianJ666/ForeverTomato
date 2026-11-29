extends Node2D

var save_path: String = "user://journey.json"
## Language preference is deliberately separate from journey.json.
## Set language_path = "" in a smoke test or preview to avoid touching user preferences.
var language_path: String = "user://language.cfg"
var language: String = "zh_CN"
var volume_percent := 100.0
var volume_dirty := false
var inline_copy: Dictionary = {}
const ROOMS = ["办公室 / OFFICE", "打卡走廊 / CLOCK CORRIDOR", "玻璃长廊 / GLASS HALL", "卫生间 / WASHROOM", "循环电梯 / LOOPING ELEVATOR", "杂物间 / STORAGE", "前台 / RECEPTION", "椅子庭院 / COURTYARD", "街道 / STREET", "家门 / DOORSTEP", "家 / HOME"]
const GOALS = ["找到够到高处开关的方法，再关灯离开。 / Reach the high switch, then leave.", "他只想下班。观察时钟，或与他对抗。 / He just wants to clock out. Observe or confront.", "窗外的月亮不太对劲。去卫生间找找线索。 / Something is wrong with the moon. Find the washroom.", "带上水桶、接水，别忘了沐浴露。 / Take a bucket, fill it, and collect the soap.", "循环不会自行结束。试着求助。 / The loop will not end by itself. Ask for help.", "让卡住的柜子松动，找到新的移动方式。 / Loosen the cabinet and find a new way to move.", "先听清他在说什么，再决定是否逃跑。 / Listen before deciding to run.", "想休息的椅子挡住去路。试试润滑或速度。 / Restless chairs block the way. Try soap or speed.", "红灯一直亮着。寻找行人按钮。 / An endless red light. Find the pedestrian button.", "有谁还记得你？ / Does someone still remember you?", "你已经到家了。 / You are home."]
const INTROS = ["18:15。下班了吗？该回家吃番茄了。\n18:15. Is work over? Time to go home for a tomato.", "17:59。他敲打的不是墙，是永远不到的下班时间。\n17:59. He hammers at a clock-out time that never arrives.", "太阳沉下去。另一颗红色的东西升了起来。\nThe sun sinks. Something red rises in its place.", "这里比记忆中的卫生间更像家。\nThis washroom feels more like home than you remember.", "地下二层。地下二层。地下二层……\nBasement two. Basement two. Basement two...", "旧东西也可以带你去新的地方。\nOld things can take you somewhere new.", "那个声音，似乎并不是在责备你。\nPerhaps that voice is not scolding you.", "连椅子都渴望休息。你又何尝不是。\nEven chairs long for rest. So do you.", "家就在对面。你不必抢在所有人之前。\nHome is across the road. You do not have to outrun everyone.", "猫抬起头，好像你从来没有离开过。\nThe cat looks up as if you never left.", "桌上放着一个番茄。今晚，你可以慢慢吃。\nA tomato waits on the table. Tonight, take your time."]
var room: int = 0
var flags: Dictionary = {}
var notes: Array = []
var limbs: Array = ["hand"]
var equipped: String = "hand"
var snapshot: Dictionary = {}
var x: float = 130.0
var elapsed: float = 0.0
var rewinds: int = 0
var shifts: int = 0
var hits: int = 0
var started: bool = false
var modal: bool = false
var last_modal_frame := -1
var window_cracked: bool = false
var title_screen: bool = true
var facing: float = 1.0
var font: SystemFont
var hud: Label
var hint: Label
var equipment: Label
var panel: PanelContainer
var body: Control
var moon: float = 0.0
var move_amount: float = 0.0
var transition: float = 0.0:
	set(value):
		transition = value
		print_ui.turn.advance(value if not title_screen else 0.0)
var renderer = preload("res://art_renderer.gd").new()
var room_title: Label
var limb_bar: HBoxContainer
var shade: ColorRect
var slot_signature: String = ""
var traffic_timer: float = -1.0
var objects: Array = []
var accent = Color("ee6b58")
var cream = Color("f0e2c9")

const ClockCopy := preload("res://clock_encounter_copy.gd")
var walk_velocity: float = 0.0
const JUMP_SPEED := 640.0
const JUMP_GRAVITY := 1400.0
var jump_height := 0.0
var jump_velocity := 0.0
var print_ui := preload("res://print_ui.gd").new()
var departure := preload("res://title_departure.gd").new()
var resume_processing := true
var pending_resume: Dictionary = {}
var quit_dialog := preload("res://quit_dialog.gd").new()

func _ready() -> void:
	inline_copy = JSON.parse_string(FileAccess.get_file_as_string("res://inline_copy.json"))
	load_language()
	get_window().title = tr_text("别挡我吃番茄！", "Move! I'm Eating Tomatoes!")
	print_ui.build(self)
	print_ui.root.add_child(departure)
	departure.z_index = 10
	departure.covered.connect(start_behind_red)
	departure.finished.connect(func(): set_process(resume_processing))
	print_ui.splash.rewound.connect(on_settings_rewound)
	print_ui.root.add_child(quit_dialog)
	get_tree().auto_accept_quit = false
	get_window().close_requested.connect(request_quit)
	show_title()

func tr_text(zh: String, en: String) -> String:
	if inline_copy.has(zh):
		return inline_copy[zh][1 if language == "en" else 0]
	return en if language == "en" else zh

func has_chinese(text: String) -> bool:
	for i in range(text.length()):
		var code = text.unicode_at(i)
		if code >= 0x3400 and code <= 0x9fff: return true
	return false

## Public renderer contract: paired source labels or alternating translated lines
## become one language. Already-localized text and proper names remain unchanged.
func localize(text: String) -> String:
	if inline_copy.has(text):
		return inline_copy[text][1 if language == "en" else 0]
	if text == "17:59 / Clock": return tr_text("17:59 / 时钟", "17:59 / Clock")
	var lines = text.split("\n")
	var result: Array[String] = []
	var i = 0
	while i < lines.size():
		var line: String = lines[i]
		if has_chinese(line) and line.contains(" / "):
			var pair = line.split(" / ", true, 1)
			result.append(tr_text(pair[0], pair[1]) if not has_chinese(pair[1]) else line)
		elif has_chinese(line) and i + 1 < lines.size() and not lines[i + 1].is_empty() and not has_chinese(lines[i + 1]):
			result.append(tr_text(line, lines[i + 1]))
			i += 1
		else:
			result.append(line)
		i += 1
	return "\n".join(result)

func load_language() -> void:
	if language_path.is_empty(): return
	var config = ConfigFile.new()
	if config.load(language_path) == OK:
		var saved = str(config.get_value("display", "language", "zh_CN"))
		language = saved if saved in ["zh_CN", "en"] else "zh_CN"
		set_volume(float(config.get_value("audio","volume",100.0)))
		volume_dirty = false
		if config.get_value("display","fullscreen",false): get_window().mode = Window.MODE_FULLSCREEN

func set_volume(value: float) -> void:
	volume_percent = clampf(value,0,100)
	AudioServer.set_bus_mute(0,volume_percent == 0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.0001,volume_percent/100.0)))
	volume_dirty = true

func save_preferences() -> void:
	if language_path.is_empty(): return
	var config := ConfigFile.new()
	config.set_value("display","language",language)
	config.set_value("display","fullscreen",get_window().mode == Window.MODE_FULLSCREEN)
	config.set_value("audio","volume",volume_percent)
	if config.save(language_path) == OK: volume_dirty = false

func _exit_tree() -> void:
	if volume_dirty: save_preferences()

func set_language(value: String) -> void:
	if value not in ["zh_CN", "en"]: return
	language = value
	get_window().title = tr_text("别挡我吃番茄！", "Move! I'm Eating Tomatoes!")
	save_preferences()
	slot_signature = ""
	settings()
	_process(0.0)

func open_panel(title: String, text: String, choices: Array) -> void:
	if volume_dirty: save_preferences()
	print_ui.show(title, text, choices)

func close_panel() -> void:
	if volume_dirty: save_preferences()
	if modal: last_modal_frame = Engine.get_frames_drawn()
	window_cracked = false
	modal = false
	shade.hide()
	print_ui.splash.hide()
	print_ui.clear_settings_underlay()
	panel.hide()

func say(text: String) -> void:
	open_panel("番茄低语 / TOMATO WHISPERS", text, [["继续 / Continue", close_panel]])

func show_title() -> void:
	title_screen = true
	open_panel("FOREVER TOMATO", tr_text("18:15 打卡下班，回家吃番茄。", "18:15 Clocked out. Going home for a tomato."), [["新游戏 / New Game", depart_title], ["继续游戏 / Resume", resume_title], ["设置与控制 / Settings & Controls", settings], ["退出游戏 / Quit", request_quit]])

func request_quit() -> void:
	quit_dialog.present(language,localize("退出游戏 / Quit"))

func resume_title() -> void:
	if departure.visible or not title_screen: return
	var data := read_saved_game()
	if not data.is_empty(): depart_title(data)

func depart_title(data: Dictionary = {}) -> void:
	if departure.visible or not title_screen: return
	pending_resume = data
	resume_processing = is_processing()
	set_process(false)
	departure.play(renderer.title_press,elapsed,not data.is_empty())
	var fade := panel.create_tween()
	fade.tween_property(panel,"modulate:a",0.18,0.50).set_delay(0.18).set_trans(Tween.TRANS_SINE)
	queue_redraw()

func start_behind_red() -> void:
	if pending_resume.is_empty(): new_game()
	else:
		apply_saved_game(pending_resume)
		pending_resume = {}
	print_ui.update()
	queue_redraw()

func settings() -> void:
	var help_text = tr_text("A/D 或 ← →  移动     F  交互     1–4  装备\nShift  切换     R  回溯     Tab  笔记     Esc  暂停\nF11  全屏", "A/D or ← →  Move     F  Interact     1–4  Equip\nShift  Cycle     R  Rewind     Tab  Notes     Esc  Pause\nF11  Fullscreen")
	open_panel("设置 / SETTINGS", help_text, [["简体中文", func(): set_language("zh_CN")], ["English", func(): set_language("en")], ["切换全屏 / Toggle fullscreen", toggle_fullscreen], ["返回 / Back", leave_settings]])

func leave_settings() -> void:
	print_ui.splash.closing = true

func on_settings_rewound() -> void:
	if title_screen: show_title()
	else: pause_menu()

func toggle_fullscreen() -> void:
	var mode = DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
	save_preferences()

func new_game() -> void:
	flags = {}
	notes = []
	limbs = ["hand"]
	equipped = "hand"
	rewinds = 0
	shifts = 0
	started = true
	title_screen = false
	room = -1
	enter_room(0)

func state() -> Dictionary:
	return {
		"room": room, "flags": flags.duplicate(true), "notes": notes.duplicate(),
		"limbs": limbs.duplicate(), "equipped": equipped, "rewinds": rewinds, "shifts": shifts,
		"x": x, "facing": facing, "hits": hits, "traffic_timer": traffic_timer,
	}

func save_game() -> void:
	var pending_path := save_path + ".tmp"
	var backup_path := save_path + ".bak"
	var payload := JSON.stringify({"version": 3, "state": state(), "snapshot": snapshot}, "", true, true)
	var file := FileAccess.open(pending_path, FileAccess.WRITE)
	if file == null:
		push_warning("Could not open temporary save (%s)" % FileAccess.get_open_error())
		return
	file.store_string(payload)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK or FileAccess.get_file_as_string(pending_path) != payload:
		push_warning("Could not verify temporary save")
		return
	# A damaged primary must not replace the last readable backup.
	if not _read_save(save_path).is_empty():
		var backup_error := DirAccess.rename_absolute(save_path, backup_path)
		if backup_error != OK:
			push_warning("Could not rotate save backup (%s)" % backup_error)
			return
	var replace_error := DirAccess.rename_absolute(pending_path, save_path)
	if replace_error != OK:
		push_warning("Could not replace save (%s)" % replace_error)

func load_game() -> void:
	var data := read_saved_game()
	if not data.is_empty(): apply_saved_game(data)

func read_saved_game() -> Dictionary:
	var backup_path := save_path + ".bak"
	var data := _read_save(save_path)
	if data.is_empty():
		data = _read_save(backup_path)
	if data.is_empty():
		if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(backup_path):
			open_panel("没有存档 / NO SAVE", "开始一段新的旅程吧。\nStart a new journey.", [["返回 / Back", show_title]])
		else:
			open_panel("存档无法读取 / SAVE UNREADABLE", "可以重新开始旅程。\nYou can start a new journey.", [["返回 / Back", show_title]])
		return {}
	return data

func apply_saved_game(data: Dictionary) -> void:
	restore(data.state)
	walk_velocity = 0.0
	move_amount = 0.0
	var saved_snapshot: Variant = data.get("snapshot")
	snapshot = saved_snapshot.duplicate(true) if _valid_save_state(saved_snapshot) else state()
	started = true
	title_screen = false
	build_objects()
	close_panel()

func restore(s: Dictionary) -> void:
	land()
	room = clampi(int(s.get("room", 0)), 0, 12)
	flags = s.get("flags", {}).duplicate(true)
	notes = s.get("notes", []).duplicate()
	limbs = s.get("limbs", ["hand"]).duplicate()
	if limbs.is_empty():
		limbs.append("hand")
	equipped = s.get("equipped", "hand")
	if not limbs.has(equipped):
		equipped = limbs[0]
	rewinds = int(s.get("rewinds", 0))
	shifts = int(s.get("shifts", 0))
	x = float(s.get("x", 130.0))
	facing = float(s.get("facing", 1.0))
	hits = int(s.get("hits", 0))
	var legacy_timer := 0.0 if flags.get("button", false) and not flags.get("green", false) else -1.0
	traffic_timer = float(s.get("traffic_timer", legacy_timer))

func _read_save(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = parser.data
	if not data is Dictionary:
		return {}
	var version: Variant = data.get("version", 1)
	# JSON decodes numbers as floats, so use numeric equality rather than Array.has().
	if not (version is float or version is int) or (version != 1 and version != 2 and version != 3):
		return {}
	return data if _valid_save_state(data.get("state")) else {}

func _valid_save_state(s: Variant) -> bool:
	if not s is Dictionary or not s.has("room"):
		return false
	for key in ["room", "rewinds", "shifts", "x", "facing", "hits", "traffic_timer"]:
		if not s.has(key):
			continue
		var value: Variant = s[key]
		if not (value is float or value is int) or not is_finite(float(value)):
			return false
	if not s.get("flags", {}) is Dictionary or not s.get("equipped", "hand") is String:
		return false
	for key in ["notes", "limbs"]:
		var entries: Variant = s.get(key, [])
		if not entries is Array:
			return false
		for entry in entries:
			if not entry is String:
				return false
	return true

func intro() -> String:
	return localize(INTROS[room])

func enter_room(index: int) -> void:
	var returning := (room in [1,2,3,6,7] and index==room-1) or (room in [5,12] and index==4) or (room==7 and index==12)
	if not departure.visible: begin_turn(returning)
	land()
	room = index
	transition = 0.0 if departure.visible else 1.0
	walk_velocity = 0.0
	move_amount = 0.0
	facing = -1.0 if returning else 1.0
	x = 1100.0 if returning else 130.0
	hits = 0
	traffic_timer = -1
	snapshot = state()
	build_objects()
	save_game()
	say(intro())

func begin_turn(backwards: bool) -> void:
	var can_capture := room >= 0 and not modal and Engine.get_frames_drawn() > last_modal_frame
	print_ui.turn.start(backwards,can_capture)

func rewind_room() -> void:
	window_cracked = false
	begin_turn(true)
	transition = 1.0
	var remembered = notes.duplicate()
	var count = rewinds + 1
	var total_shifts = shifts
	restore(snapshot)
	notes = remembered
	rewinds = count
	shifts = total_shifts
	walk_velocity = 0.0
	move_amount = 0.0
	build_objects()
	save_game()
	say("你回到这段记忆的开头。纸条上的话还在脑中。\nYou return to the start of this memory. The notes remain with you.")

func pause_menu() -> void:
	open_panel("暂停 / PAUSED", "路还在。你可以休息。\nThe road will wait. You can rest.", [["继续 / Resume", close_panel], ["回溯当前场景 / Rewind this room", rewind_room], ["设置 / Settings", settings], ["保存并回到标题 / Save and return to title", func(): save_game(); show_title()]])

func add_note(id: String, text: String) -> void:
	if not notes.has(id): notes.append(id)
	flags["note_" + id] = true
	save_game()
	say(text)

func show_notes() -> void:
	var text = tr_text("已收集 %d / 6 条线索\n\n", "Clues collected: %d / 6\n\n") % notes.size()
	var entries = {"clock": "下班时间是 18:00。 / Clock-out is at 18:00.", "moon": "观察记录：患者将治疗室称为办公室。 / Observation: the patient calls the therapy room an office.", "bell": "需要帮助时，请按铃。 / Ring when you need help.", "reception": "今日治疗结束，请回家休息。 / Today's session is over. Please go home and rest.", "crossing": "按下行人按钮，等待三秒。 / Press the pedestrian button and wait three seconds.", "name": "门牌与病历上，是同一个名字。 / The doorplate and patient record bear the same name."}
	for id in notes:
		text += "• " + localize(str(entries.get(id, id))) + "\n\n"
	if notes.is_empty(): text += localize("还没有找到纸条。 / No notes found yet.")
	open_panel("工作笔记 / FIELD NOTES", text, [["返回 / Back", close_panel]])

func build_objects() -> void:
	objects = []
	match room:
		0:
			obj("tomato", 210, "番茄玩偶 / Tomato", "tomato")
			obj("tart", 450, "年终奖 / Bonus", "cabinet")
			obj("switch", 770, "高处开关 / High switch", "switch", 323)
		1:
			obj("clock_note", 240, "纸条 / Note", "note")
			obj("clock", 540, "17:59 / Clock", "clock", 299)
			obj("anomaly", 790, "打卡者 / Clock-puncher", "monster")
			obj("hammer", 950, "锤子 / Hammer", "hammer")
		2:
			obj("window", 650, "窗户 / Window", "window")
		3:
			obj("bucket", 250, "水桶 / Bucket", "bucket")
			obj("tap", 550, "水龙头 / Tap", "tap")
			obj("soap", 830, "沐浴露 / Soap", "soap", 370)
		4:
			obj("bell_note", 260, "告示 / Notice", "note")
			obj("floor", 530, "楼层按钮 / Floor", "switch")
			obj("bell", 820, "求助铃 / Help bell", "bell")
		5: obj("cabinet", 580, "卡住的柜子 / Stuck cabinet", "cabinet")
		6:
			obj("reception_note", 320, "登记表 / Register", "note")
			obj("speaker", 740, "喇叭头 / Speaker", "speaker")
		7: obj("chairs", 700, "拦路椅 / Blocking chairs", "chairs")
		8:
			obj("crossing_note", 250, "行人说明 / Instructions", "note")
			obj("crossing", 500, "行人按钮 / Pedestrian button", "traffic")
		9:
			obj("name", 340, "门牌 / Doorplate", "note")
			obj("cat", 750, "猫 / Cat", "cat")
		10: obj("eat", 680, "晚餐 / Supper", "tomato")
	if room < 10: obj("exit", 1150, "前进 / Continue", "door")

func obj(id: String, pos: float, text: String, kind: String, target_y := 0.0) -> void:
	objects.append({"id": id, "x": pos, "text": text, "kind": kind, "target_y":target_y})

func can_reach(item: Dictionary) -> bool:
	if item.id in ["switch","clock"]: return equipped == "tart" or flags.get("left","") == "tart"
	if item.target_y == 0: return true
	var reach := 183.0 if equipped == "tart" or flags.get("left","") == "tart" else 154.0
	return ForeverTomatoArt.FLOOR - jump_height - reach <= float(item.target_y)

func nearest() -> Dictionary:
	var best: Dictionary = {}
	var distance = 110.0
	for item in objects:
		if renderer._collected(item, flags): continue
		if item.id == "cart" and flags.has("roast_remaining"): continue
		if item.kind=="traffic" and (flags.has("road_method") or item.id!=["crossing","crossing1","crossing2",""][clampi(int(flags.get("crossings",0)),0,3)]): continue
		var d = absf(x - float(item.x))
		if item.target_y > 0 and d > 55.0: continue
		if d < distance:
			distance = d
			best = item
	return best

func acquire(id: String) -> void:
	if not limbs.has(id): limbs.append(id)
	equipped = id
	shifts += 1

func limb_name(id: String) -> String:
	return localize(str({"hand": "原装手 / Hand", "tart": "长蛋挞 / Long tart", "hammer": "锤子 / Hammer", "wheel": "轮胎腿 / Wheel leg"}.get(id, id)))

func interact(id: String) -> void:
	match id:
		"tomato":
			flags.doll = true
			say("获得番茄玩偶。按 R 回溯本场景，保留笔记。\nTomato acquired. Press R to rewind this room while keeping your notes.")
		"tart":
			if not flags.get("tart", false):
				flags.tart = true
				acquire("tart")
			say("180cm 年终奖。已装备：长、脆、勉强算一只手。\nA 180 cm bonus. Equipped: long, fragile, technically a hand.\n按数字键切换肢体。 / Use number keys to switch limbs.")
		"switch":
			if equipped == "tart" or flags.get("left","") == "tart":
				flags.dark = true
				say("灯灭了。时钟终于不再盯着你。\nLights out. The clocks finally stop staring.")
			else: say("太高了。需要一只很长的手。\nToo high. You need a very long arm.")
		"clock_note": add_note("clock", "排班表：18:00 下班。别让他再等了。\nSchedule: clock out at 18:00. Do not make him wait.")
		"clock":
			if equipped == "tart" or flags.get("left","") == "tart":
				flags.resolved = true
				flags.peaceful = true
				say("18:00。他放下锤子，终于走了。\n18:00. He puts down the hammer and finally leaves.")
			else: say("时针很高。长蛋挞可以够到它。\nThe clock hand is high up. The long tart can reach it.")
		"anomaly": show_clock_encounter()
		"hammer":
			if flags.get("resolved", false):
				acquire("hammer")
				flags.hammer = true
				say("获得锤子：短、坚硬。\nHammer acquired: short and solid.")
			else: say("锤子仍在他手里。\nHe is still holding it.")
		"moon_note": add_note("moon", "观察记录：患者将治疗室称为办公室。签名：番茄医生。\nObservation: the patient calls the therapy room an office. Signed: Dr. Tomato.")
		"window":
			open_panel("玻璃之外 / BEYOND THE GLASS", "巨大的番茄照亮夜空。这里很高。\nA giant tomato lights the sky. It is a long way down.", [["离开窗边 / Step away", close_panel], ["砸窗并跳下（回溯） / Break and jump (rewind)", func():
				if equipped != "hammer": say("玻璃纹丝不动。需要锤子。\nThe glass does not move. You need a hammer.")
				else:
					window_cracked = true
					open_panel("确认坠落 / CONFIRM FALL", "这条路没有出口。番茄会将你带回场景入口。\nThere is no exit here. The tomato will rewind this room.", [["回到窗边 / Stay", close_panel], ["跳下并回溯 / Jump and rewind", rewind_room]])]])
		"bucket":
			flags.bucket = true
			say("拿到空桶。可以到水龙头接水。\nEmpty bucket acquired. Fill it at the tap.")
		"tap":
			if flags.get("bucket", false):
				flags.water = true
				say("桶里装满了水。\nThe bucket is full.")
			else: say("水流过手指。需要一个容器。\nWater slips through your fingers. Find a container.")
		"soap":
			flags.soap = true
			say("获得沐浴露：润滑。关键用途不会耗尽。\nSoap acquired: slippery. Enough for every essential puzzle.")
		"bell_note": add_note("bell", "需要帮助时，请按铃。求助不会扣工资。\nRing when you need help. Asking does not cost you your wages.")
		"floor": say("地下二层。按钮又回到了原点。试试旁边的求助铃。\nBasement two. The button resets. Try the help bell.")
		"bell":
			flags.bell = true
			say("有人回答：听到了。我们送你下楼。\nA voice answers: We hear you. We will take you downstairs.")
		"cabinet":
			if flags.get("soap", false) or flags.get("water", false):
				flags.wheel = true
				acquire("wheel")
				say("铰链松开了。获得轮胎腿，装备后移动更快。\nThe hinge loosens. Wheel leg acquired. Move faster while equipped.")
			else: say("铰链卡住了，需要水或沐浴露。\nThe hinge is stuck. Water or soap could help.")
		"reception_note": add_note("reception", "今日治疗结束，请回家休息。你不需要证明自己值得休息。\nToday's session is over. Go home and rest. You do not have to earn your rest.")
		"speaker": say("请……到前台……领取您的物品。路上小心。\nPlease... collect your belongings... at reception. Take care on your way home.")
		"chairs":
			if flags.get("soap", false) or equipped == "wheel":
				flags.chairs = true
				say("椅子们滑向两旁，让出一条回家的路。\nThe chairs slide aside, opening a path home.")
			else: say("它们也想休息。用沐浴露润滑，或装备轮胎腿穿过。\nThey need rest too. Use soap or equip the wheel leg.")
		"crossing_note": add_note("crossing", "行人请按按钮，等待三秒后通行。\nPedestrians: press the button and wait three seconds.")
		"crossing":
			if not flags.get("green", false):
				flags.button = true
				traffic_timer = 0
				say("请求已收到。关掉对话后，等三秒。\nRequest received. Close this message and wait three seconds.")
			else: say("绿灯了，可以安全通过。\nThe light is green. You can cross safely.")
		"name": add_note("name", "门牌的名字，与病历上的一样。这个家一直在等你。\nThe doorplate matches the patient record. This home has been waiting for you.")
		"cat":
			flags.cat = true
			say("猫蹭了蹭你的腿。不管换了多少零件，它仍认得你。\nThe cat rubs against your leg. However many parts you change, it knows you.")
		"eat": ending()
		"exit": leave_room()
	save_game()

func show_clock_encounter(text: String = ClockCopy.PROMPT) -> void:
	if flags.get("resolved", false):
		say("这里安静了。\nIt is quiet now.")
		return
	var choices: Array = [
		[ClockCopy.LOOK, show_clock_encounter.bind(ClockCopy.LOOK_REPLY)],
		[ClockCopy.TALK, show_clock_encounter.bind(ClockCopy.TALK_REPLY)],
	]
	if notes.has("clock"):
		choices.append([ClockCopy.SHOW_NOTE, show_clock_encounter.bind(ClockCopy.NOTE_REPLY)])
	if equipped == "tart" or flags.get("left","") == "tart":
		choices.append([ClockCopy.STRIKE if hits == 0 else ClockCopy.CONFIRM_STRIKE, strike_clock_puncher])
	choices.append([ClockCopy.LEAVE, close_panel])
	open_panel("打卡者 / Clock-puncher", text, choices)

func strike_clock_puncher() -> void:
	if room != 1 or equipped != "tart" or flags.get("resolved", false):
		return
	hits += 1
	if hits == 1:
		show_clock_encounter("裂纹出现了。再攻击一次会折断蛋挞。也许还有别的办法。\nA crack appears. Another strike will break the tart. Perhaps there is another way.")
	else:
		flags.resolved = true
		limbs.erase("tart")
		equipped = "hand"
		say("杯头碎了，蛋挞也碎了。地上留下锤子。\nThe glass head breaks. So does the tart. A hammer remains.")
	save_game()

func leave_room() -> void:
	var allowed = true
	var message = ""
	match room:
		0:
			allowed = flags.get("dark", false) and flags.get("doll", false)
			message = "先带上番茄玩偶，再用长蛋挞关灯。\nTake the tomato and use the long tart to switch off the light."
		1:
			allowed = flags.get("resolved", false) and flags.get("hammer", false)
			message = "解决打卡者的执念，记得带走锤子。\nResolve the clock-puncher's obsession and take the hammer."
		3:
			allowed = flags.get("soap", false) and flags.get("water", false)
			message = "先取得沐浴露，并用水桶接水。\nCollect soap and fill the bucket first."
		4:
			allowed = flags.get("bell", false)
			message = "电梯仍在循环。你可以求助。\nThe elevator is still looping. You can ask for help."
		5:
			allowed = flags.get("wheel", false)
			message = "看看卡住的柜子里有什么。\nSee what is inside the stuck cabinet."
		6:
			allowed = flags.get("note_reception", false)
			message = "前台有一张写给你的纸条。\nThere is a note for you at reception."
		7:
			allowed = flags.get("chairs", false)
			message = "先让椅子让路。\nGet the chairs to move aside first."
		8:
			allowed = flags.get("green", false)
			message = "车流还没有停止。按按钮，等绿灯。\nTraffic has not stopped. Press the button and wait for green."
		9:
			allowed = flags.get("cat", false)
			message = "先和等你的猫打个招呼。\nSay hello to the cat waiting for you."
	if allowed: enter_room(room + 1)
	else: say(message)

func ending() -> void:
	flags.finished = true
	var ending_text = tr_text("你吃下番茄。夜空渐渐恢复原来的颜色。\n\n远处，那座公司的招牌写着：番茄康复中心。\n\n换过所有零件的你，仍然可以回家。\n\n线索：%d / 6    切换：%d    回溯：%d\n打卡者：%s", "You eat the tomato. The night returns to its old colors.\n\nIn the distance, the company's sign reads: Tomato Recovery Center.\n\nEven with every part replaced, you can still come home.\n\nClues: %d / 6    Shifts: %d    Rewinds: %d\nClock-puncher: %s")
	var outcome = tr_text("满足执念", "Released") if flags.get("peaceful", false) else tr_text("击碎杯头", "Shattered")
	open_panel("回家了 / HOME, AT LAST", ending_text % [notes.size(), shifts, rewinds, outcome], [["再看一眼夜空 / Look at the night", close_panel], ["重新开始 / Play again", new_game], ["返回标题 / Title", show_title]])

func _input(event: InputEvent) -> void:
	if departure.visible or (print_ui.splash.visible and print_ui.splash.closing):
		get_viewport().set_input_as_handled()
		return
	if print_ui.splash.visible and event.is_action_pressed("ui_cancel"):
		leave_settings()
		get_viewport().set_input_as_handled()
		return
	if not title_screen or not print_ui.hero: return
	if event is InputEventMouseMotion:
		if not event.relative.is_zero_approx(): print_ui.title_mouse(event.position)
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode not in [KEY_UP,KEY_DOWN,KEY_TAB,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: return
	var focused := get_viewport().gui_get_focus_owner()
	var count := body.get_child_count()-2
	var row := focused.get_index()-2 if focused != null and focused.get_parent() == body else print_ui.title_hover_row
	print_ui.title_pointer = false
	if event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if row < 0: get_viewport().set_input_as_handled()
		else: body.get_child(2+row).grab_focus()
		return
	var forward: bool = event.keycode == KEY_DOWN or (event.keycode == KEY_TAB and not event.shift_pressed)
	var next := posmod(row+(1 if forward else -1),count) if row >= 0 else (0 if forward else count-1)
	body.get_child(2+next).grab_focus()
	get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode == KEY_F11:
		toggle_fullscreen()
		return
	if title_screen:
		if event.keycode == KEY_ESCAPE and not print_ui.hero: show_title()
		return
	if event.keycode == KEY_ESCAPE:
		if modal: close_panel()
		else: pause_menu()
		return
	if modal: return
	match event.keycode:
		KEY_SPACE:
			if started and (room != 10 or not flags.get("finished",false)) and jump_height == 0 and jump_velocity == 0:
				jump_velocity = JUMP_SPEED
			get_viewport().set_input_as_handled()
		KEY_F, KEY_J, KEY_ENTER: use_nearest()
		KEY_R:
			if flags.get("doll", false): rewind_room()
			else: say("先找到桌上的番茄玩偶。\nFind the tomato on the desk first.")
		KEY_TAB: show_notes()
		KEY_SHIFT:
			equip_slot((limbs.find(equipped) + 1) % limbs.size())
		KEY_1, KEY_2, KEY_3, KEY_4:
			var index = int(event.keycode - KEY_1)
			equip_slot(index)

func _process(delta: float) -> void:
	elapsed += delta
	transition = maxf(0.0, transition - delta * 2.3)
	if not modal and started and not title_screen:
		if jump_velocity != 0.0 or jump_height > 0.0:
			jump_height += jump_velocity*delta - 0.5*JUMP_GRAVITY*delta*delta
			jump_velocity -= JUMP_GRAVITY*delta
			if jump_height <= 0.0: land()
		var direction = float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		walk_step(direction, delta)
		if traffic_timer >= 0:
			traffic_timer += delta
			if traffic_timer >= 3:
				flags.green = true
				traffic_timer = -1
				save_game()
	else:
		walk_velocity = 0.0
		move_amount = 0.0
	print_ui.update()
	queue_redraw()

func land() -> void:
	jump_height = 0.0
	jump_velocity = 0.0

func walk_step(direction: float, delta: float) -> void:
	var speed := 330.0 if flags.get("leg_slot") == "wheel" or equipped == "wheel" else 210.0
	var acceleration := 1800.0 if direction != 0.0 else 2600.0
	walk_velocity = move_toward(walk_velocity, direction * speed, acceleration * delta)
	var previous_x := x
	x = clampf(x + walk_velocity * delta, 65.0, 1200.0)
	move_amount = clampf(absf(x - previous_x) / maxf(speed * delta, 0.001), 0.0, 1.0)
	if move_amount > 0.0:
		facing = signf(walk_velocity)

func use_nearest() -> void:
	if modal or not started or title_screen:
		return
	var item := nearest()
	if not item.is_empty() and can_reach(item):
		interact(item.id)

func text_at(pos: Vector2, text: String, size_font: int = 17, color: Color = Color("d4d3c7")) -> void:
	draw_string(font, pos, localize(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size_font, color)

func _draw() -> void:
	renderer.paint(self,not departure.visible)

func equip_slot(index: int) -> void:
	if modal or index < 0 or index >= limbs.size(): return
	if equipped == limbs[index]: return
	equipped = limbs[index]
	shifts += 1
	save_game()

func refresh_slots() -> void:
	print_ui.slots()


