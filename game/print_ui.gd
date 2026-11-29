extends RefCounted

const INK := Color("202823")
const PAPER := Color("edf0e7")
const RED := Color("ae392d")
const MIST := Color("b7c8bb")
const WHITE := Color("fffdf5")
var g
var root := Control.new()
var bands := Control.new()
const CARD_ORIGIN := Vector2(65, 48)
const MENU_FACE := preload("res://art/title_type/TomatoMenu.ttf")
const LOGO_ZH := preload("res://art/title_type/wordmark_zh.png")
const LOGO_EN := preload("res://art/title_type/wordmark_en.png")
var folio: Label
var notebook := Button.new()
var pause := Button.new()
var use := Label.new()
var face := SystemFont.new()
var display := SystemFont.new()
var hero := false
var title_pointer := false
var title_hover_row := -1
var title_selected := -1
var page := ""
var settings_underlay: PanelContainer
var revision := 0
const SETTINGS := "设置 / SETTINGS"
const PAUSE := "暂停 / PAUSED"
const TomatoDialog := preload("res://quit_dialog.gd")
var splash := preload("res://settings_splash.gd").new()
var turn := preload("res://room_turn.gd").new()

const ENCOUNTER_TITLE := "打卡者 / Clock-puncher"
const TART_ICON := preload("res://art/stage_ink/eggtart.png")
const WHEEL_ICON := preload("res://art/stage_ink/wheel.png")
const CLOCK_ICON := preload("res://art/stage_ink/clock1.png")

class EquipmentGlyph extends Control:
	var limb: String
	var ink: Color

	func _draw() -> void:
		if limb == "hammer":
			draw_line(Vector2(9,26), Vector2(21,9), ink, 5.5, true)
			draw_colored_polygon(PackedVector2Array([Vector2(13,3), Vector2(29,8), Vector2(26,16), Vector2(10,11)]), ink)
		else:
			draw_style_box(_palm(), Rect2(8,12,18,15))
			draw_line(Vector2(10,18), Vector2(5,13), ink, 5, true)
			for finger in 4:
				var x := 10.0 + finger * 4.5
				draw_line(Vector2(x,16), Vector2(x,5 + absi(finger - 1) * 2), ink, 3.7, true)
			draw_rect(Rect2(12,25,11,5), ink)

	func _palm() -> StyleBoxFlat:
		var style := StyleBoxFlat.new()
		style.bg_color = ink
		style.set_corner_radius_all(4)
		return style

func block(parent, xy: Vector2, wh: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = xy
	r.size = wh
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)
	return r

func label(parent, xy: Vector2, wh: Vector2, points: int, color: Color) -> Label:
	var l := Label.new()
	l.position = xy
	l.size = wh
	l.add_theme_font_size_override("font_size", points)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func box(bg: Color, margin: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_content_margin_all(margin)
	return s

func button(b: Button, light: bool, size_pt: int, chosen := false) -> void:
	var fg := WHITE if light else INK
	var normal := box(Color.TRANSPARENT, 6)
	var hover := box(Color("dfe5db") if not light else Color("30483fe6"), 6)
	var focus := box(Color.TRANSPARENT, 6)
	focus.border_color = Color("f4765f") if light else RED
	focus.border_width_left = 3
	if chosen:
		normal.bg_color = RED
		fg = WHITE
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_font_size_override("font_size", size_pt)
	b.add_theme_color_override("font_color", fg)
	b.add_theme_color_override("font_focus_color", fg)
	b.add_theme_color_override("font_hover_color", WHITE if light else INK)
	b.add_theme_color_override("font_pressed_color", WHITE if light else INK)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func build(game) -> void:
	g = game
	face.font_names = PackedStringArray(["Microsoft YaHei", "Noto Sans CJK SC", "Segoe UI"])
	display.font_names = PackedStringArray(["Georgia", "SimSun", "Noto Serif CJK SC"])
	display.font_weight = 700
	g.font = face
	var theme := Theme.new()
	var comic := preload("res://art/title_type/ZCOOLKuaiLe-Regular.ttf").duplicate() as FontFile
	comic.fallbacks = [face]
	theme.default_font = comic
	root.theme = theme
	var layer := CanvasLayer.new()
	g.add_child(layer)
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bands)
	bands.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block(bands, Vector2.ZERO, Vector2(1280,78), PAPER)
	block(bands, Vector2(0,75), Vector2(1280,3), INK)
	block(bands, Vector2(0,658), Vector2(1280,142), INK)
	block(bands, Vector2(34,733), Vector2(1212,1), Color("57685c"))
	block(bands, Vector2(35,19), Vector2(4,39), RED)
	folio = label(bands, Vector2(50,10), Vector2(76,56), 27, RED)
	folio.add_theme_font_override("font", root.theme.default_font)
	g.room_title = label(bands, Vector2(131,10), Vector2(350,56), 26, INK)
	g.hud = label(bands, Vector2(495,10), Vector2(535,56), 16, INK)
	for item in [folio,g.room_title,g.hud]:
		item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for b in [notebook, pause]:
		bands.add_child(b)
		b.focus_mode = Control.FOCUS_NONE
	button(notebook, false, 17)
	button(pause, false, 18)
	use.mouse_filter = Control.MOUSE_FILTER_IGNORE
	use.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	use.add_theme_font_size_override("font_size", 18)
	notebook.position = Vector2(1038,10)
	notebook.size = Vector2(155,56)
	pause.position = Vector2(1200,10)
	pause.size = Vector2(44,56)
	block(pause, Vector2(13, 18), Vector2(6, 20), INK)
	block(pause, Vector2(25, 18), Vector2(6, 20), INK)
	notebook.pressed.connect(g.show_notes)
	pause.pressed.connect(g.pause_menu)
	g.limb_bar = HBoxContainer.new()
	g.limb_bar.position = Vector2(33,676)
	g.limb_bar.add_theme_constant_override("separation", 7)
	bands.add_child(g.limb_bar)
	# Keep the prompt attached to the final slot, including wide English item names.
	g.limb_bar.add_child(use)
	use.custom_minimum_size = Vector2(0,49)
	g.equipment = label(bands, Vector2(35,747), Vector2(900,34), 15, MIST)
	root.add_child(turn)
	g.shade = block(root, Vector2.ZERO, Vector2(1280,800), Color("142019a8"))
	g.shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(splash)
	splash.hide()
	g.panel = PanelContainer.new()
	root.add_child(g.panel)

func show(title: String, text: String, choices: Array) -> void:
	revision += 1
	var settings_page := title == SETTINGS
	var opening: bool = settings_page and not splash.visible
	splash.visible = settings_page
	if opening: splash.begin(g.title_screen,g.x,g.shade)
	if not settings_page: g.shade.modulate.a = 1
	page = title
	hero = title == "FOREVER TOMATO" and g.title_screen
	if hero:
		title_pointer = false
		title_hover_row = -1
		title_selected = -1
	g.modal = true
	g.shade.visible = not hero
	bands.visible = not g.title_screen
	if opening:
		settings_underlay = g.panel
		settings_underlay.process_mode = Node.PROCESS_MODE_DISABLED
		root.move_child(settings_underlay,g.shade.get_index())
	else:
		root.remove_child(g.panel)
		g.panel.queue_free()
		if not settings_page: clear_settings_underlay()
	g.panel = PanelContainer.new()
	root.add_child(g.panel)
	var encounter: bool = not g.title_screen and title in [ENCOUNTER_TITLE,g.line("boss"),g.line("cart"),g.line("rat_boss"),g.line("ad"),g.line("cat_prompt")]
	if title == PAUSE:
		layout_pause(text, choices)
		return
	var sheet := box(Color.TRANSPARENT if hero or settings_page else PAPER, 0 if hero or settings_page else 31)
	if not hero and not settings_page:
		sheet.border_width_top = 5
		sheet.border_color = RED
	if encounter:
		sheet.bg_color = Color("fff0d5")
		sheet.border_width_top = 8
		sheet.shadow_color = Color("15251fd9")
		sheet.shadow_size = 12
		sheet.shadow_offset = Vector2(8, 8)
	g.panel.add_theme_stylebox_override("panel", sheet)
	var width := 374 if hero else (850 if title == ENCOUNTER_TITLE else (620 if encounter else 720))
	g.panel.custom_minimum_size.x = width
	g.body = Control.new() if hero or settings_page else VBoxContainer.new()
	if hero: g.body.custom_minimum_size = Vector2(374, 650)
	elif settings_page: g.body.custom_minimum_size = Vector2(1280,800)
	else: g.body.add_theme_constant_override("separation", 9)
	g.panel.add_child(g.body)
	var heading := Label.new()
	heading.text = g.tr_text("别挡我吃番茄！", "Move! I'm Eating Tomatoes!") if hero else g.localize(title)
	if hero: heading.custom_minimum_size.y = 82
	heading.add_theme_font_override("font", display if hero else root.theme.default_font)
	heading.add_theme_font_size_override("font_size", (48 if g.language == "en" else 58) if hero else 37)
	heading.add_theme_color_override("font_color", RED)
	heading.add_theme_constant_override("line_spacing", -9 if hero else 1)
	g.body.add_child(heading)
	if encounter:
		var clock := TextureRect.new()
		clock.texture = CLOCK_ICON
		clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		clock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heading.add_child(clock)
		clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
		clock.offset_left = -53
		clock.offset_top = -21
		clock.offset_bottom = 21
	var description := Label.new()
	description.text = g.localize(text)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 18 if hero else 19)
	description.add_theme_color_override("font_color", INK)
	description.add_theme_constant_override("line_spacing", 4)
	description.custom_minimum_size.y = 70 if hero else 46
	if hero: description.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	g.body.add_child(description)
	if hero:
		heading.self_modulate.a = 0
		var sticker := TextureRect.new()
		sticker.texture = LOGO_EN if g.language == "en" else LOGO_ZH
		sticker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sticker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sticker.size = Vector2(530,274)
		heading.add_child(sticker)
		description.position = Vector2(8,273)
		description.size = Vector2(440,40)
		description.custom_minimum_size.y = 0
		description.add_theme_font_override("font", MENU_FACE)
		description.add_theme_font_size_override("font_size", 21)
		description.add_theme_color_override("font_outline_color", WHITE)
		description.add_theme_constant_override("outline_size", 5)
	for i in choices.size():
		var choice = choices[i]
		var b := Button.new()
		b.pressed.connect(choice[1])
		if hero:
			b.text = g.localize(str(choice[0]))
			b.add_theme_font_override("font", MENU_FACE)
			b.focus_entered.connect(paint_title_row.bind(i))
			var row_width := 344 if g.language == "en" else 312
			var row_position := Vector2((width - row_width) * 0.5, 331 + 84*i)
			TomatoDialog.make_button(g.body, b, row_position, 0.65 + 1.75*i, Vector2(row_width,70), 24 if g.language == "en" else 27, func(): return title_selected == i)
			continue
		var active: bool = title == "设置 / SETTINGS" and ((g.language == "en" and i == 1) or (g.language != "en" and i == 0))
		b.text = ("✓   " if active else "    ") + g.localize(str(choice[0]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(width-62,42)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button(b, false, 18)
		if encounter:
			b.custom_minimum_size.y = 48
			var option := box(Color("ead9ba"), 9)
			option.border_width_left = 3
			option.border_color = Color("a28264")
			var focus := option.duplicate() as StyleBoxFlat
			focus.bg_color = Color.TRANSPARENT
			focus.border_color = RED
			focus.set_border_width_all(2)
			var hover := option.duplicate() as StyleBoxFlat
			hover.bg_color = Color("f5cfae")
			b.add_theme_stylebox_override("normal", option)
			b.add_theme_stylebox_override("hover", hover)
			b.add_theme_stylebox_override("pressed", hover)
			b.add_theme_stylebox_override("focus", focus)
		g.body.add_child(b)
	if hero or encounter or settings_page:
		for i in choices.size():
			var row: Button = g.body.get_child(i+2)
			row.focus_neighbor_bottom = row.get_path_to(g.body.get_child(2 + (i+1)%choices.size()))
			row.focus_neighbor_top = row.get_path_to(g.body.get_child(2 + posmod(i-1,choices.size())))
	if settings_page:
		layout_settings(heading,description,choices.size())
	g.panel.reset_size()
	fit()
	fit.call_deferred()
	if g.body.get_child_count() > 2:
		g.body.get_child(3 if settings_page and g.language == "en" else 2).grab_focus()

func layout_pause(objective: String, choices: Array) -> void:
	g.panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var plate := TextureRect.new()
	plate.texture = TomatoDialog.PLATE
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.custom_minimum_size = Vector2(760, 462 if choices.size() > 3 else 406)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.body = plate
	g.panel.add_child(plate)
	var cream := Color("fff5d7")
	var heading := label(plate, Vector2(140, 66), Vector2(480, 56), 42, cream)
	var goal := label(plate, Vector2(89, 125), Vector2(582, 72), 20, cream)
	heading.text = g.localize(PAUSE)
	goal.text = g.localize(objective)
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for line_label in [heading, goal]:
		line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		line_label.add_theme_color_override("font_shadow_color", Color("772a1d"))
		line_label.add_theme_constant_override("shadow_offset_y", 2)
	var rows: Array[Button] = []
	for i in choices.size():
		var b := Button.new()
		b.text = g.localize(str(choices[i][0]))
		var last := i == choices.size() - 1
		var width := 326 if last else 240
		var x := (760 - width) / 2 if last else 136 + 248 * (i % 2)
		TomatoDialog.make_button(plate, b, Vector2(x, 200 + 62 * floori(i / 2.0)), 0.65 + i * 1.75, Vector2(width, 60), 22)
		b.pressed.connect(choices[i][1])
		rows.append(b)
	for i in rows.size():
		var b := rows[i]
		var last := rows.size() - 1
		var peer := i if i == last else (i ^ 1)
		b.focus_neighbor_left = b.get_path_to(rows[peer])
		b.focus_neighbor_right = b.focus_neighbor_left
		b.focus_neighbor_top = b.get_path_to(rows[last if i < 2 else i - 2])
		b.focus_neighbor_bottom = b.get_path_to(rows[0 if i == last else mini(last, i + 2)])
		b.focus_next = b.get_path_to(rows[(i + 1) % rows.size()])
		b.focus_previous = b.get_path_to(rows[posmod(i - 1, rows.size())])
	fit()
	fit.call_deferred()
	rows[0].grab_focus()

func paint_title_row(selected: int) -> void:
	if not hero: return
	title_selected = selected
	for i in g.body.get_child_count()-2:
		var row: Button = g.body.get_child(i+2)
		row.get_child(0).queue_redraw()
		for ink_name in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
			row.add_theme_color_override(ink_name,Color("942e22") if i == selected else Color("35271e"))

func clear_settings_underlay() -> void:
	if is_instance_valid(settings_underlay):
		settings_underlay.hide()
		settings_underlay.queue_free()
		settings_underlay = null
	splash.reveals.clear()

func title_mouse(position: Vector2) -> void:
	var hit := -1
	for i in g.body.get_child_count()-2:
		var row: Button = g.body.get_child(i+2)
		if row.get_global_rect().has_point(position): hit = i
	if title_pointer and hit == title_hover_row: return
	title_pointer = true
	title_hover_row = hit
	var owner := root.get_viewport().gui_get_focus_owner()
	if owner and owner.get_parent() == g.body: owner.release_focus()
	paint_title_row(hit)

func layout_settings(heading: Label, controls: Label, count: int) -> void:
	splash.reveals.clear()
	heading.position = Vector2(210,142)
	heading.size = Vector2(840,90)
	heading.add_theme_font_size_override("font_size",66)
	heading.add_theme_color_override("font_color",WHITE)
	heading.add_theme_color_override("font_shadow_color",Color("682b25"))
	heading.add_theme_constant_override("shadow_offset_y",4)
	controls.position = Vector2(634,246)
	controls.custom_minimum_size = Vector2.ZERO
	controls.text = ""
	var entries: PackedStringArray = g.line("help_controls").replace("；",";").split(";")
	for i in entries.size():
		var entry := entries[i].strip_edges().replace(": ", " ")
		var split_at := entry.find(" ")
		var row := block(controls,Vector2(0,i*47),Vector2(435,45),Color("fff1d5"))
		var keys := label(row,Vector2(9,5),Vector2(208,35),18,WHITE)
		var key_bg := box(Color("314c41"),5)
		key_bg.set_corner_radius_all(5)
		keys.add_theme_stylebox_override("normal",key_bg)
		keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		keys.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		keys.text = entry.left(split_at)
		var action := label(row,Vector2(235,0),Vector2(190,45),23,INK)
		action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		action.text = entry.substr(split_at+1)
		splash.register_reveal(row,0.55+i*0.025)
	for i in count:
		var b: Button = g.body.get_child(i+2)
		b.text = b.text.strip_edges()
		b.custom_minimum_size = Vector2.ZERO
		b.position = [Vector2(212,246),Vector2(395,246),Vector2(212,331),Vector2(212,505)][i]
		b.size = Vector2(177 if i<2 else 360,60)
		b.add_theme_font_size_override("font_size",25)
		var selected: bool = (i == 0 and g.language != "en") or (i == 1 and g.language == "en")
		var normal := box(Color("243e33") if selected else Color("fff1d5"),10)
		normal.content_margin_left = 19
		normal.set_corner_radius_all(7)
		normal.shadow_color = Color("692a25")
		normal.shadow_offset = Vector2(2,4)
		normal.shadow_size = 2
		b.add_theme_stylebox_override("normal",normal)
		b.add_theme_color_override("font_color",WHITE if selected else INK)
		var highlight := normal.duplicate() as StyleBoxFlat
		highlight.bg_color = Color("ffe298")
		for state_name in ["hover","pressed"]:
			b.add_theme_stylebox_override(state_name,highlight)
		var focus := box(Color.TRANSPARENT)
		focus.set_border_width_all(3)
		focus.border_color = Color("e99e33")
		focus.set_corner_radius_all(7)
		b.add_theme_stylebox_override("focus",focus)
		b.add_theme_color_override("font_focus_color",WHITE if selected else INK)
		splash.register_reveal(b,0.54+i*0.045)
	splash.register_reveal(heading,0.48)
	var fullscreen: Button = g.body.get_child(4)
	var indicator := WindowIndicator.new()
	indicator.flat = true
	indicator.focus_mode = Control.FOCUS_NONE
	indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indicator.position = Vector2(289,10)
	indicator.size = Vector2(56,40)
	fullscreen.add_child(indicator)
	var audio := block(g.body,Vector2(212,418),Vector2(360,57),Color("fff1d5"))
	var speaker := VolumeGlyph.new()
	speaker.position = Vector2(17,12)
	audio.add_child(speaker)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.value = g.volume_percent
	slider.position = Vector2(63,10)
	slider.size = Vector2(197,37)
	var track := box(Color("adb4a2"))
	track.set_corner_radius_all(3)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = RED
	slider.add_theme_stylebox_override("slider",track)
	slider.add_theme_stylebox_override("grabber_area",fill)
	slider.add_theme_stylebox_override("grabber_area_highlight",fill)
	audio.add_child(slider)
	var reading := label(audio,Vector2(264,0),Vector2(87,57),21,INK)
	reading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reading.text = "%d%%" % int(slider.value)
	slider.value_changed.connect(func(value: float):
		reading.text = "%d%%" % int(value)
		g.set_volume(value))
	splash.register_reveal(audio,0.62)
	# Arrow navigation also reaches the slider between display and back.
	var back: Button = g.body.get_child(5)
	slider.focus_neighbor_top = slider.get_path_to(fullscreen)
	slider.focus_neighbor_bottom = slider.get_path_to(back)
	fullscreen.focus_neighbor_bottom = fullscreen.get_path_to(slider)
	back.focus_neighbor_top = back.get_path_to(slider)
	var chinese: Button = g.body.get_child(2)
	var english: Button = g.body.get_child(3)
	chinese.focus_neighbor_right = chinese.get_path_to(english)
	english.focus_neighbor_left = english.get_path_to(chinese)
	chinese.focus_neighbor_bottom = chinese.get_path_to(fullscreen)
	english.focus_neighbor_top = english.get_path_to(back)

class WindowIndicator extends CheckButton:
	func _ready() -> void:
		get_window().size_changed.connect(sync)
		sync()

	func sync() -> void:
		set_pressed_no_signal(get_window().mode == Window.MODE_FULLSCREEN)

class VolumeGlyph extends Control:
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(0,12),Vector2(8,12),Vector2(17,5),Vector2(17,29),Vector2(8,22),Vector2(0,22)]),INK)
		draw_arc(Vector2(15,17),10,-0.85,0.85,12,INK,2.5,true)
		draw_arc(Vector2(15,17),16,-0.85,0.85,14,INK,2.5,true)

func fit() -> void:
	g.panel.reset_size()
	if page == SETTINGS:
		g.panel.scale = Vector2.ONE
		g.panel.position = Vector2.ZERO
		return
	var clock_card := page == ENCOUNTER_TITLE
	var s := minf(1, (568.0 if clock_card else 736.0)/maxf(1,g.panel.size.y))
	g.panel.scale = Vector2(s,s)
	g.panel.position = CARD_ORIGIN if hero else (Vector2(1280,800)-g.panel.size*s)*0.5
	if clock_card: g.panel.position.y -= 32.0

func update() -> void:
	bands.visible = not g.title_screen
	if g.title_screen: return
	folio.text = "%02d" % g.FOLIOS[g.room]
	g.room_title.text = g.room_name()
	g.hud.text = g.objective()
	notebook.text = g.tr_text("笔记", "Notes") + "   %d" % g.notes.size()
	pause.tooltip_text = g.tr_text("暂停", "Pause") + "  [Esc]"
	var item: Dictionary = g.nearest()
	use.visible = not g.modal and not item.is_empty() and g.dialogue.frame.is_empty()
	if use.visible:
		var reachable: bool = g.can_reach(item)
		use.modulate = WHITE if reachable else MIST
		use.text = ("[ F ]   " if reachable or item.id in ["switch","clock"] else "[ Space ↑ ]   ") + g.localize(str(item.text))
	g.equipment.text = g.tr_text("A/D  移动      Shift  切换", "A/D  Move      Shift  Equip") + (g.tr_text("      R  回溯", "      R  Rewind") if g.flags.get("doll",false) else "")
	g.equipment.text += "      Space ↑"
	if g.room == 8 and g.flags.has("road_method"):
		g.equipment.text += "     "+g.line(["stage_one","stage_two","stage_three"][clampi(g.count_of("crossings"),0,2)])+"   →"
	elif g.room == 8 and g.flags.get("button",false):
		g.equipment.text = g.tr_text("可以通行", "Walk") if g.flags.get("green",false) else g.tr_text("等待绿灯…", "Wait for green…")
	g.refresh_slots()

func slots() -> void:
	var signature: String = str([g.language,g.limbs,g.equipped,g.flags.get("left"),g.flags.get("left_unlocked"),g.flags.get("leg_slot")])
	if signature == g.slot_signature: return
	g.slot_signature = signature
	for child in g.limb_bar.get_children():
		if child == use: continue
		g.limb_bar.remove_child(child)
		child.queue_free()
	for slot in ["slot_r","slot_l","slot_leg"]:
		var id: String = str({"slot_r":g.equipped,"slot_l":g.flags.get("left",""),"slot_leg":g.flags.get("leg_slot","")}[slot])
		var card := Button.new()
		card.tooltip_text = {"slot_r":"Shift","slot_l":"Alt + Q","slot_leg":"Alt + Z"}[slot]
		card.text = g.line(slot) + "   " + (g.limb_name(id) if id else "—")
		card.custom_minimum_size = Vector2(196,49)
		card.disabled = (slot=="slot_l" and not g.flag("left_unlocked")) or (slot=="slot_leg" and id=="")
		button(card,true,17)
		card.add_theme_stylebox_override("normal",box(RED if id else Color("30443b"),8))
		card.focus_mode = Control.FOCUS_NONE
		card.pressed.connect(g.rack.bind(slot))
		g.limb_bar.add_child(card)
	g.limb_bar.move_child(use,-1)
