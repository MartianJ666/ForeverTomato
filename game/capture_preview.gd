extends SceneTree

var game
func _initialize() -> void:
	call_deferred("capture")

func shot(name: String) -> void:
	game.transition = 0.0
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var result = root.get_texture().get_image().save_png("res://../preview-" + name + ".png")
	print("PREVIEW ", name, ": ", result)
	assert(result == OK)

func capture() -> void:
	game = load("res://main.tscn").instantiate()
	game.language_path = ""
	root.add_child(game)
	await process_frame
	game.save_path = "user://preview-journey.json"
	await shot("title")
	game.new_game()
	game.close_panel()
	game.interact("tomato")
	game.interact("tart")
	game.close_panel()
	game.x = 620
	await shot("office")
	game.enter_room(2)
	game.close_panel()
	game.x = 660
	await shot("glass-hall")
	game.enter_room(1)
	game.close_panel()
	game.x = 650
	await shot("corridor")
	game.x = 790
	game.use_nearest()
	await shot("clock-encounter")
	game.close_panel()
	var rooms := {11: "manager", 12: "garage", 3: "washroom", 4: "elevator", 5: "storage", 6: "reception", 7: "courtyard", 8: "street", 9: "doorstep"}
	for index in rooms:
		game.enter_room(index)
		game.close_panel()
		game.x = 390
		if index==12:
			game.acquire("pump")
			game.flags.left_unlocked=true
			game.flags.leg_slot="leg"
			game.flags.car1=true
			game.x=570
		await shot(rooms[index])
	game.enter_room(10)
	game.close_panel()
	game.limbs = ["hand", "tart", "hammer", "wheel"]
	game.x = 600
	await shot("home")
	game.notes = ["clock", "moon", "bell", "reception", "crossing", "name"]
	game.show_notes()
	await shot("notes")
	game.close_panel()
	game.ending()
	await shot("ending")
	game.close_panel()
	game.ending_elapsed=3
	await shot("hospital-reveal")
	game.set_language("en")
	await shot("settings-en")
	game.show_title()
	await shot("title-en")
	game.new_game()
	game.close_panel()
	await shot("office-en")
	game.set_language("zh_CN")
	await shot("settings")
	quit(0)


