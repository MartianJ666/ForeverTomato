extends SceneTree

var game
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		push_error("FAIL: " + message)
	else:
		print("PASS: " + message)

func act(id: String) -> void:
	game.interact(id)
	game.close_panel()

func choose(key: String) -> void:
	choose_text(game.line(key))

func choose_text(caption: String) -> void:
	var options: Control = game.inspection.actions if game.inspection.visible else game.body
	for node in options.get_children():
		if node is Button and node.text.strip_edges()==caption:
			node.pressed.emit()
			return
	check(false,"Missing action "+caption)

func equip(id: String) -> void:
	game.close_panel()
	game._process(0.2)
	game.equip_slot(game.limbs.find(id))

func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.language_path = ""
	root.add_child(game)
	await process_frame
	var hand_art = preload("res://hand_art.gd").new()
	for key in hand_art.KEYS:
		check(hand_art.has(key), "Team artwork loads: " + str(key))
		var stage_texture = load("res://art/stage_ink/%s.png" % key)
		check(stage_texture is Texture2D and stage_texture.get_width() > 0, "Stage ink loads: " + str(key))
	game.save_path = "user://smoke-test-journey.json"
	game.new_game()
	game.close_panel()
	game.dialogue.clear()
	var spawn: float = game.x
	for i in range(25): game.walk_step(1.0, 1.0 / 60.0)
	check(game.x > spawn and game.facing == 1.0, "Walk approaches the first hotspot")
	check(game.nearest().get("id","")!="tomato","Toy appears only after lights out")
	game.x = 1000.0
	game.use_nearest()
	check(not game.modal, "Objects outside reach cannot be activated")
	act("exit")
	check(game.room == 0, "Office exit requires light and tomato")
	act("tomato")
	act("tart")
	equip("tart")
	act("switch")
	act("exit")
	check(game.room == 1, "Office puzzle completed")
	act("clock_note")
	game.interact("anomaly")
	check(game.body.get_child(4).text.strip_edges() == game.localize(game.ClockCopy.SHOW_NOTE), "Finding the schedule unlocks a dialogue choice")
	game.body.get_child(4).pressed.emit()
	check(game.body.get_child(1).text.contains("18:00") and game.hits == 0, "Showing the schedule reveals the peaceful solution")
	game.close_panel()
	act("clock")
	check(game.flags.get("peaceful", false), "Clock solution releases anomaly")
	check(game.limbs.has("tart"), "Peaceful route preserves tart")
	act("hammer")
	act("firecase")
	equip("hammer")
	act("exit")
	check(game.room==2,"Glass case key and hammer open the small door")
	game.sky_phase=0.7
	act("window")
	game.rewind_room()
	game.close_panel()
	check(game.notes.has("moon"),"Room rewind preserves notes")
	act("juice_bucket")
	act("exit")
	act("tap")
	act("valve")
	game.steam_mirror()
	act("mirror")
	act("soap")
	act("exit")
	check(game.room==11,"Washroom leads to manager office")
	for id in ["projector","cooler","coffee","trophy","manager_supply"]: act(id)
	for i in 3:
		if i>0: equip("trophy" if i==1 else "extinguisher")
		game.interact("boss")
		choose("hit_btn")
		game.close_panel()
	act("chalk")
	act("exit")
	check(game.room==4 and game.flag("left_unlocked"),"Three phases and KPI unlock elevator and left hand")
	act("floor")
	check(not game.flag("b1"),"B1 alone will not open")
	act("close_door")
	act("floor")
	game.interact("bell")
	choose("garage_route")
	check(game.room==12,"Elevator forks to garage")
	act("car1")
	act("car2")
	game.save_game()
	game.load_game()
	check(game.room==12 and game.flag("car2"),"Garage mid-puzzle save restores")
	act("car3")
	for action in ["oil","ignite"]:
		game.interact("cart")
		choose(action)
		game.close_panel()
	game._process(game.ROAST_SECONDS)
	game.dialogue.clear()
	check(game.flag("starch"),"Three cars and oil then fire award food")
	var garage_checkpoint:Dictionary=game.state()
	var garage_snapshot:Dictionary=game.snapshot.duplicate(true)
	act("exit")
	check(game.room==7,"Garage cart exits directly to courtyard")
	game.interact("chairs")
	choose("oil")
	act("exit")
	check(game.room==8 and not game.limbs.has("wheel"),"Fuel-hand branch clears chairs without wheel")
	act("chips")
	for i in 3:
		game.close_panel()
		game.x=500+215*i
		game.use_nearest()
		if i==0: choose("fever")
		else:
			game.flags.traffic_phase=3
			choose("tunnel")
		for step in 100:
			game.walk_step(1.0,0.016)
			if game.x>=650+215*i: break
		game._process(0.016)
		game.close_panel()
	act("exit")
	game.interact("cat")
	choose("starch_name")
	game.jump_height=60
	act("home_window")
	act("eat")
	check(game.room==10 and game.flag("finished") and game.flags.cat_method=="starch_feed","Garage-only journey reaches fed-cat ending")
	game.restore(garage_checkpoint)
	game.snapshot=garage_snapshot
	game.build_objects()
	act("return_door")
	check(game.room==4 and not game.flag("starch"),"Branch reversal restores elevator inventory")
	game.interact("exit")
	choose("alarm_route")
	game.close_panel()
	check(game.room==5,"Alarm diverts to storage")
	act("manager_supply")
	act("tap")
	game.interact("shelf")
	choose("climb")
	game._process(0.2)
	act("shelf")
	game.interact("rat")
	choose("take_mouse")
	for i in 2:
		for id in ["extinguisher","sausage"]:
			equip(id)
			game.interact("rat_boss")
			choose("hit_btn")
			game.close_panel()
	act("cabinet")
	check(game.flags.get("leg_slot")=="wheel","Rat and lubricated cabinet unlock independent wheel leg")
	act("exit")
	act("reception_note")
	game.interact("ad")
	for i in 3: choose_text("×")
	game._process(3.1)
	choose("ad_skip")
	act("exit")
	check(game.room==7,"Three Xs, waiting and skipping clear reception")
	game.interact("chairs")
	choose("sprint")
	act("exit")
	for i in 3:
		game.x=500+215*i
		game.use_nearest()
		choose("sprint")
		for step in 70:
			game.walk_step(1,0.016)
			if game.x>=650+215*i: break
		game._process(0.016)
		game.close_panel()
	check(game.flag("green"),"Three physical crossings clear the street")
	act("exit")
	game.interact("cat")
	choose("cat_sleep")
	game.jump_height=60
	act("home_window")
	act("eat")
	check(game.room==10 and game.flag("finished"),"Main route ends at home")
	game.save_game()
	game.room=0
	game.load_game()
	check(game.room==10 and game.flag("finished"),"Save/load retains ending")
	game.new_game()
	game.close_panel()
	act("tomato")
	act("tart")
	equip("tart")
	act("switch")
	act("exit")
	game.x = 790
	game.dialogue.clear()
	game.use_nearest()
	check(game.modal and game.hits == 0 and game.inspection.actions.get_child_count() == 4, "Approaching anomaly opens choices without attacking")
	game.inspection.actions.get_child(0).pressed.emit()
	check(game.hits == 0 and game.modal, "Observation keeps the encounter open without attacking")
	game.inspection.actions.get_child(2).pressed.emit()
	check(game.hits == 1 and not game.flags.get("resolved", false), "First explicit strike does not end confrontation")
	game.inspection.actions.get_child(3).pressed.emit()
	check(not game.modal and game.hits == 1 and game.limbs.has("tart"), "Stepping back preserves the tart and the crack")
	game.facing = -1
	game.save_game()
	game.x = 130
	game.hits = 0
	game.load_game()
	check(game.x == 790 and game.hits == 1 and game.facing == -1, "Continue restores position, facing and encounter progress")
	game.use_nearest()
	check(game.inspection.actions.get_child(2).text.strip_edges() == game.localize(game.ClockCopy.CONFIRM_STRIKE), "Second strike warns of the equipment cost")
	game.inspection.actions.get_child(2).pressed.emit()
	game.close_panel()
	check(game.flags.get("resolved", false) and not game.flags.get("peaceful", false) and not game.limbs.has("tart"), "Second strike breaks tart and resolves anomaly")
	act("hammer")
	act("firecase")
	equip("hammer")
	act("exit")
	check(game.room==2,"Combat route remains traversable")
	for i in 3: act("window")
	game.interact("window")
	choose("hammer_jump")
	check(game.room==2,"Empty fall returns to most recent save")
	act("juice_bucket")
	game.x=570
	game._process(4.0)
	act("catch_juice")
	game.interact("window")
	choose("hammer_jump")
	check(game.room==9 and game.flag("fruit"),"Full bucket shortcut reaches doorstep")
	game.interact("cat")
	choose("tomato_name")
	game.jump_height=60
	act("home_window")
	act("eat")
	check(game.room==10 and game.flag("finished"),"Window shortcut and tomato offering reach ending")
	game.close_panel()
	game.show_notes()
	await process_frame
	await process_frame
	check(game.panel.position.y + game.panel.size.y * game.panel.scale.y <= 800, "Notebook panel fits viewport")
	game.close_panel()
	game.show_title()
	await process_frame
	await process_frame
	check(game.panel.position.y + game.panel.size.y * game.panel.scale.y <= 800, "Title menu fits viewport")
	game.body.get_child(2).pressed.emit()
	check(game.title_screen and game.departure.visible, "New Game launches the title tomato")
	await game.departure.finished
	check(not game.title_screen and game.room == 0, "Title new journey button starts game")
	game.language_path = "user://smoke-language.cfg"
	game.set_language("en")
	check(game.language == "en" and game.localize(game.ROOMS[0]) == game.inline_copy[game.ROOMS[0]][1], "English setting selects English text")
	game.language = "zh_CN"
	game.load_language()
	check(game.language == "en", "Language preference persists independently")
	for lang in ["zh_CN", "en"]:
		game.set_language(lang)
		await process_frame
		await process_frame
		check(game.panel.position.y + game.panel.size.y * game.panel.scale.y <= 800, "Settings fit: " + lang)
		game.close_panel()
		game.notes = ["clock", "moon", "bell", "reception", "crossing", "name"]
		game.show_notes()
		await process_frame
		await process_frame
		check(game.panel.position.y + game.panel.size.y * game.panel.scale.y <= 800, "All six notes fit: " + lang)
		game.close_panel()
		game.enter_room(10)
		game.ending()
		for i in 3: game.dialogue.advance()
		game._process(4.0)
		await process_frame
		await process_frame
		check(game.modal and game.panel.visible and game.panel.position.y + game.panel.size.y * game.panel.scale.y <= 800, "Ending fits: " + lang)
	game.language_path = ""
	game.save_path = "user://smoke-legacy-%d.json" % OS.get_process_id()
	var legacy := FileAccess.open(game.save_path, FileAccess.WRITE)
	legacy.store_string('{"version":1,"state":{"room":8,"flags":{"button":true},"limbs":["hand","wheel"],"equipped":"wheel"}}')
	legacy.close()
	game.load_game()
	check(game.room == 8 and game.x == 130 and game.flags.get("leg_slot") == "wheel" and game.traffic_timer == 0, "Legacy v1 save loads with compatible defaults")
	game.x = 571.25
	game.traffic_timer = 1.375
	game.save_game()
	game.x = 602.0
	game.save_game()
	var damaged := FileAccess.open(game.save_path, FileAccess.WRITE)
	damaged.store_string("{")
	damaged.close()
	game.load_game()
	check(game.x == 571.25 and game.traffic_timer == 1.375 and game.flags.get("leg_slot") == "wheel", "Damaged primary falls back to previous valid v2 checkpoint")
	game.set_process(false)
	for lang in ["zh_CN","en"]:
		game.language=lang
		game.enter_room(9)
		game.close_panel()
		game.flags={"cat_name":true,"fruit":true,"chip_count":1,"starch":true,"soap":true,"mouse":true}
		game.limbs=["hand","soap","pump","sausage"]
		game.interact("cat")
		await process_frame
		await process_frame
		var frame:Rect2=game.panel.get_global_rect()
		check(Rect2(0,0,1280,800).encloses(frame),"All cat choices fit "+lang)
		for child in game.body.get_children():
			if child is Button: check(frame.encloses(child.get_global_rect()),"Choice inside panel "+lang+" "+child.text.strip_edges())
		game.close_panel()
	game.sound.stop()
	game.score.stop()
	game.sound.stream=null
	await create_timer(0.4).timeout
	print("SMOKE RESULT: %d failures" % failures)
	quit(1 if failures else 0)
