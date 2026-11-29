extends Control

const INK := Color("202823")
const PAPER := Color("fff3d9")
const RED := Color("ae392d")
var game
var caption := RichTextLabel.new()
var panel := PanelContainer.new()
var anchor := 0.0
var remaining := 0.0
var shot_time := 0.0
var frames: Array = []
var frame: Dictionary = {}
var picture: Texture2D

func setup(owner_game) -> void:
	game = owner_game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = PAPER
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_content_margin_all(12)
	style.shadow_size = 3
	panel.add_theme_stylebox_override("panel",style)
	add_child(panel)
	panel.resized.connect(place_caption)
	panel.add_child(caption)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.bbcode_enabled = true
	caption.fit_content = true
	caption.scroll_active = false
	caption.add_theme_font_override("normal_font",game.print_ui.root.theme.default_font)
	caption.add_theme_font_size_override("normal_font_size",20)
	caption.add_theme_color_override("default_color",INK)
	panel.hide()

func clear() -> void:
	frame.clear()
	frames.clear()
	picture = null
	remaining = 0.0
	panel.hide()
	queue_redraw()

func speak(words: String, from_x: float) -> void:
	var msg: String = game.localize(words)
	anchor = clampf(from_x,48,1232)
	var width := clampf(game.print_ui.root.theme.default_font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+36,118,484)
	caption.custom_minimum_size.x = width-30
	caption.text = msg
	if msg==game.line("wake"):
		var term := "番茄" if game.language=="zh_CN" else ("tomatoes" if "tomatoes" in msg else "tomato")
		caption.text = msg.replace(term,"[wave amp=10 freq=4][color=#b33224][font_size=24]"+term+"[/font_size][/color][/wave]")
	panel.position = Vector2(clampf(anchor-width*0.38,18,1262-width),350 if picture==null else 494)
	panel.reset_size()
	place_caption()
	panel.show()
	remaining = clampf(2.4+msg.length()*0.065,3.5,11)
	queue_redraw()

func place_caption() -> void:
	var baseline := 350.0 if picture==null else 494.0
	panel.position.y = maxf(80.0,minf(baseline,644.0-panel.size.y))

func play(sequence: Array) -> void:
	clear()
	frames = sequence.duplicate()
	advance()

func advance() -> void:
	if frames.is_empty():
		clear()
		return
	frame = frames.pop_front()
	if frame.shot == "tomato_king":
		picture = game.renderer.textures.new_tomato
	elif frame.shot=="ward":
		var atlas:=AtlasTexture.new()
		atlas.atlas=game.renderer.textures.clinic
		var half:=atlas.atlas.get_height()/2.0
		atlas.region=Rect2(0,half+2,atlas.atlas.get_width(),half-4)
		picture=atlas
	else: picture = load("res://art/journey/shot_"+str(frame.shot)+".jpg")
	shot_time = 0.0
	if frame.get("line","")!="": speak(game.line(frame.line),640)
	else: panel.hide()
	queue_redraw()

func tick(delta: float) -> void:
	if not frame.is_empty():
		shot_time += delta
		if shot_time >= frame.duration: advance()
		queue_redraw()
	elif remaining>0:
		remaining -= delta
		if remaining<=0:
			panel.hide()
			queue_redraw()

func _draw() -> void:
	if picture != null:
		draw_rect(Rect2(0,78,1280,580),Color("182824ed"))
		if frame.shot == "tomato_king":
			var throne: Texture2D = game.renderer.textures.golden
			var reveal := smoothstep(0.0, 0.65, shot_time)
			var seat := Vector2(throne.get_width(), throne.get_height()) * (245.0 / throne.get_height())
			draw_texture_rect(throne, Rect2(Vector2(640 - seat.x / 2, 615 - seat.y), seat), false)
			var size_king := picture.get_size() * (260.0 / picture.get_height())
			var top := Vector2(640 - size_king.x / 2, 162 + 84 * (1 - reveal))
			draw_texture_rect(picture, Rect2(top, size_king), false, Color(1, 0.65, 0.62, reveal))
			return
		var size_px := picture.get_size()
		var size_on_page := size_px * minf(1180/size_px.x,552/size_px.y)
		var dest := Rect2((Vector2(1280,736)-size_on_page)*0.5,size_on_page)
		draw_rect(dest.grow(5),PAPER)
		draw_texture_rect(picture,dest,false)
		if frame.shot=="parking":
			var curtain:=dest.size.x*.5*(1-smoothstep(0,1.15,shot_time))
			draw_rect(Rect2(dest.position,Vector2(curtain,dest.size.y)),INK)
			draw_rect(Rect2(dest.end.x-curtain,dest.position.y,curtain,dest.size.y),INK)
	elif panel.visible:
		var root_point := Vector2(anchor,panel.position.y+panel.size.y-2)
		var tip := PackedVector2Array([root_point-Vector2(10,1),root_point+Vector2(2,13),root_point+Vector2(10,-1)])
		draw_colored_polygon(tip,INK)
