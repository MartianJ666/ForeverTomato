extends Control

signal rewound
const OPEN_TIME := 0.96
var closing := false
var reveals: Array[Control] = []
var ripple_time := 0.0
var title_dimmer: ColorRect
const BODY := preload("res://art/journey/body_idle.png")
const ARM := preload("res://art/journey/arm.png")
const FRUIT := preload("res://art/stage_ink/tomatotoy.png")
const RELEASE := 0.22
const IMPACT := 0.49
const HIT := Vector2(647,378)
var elapsed := 0.0
var feet := Vector2(225,607)
var actor_scale := 1.0
var facing := 1.0
var print_layer := TextureRect.new()

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1280,800)
	print_layer.texture = load("res://art/journey/settings_juice.png")
	print_layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	print_layer.size = size
	print_layer.mouse_filter = MOUSE_FILTER_IGNORE
	var ink := ShaderMaterial.new()
	ink.shader = preload("res://juice_print.gdshader")
	print_layer.material = ink
	add_child(print_layer)

func begin(from_title: bool, world_x: float, dimmer: ColorRect) -> void:
	title_dimmer = dimmer if from_title else null
	dimmer.modulate.a = 0.0 if from_title else 1.0
	feet = Vector2(225,607) if from_title else Vector2(world_x,590)
	actor_scale = 1.0 if from_title else 154.0/221.0
	facing = 1.0 if feet.x < HIT.x else -1.0
	elapsed = 0
	ripple_time = 0
	closing = false
	print_layer.hide()
	queue_redraw()

func register_reveal(control: Control, delay: float) -> void:
	control.set_meta("rest_y",control.position.y)
	control.set_meta("delay",delay)
	reveals.append(control)
	update_reveal(control)

func update_reveal(control: Control) -> void:
	var time := elapsed - float(control.get_meta("delay"))
	control.position.y = float(control.get_meta("rest_y")) + 12.0 * pow(1.0-clampf(time/0.22,0,1),2)
	control.modulate.a = clampf(time/0.16,0,1)

func _process(delta: float) -> void:
	if not visible: return
	var previous := elapsed
	elapsed = clampf(elapsed + (-delta if closing else delta),0,OPEN_TIME)
	if title_dimmer: title_dimmer.modulate.a = smoothstep(0,0.22,elapsed)
	if closing or elapsed != previous:
		for control in reveals: update_reveal(control)
		queue_redraw()
	elif elapsed >= OPEN_TIME:
		ripple_time += delta
	print_layer.visible = elapsed >= IMPACT
	if print_layer.visible:
		print_layer.material.set_shader_parameter("age",elapsed-IMPACT)
		print_layer.material.set_shader_parameter("ripple_offset",ripple_time)
	if closing and elapsed <= 0:
		closing = false
		rewound.emit()

func _draw() -> void:
	if elapsed >= IMPACT+0.26: return
	var wind := smoothstep(0.0,0.15,elapsed)
	var swing := smoothstep(0.15,RELEASE+0.035,elapsed)
	var angle := 1.0 + wind*1.35 - swing*3.13
	var actor_axes := Vector2(facing,1)*actor_scale
	var shoulder := feet + Vector2(18,-118)*actor_axes
	var hand := shoulder + Vector2.from_angle(angle)*actor_axes*59
	draw_set_transform(feet,(-0.12*wind+0.21*swing)*facing,Vector2(-facing,1)*actor_scale)
	var height := 221.0
	var width := height*BODY.get_width()/BODY.get_height()
	draw_texture_rect(BODY,Rect2(-width/2,-height,width,height),false)
	draw_set_transform(shoulder,(angle-PI/2)*facing,actor_axes)
	draw_texture_rect(ARM,Rect2(-14,-6,28,72),false)
	var t := clampf((elapsed-RELEASE)/(IMPACT-RELEASE),0,1)
	var origin := shoulder + Vector2.from_angle(-0.78)*actor_axes*59
	var point := hand if elapsed<RELEASE else origin.lerp(HIT,t) - Vector2(0,102*sin(PI*t))
	var diameter := lerpf(40,155,t*t)
	draw_set_transform(point,t*1.2,Vector2.ONE)
	draw_texture_rect(FRUIT,Rect2(-diameter/2,-diameter/2,diameter,diameter),false)
	draw_set_transform(Vector2.ZERO)
