extends Node2D

signal covered
signal finished

const TitleArt := preload("res://title_press.gd")
const SPLASH := preload("res://art/journey/title_impact.png")
const HIT := Vector2(171,132)
const IMPACT := 1.07
const FULL_RED := 1.73
const DARKEN := 1.90
const REVEAL := 2.25
const END := 2.79
const DARK_RED := Color("251315")

var art: TitleArt
var start_position: Vector2
var impact_position: Vector2
var age := 0.0
var juice_front := Sprite2D.new()

func _ready() -> void:
	juice_front.texture = SPLASH
	juice_front.region_enabled = true
	var cell := SPLASH.get_size()*0.5
	juice_front.region_rect = Rect2(cell,cell)
	juice_front.region_filter_clip_enabled = true
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://title_juice_front.gdshader")
	juice_front.material = ink
	add_child(juice_front)
	juice_front.hide()
	hide()
	set_process(false)

func play(title_art: TitleArt, title_time: float, in_place := false) -> void:
	art = title_art
	start_position = art.fruit_position(title_time)
	impact_position = start_position if in_place else HIT
	age = IMPACT if in_place else 0.0
	juice_front.hide()
	show()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	var previous := age
	age += delta
	update_juice_front()
	if previous < DARKEN and age >= DARKEN:
		covered.emit()
	if age >= END:
		hide()
		set_process(false)
		finished.emit()
	else:
		queue_redraw()

func update_juice_front() -> void:
	# Only the liquid reaches the lens. The peel, seeds and calyx stay at the impact.
	var start := IMPACT+0.36
	juice_front.visible = age >= start and age < FULL_RED
	if not juice_front.visible: return
	var progress := smoothstep(start,FULL_RED,age)
	var screen := get_viewport_rect()
	juice_front.position = impact_position.lerp(screen.get_center(),progress*0.64)
	var width := lerpf(32,screen.size.length()*2.8,progress)
	juice_front.scale = Vector2.ONE*width/juice_front.region_rect.size.x

func _draw() -> void:
	if age < IMPACT:
		draw_run()
		return
	var screen := get_viewport_rect()
	if age < FULL_RED:
		draw_impact(screen)
	else:
		var color := TitleArt.RED.lerp(DARK_RED,smoothstep(DARKEN,REVEAL,age))
		color.a = 1.0 - smoothstep(REVEAL,END,age)
		draw_rect(screen,color)

func draw_run() -> void:
	var t := age/IMPACT
	# Accelerate through the first step, then keep an even cadence up to the impact.
	var progress := (0.5*t*t/0.18 if t<0.18 else t-0.09)/0.91
	var distance := start_position.distance_to(HIT)*progress
	var lift := 5.0*pow(sin(TAU*distance/TitleArt.STRIDE),2)
	var center := start_position.lerp(HIT,progress)-Vector2(0,lift)
	var ground := HIT.direction_to(start_position).rotated(-TitleArt.FRUIT_TILT)
	art.fruit(self,center,distance,ground,lift)

func draw_impact(screen: Rect2) -> void:
	var t := age-IMPACT
	var frame := 0
	var width := lerpf(455,482,smoothstep(0,0.10,t))
	if t >= 0.10:
		frame = 1
		width = lerpf(482,605,smoothstep(0.10,0.21,t))
	if t >= 0.21:
		frame = 2
		width = lerpf(605,957,smoothstep(0.21,0.33,t))
	if t >= 0.33:
		frame = 3
		width = lerpf(957,1120,smoothstep(0.33,0.53,t))
	var cell := SPLASH.get_size()*0.5
	var region := Rect2(Vector2(frame%2,frame/2)*cell,cell)
	draw_texture_rect_region(SPLASH,Rect2(impact_position-Vector2.ONE*width/2,Vector2.ONE*width),region)
	var wash := TitleArt.RED
	wash.a = smoothstep(0.57,FULL_RED-IMPACT,t)
	draw_rect(screen,wash)
