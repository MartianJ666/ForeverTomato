extends Node2D

const FIELD := Rect2(0, 78, 1280, 580)
const THROW := 54.0
const DEAD_ZONE := 7.0
const KNOB_TINT := Color(1, 1, 1, 0.62)
const TART_TINT := Color(1, 1, 1, 0.5)
const TART := preload("res://art/stage_ink/eggtart.png")
const TOY := preload("res://art/stage_ink/tomatotoy.png")

var tracking := false
var anchor := Vector2.ZERO
var travel := 0.0
var axis := 0.0

func _ready() -> void:
	hide()
	get_window().focus_exited.connect(cancel)
	get_window().mouse_exited.connect(cancel)

func begin(point: Vector2) -> void:
	tracking = true
	anchor = point
	travel = 0.0
	axis = 0.0
	hide()
	queue_redraw()

func drag(point: Vector2) -> void:
	travel = clampf(point.x - anchor.x, -THROW, THROW)
	if absf(travel) > DEAD_ZONE: show()
	axis = signf(travel) * clampf((absf(travel) - DEAD_ZONE) / (THROW - DEAD_ZONE), 0.0, 1.0)
	queue_redraw()

func cancel() -> void:
	tracking = false
	hide()
	axis = 0.0

func _draw() -> void:
	var center := anchor.clamp(FIELD.position + Vector2(74, 20), FIELD.end - Vector2(74, 20))
	# The tart is painted on a diagonal. Level its long axis with the drag gesture.
	var tart_size := TART.get_size().normalized() * (2 * THROW + 12)
	draw_set_transform(center, deg_to_rad(29))
	draw_texture_rect(TART, Rect2(-tart_size * 0.5, tart_size), false, TART_TINT)
	draw_set_transform(Vector2.ZERO)
	var knob := center + Vector2(travel, 0)
	draw_circle(knob, 17, Color("202823") * KNOB_TINT, true, -1, true)
	draw_circle(knob, 14, Color("f4ebd6") * KNOB_TINT, true, -1, true)
	var art_size := TOY.get_size() * (25.0 / TOY.get_size().x)
	draw_texture_rect(TOY, Rect2(knob - art_size * 0.5, art_size), false, KNOB_TINT)
