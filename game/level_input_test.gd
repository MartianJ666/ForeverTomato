extends SceneTree

var game
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, step: String) -> void:
	print("LEVEL INPUT ", "PASS " if ok else "FAIL ", step)
	if not ok:
		failures += 1

func press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event, true)

func mouse_button(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)

func mouse_drag(point: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)

func click_blank() -> void:
	for down in [true, false]: mouse_button(Vector2(80,150), down)

func check_drag_walk() -> void:
	var start_x: float = game.x
	var origin := Vector2(400, 528)
	var capture_dir := OS.get_environment("TOMATO_STICK_FRAMES")
	var right_x := start_x
	var release_x := start_x
	for frame in 65:
		if frame == 3: mouse_button(origin, true)
		if frame == 4: mouse_drag(origin + Vector2(3, -50))
		if frame == 6:
			check(not game.drag_stick.visible and game.x == start_x and not game.modal, "Vertical drag and hand jitter stay neutral")
		if frame >= 7 and frame < 16: mouse_drag(origin + Vector2((frame - 6) * 6, 0))
		if frame == 12:
			check(game.drag_stick.axis > 0 and game.drag_stick.axis < 1, "Short drag gives partial walking speed")
		if frame == 30:
			right_x = game.x
			check(right_x > start_x + 100 and not game.inspection.visible, "Held right drag walks past the toy without interacting")
		if frame >= 30 and frame < 40: mouse_drag(origin + Vector2(54 - (frame - 29) * 12, 0))
		if frame == 55:
			check(game.x < right_x - 70 and game.facing < 0, "Dragging back crosses neutral and turns left")
			mouse_button(origin - Vector2(66, 0), false)
		if frame == 60: release_x = game.x
		game._process(1.0 / 24.0)
		if not capture_dir.is_empty():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(capture_dir.path_join("frame_%03d.png" % frame))
	check(not game.drag_stick.visible and game.x == release_x and game.walk_velocity == 0, "Release retracts the stick and stops walking")

func walk_to(target: float) -> void:
	game.close_panel()
	for i in range(400):
		if absf(game.x - target) <= 6:
			break
		game.walk_step(signf(target - game.x), 1.0 / 60.0)
	game.walk_velocity = 0.0
	game._process(0.0)
	await process_frame

func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.language_path = ""
	game.save_path = "user://qa-level-input-%d.json" % OS.get_process_id()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.new_game()
	press(KEY_SPACE)
	press(KEY_SPACE)
	await walk_to(210)
	click_blank()
	check(not game.modal and not game.flag("doll"), "Left click next to a toy leaves it untouched")
	await check_drag_walk()
	await walk_to(210)
	var prompt_at: Vector2 = game.print_ui.use.get_global_rect().get_center()
	mouse_button(prompt_at, true)
	mouse_button(prompt_at, false)
	check(not game.flag("doll") and not game.drag_stick.visible, "The F hint cannot activate an interaction")
	press(KEY_E)
	check(not game.flags.get("doll", false), "E leaves the nearby toy untouched")
	check(game.nearest().get("id")!="tomato","Toy hidden before lights out")
	await walk_to(450)
	press(KEY_F)
	check(game.equipped == "hand" and game.limbs.has("tart"), "picking up tart offers a separate mounting choice")
	press(KEY_ENTER)
	check(game.equipped == "tart", "mounting tart replaces original hand")
	press(KEY_SPACE)
	game.close_panel()
	game._process(0.2)
	press(KEY_1)
	check(game.equipped == "hand", "number key equips the hand")
	game._process(0.2)
	press(KEY_SHIFT)
	check(game.equipped == "tart", "Shift cycles back to the tart")
	game._process(0.2)
	await walk_to(770)
	press(KEY_1)
	press(KEY_F)
	check(not game.flag("dark"), "Bare hand cannot operate switch")
	click_blank()
	press(KEY_SPACE)
	game._process(0.30)
	var rising_speed: float = game.jump_velocity
	press(KEY_SPACE)
	check(game.jump_height > 100 and game.jump_velocity == rising_speed,"Space jumps once while airborne")
	press(KEY_F)
	check(not game.flag("dark"), "Jump cannot substitute for tart")
	click_blank()
	game._process(0.7)
	press(KEY_SHIFT)
	press(KEY_F)
	check(game.jump_height == 0 and game.flag("dark"), "Standing player uses mounted tart on switch")
	click_blank()
	game._process(0.70)
	check(game.jump_height == 0 and game.jump_velocity == 0,"player lands")
	await walk_to(210)
	press(KEY_F)
	check(game.flags.get("doll", false), "F picks up the nearby toy")
	check(game.inspection.visible and game.inspection.caption.text == game.line("take_doll"),"pickup opens an inspection with its authored text")
	click_blank()
	check(not game.modal and not game.inspection.visible,"clicking blank space returns without another interaction")
	await walk_to(1150)
	press(KEY_F)
	check(game.room == 0 and game.inspection.visible,"door waits for a choice")
	press(KEY_ENTER)
	check(game.room == 1 and game.x == 130 and game.transition > 0, "exit fades into the corridor at its entrance")
	press(KEY_SPACE)
	await walk_to(790)
	press(KEY_F)
	check(game.modal and game.hits == 0 and game.inspection.actions.get_child_count() >= 4, "encounter opens with explicit actions")
	press(KEY_ESCAPE)
	check(not game.modal and game.hits == 0, "Esc leaves without attacking")
	game.save_game()
	var saved_x: float = game.x
	game.show_title()
	game.load_game()
	check(game.room == 1 and game.x == saved_x and game.equipped == "tart", "continue restores the corridor and equipment")
	for mode in ["key","drag"]:
		game.x=746
		game.save_game()
		game.load_game()
		game.close_panel()
		var origin := Vector2(364,574)
		var key := InputEventKey.new()
		key.keycode = KEY_D
		key.physical_keycode = KEY_D
		key.pressed = true
		if mode=="drag":
			mouse_button(origin,true)
			mouse_drag(origin+Vector2(70,0))
		else:
			Input.parse_input_event(key.duplicate())
			Input.flush_buffered_events()
		for i in 18: game._process(0.016)
		check(is_equal_approx(game.x,748),"Reloaded worker boundary "+mode)
		if mode=="drag":
			mouse_drag(origin-Vector2(70,0))
		else:
			key.pressed=false
			Input.parse_input_event(key.duplicate())
			Input.flush_buffered_events()
			key.keycode=KEY_A
			key.physical_keycode=KEY_A
			key.pressed=true
			Input.parse_input_event(key.duplicate())
			Input.flush_buffered_events()
		for i in 20: game._process(0.016)
		if mode=="drag": mouse_button(origin,false)
		else:
			key.pressed=false
			Input.parse_input_event(key.duplicate())
			Input.flush_buffered_events()
		check(game.x<735,"Retreat from reloaded boundary "+mode)
	await walk_to(540)
	press(KEY_F)
	check(game.jump_height == 0 and game.flag("peaceful"),"Standing player adjusts the clock with the tart")
	click_blank()
	check(not game.dialogue.frame.is_empty(),"dismissal resumes the encounter cutscene")
	game.enter_room(3)
	game.dialogue.clear()
	game.flags.valve = true
	await walk_to(830)
	press(KEY_F)
	check(game.jump_height == 0 and not game.flags.get("soap",false),"new room starts grounded below the raised soap shelf")
	press(KEY_SPACE)
	game._process(0.32)
	press(KEY_F)
	check(game.flags.get("soap",false),"jump reaches the bottle on the raised shelf")
	quit(1 if failures else 0)
