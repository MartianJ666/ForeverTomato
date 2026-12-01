extends "res://main.gd"

# New rooms are appended to the legacy IDs so existing saves keep their location.
const MANAGER := 11
const GARAGE := 12
const STAFF_BOUNDARY := 816.0
const ROAST_SECONDS := 1.6
const FOLIOS := [1,2,3,4,6,8,9,10,11,12,13,5,7]
var copy: Dictionary = {}
var ad_delay := -1.0
var equip_delay := 0.0
var street_wait := 0.0
var ward_alpha := 0.0
var gate_intro := 0.0
var ending_elapsed := 0.0
var fall_flash := 0.0
var rat_flash := 0.0
var traffic_wave := -1
var steam_time := 0.0
var climb_time := 0.0
var cat_effect := 0.0
var grease_time := 0.0
var ash_time := 0.0
var staff_fall := 0.0
var sound := AudioStreamPlayer.new()
var score := preload("res://background_score.gd").new()
var dialogue := preload("res://scene_dialogue.gd").new()
var inspection := preload("res://object_inspection.gd").new()
var drag_stick := preload("res://drag_stick.gd").new()
var chair_jolt := 0.0
var chair_sitting := false
var garage_scatter := 0.0
var sky_phase := 0.0
var sky_cycle := 0.0
var speech_anchor := -1.0

func _ready() -> void:
	if FileAccess.file_exists("res://journey_copy.json"):
		copy = JSON.parse_string(FileAccess.get_file_as_string("res://journey_copy.json"))
	add_child(sound)
	super()
	print_ui.root.add_child(dialogue)
	print_ui.root.move_child(dialogue,print_ui.turn.get_index())
	dialogue.setup(self)
	print_ui.root.add_child(drag_stick)
	print_ui.root.add_child(inspection)
	inspection.setup(self)
	add_child(score)
	quit_dialog.confirm.pressed.connect(score.stop)

func line(id: String) -> String:
	var pair: Array = copy.get(id, [])
	if pair.size() == 2:
		return pair[1 if language == "en" else 0]
	push_warning("Missing authored copy: "+id)
	return "〔…〕"

func room_name() -> String:
	if room == MANAGER: return line("manager")
	if room == GARAGE: return line("garage")
	return localize(ROOMS[room])

func objective() -> String:
	match room:
		MANAGER: return line("manager_goal")
		GARAGE: return line("garage_goal")
		1:
			if flag("gate_open"): return line("open_gate")
			if flag("key"): return line("case_open")
			if flag("hammer"): return line("case_need")
			if flag("resolved"): return line("peaceful_note" if flag("peaceful") else "break_head_note")
		4: return line("floor_open") if flags.get("b1") else line("first_step")
		5: return line("cabinet_need")
		6:
			match count_of("ad_phase"):
				3: return line("ad_wait")
				4: return line("ad_skip")
				5: return line("ad_clear")
				_: return line("ad_x")
		8:
			var n := clampi(count_of("crossings"),0,3)
			if n == 3: return line("street_done")+"   →"
			var toll := line(["toll1","toll2","toll3"][n])
			if flags.get("road_method")=="sprint": return toll+"   "+line("sprint")+"   →   [ Space ↑ ]"
			return toll+"   "+(line(str(flags.road_method))+"   →" if flags.has("road_method") else "[ F ]")
	return localize(GOALS[room])

func intro() -> String:
	if room==0: return line("wake")
	if room==1: return line("clock_intro")
	if room==7: return line("chair_intro")
	if room==6: return line("front_intro")
	if room == MANAGER: return line("manager_goal")
	if room == GARAGE: return line("garage_intro")
	if room == 8: return line("street_intro")
	if room == 4: return line("first_step")
	return localize(INTROS[room])

func limb_name(id: String) -> String:
	if id in ["extinguisher","soap","leg","sausage","pump","trophy"]:
		return line(id) if id != "soap" else localize("沐浴露 / Soap")
	return super(id)

func spot(id: String, pos_x: int, kind: String, caption := "") -> void:
	obj(id,pos_x,line(id if caption.is_empty() else caption),kind)

func build_objects() -> void:
	super()
	match room:
		0:
			spot("photo",335,"note")
			spot("drawer",595,"note")
			spot("plans",130,"note")
		1:
			spot("firecase",1015,"firecase")
			spot("fries",365,"chips")
		2:
			if not flag("bucket"): spot("juice_bucket",435,"bucket")
			else: obj("catch_juice",570,line("juice_bucket"),"catchment")
			spot("power",935,"switch")
		3:
			objects = objects.filter(func(o): return o.id!="bucket")
			spot("valve",526,"valve")
			spot("mirror",695,"mirror")
			spot("toilet",994,"fixture")
		4: spot("close_door",384,"switch")
		5:
			spot("shelf",200,"fixture")
			spot("tissue",935,"fixture")
			spot("rat",390,"mouse")
			obj("tap",320,"水龙头 / Tap","tap")
			if not flag("bucket"): obj("bucket",475,"水桶 / Bucket","bucket")
			spot("rat_boss",815,"rat")
			spot("manager_supply",1015,"extinguisher")
		6: spot("ad",520,"screen")
		8:
			objects = objects.filter(func(o): return o.id not in ["crossing_note","crossing"])
			obj("crossing",500,line("toll1"),"traffic")
			spot("chips",215,"chips")
			for i in [1,2]: obj("crossing"+str(i),500+215*i,line(["toll1","toll2","toll3"][i]),"traffic")
		MANAGER:
			for i in 3: spot(["projector","cooler","coffee"][i],190+150*i,"device",["projector","ac","coffee"][i])
			spot("trophy",612,"cup")
			spot("manager_supply",728,"extinguisher")
			spot("boss",856,"speaker")
			spot("chalk",1000,"board")
		GARAGE:
			for i in 3: spot("car"+str(i+1),240+235*i,"car")
			spot("cart",945,"cart")
	if room == 9:
		obj("home_window",965,localize("窗户 / Window"),"home_window",412)
	if room in [1,2,3,6,7] or (room in [5,GARAGE] and flags.has("route_entry") and not flag("route_undo")):
		spot("return_door",65,"door","backtrack")
	if room in [MANAGER,GARAGE]: obj("exit",1150,"前进 / Continue","door")

func open_panel(title: String, words: String, choices: Array) -> void:
	if inspection.visible and not title_screen:
		inspection.present(title,words,choices)
		return
	if inspection.visible: inspection.clear()
	if title_screen or dialogue.frame.is_empty():
		dialogue.clear()
	dialogue.hide()
	super(title,words,choices)

func close_panel() -> void:
	if inspection.visible: inspection.clear()
	super()
	dialogue.visible = not title_screen

func say(words: String) -> void:
	if inspection.visible:
		inspection.present(str(inspection.target.text),words,[])
		return
	close_panel()
	dialogue.clear()
	dialogue.speak(words,x if speech_anchor<0 else speech_anchor)

func play_shots(shots: Array) -> void:
	if inspection.visible:
		inspection.pending_shots = shots
		return
	close_panel()
	dialogue.play(shots)

func shot(id: String, words := "", seconds := 2.3) -> Dictionary:
	return {"shot":id,"line":words,"duration":seconds}

func result(id: String) -> void:
	save_game()
	say(line(id))

func menu(title: String, prompt: String, choices: Array) -> void:
	var buttons := []
	for choice in choices:
		buttons.append([line(choice[0]),choice[1]])
	buttons.append([localize("返回 / Back"),close_panel])
	var heading := localize("猫 / Cat") if title=="cat_prompt" else line(title)
	open_panel(heading,line(prompt),buttons)

func flag(id: String) -> bool:
	return bool(flags.get(id,false))

func count_of(id: String) -> int:
	return int(flags.get(id,0))

func _valid_save_state(s: Variant) -> bool:
	if not super(s): return false
	if int(s.room)<0 or int(s.room)>GARAGE: return false
	var data:Dictionary=s.get("flags",{})
	if data.has("dropped"):
		if not data.dropped is Dictionary: return false
		for piece in data.dropped.values():
			if not piece is Dictionary or not piece.has("room") or not piece.has("x"): return false
	return true

func has_tool(id: String) -> bool:
	return equipped == id or flags.get("left","") == id

# Displaced pieces stay in the room where they were removed. Number keys and
# the rack can retrieve local pieces, including during an encounter.
func slot_items() -> Array:
	return limbs.filter(func(id): return available(id))

func available(id: String) -> bool:
	var lost: Dictionary=flags.get("dropped",{})
	return limbs.has(id) and (not lost.has(id) or (int(lost[id].room)==room and absf(float(lost[id].x)-x)<=110.0))

func replace_piece(slot: String,id: String) -> void:
	var old: String=equipped if slot=="slot_r" else str(flags.get("left" if slot=="slot_l" else "leg_slot",""))
	if old==id: return
	if slot=="slot_l" and id==equipped and id!="hand": return
	var lost: Dictionary=flags.get("dropped",{})
	if old!="" and old!="hand": lost[old]={"room":room,"x":x}
	lost.erase(id)
	if slot=="slot_r":
		if flags.get("left")==id:
			flags.left=old
			lost.erase(old)
		equipped=id
	elif slot=="slot_l": flags.left=id
	else: flags.leg_slot=id
	flags.dropped=lost
	shifts+=1
	if slot=="slot_r" and id=="tart" and room==0 and not flag("seen_tart"):
		flags.seen_tart=true
		play_shots([shot("tart","fit_tart",3.5)])
	if room==MANAGER and flag("battle_started") and slot in ["slot_r","slot_l"]: flags.swaps=count_of("swaps")+1

func equip_slot(index: int) -> void:
	if modal or equip_delay>0 or index<0 or index>=limbs.size(): return
	var id:String=limbs[index]
	if not available(id): return
	replace_piece("slot_leg" if id in ["wheel","leg"] else "slot_r",id)
	equip_delay=0.15
	save_game()

func acquire(id: String) -> void:
	if not limbs.has(id): limbs.append(id)
	replace_piece("slot_leg" if id in ["leg","wheel"] else "slot_r",id)

func use_nearest() -> void:
	if modal or not started or title_screen or not dialogue.frame.is_empty(): return
	var item := nearest()
	if item.is_empty(): return
	if not can_reach(item) and item.id not in ["switch","clock"]: return
	if item.kind=="traffic" and flags.has("road_method"): return
	inspection.begin(item)
	if item.kind in ["door","home_window"]:
		inspection.present(str(item.text),"",[[item.text,interact.bind(str(item.id))]])
	else:
		interact(str(item.id))

func interact(id: String) -> void:
	dialogue.clear()
	speech_anchor=x
	for object in objects:
		if object.id==id:
			speech_anchor=object.x
			break
	match id:
		"photo":
			if not notes.has("photo"): notes.append("photo")
			flags.cat_name = true
			result("photo_lore")
		"reception_note": add_note("reception",line("pa_call"))
		"drawer": add_note("clock",line("drawer_note"))
		"plans": result("plans_reply")
		"tomato":
			if not flag("dark"): return
			flags.doll=true
			result("take_doll")
		"tart":
			if flag("tart"):
				result("empty_bonus")
			else:
				flags.tart=true
				limbs.append("tart")
				save_game()
				menu("slot_r","bonus_reply",[["fit_btn",mount.bind("slot_r","tart")]])
		"switch":
			super(id)
			if flag("dark"): result("dark_reply")
		"tissue":
			result("tissue_two" if flag("wrapped") else "tissue_one")
			flags.wrapped=true
			save_game()
		"firecase":
			if flag("key"): result("case_empty")
			elif not has_tool("hammer"): result("case_need")
			else:
				flags.key = true
				flags.wallet = true
				acquire("extinguisher")
				result("case_open")
		"fries","chips":
			if not flag(id+"_taken"):
				flags.chip_count = count_of("chip_count")+1
				flags[id+"_taken"] = true
			result("chips_taken" if id == "chips" else "chip_joke")
		"power":
			if has_tool("hammer") and flag("key"):
				flags.torch = true
				result("torch_reply")
			else: result("gate_need")
		"juice_bucket":
			if not flag("bucket"):
				super("bucket")
				build_objects()
				save_game()
		"catch_juice":
			if flag("water") or flag("suds"): result("juice_full")
			elif flag("juice"): result("juice_bucket")
			elif flag("bucket") and red_sky():
				flags.juice = true
				flags.water = false
				result("juice_bucket")
			else: say(line("stairs_hint" if flag("doll") else "sky_hint"))
		"window":
			if sign_lit() and not notes.has("moon"):
				add_note("moon",line("hospital_sign"))
			elif count_of("cracks") >= 3:
				open_panel(line("hammer_jump"),line("window_drop")+"\n"+line("jump_warn"),[[line("hammer_jump"),jump_window],[localize("返回 / Back"),close_panel]])
			elif has_tool("hammer"):
				flags.cracks = count_of("cracks")+1
				result("glass_broke" if count_of("cracks")==3 else "window_hit")
			else:
				var first := not flag("window_seen")
				flags.window_seen=true
				result("window_first" if first else "window_again")
		"valve":
			flags.valve = true
			result("valve_reply")
		"hint_doll":
			result("office_alarm" if room==2 else "doll_hint")
		"soap":
			if flag("valve"):
				flags.soap = true
				acquire("soap")
				save_game()
				say(limb_name("soap"))
			else: result("valve_need")
		"bucket":
			if room==3: return
			super(id)
			build_objects()
		"tap":
			if not flag("bucket"):
				result("tap_dry")
			elif flag("juice") or flag("suds"):
				var liquid := line("juice_bucket" if flag("juice") else "suds_label")
				var tap_name := localize("水龙头 / Tap")
				var options := [[localize("返回 / Back"),close_panel], [liquid+" → "+line("water_label"),fill_at_tap.bind(false)]]
				if room==3 and flag("juice") and has_tool("soap"):
					options.append([liquid+" → "+line("soap_mix"),fill_at_tap.bind(true)])
				open_panel(tap_name,liquid,options)
			elif room == 3 and (has_tool("soap") or flag("water")):
				var tap_name := localize("水龙头 / Tap")
				var opts := [[tap_name,fill_at_tap.bind(false)]]
				if flag("water"): opts.append([localize("水桶 / Bucket")+" → "+tap_name,steam_mirror])
				if has_tool("soap"): opts.append([line("soap_mix"),fill_at_tap.bind(true)])
				opts.append([localize("返回 / Back"),close_panel])
				open_panel(tap_name,tap_name,opts)
			else:
				fill_at_tap(false)
		"mirror":
			if flag("steamed") or flag("medical"):
				flags.medical=true
				add_note("medical",line("mirror_reply"))
			else: say(localize("水桶 / Bucket")+" → "+localize("水龙头 / Tap"))
		"toilet":
			if flag("suds"):
				flags.suds = false
				flags.tomato_king = true
				save_game()
				play_shots([shot("tomato_king", "tomato_king", 8.0)])
			elif flag("juice"):
				flags.juice = false
				flags.fruit = true
				result("toilet_juice")
			elif flag("water"):
				flags.water = false
				result("toilet_water")
			else: result("gold_reply")
		"projector","cooler","coffee":
			flags[id] = true
			result("device_off")
		"trophy","manager_supply":
			acquire("extinguisher" if id=="manager_supply" else "trophy")
			result("manager_supply" if id=="manager_supply" else "trophy_reply")
		"boss":
			menu("boss","boss_win" if flag("boss_win") else "boss_observe",[
				["watch_btn",result.bind("boss_watch")],["talk_btn",result.bind("boss_talk")],["hit_btn",manager_strike]])
		"chalk":
			if flag("boss_win"): flags.kpi = true
			result("kpi_ok" if flag("kpi") else "kpi_need")
		"close_door":
			flags.door_closed = true
			result("close_door")
		"floor":
			var was_open:=flag("b1")
			if flag("door_closed"): flags.b1 = true
			result("floor_open" if flag("b1") else "first_step")
			if flag("b1") and not was_open:
				play_shots([shot("shaft"),shot("parking","fear_elevator")])
		"bell":
			if not flag("b1"): result("first_step")
			else: elevator_choice()
		"car1","car2","car3":
			var prerequisite: String = {"car1":"","car2":"car1","car3":"car2"}[id]
			if not prerequisite.is_empty() and not flag(prerequisite) and not flag(id):
				result("car1" if not flag("car1") else prerequisite)
				return
			if flag(id):
				result({"car1":"tank","car2":"gauge","car3":"heart"}[id])
				return
			flags[id] = true
			if flag("car1") and flag("car2") and flag("car3"):
				acquire("pump")
				result("assemble")
				play_shots([shot("parking",{"car1":"car_lung","car2":"car_brain","car3":"car_heart"}[id]),shot("pump","assemble")])
			else: result({"car1":"car_lung","car2":"car_brain","car3":"car_heart"}[id])
		"cart":
			if flags.has("roast_remaining"): return
			menu("cart","cart_done" if flag("starch") else "oil_first",[
				["oil",cart_action.bind(false)],["ignite",cart_action.bind(true)]])
		"shelf":
			if flag("boxes_stacked") and jump_height>45:
				loot_shelf()
				return
			var choices := [["climb",stack_boxes]]
			if has_tool("hammer"): choices.append(["knock",loot_shelf])
			if has_tool("extinguisher"): choices.append(["spray",loot_shelf])
			menu("shelf","shelf",choices)
		"rat":
			menu("rat","rat",[["take_mouse",wake_rat.bind(true)],["leave_mouse",wake_rat.bind(false)]])
		"rat_boss":
			if not flag("rat_awake"): result("rat")
			elif flag("rat_win"): result("rat_win")
			else: menu("rat_boss","observe_rat",[["look",result.bind("observe_rat")],["hit_btn",fight_rat]])
		"cabinet":
			if flag("rat_win") and (flag("water") or available("soap")):
				ash_time=1.4 if not flag("wheel") else 0.0
				flags.wheel=true
				acquire("wheel")
				save_game()
				say(line("wheel_found"))
			else: result("cabinet_need")
		"speaker": result("pa_call")
		"ad": show_ad()
		"chairs": chair_menu()
		"crossing","crossing1","crossing2":
			if not flags.has("road_method"): street_menu(id)
		"cat": cat_menu()
		"home_window":
			if flag("cat") and jump_height>0:
				enter_room(10)
			elif flag("cat"): say(localize("窗户 / Window")+" ↑")
			else: result("cat_prompt")
		"return_door":
			if room==7:
				# Completing the garage cart is the prerequisite for its courtyard exit,
				# including in saves made before the return door existed.
				enter_room(GARAGE if flag("starch") else 6)
			elif room==6:
				enter_room(5)
			elif room in [5,GARAGE]:
				var from_room := room
				if flags.get("route_entry") is Dictionary: restore(flags.route_entry)
				room=from_room
				flags.route_undo=true
				enter_room(4)
			elif room==1 and not flag("door_checked"):
				flags.door_checked=true
				result("door_check")
			else: enter_room({1:0,2:1,3:2}[room])
		"hammer":
			super(id)
			if flag("hammer"): result("found_hammer")
		"clock":
			if flag("resolved"): super("anomaly")
			elif has_tool("tart"):
				super(id)
				save_game()
				play_shots([shot("stop"),shot("depart","peaceful_note")])
			else: result("clock_check")
		_: super(id)

func strike_clock_puncher() -> void:
	super()
	if flag("resolved") and not flag("peaceful"):
		play_shots([shot("shatter","lost_tart",3.4)])

func sign_lit() -> bool:
	return (sky_phase>.55 and sky_phase<.91) or (flag("moon_raised") and fmod(sky_cycle,8.0)>=6.0)

func red_sky() -> bool:
	return sky_phase >= 0.75 and fmod(sky_cycle,8.0)<6.0

func steam_mirror() -> void:
	if not flag("water"): return
	flags.water=false
	flags.steamed=true
	steam_time=2.0
	save_game()
	close_panel()

func fill_at_tap(with_soap: bool) -> void:
	flags.water = not with_soap
	flags.suds = with_soap
	flags.juice = false
	result("soap_ready" if with_soap else "tap_full")

func jump_window() -> void:
	if flag("bucket") and (flag("water") or flag("juice") or flag("suds")):
		flags.fruit = true
		enter_room(9)
		save_game()
		say(line("shortcut_quip")+"\n"+line("shortcut"))
	else:
		load_game()
		fall_flash=1.0
		result("fall")

func manager_strike() -> void:
	if flag("boss_win"):
		result("boss_win")
		return
	if not flag("battle_started"):
		flags.battle_started=true
		flags.swaps=count_of("phase")
	var devices := int(flag("projector"))+int(flag("cooler"))+int(flag("coffee"))
	var weapon := equipped if equipped!="hand" else str(flags.get("left","hand"))
	if devices <= count_of("phase") or weapon in ["hand","leg","wheel",""] or count_of("swaps")<count_of("phase") or flags.get("last_strike_piece")==weapon:
		if not flag("cooler"): x=maxf(130,x-140)
		if not flag("projector"): flags.phase=maxi(0,count_of("phase")-1)
		flags.misses=count_of("misses")+1
		if count_of("misses")>=3:
			restore(snapshot)
			x=130
			build_objects()
			result("snap_need")
		else: result("missed_hit" if count_of("misses")==2 else "boss_observe")
		return
	if not flag("coffee") and not flag("coffee_guard"):
		flags.coffee_guard=true
		result("boss_strike")
		return
	flags.coffee_guard=false
	flags.last_strike_piece=weapon
	flags.phase = count_of("phase")+1
	if count_of("phase") == 3:
		flags.boss_win = true
		flags.left_unlocked = true
		acquire("leg")
		result("boss_win")
	else: result("boss_hit")

func elevator_choice() -> void:
	menu("garage","bell_truth" if flag("doll") else "floor_open",[
		["garage_route",choose_branch.bind(GARAGE)],["alarm_route",choose_branch.bind(5)]])

func choose_branch(destination: int) -> void:
	if not flag("route_undo"): flags.route_entry=state()
	enter_room(destination)

func cart_action(light: bool) -> void:
	if flag("starch"):
		result("cart_done")
		return
	if flags.has("roast_remaining"): return
	if not has_tool("pump") or (light and not flag("oiled")):
		result("garage_locked")
		return
	if light:
		flags.roast_remaining=ROAST_SECONDS
		save_game()
		close_panel()
	else:
		flags.oiled=true
		grease_time=1.4
		result("oil")

func stack_boxes() -> void:
	flags.boxes_stacked=true
	climb_time=1.0
	save_game()
	close_panel()
	x=200
	jump_velocity=520

func loot_shelf() -> void:
	acquire("sausage")
	if not flag("shelf"):
		flags.chip_count = count_of("chip_count")+1
		flags.shelf = true
	result("shelf_done")

func wake_rat(take: bool) -> void:
	if not flag("rat_awake"):
		rat_flash=0.9
		pulse(65,0.45)
		flags.mouse = take
		flags.rat_awake = true
	result("rat_spawn" if not flag("rat_win") else "rat_win")

func fight_rat() -> void:
	var hands := [equipped,str(flags.get("left",""))]
	if flags.get("rat_last_hands")==hands:
		result("observe_rat")
		return
	if flag("repelled") and has_tool("sausage"):
		flags.rat_last_hands=hands
		flags.rat_hits = count_of("rat_hits")+1
		flags.repelled = false
		flags.rat_win = count_of("rat_hits")>=2
		result("rat_win" if flag("rat_win") else "rat_hit")
	elif not flag("repelled") and has_tool("extinguisher"):
		flags.rat_last_hands=hands
		flags.repelled = true
		result("rat_repel")
	else: result("observe_rat")

func show_ad() -> void:
	var phase := count_of("ad_phase")
	if phase < 3:
		var options := []
		var shift := count_of("shuffle")%6
		var picked: Array = flags.get("ad_picked",[])
		for i in 6:
			var cell := posmod(i-shift,6)
			var correct := cell in [0,2,5]
			var mark := "✓" if cell in picked else "×" if correct else "○"
			options.append([mark,ad_click.bind(correct,cell)])
		open_panel(line("ad"),line("ad_x"),options)
	elif phase == 3:
		ad_delay = 3
		open_panel(line("ad"),line("ad_wait"),[[line("red_packet"),claim_ad]])
	elif phase == 4: menu("ad","ad_skip",[["ad_skip",finish_ad]])
	else: result("ad_clear")

func ad_click(correct: bool, cell: int) -> void:
	var picked: Array = flags.get("ad_picked",[])
	if cell in picked: return
	if correct:
		picked.append(cell)
		flags.ad_phase=mini(3,count_of("ad_phase")+1)
	else:
		picked.clear()
		flags.ad_phase=0
		flags.shuffle=count_of("shuffle")+1
	flags.ad_picked=picked
	save_game()
	show_ad()

func claim_ad() -> void:
	ad_delay = -1
	if not notes.is_empty(): notes.pop_back()
	flags.ad_phase = 4
	result("ad_trap")

func finish_ad() -> void:
	staff_fall=0.8
	flags.ad_phase = 5
	flags.wallet = true
	result("front_clear")

func chair_menu() -> void:
	if flag("chairs"):
		var method := str(flags.get("chair_method",""))
		if method=="chair_roll": result("chair_roll")
		elif method in ["chair_water","chair_soap","chair_oil"]: result("wet_floor")
		else: say(line("open_gate"))
		return
	var opts := [["sit",jostle_chairs.bind("chair_sit")],["hit_btn",jostle_chairs.bind("chair_hit")]]
	for pair in [["chair_oil",has_tool("pump")],["chair_water",flag("water")],["chair_soap",available("soap")],["chair_roll",flags.get("leg_slot")=="wheel"]]:
		if pair[1]:
			var name_key: String = {"chair_oil":"oil","chair_water":"water_name","chair_soap":"soap_spent","chair_roll":"sprint"}[pair[0]]
			opts.append([name_key,clear_chairs.bind(pair[0])])
	menu("sit","chair_need",opts)

func jostle_chairs(reply: String) -> void:
	chair_jolt=1.3
	chair_sitting=reply=="chair_sit"
	result(reply)

func clear_chairs(method: String) -> void:
	flags.chairs = true
	flags.chair_method=method
	if method=="chair_roll":
		jump_velocity=430
		flags.rolled_over=false
		walk_velocity=330
		facing=1
	if method=="chair_water": flags.water = false
	if method=="chair_soap":
		flags.soap = false
		limbs.erase("soap")
		if equipped=="soap": equipped="hand"
		if flags.get("left")=="soap": flags.erase("left")
	result("wet_floor" if method in ["chair_water","chair_soap","chair_oil"] else method)

func pause_menu() -> void:
	var choices: Array=[["继续 / Resume",close_panel]]
	if flag("doll"):
		choices.append([localize("番茄玩偶 / Tomato"),interact.bind("hint_doll")])
		choices.append(["回溯当前场景 / Rewind this room",rewind_room])
	choices.append(["设置 / Settings",settings])
	choices.append(["保存并回到标题 / Save and return to title",func(): save_game(); show_title()])
	open_panel("暂停 / PAUSED",objective(),choices)

func street_menu(id: String) -> void:
	var n := ["crossing","crossing1","crossing2"].find(id)
	if n != count_of("crossings"):
		result("street_done" if flag("green") else "street_gate")
		return
	var opts := []
	for pair in [["sprint",flags.get("leg_slot")=="wheel"],["smash",has_tool("hammer")],["tunnel",true],["fever",count_of("chip_count")>0]]:
		if pair[1]: opts.append([pair[0],cross_road.bind(pair[0])])
	menu(["toll1","toll2","toll3"][n],["stage_one","stage_two","stage_three"][n],opts)

func cross_road(method: String) -> void:
	if method=="tunnel" and not flag("torch") and fmod(float(flags.get("traffic_phase",0.0)),4.0)<2.0:
		result("tunnel_dark")
		return
	if method=="fever": flags.chip_count = count_of("chip_count")-1
	traffic_timer=-1
	flags.erase("flung_cars")
	flags.road_method=method
	flags.road_time=3.0
	close_panel()
	save_game()

func cat_menu() -> void:
	if flag("cat"):
		result(str(flags.get("cat_reply","cat_sleep_reply")))
		return
	var opts := []
	for pair in [["call_cat",flag("cat_name") or notes.has("photo")],["chips_feed",count_of("chip_count")>0],["tomato_feed",flag("fruit")],["starch_feed",flag("starch")],["sausage_feed",available("sausage")],["mouse_feed",flag("mouse")],["oil_feed",available("pump")],["soap_feed",available("soap")],["cat_sleep",true]]:
		if pair[1]:
			var food := {"chips_feed":"chips","tomato_feed":"tomato_name","sausage_feed":"sausage","mouse_feed":"rat","oil_feed":"oil","soap_feed":"soy","starch_feed":"starch_name"}
			opts.append([food.get(pair[0],pair[0]),finish_cat.bind(pair[0])])
	menu("cat_prompt","cat_prompt",opts)

func finish_cat(method: String) -> void:
	flags.cat = true
	flags.cat_method = method
	cat_effect=1.5
	var replies := {"call_cat":"cat_name_reply","cat_sleep":"cat_sleep_reply","starch_feed":"cat_stuffed_reply","mouse_feed":"cat_gone_reply","oil_feed":"cat_gone_reply","soap_feed":"cat_gone_reply"}
	replies.merge({"call_cat":"meet_cat","tomato_feed":"cat_tomato","chips_feed":"eat_chips","sausage_feed":"consume"},true)
	flags.cat_reply = replies.get(method,method)
	if method=="chips_feed": flags.chip_count=count_of("chip_count")-1
	if method in ["soap_feed","sausage_feed"]:
		var item:="soap" if method=="soap_feed" else "sausage"
		limbs.erase(item)
		if equipped==item: equipped="hand"
		if flags.get("left")==item: flags.erase("left")
		if item=="soap": flags.soap=false
	if method=="tomato_feed": flags.fruit=false
	if method=="mouse_feed": flags.mouse=false
	if method=="starch_feed": flags.starch=false
	result(flags.cat_reply)

func leave_room() -> void:
	match room:
		0:
			if flag("dark"): enter_room(1)
			else: result("dark_need")
		1:
			if flag("gate_open") or (flag("key") and has_tool("hammer")):
				flags.gate_open=true
				enter_room(2)
			else: result("case_open" if flag("key") else "gate_need")
		3:
			if flag("soap"): enter_room(MANAGER)
			else: result("valve_need")
		9:
			say(localize("窗户 / Window")+" ↑" if flag("cat") else line("cat_prompt"))
		MANAGER:
			if flag("kpi"): enter_room(4)
			else: result("manager_goal")
		4:
			if flag("b1"): elevator_choice()
			else: result("first_step")
		GARAGE:
			if flag("starch"): enter_room(7)
			else: result("garage_locked")
		6:
			if count_of("ad_phase")==5: enter_room(7)
			else: result("ad_x")
		8:
			if count_of("crossings")==3: enter_room(9)
			else: result("street_gate")
		_: super()

func ending() -> void:
	flags.finished=true
	save_game()
	ending_elapsed=0
	play_shots([shot("sit"),shot("bite"),shot("supper","supper_line",2.9)])

func ending_summary() -> void:
	super.ending()
	var body_text: Label = body.get_child(1)
	body_text.text=body_text.text.replace(" / 6","")
	if notes.has("reception"): body_text.text += "\n"+line("ending_note")
	if flags.get("cat_method")=="call_cat": body_text.text += "\n"+line("ending_cat")
	body_text.text += "\n"+line("ending_hint")
	save_game()

func _process(delta: float) -> void:
	if drag_stick.tracking and not can_drag_walk(): drag_stick.cancel()
	if not title_screen and not modal: dialogue.tick(delta)
	if not modal and not title_screen:
		if room==GARAGE and flags.has("roast_remaining"):
			flags.roast_remaining=maxf(0.0,float(flags.roast_remaining)-delta)
			if flags.roast_remaining<=0.0:
				flags.erase("roast_remaining")
				flags.starch=true
				save_game()
				play_shots([shot("grill","cart_done")])
		steam_time=maxf(0,steam_time-delta)
		climb_time=maxf(0,climb_time-delta)
		ash_time=maxf(0,ash_time-delta)
		staff_fall=maxf(0,staff_fall-delta)
		grease_time=maxf(0,grease_time-delta)
		cat_effect=maxf(0,cat_effect-delta)
		chair_jolt=maxf(0,chair_jolt-delta)
	if dialogue.frame.is_empty() and not modal: garage_scatter=maxf(0,garage_scatter-delta)
	if room==2 and not modal:
		sky_cycle += delta
		flags.sky_elapsed=sky_cycle
		sky_phase = 1.0 if flag("moon_raised") else smoothstep(0.8,3.6,sky_cycle)
		if sky_phase >= 1.0 and not flag("moon_raised"):
			flags.moon_raised = true
			save_game()
	fall_flash=maxf(0,fall_flash-delta)
	rat_flash=maxf(0,rat_flash-delta)
	if room==8 and not modal and not title_screen and not flag("green") and flags.get("road_method")!="smash":
		flags.traffic_phase = float(flags.get("traffic_phase",0.0))+delta
		var wave:=int(float(flags.traffic_phase)/2.0)
		if wave!=traffic_wave:
			traffic_wave=wave
			pulse(148 if wave%2==0 else 62,0.26 if wave%2==0 else 0.13)
	if room==10 and flag("finished") and not modal and not title_screen and dialogue.frame.is_empty():
		var before:=ending_elapsed
		ending_elapsed+=delta
		if before<3.8 and ending_elapsed>=3.8: ending_summary()
	gate_intro=maxf(0,gate_intro-delta)
	ward_alpha=move_toward(ward_alpha,1.0 if room==10 and flag("finished") and Input.is_key_pressed(KEY_SHIFT) else 0.0,delta*2)
	if room==8 and not modal and not title_screen:
		street_wait+=delta
		if street_wait>=20 and not flag("green") and not flags.has("road_method"):
			street_wait=-40
			result("street_late")
		if flags.has("road_method"):
			var index:=count_of("crossings")
			var remaining:=float(flags.get("road_time",3))-delta
			var method: String=flags.road_method
			if method in ["sprint","fever"] and x>530+215*index:
				for car in renderer.car_count(index):
					if absf(renderer.car_x(car,float(flags.get("traffic_phase",0)))-x)>26 or jump_height>48: continue
					if method=="sprint":
						remaining=0
						break
					var flung: Dictionary=flags.get("flung_cars",{})
					if not flung.has(str(car)): flung[str(car)]=float(flags.traffic_phase)
					flags.flung_cars=flung
			flags.road_time=remaining
			if x>=650+215*index and (remaining>0 or method not in ["sprint","fever"]):
				flags.erase("road_method")
				flags.crossings=index+1
				flags.green=index==2
				result("street_done" if index==2 else "crossing_done")
			elif remaining<=0 and flags.road_method in ["sprint","fever"]:
				flags.erase("road_method")
				x=500+215*index
				walk_velocity=0
				land()
				say(line("sprint" if method=="sprint" else "fever")+" ↻   [ F ]")
				save_game()
	equip_delay = maxf(0,equip_delay-delta)
	if ad_delay >= 0:
		if room!=6 or not modal or print_ui.page != line("ad"): ad_delay=-1
		else:
			ad_delay -= delta
			if ad_delay<=0:
				ad_delay=-1
				flags.ad_phase=4
				save_game()
				show_ad()
	super(delta)
	if room==8 and flag("button") and flag("green") and count_of("crossings")<3:
		flags.crossings=3
		flags.erase("road_method")
		save_game()


func rack(slot: String) -> void:
	if modal or not dialogue.frame.is_empty(): return
	var choices := []
	for id in slot_items():
		if (id in ["leg","wheel"]) != (slot=="slot_leg"): continue
		if slot=="slot_l" and id==equipped: continue
		choices.append([limb_name(id),mount.bind(slot,id)])
	choices.append([localize("返回 / Back"),close_panel])
	var mounted: String = str({"slot_r":equipped,"slot_l":flags.get("left",""),"slot_leg":flags.get("leg_slot","")}[slot])
	var lore := {"hand":"hand_lore","hammer":"hammer_lore","tart":"tart_lore","wheel":"wheel_lore","extinguisher":"fired","soap":"soy","leg":"restored_leg","trophy":"trophy_reply","pump":"gas","sausage":"links"}
	open_panel(line(slot),line("keep_hand") if mounted=="hand" and flag("tart") else line(lore.get(mounted,"toolshelf")),choices)

func mount(slot: String, id: String) -> void:
	close_panel()
	if not available(id) or equip_delay>0: return
	if slot=="slot_l":
		equip_delay=0.15
		replace_piece(slot,id)
		save_game()
	elif slot=="slot_leg":
		equip_delay=0.15
		replace_piece(slot,id)
		save_game()
	else: equip_slot(limbs.find(id))

func restore(s: Dictionary) -> void:
	steam_time=0
	ash_time=0
	staff_fall=0
	climb_time=0
	cat_effect=0
	grease_time=0
	dialogue.clear()
	speech_anchor=-1
	ending_elapsed=0
	super(s)
	if room==6 and count_of("ad_phase")<5: x=minf(x,STAFF_BOUNDARY)
	sky_cycle=float(flags.get("sky_elapsed",0.0))
	sky_phase = 1.0 if flag("moon_raised") else smoothstep(0.8,3.6,sky_cycle)
	if not flag("journey20"):
		if flag("soap") and not limbs.has("soap"): limbs.append("soap")
		if room>=2 and room<=10:
			flags.key=true
			if not limbs.has("extinguisher"): limbs.append("extinguisher")
		if flag("wheel") or equipped=="wheel": flags.leg_slot="wheel"
		if equipped=="wheel": equipped="hammer" if limbs.has("hammer") else "hand"
		if room>=4 and room<=10:
			flags.left_unlocked=true
			if not limbs.has("leg"): limbs.append("leg")
			if not flags.has("leg_slot"): flags.leg_slot="leg"
		flags.journey20=true

	if room==8:
		if flag("green"): flags.crossings=3
		flags.crossings=clampi(count_of("crossings"),0,3)
		if count_of("crossings")==3:
			flags.green=true
			flags.erase("road_method")
	if flag("key") and not flag("gate_open"):
		var lost:Dictionary=flags.get("dropped",{})
		if room>=2 or (lost.has("hammer") and int(lost.hammer.room)>=2): flags.gate_open=true

func new_game() -> void:
	super()
	flags.journey20=true
	snapshot=state()
	save_game()



func enter_room(index: int) -> void:
	steam_time=0.0
	climb_time=0.0
	ash_time=0.0
	staff_fall=0.0
	grease_time=0.0
	cat_effect=0.0
	drag_stick.cancel()
	if inspection.visible: close_panel()
	equip_delay=0
	if index not in [GARAGE,5]: flags.erase("route_entry")
	street_wait=0
	gate_intro=1.4
	var prior_room:=room
	speech_anchor=-1
	chair_jolt=0.0
	chair_sitting=false
	garage_scatter=1.4 if index==GARAGE and prior_room==4 else 0.0
	super(index)
	sky_cycle=float(flags.get("sky_elapsed",0.0))
	sky_phase = 1.0 if flag("moon_raised") else smoothstep(0.8,3.6,sky_cycle)
	if index==0 and prior_room==1: dialogue.clear()
	elif index==1 and flag("resolved"): dialogue.clear()
	elif index==0 and prior_room==-1:
		play_shots([shot("desk","wake",3.3),shot("switch","clocks",4.6)])
	elif index==1 and prior_room==0 and not flag("resolved"): play_shots([shot("clock","clock_intro")])
	elif index==GARAGE and prior_room==4: play_shots([shot("parking","garage_intro"),shot("parking","cars_laugh")])
	elif (prior_room==7 and index in [6,GARAGE]) or (prior_room==6 and index==5): dialogue.clear()
	elif index==4 and prior_room==MANAGER: play_shots([shot("ward")])

func can_reach(item: Dictionary) -> bool:
	if item.id=="home_window": return jump_height>30
	return super(item)

func walk_step(direction: float, delta: float) -> void:
	if not dialogue.frame.is_empty(): return
	if is_zero_approx(direction): direction = drag_stick.axis
	var prior:=x
	super(direction,delta)
	if room == 1 and not flag("resolved") and not flag("gate_open"): x = minf(x,748)
	if room==6 and count_of("ad_phase")<5: x=minf(x,STAFF_BOUNDARY)
	if room == 7 and not flag("chairs"): x = minf(x,652)
	if room==7 and flag("chairs") and flags.get("chair_method")=="chair_roll" and jump_height>0 and not flag("rolled_over"):
		x=clampf(x+delta*300,65,1200)
		if x>765: flags.rolled_over=true
	if room==8 and flags.get("road_method") in ["sprint","fever"]:
		x=clampf(x+(x-prior)*0.8,65,1200)
	if room==8 and count_of("crossings")<3 and not flags.has("road_method"):
		x=minf(x,539+215*count_of("crossings"))

func show_notes() -> void:
	var texts: Array = []
	var legacy_notes := {"clock":"下班时间是 18:00。 / Clock-out is at 18:00.","moon":"观察记录：患者将治疗室称为办公室。 / Observation: the patient calls the therapy room an office.","reception":"今日治疗结束，请回家休息。 / Today's session is over. Please go home and rest.","bell":"需要帮助时，请按铃。 / Ring when you need help.","name":"门牌与病历上，是同一个名字。 / The doorplate and patient record bear the same name.","crossing":"按下行人按钮，等待三秒。 / Press the pedestrian button and wait three seconds."}
	for id in notes:
		if id=="moon": texts.append(line("hospital_sign"))
		elif legacy_notes.has(id): texts.append(localize(legacy_notes[id]))
		elif id in ["photo","medical"]: texts.append(line("clue_photo" if id=="photo" else "clue_mirror"))
	if flag("resolved"): texts.append(line("peaceful_note" if flag("peaceful") else "break_head_note"))
	if flag("chairs"): texts.append(line("chair_end"))
	open_panel("工作笔记 / FIELD NOTES",line("journal_clues")+"  "+str(notes.size())+"\n\n"+"\n\n".join(texts),[["返回 / Back",close_panel]])

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and not modal and not title_screen:
		if event.alt_pressed and event.keycode in [KEY_Q,KEY_Z] and equip_delay<=0:
			var leg_slot: bool=event.keycode==KEY_Z
			if not leg_slot and not flag("left_unlocked"): return
			var ids:=slot_items().filter(func(id): return (id in ["wheel","leg"])==leg_slot and (leg_slot or id!=equipped))
			if not ids.is_empty():
				var mounted:String=str(flags.get("leg_slot" if leg_slot else "left",""))
				mount("slot_leg" if leg_slot else "slot_l",ids[(ids.find(mounted)+1)%ids.size()])
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_SHIFT and room==10 and flag("finished"): return
		if event.keycode in [KEY_F,KEY_ENTER,KEY_J,KEY_SPACE] and not dialogue.frame.is_empty():
			dialogue.advance()
			get_viewport().set_input_as_handled()
			return
		if not dialogue.frame.is_empty() and event.keycode in [KEY_SHIFT,KEY_1,KEY_2,KEY_3,KEY_4]:
			return
		if event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
			var number:int=event.keycode-KEY_1
			var local_items:=slot_items()
			if number<local_items.size(): equip_slot(limbs.find(local_items[number]))
			return
		if event.keycode==KEY_SHIFT:
			var hands:=slot_items().filter(func(id): return id not in ["leg","wheel"])
			equip_slot(limbs.find(hands[(hands.find(equipped)+1)%hands.size()]))
			return
	super(event)

func can_drag_walk() -> bool:
	return started and not title_screen and not modal and dialogue.frame.is_empty() and not departure.visible and not quit_dialog.visible and not (room == 10 and flag("finished"))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and can_drag_walk():
		var point: Vector2 = drag_stick.make_input_local(event).position
		if drag_stick.FIELD.has_point(point):
			drag_stick.begin(point)
			get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
	if drag_stick.tracking:
		if not can_drag_walk(): drag_stick.cancel()
		elif event is InputEventMouseMotion:
			drag_stick.drag(drag_stick.make_input_local(event).position)
			get_viewport().set_input_as_handled()
			return
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			drag_stick.cancel()
			get_viewport().set_input_as_handled()
			return
	super(event)








# The quiet interval of the two-tone traffic cue is also the safe unlit tunnel interval.
func _exit_tree() -> void:
	sound.stop()
	sound.stream=null

func pulse(hz: float, seconds: float) -> void:
	score.cue(seconds + 0.12)
	var clip:=AudioStreamWAV.new()
	clip.mix_rate=16000
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	var samples:=int(seconds*clip.mix_rate)
	var data:=PackedByteArray()
	data.resize(samples*2)
	for i in samples:
		var t:=float(i)/clip.mix_rate
		var env:=sin(PI*i/samples)
		var value:=sin(TAU*hz*t+0.18*sin(TAU*hz*3*t))*env*env
		data.encode_s16(i*2,int(value*4100))
	clip.data=data
	sound.stream=clip
	sound.play()
