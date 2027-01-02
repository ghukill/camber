extends "res://scripts/cars/console.gd"

# The Impreza’s dash. There are no photos, so this is a plain gray one of its
# time, and a guess. See docs/SIX_CARS.md.
func setup(scene):
	super.setup(scene)
	tach_top = 7600.

func cluster():
	var c = Vector2(536,784)
	var t = Vector2(742,784)
	poly([Vector2(300,900),Vector2(306,752),Vector2(344,706),Vector2(470,686),Vector2(622,682),Vector2(776,686),Vector2(900,706),Vector2(938,752),Vector2(944,900)],"0d0e10")
	var d = {"from":135.,"to":405.,"top":120.,"step":10.,"parts":2,"px":17,"inset":.24}
	dial(c,94.,d)
	metric(c,52.,d,180.,20.,10)
	label(c.x-30,c.y-20,"MPH",11,ink,60)
	odometer(c.x-36,c.y+36,118402,6,14)
	hand(c,84.,at_value(d,minf(mph(),123.)),11.)
	var r = {"from":135.,"to":405.,"top":8000.,"step":1000.,"parts":2,"scale":1000.,"red":6500.,"px":19,"inset":.25}
	dial(t,94.,r)
	label(t.x-40,t.y+40,"x1000 r/min",10,ink,80)
	hand(t,84.,at_value(r,minf(absf(car.rpm),8100.)),11.)
	# Fuel and temperature stand on the outside.
	for side in [-1,1]:
		var g = Vector2(638+side*238,806)
		meter(g,46,PI*1.14,PI*1.86,(.7 if side>0 else .45)*wake,5,0 if side>0 else 4)
		label(g.x-46,g.y+14,"E" if side>0 else "C",12,ink,20)
		label(g.x+26,g.y+14,"F" if side>0 else "H",12,ink,20)
		label(g.x-30,g.y+28,"FUEL" if side>0 else "TEMP",9,ink,60)
	telltales(600,722)
	selector(531,866,["P","R","N","D","2","1"],34,18)

func middle():
	poly([Vector2(1066,668),Vector2(1430,664),Vector2(1444,900),Vector2(1062,900)],vinyl("4b4e55"))
	# Two vents with the clock between them.
	vent(1084,684,136,62,5)
	vent(1278,684,136,62,5)
	panel(1228,702,42,24,"070d0c",3)
	if wake>0.: label(1228,719,clock_words(),14,Color("6fe6c0"),42)
	# Three sliders, then a radio with two knobs.
	panel(1084,762,330,62,"17181b",5)
	for i in 4:
		var on = i==game.heat and wake>0.
		panel(1094+i*32,770,28,18,"2d2f35",3)
		label(1094+i*32,783,["0","1","2","3"][i],11,lamp if on else ink,28)
	for i in 14: panel(1240+i*11.6,776,12,6,Color("2f6fd0").lerp(Color("d03a2c"),i/13.))
	panel(1376,771,8,16,"d5d7d9",2)
	for i in 5: panel(1094+i*56,798,50,18,"26282d",3)
	panel(1084,834,330,60,"0b0c0e",5)
	panel(1146,842,206,22,"0a1412",3)
	if wake>0.: label(1146,859,"AM   1090",16,Color("6fe6c0"),206)
	knob(Vector2(1114,864),17,-2.4)
	knob(Vector2(1384,864),17,-1.3)
	for i in 6: panel(1146+i*35,872,29,13,"2b2d32",2)

func steering():
	on_wheel()
	for side in [-1,1]:
		poly([Vector2(150*side,-66),Vector2(426*side,-74),Vector2(434*side,40),Vector2(150*side,70)],vinyl("3a3c42"))
		line(160*side,-66,424*side,-74,vinyl("6b6e76"),2)
	padded([Vector2(-190,90),Vector2(-196,-84),Vector2(-160,-132),Vector2(160,-132),Vector2(196,-84),Vector2(190,90)],"484a51","7d8088")
	label(-90,-82,"SUBARU",22,vinyl("a4a8af"),180)
	off_wheel()
	rim([[454,"0e0e11",10],[446,"494b52",12],[437,"44464d",13],[427,"36383e",13],[418,"27282d",12],[411,"101013",7]])

func instruments():
	ink = night if lit() else day
	poly([Vector2(0,626),Vector2(300,634),Vector2(900,634),Vector2(1600,626),Vector2(1600,900),Vector2(0,900)],vinyl("43464d"))
	shade()
	poly([Vector2(1050,650),Vector2(1200,634),Vector2(1600,632),Vector2(1600,664),Vector2(1050,672)],vinyl("565961"))
	poly([Vector2(1460,742),Vector2(1600,738),Vector2(1600,850),Vector2(1466,856)],vinyl("3b3d43"))
	vent(1476,682,124,48,4)
	vent(40,690,130,70,5)
	middle()
	var brow = outline([Vector2(214,900),Vector2(226,760),Vector2(276,676),Vector2(420,640),Vector2(640,630),Vector2(850,640),Vector2(980,676),Vector2(1030,760),Vector2(1040,900)])
	draw_colored_polygon(brow,vinyl("50535a"))
	draw_polyline(brow,vinyl("80838b"),2.4,true)
	draw_colored_polygon(outline([Vector2(262,900),Vector2(272,770),Vector2(318,700),Vector2(440,668),Vector2(640,660),Vector2(830,668),Vector2(940,700),Vector2(984,770),Vector2(994,900)]),Color("121316"))
	cluster()
	steering()
