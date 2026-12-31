extends "res://scripts/cabin.gd"

# The Camry’s dash. Dark vinyl with a deep hood over the gauges, orange
# needles, and a ribbed strip that runs off to the passenger side with the
# clock at one end and the All-Trac lamp at the other. DIFF LOCK is by your
# left knee.
const HOOD = [Vector2(196,900),Vector2(200,770),Vector2(232,690),Vector2(330,650),Vector2(560,634),Vector2(800,636),Vector2(950,652),Vector2(1022,692),Vector2(1050,775),Vector2(1054,900)]
const NEEDLE = Color("ff8a2e")
var edge = PackedVector2Array()
var face = PackedVector2Array()
var thread = PackedVector2Array()
var ink = Color("e6e6e2")
var pressed = 0.

func setup(scene):
	super.setup(scene)
	var curve = Curve2D.new()
	for i in HOOD.size():
		var way = (HOOD[mini(i+1,HOOD.size()-1)]-HOOD[maxi(i-1,0)])/6.
		curve.add_point(HOOD[i],-way,way)
	edge = curve.tessellate(4,3.)
	# The same outline drawn in toward the middle, for the lip and the stitches.
	face = inset(20.)
	var path = Curve2D.new()
	for p in inset(8.): path.add_point(p)
	for i in int(path.get_baked_length()/9.):
		thread.append(path.sample_baked(i*9.))
		thread.append(path.sample_baked(i*9.+5.))

func inset(by):
	var points = PackedVector2Array()
	for p in edge: points.append(Vector2(p.x+by*clampf((625.-p.x)/330.,-1.,1.),p.y+(by if p.y<899. else 0.)))
	return points

func hand(c,r,angle,cap):
	var d = Vector2.from_angle(angle)
	draw_line(c-d*cap*1.3,c+d*r,Color(NEEDLE,.17),9,true)
	draw_line(c-d*cap*1.3,c+d*r,NEEDLE,3.4,true)
	draw_circle(c,cap,Color("131316"),true,-1,true)
	draw_arc(c,cap-1.,PI,TAU,20,Color("45464c"),1.3,true)

func gauge(c,r,value,limit,step,minor,hot=INF):
	if game.headlights: glow(c,r+6.,"ff9a48",.07)
	var count = roundi(limit/minor)
	for i in count+1:
		var worth = i*minor
		var d = Vector2.from_angle(deg_to_rad(147.+246.*i/count))
		var big = absf(fposmod(worth+.001,step))<.01
		draw_line(c+d*(r-(14. if big else 9.)),c+d*r,Color("ff4a34") if worth>hot-.001 else ink,2.8 if big else 1.5,true)
		if big:
			var p = c+d*(r-29.)
			label(p.x-22,p.y+7,str(roundi(worth)),18,ink,44)
	hand(c,r-7.,deg_to_rad(147.+246.*clampf(value/limit,0.,1.02)),13.)

# Two short arcs, temperature beside the tach and fuel beside the speed.
func small(c,at,top,bottom,caption):
	draw_arc(c,52,-.72,.72,24,ink,1.5,true)
	for i in 5:
		var d = Vector2.from_angle(lerpf(-.72,.72,i/4.))
		draw_line(c+d*(43. if i%2==0 else 47.),c+d*52.,ink,2.2,true)
	label(c.x+30,c.y-42,top,14,ink,20)
	label(c.x+30,c.y+53,bottom,14,ink,20)
	label(c.x-12,c.y+27,caption,10,ink,44)
	hand(c,42.,lerpf(.72,-.72,at),7.)

func cluster():
	small(Vector2(292,790),.5*wake,"H","C","TEMP")
	gauge(Vector2(478,780),104.,absf(car.rpm)/1000.,8.,1.,.2,6.2)
	label(428,842,"x1000 r/min",11,ink,100)
	small(Vector2(606,790),.68*wake,"F","E","FUEL")
	var c = Vector2(790,780)
	gauge(c,104.,abs(car.speed)*2.23694,120.,20.,2.)
	for i in 10:
		var p = c+Vector2.from_angle(deg_to_rad(147.+246.*i*20./193.1))*52.
		label(p.x-15,p.y+4,str(i*20),10,Color("e58a3c"),30)
	var odo = 122006+int(game.metres()/1609.344)
	panel(754,817,72,18,"040405",2)
	for i in 6: label(758+i*11,831,str(odo)[i],14,ink)
	var gear = "N" if car.gear==0 else ("R" if car.gear<0 else str(car.gear))
	label(906,768,gear,32,ink,54)
	label(906,788,"AUTO" if car.automatic else "MAN",12,honey,54)
	if game.headlights: label(906,808,"HIGH" if game.high_beam else "LOW",13,Color("7fcaff" if game.high_beam else "8ce6ab"),54)
	if car.rear_locked: label(588,722,"BRAKE",14,Color("ff5440"),76)
	warning(588,742)

func pods():
	# A square button on each shoulder of the hood.
	for x in [226,964]:
		poly([Vector2(x,712),Vector2(x+62,706),Vector2(x+62,746),Vector2(x,752)] if x<600 else [Vector2(x,706),Vector2(x+62,712),Vector2(x+62,752),Vector2(x,746)],"24262b")
	panel(238,718,38,22,"15161a",3)
	panel(241,721,32,16,Color("d9a24a") if game.headlights else Color("5d5138"),2)
	panel(978,717,38,23,"15161a",3)
	panel(981,720,32,17,"b3312a",2)
	poly([Vector2(997,722),Vector2(1004,734),Vector2(990,734)],"e9b9ae")

func ribbon():
	# Ribs, the clock, the defroster and the lamp that says what the car is.
	panel(1056,650,560,46,"0e0f12",4)
	for i in 7: line(1060,656+i*6,1600,656+i*6,"2d2f35",2)
	panel(1066,654,106,38,"08090b",4)
	var minutes = game.mood.CLOCK[game.mood.look]+int(game.elapsed/60)
	glow(Vector2(1119,673),36,"5fd6e8",.06)
	label(1066,682,"%d:%02d"%[1+(int(minutes/60)-1)%12,minutes%60],25,Color("7fe0ee"),106)
	panel(1184,656,150,34,"0b0c0e",3)
	for i in 13: line(1192+i*11,660,1190+i*11,686,"3c3e45",3)
	panel(1346,653,238,40,"0a0b0d",3)
	var lit = car.unit.joined and wake>0. or car.unit.cranking
	# It blinks while the collar waits for the driveshafts to match.
	if car.unit.asked and not car.unit.joined: lit = fmod(game.elapsed,.5)<.25
	if lit: glow(Vector2(1383,673),40,"ffa030",.13)
	panel(1356,662,54,22,Color("ffab3d") if lit else Color("4a3418"),3)
	label(1356,679,"LOCK",15,Color("3a1d05") if lit else Color("87643a"),54)
	for x in [1424,1450]:
		line(x,661,x,667,ink,4)
		line(x,679,x,685,ink,4)
		line(x,664,x,682,ink,1.6)
	line(1424,673,1450,673,ink,1.6)
	draw_circle(Vector2(1437,673),4,ink,true,-1,true)
	label(1462,669,"FULL TIME 4WD",12,ink)
	label(1462,685,"CENTER DIFF",12,ink)

func stack():
	# Two wide vents over the heater, with the radio under it.
	poly([Vector2(1066,712),Vector2(1440,712),Vector2(1456,732),Vector2(1452,800),Vector2(1072,800)],vinyl("3a3b41"))
	line(1068,712,1440,712,vinyl("696a71"),2)
	panel(1078,722,20,66,"0a0a0c",4)
	panel(1082,744,12,18,"55575e",3)
	for x in [1108,1278]:
		vent(x,722,156,66,6)
		for i in 7: line(x+20+i*19.5,725,x+20+i*19.5,785,"1f2025",2)
	panel(1070,808,384,100,"0b0b0d",8)
	draw_polyline(PackedVector2Array([Vector2(1072,900),Vector2(1072,812),Vector2(1078,809),Vector2(1446,809),Vector2(1452,812),Vector2(1452,900)]),vinyl("5b5c63"),2,true)
	for i in 4:
		var on = i==game.heat and wake>0.
		panel(1088+i*30,820,27,20,"2b2d32",3)
		label(1088+i*30,835,["OFF","LO","·","HI"][i],11,lamp if on else ink,27)
	label(1088,858,"FAN",11,ink)
	for i in 14: panel(1118+i*7,851,7.5,6,Color("2f6fd0").lerp(Color("d03a2c"),i/13.))
	panel(1186,847,7,14,"d5d7d9",2)
	for i in 2: panel(1226+i*36,820,32,20,"2b2d32",3)
	label(1226,834,"A/C",11,ink,32)
	for i in 5:
		panel(1316+i*26,820,23,20,"2b2d32",3)
		draw_arc(Vector2(1327.5+i*26,833),5,PI,TAU,10,ink,1.4,true)
	line(1080,868,1444,868,"6b6d74",1.4)
	panel(1086,876,86,22,"223b38" if car.unit.running else "151a1a",2)
	if car.unit.running: label(1086,893,"FM  98.1",15,Color("86e6cc"),86)
	for i in 6: panel(1184+i*42,876,38,12,"2b2d32",2)
	for i in 6: panel(1184+i*42,891,38,12,"232429",2)

func knee():
	# The All-Trac button and the cruise switch, in a stitched surround.
	panel(16,768,168,124,vinyl("45464c"),12)
	panel(24,776,152,108,vinyl("33343a"),10)
	for i in 14: line(28+i*10.6,772,34+i*10.6,772,vinyl("7c7d83"),1.3)
	panel(32,784,136,92,"0a0a0c",6)
	pressed = lerpf(pressed,1. if car.unit.asked else 0.,.3)
	panel(44,792,50,76,"1c1d21",4)
	var drop = 2.5*pressed
	panel(47,795+drop,44,70-drop,Color("34363c").lerp(Color("222327"),pressed),4)
	line(50,797+drop,88,797+drop,Color("6a6c73").lerp(Color("3a3b41"),pressed),1.5)
	label(47,827+drop,"DIFF",14,ink,44)
	label(47,844+drop,"LOCK",14,ink,44)
	panel(108,792,46,76,"1c1d21",4)
	panel(111,795,40,43,"34363c",3)
	panel(111,841,40,24,"2b2c31",3)
	label(111,814,"CRUISE",10,ink,40)
	panel(124,822,14,7,"5a5238",1)
	label(111,858,"OFF",11,ink,40)

func rim():
	var turn = -car.steer*12.
	var stretch = Transform2D(0.,Vector2(1.18,1.),0.,wheel)
	draw_set_transform_matrix(stretch*Transform2D(turn,Vector2.ZERO))
	# Two broad spokes and a tall soft pad.
	for side in [-1,1]:
		poly([Vector2(150*side,-86),Vector2(290*side,-64),Vector2(420*side,-92),Vector2(424*side,44),Vector2(150*side,50)],vinyl("37383e"))
		draw_polyline(PackedVector2Array([Vector2(150*side,-86),Vector2(290*side,-64),Vector2(420*side,-92)]),vinyl("6b6c73"),2,true)
	var pad = [Vector2(-214,40),Vector2(-196,-70),Vector2(-168,-150),Vector2(-146,-176),Vector2(-112,-186),Vector2(112,-186),Vector2(146,-176),Vector2(168,-150),Vector2(196,-70),Vector2(214,40)]
	poly(pad,vinyl("46474d"))
	draw_polyline(PackedVector2Array(pad),vinyl("7f8087"),2.4,true)
	poly(pad.map(func(p): return Vector2(p.x*.93,p.y*.93+4.)),vinyl("3c3d43"))
	panel(52,-168,92,22,vinyl("26272b"),4)
	label(52,-151,"CAMRY",16,vinyl("a9aab0"),92)
	draw_set_transform_matrix(stretch)
	for band in [[454,"0c0c0e",10],[446,"4b4c52",12],[437,"44454b",13],[427,"36373c",13],[418,"25262a",12],[411,"0e0e11",7]]:
		draw_arc(Vector2.ZERO,band[0],PI,TAU,155,vinyl(band[1]),band[2],true)
	draw_arc(Vector2.ZERO,430,PI,TAU,155,vinyl("1d1e22"),1.6,true)
	draw_arc(Vector2.ZERO,451,3.8,5.66,110,vinyl("8b8c93"),1.5,true)
	draw_set_transform(Vector2.ZERO)

func instruments():
	ink = Color("f0dcbc") if game.headlights else Color("e6e6e2")
	poly([Vector2(0,618),Vector2(330,628),Vector2(900,628),Vector2(1600,620),Vector2(1600,900),Vector2(0,900)],vinyl("2b2c31"))
	for i in 9: panel(0,640+i*24,1600,24,Color(.04,.04,.055,.05*(i+1)))
	# The passenger side swells up and away from the ribbed strip.
	poly([Vector2(1060,648),Vector2(1140,632),Vector2(1600,627),Vector2(1600,650),Vector2(1056,652)],vinyl("3b3c42"))
	vent(44,692,116,58,5)
	ribbon()
	stack()
	poly([Vector2(1474,716),Vector2(1600,712),Vector2(1600,900),Vector2(1470,900)],vinyl("26272c"))
	line(1474,792,1600,788,"0a0a0c",3)
	line(1474,795,1600,791,vinyl("50515a"),1)
	knee()
	poly(edge,vinyl("3d3e44"))
	draw_polyline(edge,vinyl("6e6f76"),2.2,true)
	draw_multiline(thread,vinyl("8d8e94"),1.4)
	poly(face,"0c0c0f")
	pods()
	cluster()
	rim()
