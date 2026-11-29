extends RefCounted
## The title controls live in another layer. This plate deliberately has no type.
const STOCK := Color("fff6db")
const IVORY := Color("fffbe9")
const INK := Color("192d32")
const MINT := Color("80d8b8")
const LIGHT := Color("c4eed0")
const TEAL := Color("388e83")
const DARK := Color("29565a")
const GOLD := Color("ffd354")
const RED := Color("ff4936")
const BLUSH := Color("ff8863")
const CRIMSON := Color("be3035")
const FRUIT_TILT := -0.28
const STRIDE := 266.0

func pts(a:Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0,a.size(),2): p.append(Vector2(a[i],a[i+1]))
	return p

func path(g:Node2D,p:PackedVector2Array,fill:Color,w:float=0.0) -> void:
	g.draw_colored_polygon(p,fill)
	if w>0:
		var edge:=p.duplicate();edge.append(p[0]);g.draw_polyline(edge,INK,w,true)

func cut(g:Node2D,a:Array,c:Color,w:float=0.0) -> void:
	path(g,pts(a),c,w)

func stroke(g:Node2D,a:Array,c:Color,w:float) -> void:
	g.draw_polyline(pts(a),c,w,true)

func disk(g:Node2D,x:float,y:float,r:float,c:Color) -> void:
	g.draw_circle(Vector2(x,y),r,c,true,-1,true)

# Closed cubic contours keep the expressive silhouettes distinct from the rectilinear office.
func curve(g:Node2D,start:Vector2,segments:Array,fill:Color,w:float=0) -> void:
	var p:=PackedVector2Array([start]);var a:=start
	for s in segments:
		var b:=Vector2(s[0],s[1]);var c:=Vector2(s[2],s[3]);var d:=Vector2(s[4],s[5])
		for j in range(1,12): p.append(a.bezier_interpolate(b,c,d,float(j)/11))
		a=d
	if p[-1].distance_to(p[0])<0.01:p.resize(p.size()-1)
	path(g,p,fill,w)

func office(g:Node2D) -> void:
	g.draw_rect(Rect2(0,0,1280,800),STOCK)
	cut(g,[651,0,1280,0,1280,800,531,800,591,675,554,691,600,546,549,578,610,403,558,424,629,212,595,234],MINT)
	# Blinds, window mullions and skyline share a skewed vanishing direction.
	cut(g,[750,-10,1288,-10,1288,293,675,392],LIGHT)
	for i in 11:
		var x:=744+i*57;var y:=240-(i*29)%95
		cut(g,[x,y,x+38,y-7,x+31,315-i*4,x-7,325-i*4],Color("9bcbb4"))
	for i in 5:
		var x:=757+i*129
		cut(g,[x,-5,x+11,-5,x-65,370-i*18,x-76,372-i*18],TEAL)
	for i in 5:
		var y:=24+i*48
		cut(g,[727-i*7,y+32,1284,y-66,1284,y-58,724-i*7,y+42],LIGHT.darkened(.11))
	cut(g,[680,362,1280,264,1280,278,676,382],DARK)
	# Perspective desk and filing drawers behind the displaced machine.
	cut(g,[659,687,1280,537,1280,800,550,800],TEAL)
	cut(g,[607,748,1280,597,1280,640,578,795],INK)
	cut(g,[612,741,1280,590,1280,604,607,758],GOLD)
	cut(g,[1105,667,1281,628,1281,800,1094,800],DARK)
	stroke(g,[1116,719,1281,679],MINT,3)
	stroke(g,[1162,681,1210,670],IVORY,6)
	# Printed dots are confined to the back wall, never over the menu.
	for row in 7:
		for col in 11:
			disk(g,1150+col*14+(row%2)*5,95+row*13-col*1.5,1.0+row*.19,Color("75b6a2"))

func press(g:Node2D) -> void:
	g.draw_set_transform(Vector2(1064,510),-.195)
	cut(g,[-128,164,-105,184,154,184,183,160,179,-103,153,-145,117,-167,-92,-159,-130,-115],INK,7)
	cut(g,[-131,156,-129,-105,-103,-143,-78,-155,114,-155,142,-125,147,145,128,168,-102,171],MINT,7)
	cut(g,[113,-153,146,-126,159,-103,160,138,145,150,138,-120],TEAL)
	cut(g,[-119,-108,-94,-139,104,-143,122,-120,123,39,-116,49],DARK,5)
	var center:=Vector2(1,-49)
	for ring in [[88,INK],[81,GOLD],[74,IVORY]]:g.draw_circle(center,ring[0],ring[1],true,-1,true)
	for i in 60:
		var d := Vector2.UP.rotated(i*TAU/60)
		var hour_mark := i%5 == 0
		g.draw_line(center+d*(56 if hour_mark else 64),center+d*68,INK,4 if hour_mark else 1.7,true)
	var local_time := Time.get_time_dict_from_system(false)
	var seconds := int(local_time["second"])
	var minutes := int(local_time["minute"]) + seconds/60.0
	var hours := int(local_time["hour"])%12 + minutes/60.0
	g.draw_line(center,center+Vector2.UP.rotated(hours*TAU/12)*34,INK,8,true)
	g.draw_line(center,center+Vector2.UP.rotated(minutes*TAU/60)*47,INK,7,true)
	var sec := Vector2.UP.rotated(seconds*TAU/60)
	g.draw_line(center-sec*12,center+sec*61,RED,3,true)
	g.draw_circle(center,6,INK,true,-1,true)
	cut(g,[-158,63,-110,38,105,37,147,60,131,86,-130,92],TEAL,6)
	cut(g,[-142,64,-101,49,104,48,128,58,111,70,-128,78],INK)
	stroke(g,[-117,84,110,77],GOLD,4)
	for i in 4: stroke(g,[-103,111+i*7,-51,109+i*7],DARK,3)
	for s in [Vector2(-110,-108),Vector2(113,-117),Vector2(-105,148),Vector2(121,137)]:
		g.draw_circle(s,5,INK,true,-1,true);g.draw_line(s-Vector2(2,1),s+Vector2(2,1),IVORY,1.2,true)
	cut(g,[-127,155,146,146,155,157,124,175,-103,179,-127,169],INK)
	g.draw_set_transform(Vector2.ZERO)

func page(g:Node2D,pos:Vector2,tilt:float,size_:float,t:float) -> void:
	g.draw_set_transform(pos+Vector2(sin(t)*2,cos(t)*3),tilt+.025*sin(t),Vector2.ONE*size_)
	curve(g,Vector2(-48,-32),[[-24,-46,11,-21,44,-38],[43,-9,45,6,54,23],[24,43,-10,12,-46,30],[-58,10,-43,-11,-48,-32]],IVORY,3.5)
	cut(g,[30,28,53,22,44,4],GOLD,2)
	for i in 3:stroke(g,[-34,-18+i*8,-22,-19+i*8,3,-16+i*8,25,-20+i*8],Color("89a496"),1.7)
	g.draw_set_transform(Vector2.ZERO)

func fruit_position(t: float) -> Vector2:
	return Vector2(799+sin(t*1.8)*2,324+cos(t*1.8)*2)

func running_leg(g: Node2D, center: Vector2, back: bool, distance: float, direction: Vector2, lift: float) -> void:
	var hip := Vector2(49,92) if back else Vector2(-35,101)
	var old_knee := Vector2(70,119) if back else Vector2(-53,136)
	var old_ankle := Vector2(136,110) if back else Vector2(-105,141)
	var cycle := fposmod(distance/STRIDE + (0.5 if back else 0.0),1.0)
	var along := cycle*STRIDE-STRIDE*0.25
	var air := 0.0
	if cycle >= 0.5:
		var swing := (cycle-0.5)*2
		along = lerpf(STRIDE*0.25,-STRIDE*0.25,smoothstep(0,1,swing))
		air = sin(PI*swing)
	# The stance foot travels opposite the body at its ground speed. Only the swing foot lifts.
	var ankle := Vector2(6 if back else -9,156) + direction*along
	ankle += Vector2.DOWN.rotated(-FRUIT_TILT)*(lift-38*air)
	var blend := smoothstep(0,32,distance)
	ankle = old_ankle.lerp(ankle,blend)
	var reach := ankle-hip
	var knee_bend := sqrt(maxf(0,58.0*58.0-reach.length_squared()*0.25))
	var knee := old_knee.lerp((hip+ankle)*0.5+reach.normalized().rotated(PI/2)*knee_bend,blend)
	var leg := PackedVector2Array([hip,knee])
	if back: leg.append(Vector2(115,124).lerp(knee.lerp(ankle,0.58),blend))
	leg.append(ankle)
	g.draw_polyline(leg,INK,10 if back else 9,true)
	var toe := FRUIT_TILT + blend*(0.28*air-0.10*sin(TAU*cycle))
	g.draw_set_transform(center+ankle.rotated(FRUIT_TILT),toe)
	if back:
		curve(g,Vector2(-9,7),[[-5,-15,12,-21,22,-13],[28,-4,18,5,7,9],[4,20,-8,18,-9,7]],IVORY,5)
	else:
		curve(g,Vector2(9,-6),[[-1,-18,-12,-14,-25,-3],[-40,6,-27,13,-8,8],[7,9,14,5,9,-6]],IVORY,5)
	g.draw_set_transform(center,FRUIT_TILT)

func fruit(g:Node2D, center:Vector2, distance := 0.0, ground_direction := Vector2.RIGHT, lift := 0.0) -> void:
	g.draw_set_transform(center,FRUIT_TILT)
	# A loose necktie and a bent rear shoe trail back into the punch slot.
	cut(g,[71,46,103,65,179,73,201,90,177,101,103,80,68,66],GOLD,5)
	running_leg(g,center,true,distance,ground_direction,lift)
	running_leg(g,center,false,distance,ground_direction,lift)
	var body:=[[ -64,-115,-100,-101,-116,-65],[-144,-3,-116,68,-77,94],[-48,120,-7,123,19,107],[51,119,98,93,115,62],[149,5,124,-71,87,-89],[58,-108,25,-104,7,-97],[-5,-104,-17,-108,-32,-107]]
	curve(g,Vector2(-32,-107),body,RED,8)
	curve(g,Vector2(-95,67),[[-65,104,-24,97,10,85],[66,83,98,52,118,19],[114,65,77,102,32,105],[17,107,15,101,8,104],[-33,124,-75,98,-95,67]],CRIMSON)
	curve(g,Vector2(-94,-53),[[-89,-81,-67,-91,-57,-85],[-49,-77,-65,-76,-72,-69],[-83,-64,-86,-47,-94,-53]],BLUSH)
	# Two mismatched cream eyes with pupils planted at the left rims.
	curve(g,Vector2(-102,-34),[[-105,-55,-87,-65,-75,-53],[-62,-33,-64,-12,-78,-10],[-91,-8,-99,-18,-102,-34]],IVORY,4)
	curve(g,Vector2(-61,-37),[[-62,-64,-39,-68,-28,-49],[-16,-22,-24,-4,-39,-8],[-52,-9,-60,-21,-61,-37]],IVORY,5)
	disk(g,-94,-31,8,INK);disk(g,-51,-29,9,INK)
	stroke(g,[-106,-60,-94,-66,-79,-65],INK,5);stroke(g,[-58,-68,-46,-70,-32,-65],INK,5)
	curve(g,Vector2(-94,9),[[-78,7,-58,14,-47,7],[-48,27,-70,39,-85,30],[-93,26,-95,17,-94,9]],INK,2)
	cut(g,[-87,14,-62,14,-70,19,-83,20],IVORY)
	for i in 3:stroke(g,[5+i*6,-13,2+i*6,-3],CRIMSON,2.5)
	# A large asymmetric calyx gives the fruit a readable tomato silhouette.
	cut(g,[-22,-94,-74,-100,-101,-120,-59,-116,-28,-111,-54,-142,-13,-121,4,-105,19,-136,54,-151,33,-120,23,-102,61,-108,93,-98,52,-93,20,-90,40,-69,8,-79,-12,-89,-38,-74],TEAL,5)
	curve(g,Vector2(0,-104),[[4,-120,0,-138,-13,-149],[-14,-154,-2,-158,3,-151],[15,-138,20,-118,12,-99],[7,-96,3,-100,0,-104]],MINT,4)
	stroke(g,[-50,-108,-14,-99,3,-99],LIGHT,3)
	g.draw_set_transform(Vector2.ZERO)

func paint(g:Node2D,t:float,show_fruit:bool) -> void:
	office(g)
	page(g,Vector2(1084,131),.48,.82,t*.9)
	page(g,Vector2(626,166),-.31,.76,t+1.9)
	press(g)
	# Jagged pressure flash is rooted at the intake; ink speed tails lead to the fruit.
	if show_fruit:
		cut(g,[1040,575,933,548,947,537,863,504,899,500,813,446,859,458,807,399,907,475,883,422,962,499,949,466,1001,525,1005,499],GOLD,4)
		stroke(g,[1006,551,923,509,856,461],IVORY,7)
		stroke(g,[956,476,915,439,880,411],INK,3)
		stroke(g,[894,525,845,494,817,474],INK,3)
	page(g,Vector2(937,244),.71,.54,t*1.16+2)
	if show_fruit: fruit(g,fruit_position(t))
	page(g,Vector2(723,579),-.62,.84,t+4)
	page(g,Vector2(1208,710),-.28,1.33,t*.7)
	for p in [Vector2(650,288),Vector2(901,176),Vector2(849,538)]:
		var x:float=p.x;var y:float=p.y
		cut(g,[x-10,y,x-2,y-2,x+2,y-12,x+4,y-2,x+11,y,x+3,y+3,x,y+12,x-2,y+3],GOLD,2)
