extends ColorRect

const PLATE := preload("res://art/journey/quit_tomato.png")
var question := Label.new()
var confirm := Button.new()
var cancel := Button.new()
var previous_focus: Control
var previous_pause := false

class RingPrint extends Node2D:
	var button: Button
	var phase: float
	var active_test: Callable

	func contour(radius: Vector2, center: Vector2, begin: float, end: float) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 97:
			var angle := lerpf(begin,end,i/96.0)
			var uneven := 1.0 + 0.033*sin(3*angle+phase) + 0.018*cos(5*angle-phase)
			points.append(center + Vector2(cos(angle),sin(angle))*radius*uneven)
		return points

	func _draw() -> void:
		var active: bool = active_test.call() if active_test.is_valid() else (button.has_focus() or button.is_hovered())
		var center := button.size*0.5
		var radius := center - Vector2(7,7)
		var outline := Color("59361f")
		var outer := contour(radius,center+Vector2(1,4),0,TAU)
		draw_colored_polygon(outer,outline)
		if button.button_pressed: center.y += 3
		outer = contour(radius,center,0,TAU)
		draw_colored_polygon(outer,Color("ffe38a") if active else Color("f6c453"))
		draw_polyline(outer,Color("fff2c7") if active else outline,3,true)
		# Broken, eccentric growth rings leave the lettering clear in the middle.
		for i in 3:
			var inset := Vector2(8+i*9,4+i*3)
			var offset := Vector2(-2-i*1.2,sin(phase)*i)
			draw_polyline(contour(radius-inset,center+offset,1.1+i*0.28,4.7-i*0.23),Color("b87636"),1.4,true)
			draw_polyline(contour(radius-inset,center+offset,-0.83+i*0.17,0.74-i*0.14),Color("bb823d"),1.3,true)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color("162925a8")
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 20
	var plate := TextureRect.new()
	plate.texture = PLATE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(plate)
	plate.set_anchors_and_offsets_preset(PRESET_CENTER)
	plate.offset_left = -305
	plate.offset_right = 305
	plate.offset_top = -173
	plate.offset_bottom = 173
	plate.add_child(question)
	question.position = Vector2(42,106)
	question.size = Vector2(526,76)
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	question.add_theme_font_size_override("font_size",42)
	question.add_theme_color_override("font_color",Color("fff5d7"))
	question.add_theme_color_override("font_shadow_color",Color("772a1d"))
	question.add_theme_constant_override("shadow_offset_y",3)
	make_button(plate,confirm,Vector2(121,184),0.65)
	make_button(plate,cancel,Vector2(312,184),2.4)
	confirm.pressed.connect(func():
		confirm.disabled = true
		cancel.disabled = true
		await get_tree().create_timer(0.3).timeout
		get_tree().quit())
	cancel.pressed.connect(dismiss)
	for current in [confirm,cancel]:
		var other: Button = cancel if current == confirm else confirm
		var path: NodePath = current.get_path_to(other)
		current.focus_neighbor_left = path
		current.focus_neighbor_right = path
		current.focus_neighbor_top = path
		current.focus_neighbor_bottom = path
		current.focus_next = path
		current.focus_previous = path
	hide()

static func make_button(plate: Control, button: Button, at: Vector2, phase: float, dimensions := Vector2(177,68), font_size := 27, active_test := Callable()) -> void:
	plate.add_child(button)
	button.position = at
	button.size = dimensions
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	var empty := StyleBoxEmpty.new()
	for key in ["normal","hover","pressed","focus","hover_pressed"]:
		button.add_theme_stylebox_override(key,empty)
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		button.add_theme_color_override(key,Color("35271e"))
	button.add_theme_font_size_override("font_size",font_size)
	var rings := RingPrint.new()
	rings.button = button
	rings.phase = phase
	rings.active_test = active_test
	rings.show_behind_parent = true
	button.add_child(rings)
	for change in [button.focus_entered,button.focus_exited,button.mouse_entered,button.mouse_exited,button.button_down,button.button_up]:
		change.connect(rings.queue_redraw)

func present(language: String, quit_label: String) -> void:
	if visible: return
	question.text = "是否确认退出游戏"
	confirm.text = "确认"
	cancel.text = "取消"
	if language == "en":
		# English editorial copy pending. Reuse the title catalog and the engine's
		# stock confirmation actions until the project's authoring gateway returns.
		var stock := ConfirmationDialog.new()
		question.text = quit_label + "?"
		confirm.text = stock.get_ok_button().text
		cancel.text = stock.get_cancel_button().text
		stock.free()
	previous_focus = get_viewport().gui_get_focus_owner()
	previous_pause = get_tree().paused
	get_parent().move_child(self,-1)
	get_tree().paused = true
	show()
	cancel.grab_focus()

func dismiss() -> void:
	hide()
	get_tree().paused = previous_pause
	if is_instance_valid(previous_focus) and previous_focus.is_visible_in_tree():
		previous_focus.grab_focus()
	previous_focus = null

func _input(event: InputEvent) -> void:
	if visible and not confirm.disabled and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismiss()
