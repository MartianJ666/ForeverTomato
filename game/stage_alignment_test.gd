extends SceneTree
## GPU regression: change one object state at a frozen time and measure actual pixels
## around its interaction point. Ignore HUD, carried inventory, and actor redraws.

var game
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func frame() -> Image:
	game.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func probe(room_index: int, id: String, flag: String) -> void:
	game.enter_room(room_index)
	game.close_panel()
	game.dialogue.clear()
	game.transition = 0.0
	game.elapsed = 1.0
	game.flags.erase(flag)
	if id == "tomato": game.flags.dark = true
	game.build_objects()
	var px := -1
	for obj in game.objects:
		if str(obj.id) == id:
			px = int(obj.x)
	game.x = px
	var target_ok: bool = px > 0 and str(game.nearest().get("id", "")) == id
	game.x = 75.0
	var before := await frame()
	game.flags[flag] = true
	var after := await frame()
	var changed := 0
	var total_x := 0
	for yy in range(145, 607):
		for xx in range(maxi(0, px - 90), mini(1280, px + 91)):
			var a := before.get_pixel(xx, yy)
			var b := after.get_pixel(xx, yy)
			if absf(a.r-b.r) + absf(a.g-b.g) + absf(a.b-b.b) > 0.16:
				changed += 1
				total_x += xx
	var center := float(total_x) / maxi(1, changed)
	var ok := target_ok and changed >= 40 and absf(center - px) < 20.0
	print("PIXEL ",id," target=",px," centroid=",snappedf(center,0.1)," changed=",changed," nearest=",target_ok," pass=",ok)
	if not ok:
		failures += 1

func run() -> void:
	game = load("res://main.tscn").instantiate()
	game.language_path = ""
	game.save_path = "user://qa-stage-pixels.json"
	root.add_child(game)
	await process_frame
	game.new_game()
	game.close_panel()
	game.set_process(false)
	await probe(0, "tomato", "doll")
	await probe(1, "anomaly", "resolved")
	await probe(1, "firecase", "key")
	await probe(5, "bucket", "bucket")
	await probe(3, "soap", "soap")
	print("PIXEL RESULT: ",failures," failures")
	quit(1 if failures else 0)
