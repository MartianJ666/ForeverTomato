extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var g = load("res://main.tscn").instantiate()
	g.language_path = ""
	g.save_path = "user://qa-title-input.json"
	root.add_child(g)
	await process_frame
	await process_frame
	var first = g.body.get_child(2)
	var settings_button = g.body.get_child(4)
	var event := InputEventKey.new()
	event.keycode = KEY_DOWN
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	var key_ok: bool = root.gui_get_focus_owner() != first and root.gui_get_focus_owner() is Button
	var measured: Vector2 = settings_button.get_global_rect().get_center()
	var center := Vector2(252,582)
	key_ok = key_ok and measured.distance_to(center) < 2.0
	var motion := InputEventMouseMotion.new()
	motion.position = center
	root.push_input(motion,true)
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = center
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		root.push_input(click,true)
		await process_frame
	await create_timer(0.4).timeout
	var mouse_ok: bool = g.body.get_child(0).text == g.localize("设置 / SETTINGS")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	root.push_input(esc,true)
	await g.print_ui.splash.rewound
	await process_frame
	await process_frame
	var back_ok: bool = g.title_screen and g.body.get_child(0).text.replace("\n","") == "别挡我吃番茄！"
	print("TITLE INPUT keyboard=",key_ok," mouse=",mouse_ok," escape=",back_ok," settings center=",center)
	quit(0 if key_ok and mouse_ok and back_ok else 1)
