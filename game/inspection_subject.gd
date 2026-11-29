extends Node2D
## Draw one hotspot in isolation, including props made of several drawing commands.
var game
var item: Dictionary
var flags: Dictionary
var room: int
var font: Font
var bounds := Rect2()
var texture: Texture2D
var source_region := Rect2()

func prepare(owner_game, target: Dictionary) -> void:
	game = owner_game
	room = game.room
	font = game.font
	item = target.duplicate()
	flags = game.flags.duplicate(true)
	texture = null
	var id := str(item.id)
	var key := ""
	match str(item.kind):
		"tomato":
			if id == "eat": key = "new_tomato"
			else: key = "tomatotoy"
		"cabinet": key = "eggtart" if id == "tart" and not flags.get("tart") else "cabinet"
		"home_window": key = "new_window"
		"clock": bounds = Rect2(-42,float(item.target_y)-42,84,84)
		"switch","bell":
			var y := float(item.target_y) if item.target_y > 0 else 413.0
			bounds = Rect2(-20,y-27,40,54)
		"mirror","screen","board": bounds = Rect2(-55,332 if id=="ad" else 364,110,68)
		"traffic": bounds = Rect2(-28,323,56,268)
		"hammer": bounds = Rect2(-17,546,44,49)
		"window": bounds = Rect2(-290,194,580,299)
		"door":
			if room==9 and id=="exit": key = "new_gate"
			elif room in [7,8]: bounds = Rect2(-40,460,80,132)
			elif room == 12 and id == "exit": bounds = Rect2(-60,349,120,242)
			elif room == 1 and id == "exit" and flags.get("gate_open"): bounds = Rect2(-35,393,145,198)
			elif room == 4 or (id=="return_door" and room in [5,12]): key = "elevator"
			else: key = "走廊1-1" if room==1 else "door"
		"fixture":
			if id == "tissue": bounds = Rect2(-19,436,44,45)
			else: key = "golden" if id=="toilet" else "shelf"
		"note": key = "document"
		"monster": key = "走廊1-2"
		"bucket": key = "bucket_juice" if flags.get("juice") else ("bucket_water" if (flags.get("water") or flags.get("suds")) else "bucket_empty")
		"soap": key = "shampoo"
		"speaker": key = "boss" if id=="boss" else "laba"
		"chairs": key = "new_chair"
		"valve": bounds = Rect2(-16,511,32,32)
		"catchment": key = "bucket_juice" if flags.get("juice") else "bucket_water" if (flags.get("water") or flags.get("suds")) else "bucket_empty"
		"cat": key = "lioncat"
		"device": key = id
		"cup": key = "trophy"
		"firecase": key = "case_open" if flags.get("key") else "case_closed"
		"chips": key = "走廊1-4" if id=="fries" else "chips"
		"car": key = {"car1":"redcar","car2":"bluecar","car3":"yellorcar"}[id]
		"cart": key = "dianfengchang" if flags.get("starch") else "snack-shop"
		"rat": key = "rat_boss"
		_: key = str(item.kind)
	if not key.is_empty():
		texture = game.renderer.textures[key]
		# Interactive sprites are trimmed on import. Keep inspection off the GPU readback path.
		source_region = Rect2(Vector2.ZERO, texture.get_size())
		bounds = Rect2(-source_region.size*0.5,source_region.size)
	item.x = 0
	queue_redraw()

func _draw() -> void:
	if item.is_empty(): return
	if texture:
		draw_texture_rect_region(texture,bounds,source_region)
		return
	match str(item.id):
		"window": game.renderer.pane(self,0,204,552,271,game)
		"eat": game.renderer.tomato(self,0,491)
		"hammer": game.renderer.hammer(self,0,589,1)
		_: game.renderer.prop(self,item,flags,room)
