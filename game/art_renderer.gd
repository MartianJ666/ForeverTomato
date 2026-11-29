class_name ForeverTomatoArt
extends RefCounted
## World-space illustrator. The HUD owns every label and all screen chrome.
const FLOOR := 590.0
const HALL_SUN := preload("res://art/hall_sun_mask.json")
const WORLD := Rect2(0,78,1280,580)
const INK := Color("273c37")
const PAPER := Color("e1e3ce")
const GREEN := Color("789987")
const RED := Color("bd5948")
const Stage := preload("res://paper_stage.gd")
const Hand := preload("res://hand_art.gd")
var stage := Stage.new()
var title_press := preload("res://title_press.gd").new()
const ROOMS_ART := [
	["work",0],["work",1],["wash",0],["wash",1],["inside",0],["inside",1],
	["clinic",0],["outside",0],["outside",1],["home",0],["home",1],["branch",0],["branch",1]
]
var textures:Dictionary={}
var chair_open:=0.0
var last_room:=-1
var last_t:=0.0
var hotspot_id := ""
var hotspot_since := 0.0

func _init() -> void:
	reload_textures()
func reload_textures() -> void:
	for id in Hand.KEYS:
		textures[id]=load("res://art/stage_ink/%s.png" % id)
	for name in ["worker","walk_a","walk_b","bus","metro","finale","work","wash","inside","branch","clinic","outside","home","redcar","bluecar","yellorcar","jar","scale","heart","snack-shop","door-underground","dianfengchang","走廊1-1","走廊1-2","走廊1-3","走廊1-4","projector","cooler","coffee","boss","rat_boss","mouse","trophy","chair","lioncat"]:
		textures[name]=load("res://art/journey/"+name+".png")
	textures.signal_open=load("res://art/hand1126/signal-open.png")
	textures.signal_wait=load("res://art/hand1126/signal-wait.png")
	textures.tap = load("res://art/hand1126/faucet.png")
	for name in ["body_idle","body_step_a","body_step_b","arm","case_closed","case_open"]:
		textures[name]=load("res://art/journey/"+name+".png")
	for key in ["apartment", "bench", "cars", "chair", "chair2", "gate", "house-sofa", "left-walkingpath", "plant", "plate", "right-walkingpath", "road", "sky", "sofa", "table", "tomato", "tomato-moon", "traffic-light", "window"]:
		textures["new_"+key]=load("res://art/hand1126/"+key+".png")
	for key in ["court","entry","street","dining"]:
		textures["plate_"+key]=load("res://art/hand1126/"+key+".jpg")
	textures.cover=load("res://art/cover.png")

func _collected(item:Dictionary,flags:Dictionary) -> bool:
	match str(item.id):
		"fries","chips": return flags.get(str(item.id)+"_taken",false)
		"tomato": return not flags.get("dark",false) or flags.get("doll",false)
		"rat": return flags.get("rat_awake",false)
		"rat_boss": return not flags.get("rat_awake",false) or flags.get("rat_win",false)
		"cat": return flags.get("cat",false)
		"cabinet": return flags.get("wheel",false)
		"bucket","soap","hammer": return flags.get(item.id,false)
		"anomaly": return flags.get("resolved",false)
		"eat": return flags.get("finished",false)
	return false

func sprite(g:Node2D,key:String,x:float,base:float,h:float,flip:float=1.0,tint:Color=Color.WHITE,origin:float=.5) -> void:
	var tex:Texture2D=textures[key]
	var w:=h*tex.get_width()/tex.get_height()
	g.draw_set_transform(Vector2(x,base),0,Vector2(flip,1))
	g.draw_texture_rect(tex,Rect2(-w*origin,-h,w,h),false,tint)
	g.draw_set_transform(Vector2.ZERO)
func ellipse(g:Node2D,x:float,y:float,w:float,h:float,c:Color) -> void:
	g.draw_set_transform(Vector2(x,y),0,Vector2(w,h));g.draw_circle(Vector2.ZERO,1,c,true,-1,true);g.draw_set_transform(Vector2.ZERO)
func shadow(g:Node2D,x:float,w:float) -> void:
	ellipse(g,x,FLOOR+1,w,3.5,Color(.08,.15,.12,.24))
func table(g:Node2D,x:float,y:float,w:float) -> void:
	stage.box(g,x-w*.5,y,w,8,INK);stage.box(g,x-w*.5+5,y+8,w-10,10,GREEN)
	for dx in [-1,1]:stage.line(g,x+dx*w*.41,y+16,x+dx*w*.44,FLOOR,INK,5)
func lower_sun(g: Node2D, pane_rect: Rect2, dusk: float) -> void:
	if dusk <= 0: return
	var scale_px := pane_rect.size / Vector2(246,284)
	var center_y := 421.0 + 48.0*dusk
	for row in HALL_SUN.data:
		var y := float(row[1])
		var span := sqrt(maxf(0,45.5*45.5-pow(y-center_y,2)))
		var first := float(row[0])
		var end := first + float(row[2])
		for edge in [Vector2(first,minf(end,166-span)),Vector2(maxf(first,166+span),end)]:
			if edge.y <= edge.x: continue
			var pos := Vector2(edge.x,y-222)*scale_px + pane_rect.position
			var size_px := Vector2((edge.y-edge.x)*scale_px.x,scale_px.y)
			g.draw_texture_rect_region(textures.wash,Rect2(pos,size_px),Rect2(165,373,1,1))

func pane(g: Node2D, x: float, y: float, w: float, h: float, world) -> void:
	var area := Rect2(x-w/2,y,w,h)
	# Use the printed city and glass from both sides of the corridor backdrop.
	var side := w/2
	g.draw_rect(area.grow(5),INK)
	g.draw_texture_rect_region(textures.wash,Rect2(area.position,Vector2(side,h)),Rect2(0,222,246,284))
	g.draw_texture_rect_region(textures.wash,Rect2(x,y,side,h),Rect2(1010,222,244,284))
	var rise := float(world.sky_phase)
	lower_sun(g,Rect2(area.position,Vector2(side,h)),rise)
	if rise > 0:
		g.draw_rect(area,Color(0.76,0.16,0.08,0.43*rise))
		var moon: Texture2D = textures["new_tomato-moon"]
		var height := h*0.60
		var width := height*moon.get_width()/moon.get_height()
		var visible_height := height*rise
		var top := area.end.y-(h*0.14+height)*rise
		g.draw_texture_rect_region(moon,Rect2(x+side*.40-width/2,top,width,visible_height),Rect2(0,0,moon.get_width(),moon.get_height()*rise))
	g.draw_line(Vector2(x,y),Vector2(x,y+h),INK,5,true)
	var hits := int(world.flags.get("cracks",0))
	var impact := Vector2(x-side*.52,y+h*.56)
	if hits > 0:
		var breaks := [Vector2(-50,-43),Vector2(-24,-22),Vector2(-21,-10),Vector2.ZERO,Vector2(24,7),Vector2(46,28)]
		if hits > 1: breaks.append_array([Vector2(13,13),Vector2(6,31),Vector2(17,62)])
		var crack := PackedVector2Array()
		for point in breaks: crack.append(impact+point)
		g.draw_polyline(crack,INK,3,true)
		g.draw_polyline(crack,Color("ffefc8"),1,true)
	if hits >= 3:
		var opening := PackedVector2Array()
		for point in [Vector2(-66,-38),Vector2(-28,-74),Vector2(-15,-57),Vector2(36,-69),Vector2(48,-20),Vector2(73,9),Vector2(39,25),Vector2(25,61),Vector2(-8,45),Vector2(-41,60),Vector2(-63,12)]:
			opening.append(impact+point)
		var panorama: Texture2D = textures.wash
		var uv := PackedVector2Array()
		for point in opening: uv.append((Vector2(12,308)+(point-impact+Vector2(73,74))*.80)/panorama.get_size())
		g.draw_polygon(opening,PackedColorArray([Color("ffdfb8")]),uv,panorama)
		opening.append(opening[0])
		g.draw_polyline(opening,INK,4,true)
		g.draw_polyline(opening,Color("ffeed4"),1.5,true)
	if world.sign_lit():
		var opacity:=1.0 if rise>=.91 else sin(PI*(rise-.55)/.36)
		g.draw_string(world.print_ui.root.theme.default_font,Vector2(x-120,y+96),world.line("hospital_sign"),HORIZONTAL_ALIGNMENT_CENTER,240,25,Color(.13,.18,.15,opacity*.8))
func hammer(g:Node2D,x:float,y:float,dir:float) -> void:
	stage.line(g,x-dir*8,y,x+dir*8,y-32,INK,8);stage.line(g,x-dir*8,y,x+dir*8,y-32,Color("b48e65"),4)
	stage.shape(g,[x-dir*7,y-41,x+dir*24,y-32,x+dir*19,y-20,x-dir*10,y-29],INK)
func tomato(g:Node2D,x:float,y:float) -> void:
	ellipse(g,x,y,23,19,INK);ellipse(g,x,y-1,21,17,RED)
	stage.shape(g,[x-10,y-19,x-1,y-16,x+5,y-24,x+4,y-17,x+13,y-15,x+2,y-13],INK)
	g.draw_arc(Vector2(x,y),14,3.6,4.2,9,PAPER,2,true)
func dressing(g:Node2D,room:int,f:Dictionary) -> void:
	match room:
		0:
			if g.gate_intro>0:
				for i in 3: sprite(g,"document",205+i*33+sin(g.elapsed*3+i)*15,490-g.gate_intro*(75+i*16),31)
		1:
			sprite(g,"走廊1-3",105,424,51)
		3:
			sprite(g,"golden",994,FLOOR,115)
			if f.get("steamed"):
				for i in 7:
					var phase:=fposmod(g.elapsed*.45+i*.16,1)
					ellipse(g,555+phase*137+sin(i+phase*8)*7,449-phase*59,8+phase*9,5+phase*6,Color(1,.98,.9,(1-phase)*.36))
			if not f.get("valve"):
				for i in 8:
					var p:=Vector2(1107+i*7,244+fposmod(g.elapsed*190+i*31,225))
					g.draw_line(p,p+Vector2(-2,15),Color("91d9dcbd"),2,true)
		5:
			sprite(g,"shelf",205,FLOOR,203)
			sprite(g,"shelf2",945,FLOOR,228)
			if f.get("boxes_stacked"):
				for i in 2: sprite(g,"package",226-i*8,FLOOR-i*32,37)
			if g.ash_time>0:
				sprite(g,"wheel",580,FLOOR-5,58,1,Color(1,1,1,g.ash_time/1.4))
				for i in 18: ellipse(g,580+sin(i*2.1)*(1.5-g.ash_time)*49,FLOOR-30-i*4+cos(i)*g.ash_time*22,3,2,PAPER)
		6:
			for i in 4:
				var cx:=864.0+53*i
				var base:=FLOOR if int(f.get("ad_phase",0))<5 else FLOOR+5
				var h:=87 if int(f.get("ad_phase",0))<5 else int(lerpf(19,87,smoothstep(0,.8,g.staff_fall)))
				sprite(g,"body_idle",cx,base,h)
				g.draw_string(g.font,Vector2(cx-10,base-h+17),"×",HORIZONTAL_ALIGNMENT_CENTER,20,21,INK)
			sprite(g,"bucket_juice",481,FLOOR,47)
		7:
			sprite(g,"new_bench",296,543,98)
			sprite(g,"new_plant",454,521,74)
		8:
			sprite(g,"new_apartment",1035,435,166)
			g.draw_texture_rect(textures.new_road,Rect2(214,497,856,145),false)
			g.draw_texture_rect(textures["new_left-walkingpath"],Rect2(0,505,275,153),false)
			g.draw_texture_rect(textures["new_right-walkingpath"],Rect2(993,505,287,153),false)
		10:
			g.draw_texture_rect(textures.new_sky,Rect2(822,209,188,149),false)
			sprite(g,"new_tomato-moon",948,257,42)
			g.draw_texture_rect(textures.new_window,Rect2(786,197,259,250),false)
			sprite(g,"new_house-sofa",372,FLOOR,137)
			sprite(g,"new_sofa",1032,FLOOR,121)
func prop(g:Node2D,item:Dictionary,f:Dictionary,room:int) -> void:
	var x:=float(item.x);var id:=str(item.id)
	# Persistent supports never vanish with the object resting on them.
	if id=="tomato":sprite(g,"desk",x,FLOOR,107)
	if id=="reception_note":sprite(g,"reception",x,FLOOR,109)
	if id=="tap":
		stage.shape(g,[x-69,475,x+68,475,x+54,493,x-49,493],PAPER);stage.line(g,x,494,x,547,GREEN,9)
	if id=="soap":
		var shelf_y := float(item.target_y)+30
		stage.box(g,x-50,shelf_y,100,7,INK);stage.line(g,x-37,shelf_y+8,x-37,shelf_y+31,GREEN,4)
	if id=="eat":
		sprite(g,"new_table",x,FLOOR,148)
		sprite(g,"new_plate",x,483,31)
	if id=="cat" and f.get("cat"):
		var method:String=str(f.get("cat_method",""))
		if method in ["oil_feed","soap_feed","mouse_feed"]:
			if g.cat_effect>0:
				var age:=1.5-float(g.cat_effect)
				sprite(g,"lioncat",x,FLOOR,85,1,Color(0.7,0.84,0.54,g.cat_effect/1.5) if method!="oil_feed" else Color(1,.65,.3,g.cat_effect/1.5))
				if method=="oil_feed":
					for i in 12:
						var v:=Vector2.from_angle(i*TAU/12)
						g.draw_line(Vector2(x,540)+v*(24+age*52),Vector2(x,540)+v*(38+age*52),RED,4,true)
		else:
			var shift:=80.0*(1.0-float(g.cat_effect)/1.5)
			sprite(g,"lioncat",x+shift,FLOOR,95 if method=="starch_feed" else 64 if method=="cat_sleep" else 85)
			if method=="tomato_feed": sprite(g,"new_tomato",x+shift-22,FLOOR-37,17)
	if _collected(item,f): return
	match str(item.kind):
		"fixture":
			if id == "tissue":
				var roll := Rect2(x-18,443,36,34)
				g.draw_rect(roll,INK)
				g.draw_rect(roll.grow(-2),PAPER)
				ellipse(g,x,443,18,6,INK)
				ellipse(g,x,443,15,4,PAPER)
				ellipse(g,x,443,5,2,INK)
				stage.shape(g,[x+7,450,x+17,449,x+23,476,x+11,480],PAPER)
		"home_window": sprite(g,"new_window",x,445,112)
		"tomato":
			if id=="eat":sprite(g,"new_tomato",x,471,39)
			else:sprite(g,"tomatotoy",x,484,37)
		"clock":
			var center := Vector2(x,item.target_y)
			g.draw_circle(center,41,INK);g.draw_circle(center,37,PAPER)
			for i in 12:
				var v:=Vector2.from_angle(i*TAU/12);g.draw_line(center+v*30,center+v*34,INK,2,true)
			var minute:=Vector2(0,-28) if f.get("resolved",false) else Vector2(-4,-28)
			g.draw_line(center,center+minute,RED,3,true);g.draw_line(center,center+Vector2(0,21),INK,4,true)
		"door":
			if room==12 and id=="exit":
				stage.box(g,x-60,389,120,201,INK)
				sprite(g,"door-underground",x,423,73)
			elif id=="return_door" and room in [5,12]: sprite(g,"elevator",x,FLOOR,170)
			elif room in [7,8]:
				var direction := -1 if id=="return_door" else 1
				g.draw_set_transform(Vector2(x,0),0,Vector2(direction,1))
				stage.line(g,0,493,0,FLOOR,INK,5);stage.shape(g,[-34,461,18,461,38,477,18,493,-34,493],INK)
				stage.line(g,-15,477,14,477,PAPER,3);stage.line(g,7,469,16,477,PAPER,3);stage.line(g,7,485,16,477,PAPER,3)
				g.draw_set_transform(Vector2.ZERO)
			elif room==1 and id=="exit" and f.get("gate_open"):
				g.draw_rect(Rect2(x-34,FLOOR-185,68,185),INK)
				sprite(g,"走廊1-1",x+45,FLOOR,188)
			elif room==9 and id=="exit":sprite(g,"new_gate",x,FLOOR,226)
			elif room==4:sprite(g,"elevator",x,FLOOR,258)
			else:sprite(g,"door-underground" if room==12 else ("走廊1-1" if room==1 else "door"),x,FLOOR,196)
		"cabinet":
			var h:=143 if room==0 else 209
			if room!=5 or not f.get("wheel"): sprite(g,"cabinet",x,FLOOR,h)
			if room==0 and not f.get("tart",false):sprite(g,"package",x,FLOOR-h+6,39);sprite(g,"eggtart",x,FLOOR-h-10,34)
			
		"switch","bell":
			var y := float(item.target_y) if item.target_y > 0 else 413.0
			stage.box(g,x-19,y-26,38,52,INK);stage.box(g,x-16,y-23,32,46,GREEN)
			g.draw_circle(Vector2(x,y),10,INK);g.draw_circle(Vector2(x,y),7,PAPER if f.get('dark' if room==0 else 'bell',false) else RED)
		"note":
			var base:=487 if id=="reception_note" else 420
			if id!="reception_note":stage.box(g,x-33,base-52,66,57,INK);stage.box(g,x-30,base-49,60,51,Color("a0ae94"))
			sprite(g,"document",x,base,43)
		"monster":shadow(g,x,35);sprite(g,"走廊1-2",x,FLOOR,166,1,Color("f8ceba") if g.get('hits') else Color.WHITE,.64)
		"hammer":
			if f.get("resolved",false):hammer(g,x,FLOOR-1,1)
		"window":pane(g,x,204,552,271,g)
		"bucket":sprite(g,"bucket_empty",x,FLOOR,57)
		"catchment":
			if g.red_sky():
				for i in 4:
					var drop:=fposmod(g.elapsed*85+i*28,110)
					ellipse(g,x+sin(i*2.4)*7,458+drop,3,6,RED)
		"valve":
			var c:=Vector2(x,527)
			g.draw_circle(c,15,INK,true,-1,true)
			g.draw_arc(c,12,0,TAU,32,RED,4,true)
			for i in 3: g.draw_line(c,c+Vector2.from_angle(i*TAU/3+(0.6 if f.get("valve",false) else 0.0))*12,RED,3,true)
		"tap":sprite(g,"tap",x,477,64)
		"soap":sprite(g,"shampoo",x,float(item.target_y)+30,59)
		"speaker":shadow(g,x,35);sprite(g,"boss" if id=="boss" else "laba",x,FLOOR,170 if id=="boss" else 143)
		"chairs":
			for i in 4:
				var cx:=x+(i-1.5)*66+(-128.0 if i<2 else 128.0)*chair_open
				var chair:Texture2D=textures["new_chair" if i%2==0 else "new_chair2"]
				var tilt:=chair_open*1.1 if f.get("chairs") and f.get("chair_method")!="chair_roll" else 0.0
				if g.chair_jolt>0 and not g.chair_sitting: tilt+=sin(g.chair_jolt*19)*g.chair_jolt*.34
				g.draw_set_transform(Vector2(cx,FLOOR),tilt*(-1 if i<2 else 1),Vector2(-1 if i%2 else 1,1))
				var h:=93+i%2*11
				var w:=h*chair.get_width()/float(chair.get_height())
				if g.chair_jolt>0 and not g.chair_sitting:
					var split := sin(PI*clampf(g.chair_jolt/1.3,0,1))
					var back_height := h*0.56
					var src := chair.get_size()
					g.draw_texture_rect_region(chair,Rect2(-w/2+split*17,-h-split*23,w,back_height),Rect2(0,0,src.x,src.y*.56))
					g.draw_texture_rect_region(chair,Rect2(-w/2,-h+back_height,w,h-back_height),Rect2(0,src.y*.56,src.x,src.y*.44))
				else: g.draw_texture_rect(chair,Rect2(-w/2,-h,w,h),false)
				g.draw_set_transform(Vector2.ZERO)
		"traffic":
			var n:=0 if id=="crossing" else int(id.right(1))
			var passable:bool=n<int(f.get("crossings",0)) or (n==int(f.get("crossings",0)) and f.has("road_method"))
			sprite(g,"signal_open" if passable else "signal_wait",x,FLOOR,265)
			stage.box(g,x-11,470,22,31,INK);g.draw_circle(Vector2(x,484),6,PAPER)
		"cat":
			if f.get("cat_reply")!="cat_gone_reply": sprite(g,"lioncat",x+76*int(bool(f.get("cat",false))),FLOOR,85)
		"device": sprite(g,id,x,FLOOR,{"projector":88,"cooler":133,"coffee":110}[id],1,Color("91a49c") if f.get(id,false) else Color.WHITE)
		"cup":
			table(g,x,522,88)
			sprite(g,"trophy",x,522,68)
		"firecase": sprite(g,"case_open" if f.get("key") else "case_closed",x,486,145)
		"extinguisher":sprite(g,"extinguisher",x,FLOOR,78)
		"chips":sprite(g,"走廊1-4" if id=="fries" else "chips",x,FLOOR,32)
		"mirror","screen","board":
			var base:=388 if id=="ad" else 420
			stage.box(g,x-54,base-55,108,66,INK)
			stage.box(g,x-49,base-50,98,56,PAPER)
			g.draw_string(g.font,Vector2(x-42,base-11),"× × ×" if id=="ad" else ("KPI 0" if f.get("kpi") else "KPI") if id=="chalk" else ("37" if f.get("medical") or f.get("steamed") else ""),HORIZONTAL_ALIGNMENT_CENTER,84,22,RED)
		"car":
			var index:=int(id.right(1))
			x+=(470-x)*clampf(g.garage_scatter/1.4,0,1)*(.34+index*.03)
			sprite(g,{"car1":"redcar","car2":"bluecar","car3":"yellorcar"}[id],x,FLOOR,132,1,Color("8e9394") if f.get(id) else Color.WHITE)
			if f.get(id): sprite(g,{"car1":"jar","car2":"scale","car3":"heart"}[id],x,437,35)
		"cart":
			if f.get("oiled") and g.grease_time>0: x+=sin((1.4-g.grease_time)*7)*g.grease_time*29
			if f.get("oiled"): ellipse(g,x,589,68,4,INK)
			if f.has("roast_remaining"):
				var cooked:=clampf(1.0-float(f.roast_remaining)/g.ROAST_SECONDS,0,1)
				var finish:=smoothstep(.72,1.0,cooked)
				var glaze:=Color.WHITE.lerp(Color("c65a38"),smoothstep(0,.72,cooked))
				glaze.a=1.0-finish
				sprite(g,"snack-shop",x,FLOOR,156,1,glaze)
				sprite(g,"dianfengchang",x,FLOOR,52,1,Color(1,1,1,finish))
			else: sprite(g,"dianfengchang" if f.get("starch") else "snack-shop",x,FLOOR,52 if f.get("starch") else 156)
		"mouse":
			if not f.get("rat_awake"): sprite(g,"mouse",x,FLOOR,25)
		"rat":
			if f.get("rat_awake") and not f.get("rat_win"): sprite(g,"rat_boss",x,FLOOR,133)

func plate(g:Node2D,id:String,row:int,alpha:=1.0) -> void:
	var tex:Texture2D=textures[id]
	var height:=tex.get_height()/2.0
	var usable:=height*(0.908 if id=="outside" else 0.996)
	g.draw_texture_rect_region(tex,WORLD,Rect2(0,row*height+2,tex.get_width(),usable),Color(1,1,1,alpha))

func car_count(crossing: int) -> int:
	return [2,4,5][clampi(crossing,0,2)]

func car_x(i: int,t: float) -> float:
	return fposmod(t*(117+29*i)+i*377,1510)-112

func traffic(g:Node2D,t:float,f:Dictionary) -> void:
	var n:=clampi(int(f.get("crossings",0)),0,2)
	for i in car_count(n):
		var x:=car_x(i,t)
		var y:=508+i%2*27
		if f.get("road_method")=="fever" and f.get("flung_cars",{}).has(str(i)):
			var age:=t-float(f.flung_cars[str(i)])
			y-=int(age*530)
			x+=age*260
		if i==3:
			sprite(g,"redcar",x,y,78)
			stage.box(g,x-68,y-64,75,42,INK)
			stage.box(g,x-65,y-61,69,36,GREEN)
			continue
		if i==2:
			sprite(g,"bus",x,y,83)
			continue
		if i==4:
			var metro:Texture2D=textures.metro
			g.draw_set_transform(Vector2(x,y-48),fposmod(t,TAU),Vector2.ONE)
			g.draw_texture_rect(metro,Rect2(-88,-46,176,92),false)
			g.draw_set_transform(Vector2.ZERO)
			continue
		sprite(g,"new_cars",x,y,53+i%2*10)
func mounted_arm(g:Node2D,id:String,x:float,y:float,dir:float) -> void:
	match id:
		"hand","": sprite(g,"arm",x+5*dir,y+32,37,-dir)
		"hammer":
			stage.line(g,x,y,x+43*dir,y-13,INK,9)
			stage.line(g,x,y,x+43*dir,y-13,Color("b48e65"),4)
			stage.shape(g,[x+29*dir,y-25,x+44*dir,y-31,x+55*dir,y-2,x+40*dir,y+3],INK)
		"tart": sprite(g,"eggtart",x,y+21,62,dir,Color.WHITE,.06)
		_:
			var key:String={"soap":"shampoo","pump":"jar","sausage":"dianfengchang"}.get(id,id)
			if textures.has(key): sprite(g,key,x,y+36,53,dir,Color.WHITE,0.10)

func player(g:Node2D,f:Dictionary,t:float) -> void:
	var x:=float(g.x)
	var dir:=float(g.facing)
	var moving:=float(g.move_amount)>.05
	var step:=int(t*8)%4 if moving else 0
	var lift := float(g.jump_height)
	var feet := FLOOR-lift
	if lift > 0: step = 1 if g.jump_velocity > 0 else 3
	var pose:String=["body_idle","body_step_a","body_idle","body_step_b"][step]
	var h:=154.0+(1.8 if step%2 else 0.0)
	if g.room==7 and g.chair_sitting: h-=20.0*sin(PI*clampf(g.chair_jolt/1.3,0,1))
	var shoulder:=feet-h*.57
	shadow(g,x,25.0 - minf(lift/13.0,11.0))
	mounted_arm(g,str(f.get("left","hand")),x-14*dir,shoulder+4,-dir)
	if f.get("leg_slot")=="wheel":
		var body:Texture2D=textures[pose]
		var pixels:=body.get_size()
		var ratio:=h/pixels.y
		var knee:=floorf(pixels.y*.73)
		g.draw_set_transform(Vector2(x,feet),0,Vector2(-dir*ratio,ratio))
		var top:=Rect2(0,0,pixels.x,knee)
		g.draw_texture_rect_region(body,Rect2(-pixels.x*.5,-pixels.y,pixels.x,knee),top)
		var leg:=Rect2(pixels.x*.5,knee,pixels.x*.5,pixels.y-knee)
		g.draw_texture_rect_region(body,Rect2(0,knee-pixels.y,leg.size.x,leg.size.y),leg)
		g.draw_set_transform(Vector2.ZERO)
		sprite(g,"wheel",x+11*dir,feet,46,dir)
	else: sprite(g,pose,x,feet,h,-dir)
	if lift > 0 and g.equipped in ["hand","tart"]:
		var reach := smoothstep(0,64,lift)
		var is_tart: bool = g.equipped == "tart"
		var tool: Texture2D = textures.eggtart if is_tart else textures.arm
		var height := 62.0 if is_tart else 37.0
		var width := height*tool.get_width()/tool.get_height()
		g.draw_set_transform(Vector2(x+(10 if is_tart else 15)*dir,shoulder),(-1.05 if is_tart else -2.55)*reach*dir,Vector2(dir if is_tart else -dir,1))
		g.draw_texture_rect(tool,Rect2(-width*(0.06 if is_tart else 0.5),-41 if is_tart else -5,width,height),false)
		g.draw_set_transform(Vector2.ZERO)
	else: mounted_arm(g,g.equipped,x+10*dir,shoulder,dir)
	if f.get("fruit") and not f.get("bucket"): sprite(g,"new_tomato",x-31*dir,557-lift,25)
	if f.get("bucket",false):
		var bx := x-33*dir
		var rim := shoulder+42
		var full: bool = f.get("water",false) or f.get("suds",false)
		sprite(g,"bucket_juice" if f.get("juice") else "bucket_water" if full else "bucket_empty",bx,shoulder+69,37)
		if f.get("suds",false):
			for bubble in [Vector2(-5,1),Vector2(0,-2),Vector2(5,1)]: g.draw_circle(Vector2(bx,rim)+bubble,3,PAPER,true,-1,true)
		if f.get("fruit",false): sprite(g,"new_tomato",bx+4*dir,rim+5,15)


func draw_hotspot(g: Node2D, room: int, time: float) -> void:
	if bool(g.get("modal")) or not bool(g.get("started")) or not g.dialogue.frame.is_empty():
		hotspot_id = ""
		return
	var item: Dictionary = g.nearest()
	if item.is_empty():
		hotspot_id = ""
		return
	var id := str(item.id)
	if hotspot_id != id or time < hotspot_since:
		hotspot_id = id
		hotspot_since = time
	var x := float(item.x)
	var glow := 1.0 - clampf((time - hotspot_since) / 0.33, 0.0, 1.0)
	var ground := Vector2(x, FLOOR + 11)
	g.draw_line(ground - Vector2(20, 0), ground + Vector2(20, 0), INK, 5, true)
	g.draw_line(ground - Vector2(18, 0), ground + Vector2(18, 0), PAPER, 2, true)
	# Separate high, wall-mounted props from their walk-to position on the floor.
	var y := FLOOR - 78.0
	match str(item.kind):
		"tomato": y = 438.0
		"clock": y = float(item.target_y)-51
		"firecase": y = 310.0
		"door":
			if room == 4: y = 319.0
			elif room in [7, 8]: y = 448.0
			else: y = 381.0
		"cabinet": y = 361.0 if room == 5 else 391.0
		"switch": y = float(item.target_y)-38 if item.target_y > 0 else 375.0
		"bell": y = 375.0
		"note": y = 432.0 if id == "reception_note" else 356.0
		"monster": y = 408.0
		"home_window": y = 310.0
		"window": y = 178.0
		"tap": y = 413.0
		"soap": y = float(item.target_y)-54
		"speaker": y = 387.0 if id=="boss" else 420.0
		"chairs", "cat": y = 488.0
		"traffic": y = 305.0
	var center := Vector2(x, y - glow * 5.0)
	if glow > 0.0:
		g.draw_arc(center, 18.0 + (1.0 - glow) * 13.0, 0.0, TAU, 28, Color(1.0, 0.92, 0.71, glow), 2, true)
	stage.shape(g, [x - 5, center.y + 9, x + 5, center.y + 9, x, center.y + 22], INK)
	g.draw_circle(center, 16, INK, true, -1, true)
	g.draw_circle(center, 14, Color("fff1ce"), true, -1, true)
	var font: Font = g.get("font")
	if font != null:
		g.draw_string(font, center + Vector2(-10, 6), "F" if g.can_reach(item) or item.id in ["switch","clock"] else "↑", HORIZONTAL_ALIGNMENT_CENTER, 20, 16, INK)

func paint(g:Node2D,show_title_fruit := true) -> void:
	if g.get("title_screen"):
		title_press.paint(g,float(g.get("elapsed")),show_title_fruit)
		return
	var room:=clampi(int(g.get("room")),0,12);var t:=float(g.get("elapsed"));var f:Dictionary=g.get("flags")
	var opened:=1.0 if f.get("chairs",false) else maxf(sin((1.3-g.chair_jolt)*PI/1.3)*0.85 if g.chair_jolt>0 else 0.0,clampf((450.0-g.x)/320.0,0,1))
	chair_open=opened if room!=last_room else move_toward(chair_open,opened,clampf(t-last_t,0,.1)*1.6)
	last_room=room;last_t=t
	if room==10 and f.get("finished"):
		var finale:Texture2D=textures.finale
		var reveal:=smoothstep(0,2.7,g.ending_elapsed)
		var region:=finale.get_size()*lerpf(0.38,1.0,reveal)
		g.draw_texture_rect_region(finale,WORLD,Rect2(Vector2(0,(finale.get_height()-region.y)*0.65),region))
		g.draw_rect(WORLD,Color(.67,.14,.08,.32*(1.0-reveal)))
		if g.ward_alpha>0: plate(g,"clinic",1,g.ward_alpha)
		return
	if room in [7,8,9,10]: g.draw_texture_rect(textures["plate_"+{7:"court",8:"street",9:"entry",10:"dining"}[room]],WORLD,false)
	else: plate(g,ROOMS_ART[room][0],ROOMS_ART[room][1])
	dressing(g,room,f)
	for id in f.get("dropped",{}):
		var piece: Dictionary=f.dropped[id]
		if int(piece.room)!=room: continue
		var px:=float(piece.x)
		if id=="hammer": hammer(g,px,FLOOR,1)
		elif id=="leg":
			var body:Texture2D=textures.body_idle
			var size_px:=body.get_size()
			var source:=Rect2(size_px.x*.50,size_px.y*.75,size_px.x*.5,size_px.y*.25)
			g.draw_texture_rect_region(body,Rect2(px-12,FLOOR-33,24,33),source)
		else:
			var key:String={"tart":"eggtart","pump":"jar","soap":"shampoo","sausage":"dianfengchang"}.get(id,id)
			if textures.has(key): sprite(g,key,px,FLOOR,32)
	if room==8: traffic(g,float(f.get("traffic_phase",0.0)),f)
	var roasting_cart: Dictionary = {}
	for obj in g.get("objects"):
		if obj.id=="cart" and f.has("roast_remaining"):
			roasting_cart=obj
		else: prop(g,obj,f,room)
	if room==8 and f.has("road_method"):
		var finish:=650.0+215*int(f.get("crossings",0))
		if f.road_method in ["sprint","fever"]:
			g.draw_rect(Rect2(finish-24,540,48,5),INK)
			g.draw_rect(Rect2(finish-24,540,48*clampf(float(f.get("road_time",3))/3.0,0,1),5),PAPER)
		g.draw_polyline(PackedVector2Array([Vector2(finish-15,552),Vector2(finish,562),Vector2(finish-15,572)]),PAPER,5,true)
	if not g.print_ui.splash.visible: player(g,f,t)
	if not roasting_cart.is_empty(): prop(g,roasting_cart,f,room)
	if g.rat_flash>0 and int(g.rat_flash*10)%2: g.draw_rect(WORLD,Color(.04,.10,.09,.58))
	if g.fall_flash>0:
		g.draw_rect(WORLD,Color(.8,.09,.025,g.fall_flash*.75))
		for i in 13:
			ellipse(g,640+sin(i*4.5)*520,155+fmod(i*87,350)+(1-g.fall_flash)*120,25+i*3,40+i*6,Color(.65,.09,.04,g.fall_flash*.8))
	if room==0 and f.get("dark",false):
		g.draw_rect(WORLD,Color(.045,.12,.13,.48))
		if not f.get("doll"):
			g.draw_circle(Vector2(210,466),25+sin(t*2)*2,Color(1,.71,.35,.22),true,-1,true)
			sprite(g,"tomatotoy",210,484,37)
	draw_hotspot(g, room, t)
