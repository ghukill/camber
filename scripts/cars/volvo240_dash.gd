extends "res://scripts/cars/console.gd"

# The 240’s dash, from the player’s own photo. Tan pads over black panels. A
# clock, a speedometer with 55 in orange, and no tachometer at all. The tray
# still holds the glasses and the pens.
const TAN = "a5814c"

func setup(scene):
	super.setup(scene)
	saint = true

func reflected(): return mph()/90.

func cluster():
	# A deep black box with one pane of glass in front.
	panel(262,660,700,250,"101114",6)
	poly([Vector2(262,660),Vector2(962,660),Vector2(936,690),Vector2(290,690)],vinyl("1d1e22"))
	panel(290,690,646,210,"18191c",4)
	draw_circle(Vector2(418,786),84,Color("25272a"),true,-1,true)
	clock(Vector2(418,786),80)
	label(388,820,"QUARTZ",9,Color("9a9d9b"),60)
	var c = Vector2(622,786)
	draw_circle(c,98,Color("0c0d0f"),true,-1,true)
	var d = {"from":146.,"to":394.,"top":85.,"step":10.,"parts":2,"px":19,"inset":.27,"light":"9fe0c0"}
	if lit(): glow(c,104.,"9fe0c0",.05)
	for i in 18:
		var value = i*5.
		var way = Vector2.from_angle(at_value(d,value))
		var fives = i%2==1 and i>1
		draw_line(c+way*(84. if fives else 88.),c+way*96.,ink,3. if fives else 1.5,true)
		if fives:
			var p = c+way*69.
			label(p.x-20,p.y+7,str(int(value)),18,Color("ff7a3c") if value==55. else ink,40)
	metric(c,48.,d,120.,20.,10,Color("e2c440"))
	odometer(c.x-36,c.y-22,228277,6,13,"060607")
	hand(c,88.,at_value(d,minf(mph(),92.)),9.,needle,4.2)
	# Temperature and fuel share the last dial, face to face.
	var g = Vector2(824,786)
	draw_circle(g,84,Color("0c0d0f"),true,-1,true)
	for side in [-1,1]:
		var from = PI if side<0 else 0.
		draw_arc(g,62,from-.55,from+.55,24,ink,2.4,true)
		for i in 3: draw_line(g+Vector2.from_angle(from-.55+.55*i)*55.,g+Vector2.from_angle(from-.55+.55*i)*66.,Color("ff5a34") if (side<0 and i==2) or (side>0 and i==2) else ink,3,true)
	label(776,742,"H",13,ink,20)
	label(852,742,"F",13,ink,20)
	hand(g+Vector2(-12,24),54.,PI+lerpf(-.5,.55,.46*wake),4.,needle,3.4)
	hand(g+Vector2(12,24),54.,-lerpf(-.4,.75,.6*wake),4.,needle,3.4)
	telltales(716,712)
	# The gear letters, on a strip of their own.
	selector(513,862,["P","R","N","D","2","1"],36,22)

func switches():
	# Headlight knob and blank switches by the door.
	panel(150,664,104,236,"1a1b1f",4)
	draw_circle(Vector2(202,712),13,vinyl("2c2d32"),true,-1,true)
	panel(164,742,76,34,"15161a",3)
	knob(Vector2(202,836),28,deg_to_rad(-20. if game.headlights else -140.))
	label(160,796,"0    ·    ON",10,ink,84)

func middle():
	# Cubby, then two vents, with a thumb wheel between them.
	panel(980,664,112,236,"1a1b1f",3)
	poly([Vector2(1100,660),Vector2(1436,660),Vector2(1458,782),Vector2(1100,782)],"0a0a0c")
	poly([Vector2(1112,664),Vector2(1426,664),Vector2(1434,700),Vector2(1112,700)],"050506")
	vent(1106,712,150,62,6)
	vent(1282,712,158,62,6)
	panel(1264,712,10,62,"55565b",3)
	# The tray, and everything that lives in it.
	poly([Vector2(1060,790),Vector2(1500,790),Vector2(1512,816),Vector2(1060,816)],vinyl("6d5430"))
	for pen in [[1210,812,1460,794,"c99a35",5],[1250,806,1420,790,"4f6da0",5],[1330,812,1448,802,"d8b04a",4]]: line(pen[0],pen[1],pen[2],pen[3],vinyl(pen[4]),pen[5])
	panel(1404,790,44,11,vinyl("3b9a4e"),5)
	for x in [1110,1172]:
		draw_arc(Vector2(x,803),24,0,TAU,30,vinyl("241b14"),4.,true)
		draw_circle(Vector2(x,803),22,Color(.12,.1,.1,.45),true,-1,true)
	line(1134,800,1149,800,vinyl("241b14"),3)
	poly([Vector2(1050,812),Vector2(1516,812),Vector2(1512,842),Vector2(1056,842)],vinyl(TAN).lightened(.08))
	line(1052,813,1514,813,vinyl("d0ab73"),2)
	# Heater: a slider from cool to warm, and the fan.
	panel(1076,848,420,52,"17181b",3)
	panel(1086,852,44,13,"2b5f9e",2)
	label(1086,863,"COOL",10,Color("e9ebe6"),44)
	label(1134,863,"TEMP",10,ink,40)
	panel(1178,852,46,13,"b8352e",2)
	label(1178,863,"WARM",10,Color("e9ebe6"),46)
	panel(1086,874,140,8,"050506",3)
	panel(1196,868,10,20,"3a3b40",2)
	panel(1300,856,34,34,"222328",3)
	label(1300,877,"REC",10,ink,34)
	for i in 4: label(1386+i*20,860,str(i+1),10,lamp if wake>0. and game.heat==i+1 else ink,14)
	knob(Vector2(1422,886),19,deg_to_rad(-170.+32.*game.heat))

func cord():
	# The charger cord that was always over the dash.
	var run = PackedVector2Array()
	for p in [Vector2(1300,660),Vector2(1322,652),Vector2(1340,690),Vector2(1372,742),Vector2(1398,800),Vector2(1402,850),Vector2(1414,900)]: run.append(p)
	draw_polyline(outline(run),Color("08080a"),4.,true)

func steering():
	on_wheel()
	# One wide flat pad with a badge in the middle, and four short spokes.
	for side in [-1,1]:
		poly([Vector2(250*side,-104),Vector2(436*side,-150),Vector2(446*side,-96),Vector2(250*side,-10)],vinyl("202125"))
		line(250*side,-104,436*side,-150,vinyl("4c4e55"),2)
	padded([Vector2(-292,90),Vector2(-300,-96),Vector2(-280,-128),Vector2(-60,-150),Vector2(60,-150),Vector2(280,-128),Vector2(300,-96),Vector2(292,90)],"292a2f","55575e",Vector2(.97,.95))
	for side in [-1,1]: panel(side*252-20,-106,40,180,vinyl("1b1c20"),8)
	panel(-84,-112,168,150,vinyl("1f2024"),12)
	label(-70,-66,"VOLVO",25,vinyl("c9ccd0"),140)
	off_wheel()
	rim([[456,"0c0c0e",10],[447,"303136",13],[436,"3a3b41",14],[425,"2b2c30",14],[415,"1b1c1f",12],[408,"0b0b0d",6]])

func instruments():
	ink = night if lit() else day
	poly([Vector2(0,628),Vector2(300,634),Vector2(900,634),Vector2(1600,640),Vector2(1600,900),Vector2(0,900)],vinyl("8d6c3e"))
	shade()
	# The glove box side, in two long tan pads with a black strip between.
	poly([Vector2(1494,664),Vector2(1600,662),Vector2(1600,772),Vector2(1490,772)],vinyl(TAN).darkened(.06))
	panel(1480,776,120,28,"131417")
	poly([Vector2(1500,808),Vector2(1600,808),Vector2(1600,900),Vector2(1496,900)],vinyl(TAN).darkened(.12))
	switches()
	panel(254,656,14,250,"0b0b0d")
	cluster()
	middle()
	# The long padded brow.
	var brow = outline([Vector2(96,668),Vector2(110,636),Vector2(190,620),Vector2(640,612),Vector2(1180,620),Vector2(1440,636),Vector2(1492,656),Vector2(1498,690)])
	var under = PackedVector2Array(brow)
	for p in [Vector2(1486,780),Vector2(1462,780),Vector2(1444,668),Vector2(1100,660),Vector2(640,656),Vector2(190,660),Vector2(140,668)]: under.append(p)
	draw_colored_polygon(under,vinyl(TAN))
	draw_polyline(brow,vinyl("cfae79"),2.4,true)
	line(150,664,1440,664,vinyl("5d4727"),3)
	cord()
	steering()
