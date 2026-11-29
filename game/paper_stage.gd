extends RefCounted
## Architectural plates only. The single walk line belongs to the foreground.
const INK := Color("273c37")
const MOSS := Color("668477")
const CHALK := Color("dce2c9")
const RUST := Color("af5c4b")
const WALL := ["b9c9af","97b4a7","9ebcb7","b8cebd","a2b9ae","a8b29a","cebca6","bbd2ba","afc5bc","bac6ab","d6c6a5","eadcb4","899b8d"]
const FLOOR := ["788978","6e867c","78948e","839d8e","708880","808a76","998f7c","869a78","7a8a82","8e977f","a6977a","9b967b","717c71"]

func box(g:Node2D,x:float,y:float,w:float,h:float,c:Color) -> void:
	g.draw_rect(Rect2(x,y,w,h),c)
func line(g:Node2D,x:float,y:float,u:float,v:float,c:Color,w:float=2) -> void:
	g.draw_line(Vector2(x,y),Vector2(u,v),c,w,true)
func shape(g:Node2D,xy:Array,c:Color) -> void:
	var a:=PackedVector2Array()
	for i in range(0,xy.size(),2): a.append(Vector2(xy[i],xy[i+1]))
	g.draw_colored_polygon(a,c)
func ring(g:Node2D,x:float,y:float,r:float,c:Color,w:float=2) -> void:
	g.draw_arc(Vector2(x,y),r,0,TAU,44,c,w,true)
func frame(g:Node2D,x:float,y:float,w:float,h:float,c:Color,weight:float=2) -> void:
	g.draw_rect(Rect2(x,y,w,h),c,false,weight,true)
func city(g:Node2D,x:float,y:float,w:float,h:float,seed_n:int) -> void:
	# Two stepped rooflines and sparse warm windows, clipped to the aperture.
	box(g,x,y,w,h,Color("cbd9bc"))
	for layer in 2:
		var count:=11+layer*3
		var width:=w/count
		for i in count:
			var rise:=h*(0.21+fposmod(i*23.3+seed_n*7.8+layer*17.0,35.0)/100.0)*(1.0 if layer==0 else 0.69)
			var left:=x+i*width
			box(g,left,y+h-rise,width+0.4,rise,Color("aabfae") if layer==0 else Color("8fa99d"))
			if i%3==1: box(g,left+width*.22,y+h-rise-h*.035,width*.16,h*.038,MOSS)
			if i%2==0: box(g,left+width*.18,y+h-rise*.72,width*.23,h*.035,CHALK)
func window_bank(g:Node2D,x:float,y:float,w:float,h:float,n:int,seed_n:int) -> void:
	box(g,x-7,y-7,w+14,h+17,INK)
	city(g,x,y,w,h,seed_n)
	for i in range(1,n): box(g,x+w*i/n-3,y,6,h,MOSS)
	box(g,x,y+h*.27,w,4,MOSS)
	box(g,x-13,y+h+7,w+26,6,CHALK)
func slats(g:Node2D,x:float,y:float,w:int,n:int) -> void:
	for i in n: box(g,x,y+i*9,w,3,Color("60796d"))
func lamp(g:Node2D,x:int,y:int,w:int) -> void:
	line(g,x-w*.31,83,x-w*.31,y,INK,2); line(g,x+w*.31,83,x+w*.31,y,INK,2)
	shape(g,[x-w*.5,y,x+w*.5,y,x+w*.59,y+10,x-w*.59,y+10],INK)
	box(g,x-w*.52,y+10,w*1.04,4,Color("e9dfaa"))
func pipes(g:Node2D,x:int,y:int,w:int) -> void:
	for j in 2:
		var d:=j*12
		line(g,x+d,y,x+w+d,y,INK,4); line(g,x+w+d,y,x+w+d,560,MOSS,5)
		for k in 4: box(g,x+w+d-5,y+28+k*61,10,3,INK)
func tree(g:Node2D,x:float,y:float,s:float) -> void:
	var mid:=Vector2(x,y-46*s)
	g.draw_line(Vector2(x,y),mid,INK,6*s,true)
	for i in 7:
		var d:=Vector2(cos(-PI+i*PI/7.0)*34,-22-sin(i*PI/7.0)*36)*s
		g.draw_line(mid,mid+d,INK,2*s,true)
		g.draw_circle(mid+d,19*s,Color("789788"),true,-1,true)
		g.draw_arc(mid+d,18*s,3.5,5.5,10,Color("a3b79d"),2*s,true)
func floor_band(g:Node2D,room:int) -> void:
	var c:=Color(FLOOR[room]); box(g,0,590,1280,68,c)
	line(g,0,590,1280,590,INK,3)
	for i in range(-2,15):
		var x:=i*103+room*7
		line(g,x,594,x+(x-640)*.095,658,c.darkened(.12),1)
	for i in 40:
		var x:=fposmod(i*183.7+room*7,1272); var y:=598+fposmod(i*9.12,58)
		line(g,x,y,x+3+i%7,y-.6,c.lightened(.13),1)
func draw(g:Node2D,room:int,t:float,flags:Dictionary) -> void:
	var wall:=Color(WALL[room]); box(g,0,78,1280,512,wall)
	match room:
		0: # Clerestory, acoustic ribs, pendant and drafting wall.
			window_bank(g,37,155,292,184,3,1)
			for i in 10: box(g,828+i*20,100,6,487,wall.darkened(.095))
			box(g,356,165,413,132,Color("91a894")); frame(g,356,165,413,132,MOSS,3)
			for x in [385,735]: g.draw_circle(Vector2(x,178),3,INK)
			lamp(g,562,111,240); slats(g,57,393,137,6)
		1: # Receding arcade and a red conduit connect the punch-clock bays.
			for i in 6:
				var x:=i*224-45
				box(g,x,174,183,390,wall.darkened(.075)); frame(g,x,174,183,390,MOSS,2)
				g.draw_arc(Vector2(x+91,260),75,PI,TAU,30,MOSS,3,true)
				line(g,x+16,260,x+16,510,MOSS);line(g,x+166,260,x+166,510,MOSS)
			box(g,0,143,1280,6,RUST); box(g,0,152,1280,2,CHALK); lamp(g,555,109,109)
		2: # Greenhouse ironwork silhouettes, with the actual view in the hotspot.
			for i in 6:
				var x:=i*255-15
				line(g,x,81,x+122,154,MOSS,6);line(g,x+122,154,x+251,81,MOSS,6)
				g.draw_circle(Vector2(x+122,154),5,INK)
			box(g,0,158,1280,8,INK)
			for x in [74,218,1009,1234]: box(g,x,169,8,414,wall.darkened(.16))
			for i in 3: line(g,0,480+i*16,1280,480+i*16,wall.darkened(.1),2)
		3: # Glazed bathhouse tile and a service run behind the basin.
			for row in 6:
				for col in 18:
					var x:=col*80-(row%2)*40; var y:=285+row*50
					box(g,x+1,y+1,77,46,wall.lightened(.035+.024*((row*11+col*13)%5)))
			box(g,0,279,1280,5,MOSS); window_bank(g,110,133,304,101,4,3); pipes(g,721,140,244)
		4: # Lift car interior, curved ceiling hood, padded ribs and handrail.
			for i in 9:
				var x:=i*150-24; box(g,x,130,126,398,wall.darkened(.07));frame(g,x,130,126,398,MOSS,2)
			shape(g,[0,78,1280,78,1209,123,71,123],Color("647d71"));box(g,91,110,1098,4,CHALK)
			for x in [50,310,830]: box(g,x,456,179,9,INK);box(g,x+2,454,175,4,CHALK)
			slats(g,44,174,153,5)
		5: # Braced warehouse bays, high dusty fan and exposed ceiling trusses.
			for i in 5:
				var x:=i*272-36;box(g,x,105,10,484,MOSS)
				line(g,x,124,x+257,217,wall.darkened(.18),6);line(g,x+257,217,x+257,105,MOSS,4)
			box(g,0,216,1280,8,MOSS); pipes(g,72,133,66)
			ring(g,703,187,44,INK,4); ring(g,703,187,39,MOSS,2)
			for i in 5:
				var a:=i*TAU/5; g.draw_line(Vector2(703,187),Vector2(703,187)+Vector2.from_angle(a)*31,MOSS,8,true)
		6: # Reception's arched service recess and fluted plaster surround.
			box(g,56,260,571,259,Color("8da599")); g.draw_arc(Vector2(341,262),156,PI,TAU,60,Color("8da599"),13,true)
			window_bank(g,99,272,480,161,4,9); box(g,48,448,589,9,INK)
			for i in 13: box(g,820+i*19,107,5,478,wall.darkened(.1))
			lamp(g,731,159,100)
		7: # Courtyard loggia, orchard canopy and wrought-iron garden fence.
			city(g,0,82,1280,285,11)
			for i in 7: tree(g,37+i*212,475,1.05+(.24 if i%2==0 else 0.0))
			for i in 46:
				var x:=i*29; line(g,x,463,x,568,MOSS,3);shape(g,[x-4,466,x,456,x+4,466],MOSS)
			box(g,0,490,1280,4,MOSS);box(g,0,541,1280,4,MOSS)
		8: # Street facades sit behind the road, not on the player's walk line.
			city(g,0,80,1280,270,4)
			for i in 6:
				var x:=i*226-30; var h:=112+(i*29)%58
				box(g,x,422-h,207,h,wall.darkened(.12));box(g,x-3,422-h,213,6,MOSS)
				for j in 4: box(g,x+17+j*46,437-h,24,47,MOSS);box(g,x+20+j*46,439-h,19,18,CHALK)
			box(g,0,425,1280,106,Color("779088"));
			for i in 12: box(g,i*115+22,478,52,3,CHALK)
			for i in 6: shape(g,[547+i*21,431,554+i*21,431,581+i*25,527,565+i*25,527],Color("b1c1ac"))
			for i in 2:
				var x:=fposmod(t*(0 if flags.get('green',false) else 81)+i*770,1500)-110
				shape(g,[x,460,x+12,448,x+32,446,x+44,430,x+80,430,x+97,446,x+113,453,x+113,466,x,466],MOSS if i else RUST)
				for dx in [23,88]:g.draw_circle(Vector2(x+dx,465),8,INK)
		9: # Brick stoop at dusk; a gable and shallow porch create depth.
			for row in 12:
				for j in 15: line(g,j*98+row%2*48,92+row*39,j*98+row%2*48+76,92+row*39,wall.darkened(.065),2)
			window_bank(g,77,225,212,154,2,6);window_bank(g,523,225,226,154,2,7)
			shape(g,[846,235,1065,115,1279,235,1279,250,1065,144,846,250],INK)
			for x in [870,1251]:box(g,x,248,11,342,MOSS)
			tree(g,418,548,.84)
		11:
			box(g,0,425,1280,165,Color("8f9e87"))
			frame(g,236,133,444,216,INK,7)
			box(g,244,140,428,202,CHALK)
			for i in 9: line(g,263+i*47,154,263+i*47,323,MOSS,1)
			for i in 5: line(g,256,155+i*40,654,155+i*40,MOSS,1)
			var y:=300 if flags.get("kpi") else 172
			line(g,268,300,401,246,RUST,7);line(g,401,246,501,272,RUST,7);line(g,501,272,649,y,RUST,7)
			for i in 3:
				frame(g,773+i*93,161,73,102,INK,4)
				box(g,779+i*93,167,61,90,CHALK)
				g.draw_circle(Vector2(810+i*93,199),13,RUST)
		12:
			box(g,0,78,1280,94,INK)
			for i in 5:
				var x:=i*298-46
				box(g,x,166,42,424,MOSS)
				for j in 4: shape(g,[x,460+j*22,x+42,440+j*22,x+42,451+j*22,x,471+j*22],INK)
			for y in [126,142,191]: line(g,0,y,1280,y,CHALK,3)
			for x in [244,674,1055]: lamp(g,x,218,108)
		10: # Quiet dining room with dado paneling, drawn curtains and a low sideboard.
			for i in 13: frame(g,i*104+9,445,87,124,wall.darkened(.16),2)
			box(g,0,433,1280,7,MOSS); lamp(g,680,204,115)
			for i in 2:
				var x:=88+178*i;box(g,x,233,132,98,INK);box(g,x+5,238,122,88,CHALK)
				shape(g,[x+12,315,x+49,269,x+73,288,x+100,258,x+119,315],MOSS)
			box(g,74,486,317,9,INK);box(g,86,495,291,89,wall.darkened(.16));frame(g,98,505,129,54,MOSS)
	floor_band(g,room)
	# Fine lithographic flecks, stable in world space rather than screen noise.
	for i in 58:
		var x:=fposmod(i*243.67+room*59,1274);var y:=87+fposmod(i*47.83,487)
		line(g,x,y,x+2+i%4,y-.7,Color(0.14,0.21,0.17,.12),1)

