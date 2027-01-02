extends "res://scripts/cars/console.gd"

# The van’s dash. The player remembers gray and red, and a lever on the
# column. There is no photo, so the rest is a guess. See docs/SIX_CARS.md.
const GREY = "5d6167"
const RED = "7e1f2a"

func setup(scene):
	super.setup(scene)
	wheel = Vector2(656,1052)

func reflected(): return mph()/100.

# The mirror looks back past the bench and out through the two rear doors.
func back_glass():
	var dark_trim = Color("0d0e11")
	panel(1028,81,432,10,dark_trim)
	for x in [[1028,24],[1229,30],[1436,24]]: panel(x[0],81,x[1],104,dark_trim)
	# The top of the spare, in the left door.
	draw_arc(Vector2(1138,206),45,PI*1.12,PI*1.88,30,Color("08080a"),14,true)
	# An empty floor, and one bench seat bolted down in the middle of it.
	panel(1028,160,432,25,Color("17181b"))
	var seat = [Vector2(1068,185),Vector2(1070,160),Vector2(1078,153),Vector2(1410,153),Vector2(1418,160),Vector2(1420,185)]
	poly(seat,vinyl(RED).darkened(.25))
	draw_polyline(PackedVector2Array([Vector2(1070,160),Vector2(1078,153),Vector2(1410,153),Vector2(1418,160)]),vinyl("b0505c"),1.6,true)
	for x in [1156,1244,1332]: line(x,156,x,185,vinyl("4c121a"),1.4)

func cluster():
	panel(304,686,648,214,"14161a",10)
	panel(312,694,632,206,"b4b8bd",8)
	panel(316,698,624,202,"0e1013",7)
	var c = Vector2(494,792)
	var d = {"from":145.,"to":395.,"top":100.,"step":10.,"parts":2,"px":19,"inset":.24}
	draw_arc(c,97,0,TAU,70,Color("787c82"),2.,true)
	dial(c,92.,d)
	metric(c,50.,d,160.,20.,10)
	label(c.x-30,c.y-22,"MPH",11,ink,60)
	odometer(c.x-33,c.y+34,48217,5,15)
	hand(c,82.,at_value(d,minf(mph(),103.)),11.,Color("ff6a2c"))
	# Fuel, oil, heat and volts share the right half.
	var oil = (.3+.35*clampf(car.rpm/2500.,0.,1.))*wake
	for g in [[684,752,"FUEL","E","F",.55*wake,0],[842,752,"OIL","L","H",oil,0],[684,832,"TEMP","C","H",.44*wake,4],[842,832,"VOLTS","8","18",(.58 if car.unit.running else .36)*wake,0]]:
		var at = Vector2(g[0],g[1])
		meter(at,46,PI*1.14,PI*1.86,g[5],5,g[6])
		label(at.x-58,at.y+4,g[3],11,ink,20)
		label(at.x+38,at.y+4,g[4],11,ink,20)
		label(at.x-30,at.y+20,g[2],10,ink,60)
	telltales(726,800)

# The lever on the column. It moves with the gear you are in.
func column():
	var letters = ["P","R","N","D","2","1"]
	var now = car.unit.box.lever(car)
	if now not in letters: now = "D"
	# The quadrant sits on top of the column, behind the wheel.
	poly([Vector2(534,900),Vector2(546,866),Vector2(770,866),Vector2(782,900)],vinyl("3a3d43"))
	panel(556,869,204,22,"040405",3)
	for i in 6:
		var here = letters[i]==now
		label(560+i*33,887,letters[i],17,(Color("ffb45a") if wake>0. else Color("8a6a40")) if here else Color("85888c"),33)
		if here: line(570+i*33,891,584+i*33,891,"ff6a2c",3)
	var drop = letters.find(now)*7.
	var from = Vector2(792,896)
	var to = Vector2(986,764+drop)
	draw_line(from,to,Color("1a1b1e"),12.,true)
	draw_line(from,to,vinyl("c3c7cc"),8.,true)
	draw_line(from+Vector2(0,-2),to+Vector2(0,-2),vinyl("f0f2f4"),2.,true)
	draw_circle(to,15,vinyl("17181b"),true,-1,true)
	draw_arc(to,13,PI,TAU,20,vinyl("55585e"),2.,true)

func middle():
	# A flat steel dash, a radio with five buttons, three sliders, an ashtray.
	panel(1086,690,372,74,"15171a",6)
	panel(1092,696,360,62,"b4b8bd",5)
	panel(1095,699,354,56,"101215",4)
	panel(1148,704,248,22,"171a12",3)
	for i in 8: label(1152+i*31,720,["54","60","70","80","100","120","140","160"][i],11,Color("e7c96a") if wake>0. else Color("7a7468"),28)
	line(1288,705,1288,725,"ff5a30",2.4)
	for i in 5: panel(1152+i*49,732,42,17,"c9ccd0",3)
	knob(Vector2(1122,727),16,-2.3,"b9bcc1","1b1c1f")
	knob(Vector2(1422,727),16,-1.3,"b9bcc1","1b1c1f")
	panel(1086,778,372,66,"15171a",6)
	for i in 3:
		var y = 791+i*18
		label(1094,y+5,["AIR","TEMP","FAN"][i],10,ink,44)
		panel(1146,y-2,230,5,"050506",2)
		if i==1: for j in 10: panel(1146+j*23,y-2,23,5,Color("2f6fd0").lerp(Color("d03a2c"),j/9.))
		panel([1290,1338,1146+game.heat*72][i],y-9,11,18,"d5d7d9",2)
	for i in 4: label(1142+i*72,841,["OFF","1","2","3"][i],10,lamp if wake>0. and game.heat==i else ink,30)
	panel(1196,856,152,44,"2a2c31",5)
	panel(1250,864,44,6,"8d9096",3)

func steering():
	on_wheel()
	for side in [-1,1]:
		poly([Vector2(120*side,-64),Vector2(424*side,-40),Vector2(430*side,12),Vector2(120*side,30)],vinyl("2b2d32"))
		line(124*side,-64,422*side,-40,vinyl("72757c"),2)
		line(150*side,-24,410*side,-14,vinyl("9a9da3"),3)
	padded([Vector2(-150,80),Vector2(-156,-76),Vector2(-130,-112),Vector2(130,-112),Vector2(156,-76),Vector2(150,80)],"33363b","6a6d74")
	# The bow tie, in chrome.
	poly([Vector2(-40,-64),Vector2(-14,-64),Vector2(-16,-54),Vector2(18,-54),Vector2(15,-64),Vector2(42,-64),Vector2(36,-82),Vector2(14,-82),Vector2(17,-92),Vector2(-18,-92),Vector2(-15,-82),Vector2(-44,-82)],vinyl("c9a44a"))
	off_wheel()
	# A big thin rim.
	rim([[466,"0c0c0e",8],[460,"3a3c42",8],[453,"44474d",8],[446,"2e3035",8],[440,"0e0e11",6]])

func instruments():
	ink = night if lit() else day
	poly([Vector2(0,634),Vector2(400,640),Vector2(1000,640),Vector2(1600,634),Vector2(1600,900),Vector2(0,900)],vinyl(GREY))
	shade(660)
	# A padded lip along the whole width, and red below it.
	poly([Vector2(0,626),Vector2(400,634),Vector2(1000,634),Vector2(1600,626),Vector2(1600,660),Vector2(0,664)],vinyl("43464c"))
	line(0,627,1600,627,vinyl("7c8087"),2)
	panel(0,664,1600,4,"17181b")
	poly([Vector2(0,800),Vector2(270,806),Vector2(270,900),Vector2(0,900)],vinyl(RED))
	poly([Vector2(1484,800),Vector2(1600,798),Vector2(1600,900),Vector2(1484,900)],vinyl(RED))
	line(0,800,270,806,vinyl("b0505c"),2)
	line(1484,800,1600,798,vinyl("b0505c"),2)
	panel(40,690,150,80,"1b1d21",6)
	knob(Vector2(82,730),22,deg_to_rad(-40. if game.headlights else -130.),"b9bcc1","1b1c1f")
	label(46,764,"LIGHTS",10,ink,72)
	knob(Vector2(150,730),16,-1.8,"b9bcc1","1b1c1f")
	label(124,764,"WIPE",10,ink,52)
	panel(1506,690,80,80,"4c5056",5)
	draw_circle(Vector2(1546,706),7,vinyl("c9ccd0"),true,-1,true)
	# The brow over the gauges.
	var brow = outline([Vector2(270,900),Vector2(272,700),Vector2(296,664),Vector2(420,650),Vector2(640,646),Vector2(850,650),Vector2(964,664),Vector2(988,700),Vector2(992,900)])
	draw_colored_polygon(brow,vinyl("484b51"))
	draw_polyline(brow,vinyl("83868d"),2.4,true)
	cluster()
	middle()
	column()
	steering()
