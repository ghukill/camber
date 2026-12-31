extends "res://scripts/cabin.gd"

# The Eagle’s dash. Tan vinyl, a long plank of woodgrain that never saw a
# tree, an 85 mph speedometer and the Select Drive switch by your left knee.
var cream = Color("f6dcab")
var needle = Color("ff6a2c")
var lever = 0.

func setup(scene):
	super.setup(scene)
	tach_top = 6000.

func wood(x,y,w,h):
	panel(x-3,y-3,w+6,h+6,"8f8471",7)
	panel(x-1,y-1,w+2,h+2,"120d0b",6)
	panel(x,y,w,h,"54301a",5)
	# Long grain with a slow wander, a little lighter where it crowds.
	var rows = int(h/5.)
	for i in rows:
		var v = y+3.+i*5.
		var tone = .5+.5*sin(i*2.4+x*.013)
		var points = PackedVector2Array()
		for j in 13:
			var u = j/12.
			points.append(Vector2(x+4.+(w-8.)*u,clampf(v+2.6*sin(u*5.+i*.7+x)+1.4*sin(u*13.+i*1.9),y+2.,y+h-2.)))
		draw_polyline(points,Color("2f190d").lerp(Color("8a5630"),tone),1.3 if i%3 else 2.2,true)

func gauge(c,r,value,limit,step,minor,caption,from=140.,sweep=260.,per=1.):
	draw_circle(c,r+9.,Color("2a2523"),true,-1,true)
	draw_circle(c,r+6.,Color("0b0a0b"),true,-1,true)
	glow(c,r+8.,"ffc98a",.07)
	var count = roundi(limit/minor)
	for i in count+1:
		var worth = i*minor
		var d = Vector2.from_angle(deg_to_rad(from+sweep*i/count))
		var big = absf(fposmod(worth+.001,step))<.01
		draw_line(c+d*(r-(13. if big else 7.)),c+d*r,cream,2.6 if big else 1.2,true)
		if big:
			var p = c+d*(r-27.)
			label(p.x-20,p.y+6,str(roundi(worth*per)),16,cream,40)
	label(c.x-50,c.y+r*.42,caption,12,honey,100)
	var d = Vector2.from_angle(deg_to_rad(from+sweep*clampf(value/limit,0.,1.02)))
	draw_line(c-d*14.,c+d*(r-6.),Color(needle,.18),9,true)
	draw_line(c-d*14.,c+d*(r-6.),needle,3.4,true)
	draw_circle(c,11,Color("191514"),true,-1,true)
	draw_arc(c,10,PI,TAU,24,Color("6a5a4c"),1.6,true)

func select_switch():
	# Pull the pin with one hand, slide the lever with the other.
	lever = lerpf(lever,1. if car.unit.four else 0.,.16)
	panel(8,662,222,112,"6d5a43",11)
	panel(11,665,216,106,"0f0d0d",9)
	label(32,692,"2WD",18,cream if not car.unit.four else Color("7d7263"))
	label(168,692,"4WD",18,cream if car.unit.four else Color("7d7263"))
	panel(34,710,170,7,"030303",3)
	var x = 46+lever*122.
	panel(x-3,700,30,27,"6b6f73",4)
	panel(x-1,702,26,22,"b9bec2",3)
	panel(x+2,704,20,5,"eff2f3",2)
	label(10,748,"STOP VEHICLE     PULL     ENGAGE",11,Color("cdbf9f"),218)
	poly([Vector2(116,754),Vector2(136,754),Vector2(126,765)],"cdbf9f")

func instruments():
	# Padded top, a tan face below it, then the plank.
	poly([Vector2(0,622),Vector2(330,634),Vector2(930,636),Vector2(1600,630),Vector2(1600,900),Vector2(0,900)],"4c3726")
	line(0,640,1600,646,"765a40",2)
	panel(-5,652,1640,280,"3a291c",18)
	select_switch()
	wood(10,790,128,100)
	for i in 2:
		var p = Vector2(36,815+i*46)
		draw_circle(p,16,Color("111013"),true,-1,true)
		draw_circle(p,12,Color("2d2a2c"),true,-1,true)
		draw_arc(p,13,3.6,5.2,18,Color("a59a88"),1.6,true)
		label(60,p.y+5,["LIGHTS","WIPERS"][i],12,cream if i==0 and game.headlights else Color("a8936f"))
	# One wide black cluster with three square faces.
	panel(252,656,776,270,"6d5a43",26)
	panel(255,659,770,270,"0d0b0b",24)
	for x in [270,520,790]: panel(x,672,236 if x!=520 else 256,240,"171313",16)
	gauge(Vector2(388,790),92.,absf(car.rpm)/1000.,6.,1.,.2,"RPM x 1000")
	gauge(Vector2(648,790),102.,abs(car.speed)*2.23694,85.,10.,5.,"MPH",133.,274.)
	var odo = 832140+int(game.metres()/160.9344)
	panel(607,853,84,20,"050506",3)
	for i in 6: label(612+i*13,869,str(odo)[i],15,cream if i<5 else honey)
	for i in 2:
		var p = Vector2(908,772+i*98)
		draw_arc(p,72,3.93,5.5,30,cream,1.6,true)
		for j in 5:
			var v = Vector2.from_angle(3.93+j*.392)
			draw_line(p+v*62,p+v*72,cream,2,true)
		var d = Vector2.from_angle(lerpf(3.97,5.05 if i==0 else 4.55,wake))
		draw_line(p,p+d*66,needle,3,true)
		label(836,p.y-14,"E" if i==0 else "C",15,cream)
		label(966,p.y-14,"F" if i==0 else "H",15,cream)
		label(853,p.y-20,"FUEL" if i==0 else "TEMP",12,honey,110)
	var gear = "N" if car.gear==0 else ("R" if car.gear<0 else str(car.gear))
	label(488,706,gear,30,cream,52)
	label(488,726,"AUTO" if car.automatic else "MAN",12,honey,52)
	warning(474,778)
	if car.rear_locked: label(478,752,"BRAKE",14,Color("ff5440"),72)
	if game.headlights: label(770,706,"HIGH" if game.high_beam else "LOW",14,Color("7fcaff" if game.high_beam else "8ce6ab"),52)
	if car.unit.four: label(770,730,"4WD",15,Color("ffcf7a"),52)
	# Vents and radio in the middle, a wood glovebox door on the right.
	wood(1128,664,300,76)
	for x in [1140,1290]:
		panel(x,674,126,56,"08070a",5)
		for j in 5: line(x+6,683+j*10,x+120,683+j*10,"4a4248",2)
	panel(1172,754,256,72,"0b0a0c",7)
	glow(Vector2(1240,790),54,"7fe0c0",.07)
	var minutes = game.mood.CLOCK[game.mood.look]+int(game.elapsed/60)
	label(1184,802,"%d:%02d"%[1+(int(minutes/60)-1)%12,minutes%60],30,Color("8fe0c4"),104)
	panel(1300,768,116,26,"1d1a1c",4)
	panel(1308,776,100,9,"050506",2)
	for x in [1302,1332,1362,1392]: panel(x,803,24,12,"4b4744",3)
	panel(1190,838,238,68,"14100e",7)
	label(1206,862,"FAN",14,cream)
	for i in 4: label(1252+i*46,862,str(i),14,cream,20)
	panel(1250,874,166,7,"040304",3)
	panel(1252+game.heat*46,867,20,22,"8d8478",4)
	wood(1450,664,170,150)
	label(1456,748,"Eagle",27,Color("d9ccb0"),144)
	# A thin rim in tan and wood, with two wide spokes.
	draw_set_transform(wheel,-car.steer*12)
	for side in [-1,1]:
		poly([Vector2(50*side,-96),Vector2(424*side,-168),Vector2(436*side,-96),Vector2(90*side,26)],"4a3524")
		draw_line(Vector2(50*side,-96),Vector2(424*side,-168),Color("8b6b4c"),2.4,true)
		draw_line(Vector2(120*side,-66),Vector2(404*side,-122),Color("33231a"),5,true)
	draw_set_transform(Vector2(-118,0),0,Vector2(1.18,1))
	for band in [[452,"1a110c"],[446,"6a4a31"],[440,"7a583b"],[433,"5b3f29"],[426,"33221a"]]:
		draw_arc(wheel,band[0],PI,TAU,155,Color(band[1]),12,true)
	# Woodgrain insets turn with the rim.
	for middle in [-PI*.5,-PI*.5+1.35,-PI*.5-1.35]:
		var at = middle-car.steer*12.
		for band in [[448,"4d2a16"],[441,"744629"],[434,"512e19"]]:
			var a = maxf(at-.42,-PI)
			var b = minf(at+.42,0.)
			if a<b: draw_arc(wheel,band[0],a,b,60,Color(band[1]),8,true)
	draw_arc(wheel,453,3.8,5.66,110,Color("b38e66"),1.4,true)
	draw_set_transform(Vector2.ZERO)
