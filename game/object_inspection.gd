extends ColorRect

var game
var target: Dictionary = {}
var pending_shots: Array = []
var subject := preload("res://inspection_subject.gd").new()
var caption := Label.new()
var actions := GridContainer.new()
var scroll := ScrollContainer.new()
var motion: Tween

func _init() -> void:
	hide()

func setup(owner_game) -> void:
	game = owner_game
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("122322df")
	mouse_filter = MOUSE_FILTER_STOP
	add_child(subject)
	add_child(scroll)
	scroll.position = Vector2(160,554)
	scroll.size = Vector2(960,230)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation",12)
	scroll.add_child(column)
	column.add_child(caption)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = SIZE_SHRINK_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",25)
	caption.add_theme_color_override("font_color",Color("fff3da"))
	caption.add_theme_constant_override("line_spacing",4)
	column.add_child(actions)
	actions.size_flags_horizontal = SIZE_SHRINK_CENTER
	actions.add_theme_constant_override("h_separation",10)
	actions.add_theme_constant_override("v_separation",7)
	hide()

func begin(item: Dictionary) -> void:
	target = item
	pending_shots = []
	subject.prepare(game,item)
	get_parent().move_child(self,-1)
	show()
	game.modal = true
	game.dialogue.clear()
	var bounds: Rect2 = subject.bounds
	var zoom := minf(740.0/bounds.size.x,282.0/bounds.size.y)
	var center := size*0.5
	var final_scale := Vector2.ONE*zoom
	# Keep the middle of the printed object fixed as it grows.
	subject.scale = final_scale*0.82
	subject.position = center - bounds.get_center()*subject.scale
	modulate.a = 0
	motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(self,"modulate:a",1.0,0.16)
	motion.tween_property(subject,"scale",final_scale,0.18)
	motion.tween_property(subject,"position",center-bounds.get_center()*final_scale,0.18)
	present(str(item.text),"",[])

func present(title: String, words: String, choices: Array) -> void:
	game.print_ui.page = title
	caption.text = game.localize(words if not words.is_empty() else str(target.text))
	var face := caption.get_theme_font("font")
	caption.custom_minimum_size.x = minf(910,ceilf(face.get_multiline_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,25).x)+3)
	for old in actions.get_children():
		actions.remove_child(old)
		old.queue_free()
	actions.columns = clampi(choices.size(),1,3)
	for choice in choices:
		var button := Button.new()
		button.text = game.localize(str(choice[0])).strip_edges()
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(276,43)
		game.print_ui.button(button,false,19)
		button.add_theme_stylebox_override("normal",game.print_ui.box(Color("f1e5ca"),8))
		button.pressed.connect(choice[1])
		actions.add_child(button)
	scroll.scroll_vertical = 0
	if actions.get_child_count(): actions.get_child(0).grab_focus()
	else: get_viewport().gui_release_focus()

func clear() -> void:
	if motion: motion.kill()
	hide()
	target = {}
	pending_shots = []

func dismiss() -> void:
	var shots := pending_shots
	game.close_panel()
	if not shots.is_empty(): game.play_shots(shots)

func _input(event: InputEvent) -> void:
	if not visible: return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.keycode == KEY_F and event.pressed and not event.echo and actions.get_child_count()==0):
		get_viewport().set_input_as_handled()
		dismiss()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		if subject.bounds.has_point(subject.to_local(event.position)): return
		if scroll.get_global_rect().has_point(event.position):
			if caption.get_global_rect().has_point(event.position): return
			for button in actions.get_children():
				if button.get_global_rect().has_point(event.position): return
			var bar := scroll.get_v_scroll_bar()
			if bar.visible and bar.get_global_rect().has_point(event.position): return
		get_viewport().set_input_as_handled()
		dismiss()
