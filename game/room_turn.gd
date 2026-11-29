extends Control

const STAGE := Rect2(0,78,1280,580)
var previous: ImageTexture
var reverse := false
var remaining := 0.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()

func start(backwards: bool, capture_world: bool) -> void:
	reverse = backwards
	previous = null
	if capture_world and DisplayServer.get_name() != "headless":
		var frame := get_viewport().get_texture().get_image()
		if frame != null and not frame.is_empty():
			previous = ImageTexture.create_from_image(frame)
	advance(1.0)

func advance(value: float) -> void:
	if remaining == value: return
	remaining = value
	visible = value > 0
	if not visible: previous = null
	queue_redraw()

func _draw() -> void:
	var extent := lerpf(-22,1302,smoothstep(0,1,remaining))
	var covered := clampf(extent,0,1280)
	var left := 0.0 if reverse else 1280-covered
	var area := Rect2(left,STAGE.position.y,covered,STAGE.size.y)
	if covered > 0:
		if previous:
			var ratio := previous.get_size()/Vector2(1280,800)
			draw_texture_rect_region(previous,area,Rect2(area.position*ratio,area.size*ratio))
		else:
			draw_rect(area,Color("283c34"))
	var edge := extent if reverse else 1280-extent
	var sign_x := -1.0 if reverse else 1.0
	var lip := sin(PI*remaining)
	for stripe in [[14.0,Color("273a31")],[9.0,Color("ffedce")],[3.0,Color("b54632")]]:
		var w: float = stripe[0]*lip
		if w > 0.01:
			draw_rect(Rect2(edge-(w if reverse else 0.0),78,w,580),stripe[1])
		edge += sign_x*w
