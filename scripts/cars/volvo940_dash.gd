extends "res://scripts/cars/console.gd"

# The 940’s dash, from the player’s own photos. All black, one arched brow,
# five dials in a row, and a small turbo gauge set into the bottom of the tach.
# A little brown flower had settled in the corner of the cluster.
var petals = []

func setup(scene):
	super.setup(scene)
	needle = Color("ff4a4e")
	var rng = RandomNumberGenerator.new()
	rng.seed = 940
	for i in 15:
		var turn = rng.randf()*TAU
		var far = 20.*(1.-i/17.)
		petals.append({"at":Vector2(cos(turn)*far*1.5,sin(turn)*far*.62),"turn":turn+rng.randf_range(-.5,.5),"size":rng.randf_range(13.,20.)*(1.-i*.025),"tone":rng.randf()})
	tach_top = 7600.

func cluster():
	poly([Vector2(286,900),Vector2(294,748),Vector2(330,708),Vector2(430,684),Vector2(622,676),Vector2(820,684),Vector2(920,708),Vector2(956,748),Vector2(962,900)],"1d1e21")
	var c = Vector2(622,780)
	# Speedometer.
	draw_circle(c,97,Color("111214"),true,-1,true)
	var d = {"from":135.,"to":405.,"top":140.,"step":10.,"parts":2,"px":15,"inset":.2}
	dial(c,94.,d)
	metric(c,52.,d,220.,20.,9,Color("a9a59c"))
	odometer(c.x-37,c.y-22,294025,6,14)
	label(c.x-30,c.y+46,"mph",11,ink,60)
	hand(c,84.,at_value(d,minf(mph(),144.)),11.,needle,4.)
	# Clock.
	var k = Vector2(456,784)
	draw_circle(k,70,Color("111214"),true,-1,true)
	clock(k,67,14)
	# Tach, with the turbo gauge in its bottom half.
	var t = Vector2(788,784)
	draw_circle(t,70,Color("111214"),true,-1,true)
	var r = {"from":155.,"to":385.,"top":7000.,"step":1000.,"parts":2,"scale":1000.,"red":6000.,"px":14,"inset":.25}
	dial(t,67.,r)
	label(t.x-34,t.y-20,"×1000r/min",8,ink,68)
	hand(t,58.,at_value(r,minf(absf(car.rpm),7200.)),8.,needle,3.6)
	var low = t+Vector2(0,47)
	draw_arc(low,33,PI*1.16,PI*1.84,24,ink,1.8,true)
	draw_arc(low,33,PI*1.7,PI*1.84,8,needle,2.6,true)
	draw_arc(low,28,PI*1.16,PI*1.5,14,Color(ink,.5),1.2,true)
	label(low.x+22,low.y+6,"Turbo",8,ink,34)
	# Engine off, it hangs straight down. Idling, it swings into vacuum.
	var breath = .2+.12*car.unit.pedal+.62*car.unit.boost
	hand(low,30.,lerpf(PI*.5,PI*lerpf(1.16,1.84,breath),wake),4.,needle,3.)
	# Fuel and temperature, small, at each end.
	for side in [-1,1]:
		var g = Vector2(622+side*258,792)
		draw_circle(g,37,Color("111214"),true,-1,true)
		draw_arc(g,29,PI*1.15,PI*1.85,20,ink,1.8,true)
		draw_arc(g,29,PI*1.74 if side>0 else PI*1.15,PI*1.85 if side>0 else PI*1.25,8,needle,3.,true)
		label(g.x-20,g.y+24,"FUEL" if side<0 else "TEMP",8,ink,40)
		hand(g,28.,lerpf(PI*.85,PI*(1.5+.18 if side<0 else 1.47),wake),5.,needle,3.)
	telltales(674,706)
	selector(518,866,["P","R","N","D","2","1"],34,18)
	flower(Vector2(372,856))

# Dry petals, curled at the edges, and one that got away.
func flower(c):
	var tones = [Color("6b3d1d"),Color("8c5527"),Color("b0783c"),Color("c79355")]
	draw_circle(c+Vector2(2,12),25,Color(0,0,0,.35),true,-1,true)
	for p in petals: petal(c+p.at,p.turn,p.size,tones[int(p.tone*3.99)])
	petal(c+Vector2(76,14),.3,11.,tones[1])
	petal(c+Vector2(92,9),-.7,9.,tones[2])

func petal(at,turn,size,color):
	var along_it = Vector2.from_angle(turn)
	var wide = along_it.orthogonal()*.46
	var shape = [at-along_it*size*.5,at-along_it*size*.1+wide*size*.8,at+along_it*size*.55+wide*size*.55,at+along_it*size*.72,at+along_it*size*.5-wide*size*.7,at-along_it*size*.15-wide*size*.75]
	var tone = vinyl(color).lightened(.05)
	poly(shape,tone)
	draw_polyline(PackedVector2Array(shape+[shape[0]]),tone.darkened(.45),1.3,true)
	draw_line(shape[0],shape[3],tone.lightened(.2),1.2,true)

func middle():
	poly([Vector2(1086,668),Vector2(1466,664),Vector2(1480,784),Vector2(1086,790)],vinyl("2b2c30"))
	panel(1104,684,358,86,"0a0a0c",7)
	vent(1122,692,156,68,5)
	vent(1290,692,156,68,5)
	# Three round heater dials, then the radio.
	panel(1098,800,372,62,"131417",6)
	for i in 5:
		var d = Vector2.from_angle(deg_to_rad(-205.+46.*i))
		label(1156+d.x*33-8,832+d.y*30+4,str(i+1),9,lamp if wake>0. and game.heat==i+1 else ink,16)
	for i in 9:
		var a = deg_to_rad(-120.+17.*i)
		draw_arc(Vector2(1412,832),31,a,a+.2,5,Color("e0483c"),4.,true)
	knob(Vector2(1156,832),23,deg_to_rad(-205.+46.*maxi(0,game.heat-1)),"17181b")
	knob(Vector2(1284,832),23,deg_to_rad(-60.),"17181b")
	knob(Vector2(1412,832),23,deg_to_rad(-8.),"17181b")
	panel(1098,870,372,34,"0d0e10",4)
	panel(1120,876,96,20,"0a1410",2)
	if wake>0.: label(1120,892,"94.0",15,Color("e8a04a"),96)
	for i in 5: panel(1236+i*30,877,24,9,"2b2d32",2)
	knob(Vector2(1440,888),13,-1.2,"1c1d21")

func steering():
	on_wheel()
	# Thick spokes, each with a glossy horn button.
	for side in [-1,1]:
		poly([Vector2(190*side,-112),Vector2(428*side,-92),Vector2(440*side,40),Vector2(190*side,60)],vinyl("1d1e22"))
		poly([Vector2(246*side,-96),Vector2(352*side,-88),Vector2(366*side,20),Vector2(246*side,24)],vinyl("0c0c0f"))
		line(250*side,-94,350*side,-86,vinyl("5d5f67"),2)
		draw_arc(Vector2(304*side,-46),10,-1.,1.,12,vinyl("c9ccd0"),2.4,true)
	padded([Vector2(-236,90),Vector2(-228,-96),Vector2(-180,-136),Vector2(-70,-152),Vector2(70,-152),Vector2(180,-136),Vector2(228,-96),Vector2(236,90)],"2a2b2f","52545b")
	panel(-76,-98,152,80,vinyl("1e1f23"),8)
	label(-76,-46,"VOLVO",25,vinyl("6d7077"),152)
	off_wheel()
	rim([[458,"0a0a0c",10],[449,"26272b",13],[438,"33343a",15],[426,"25262a",15],[415,"17181b",13],[406,"09090b",8]])

func instruments():
	ink = night if lit() else day
	poly([Vector2(0,626),Vector2(300,634),Vector2(900,630),Vector2(1600,624),Vector2(1600,900),Vector2(0,900)],vinyl("303136"))
	shade()
	# The passenger's side, in two long soft steps.
	poly([Vector2(1090,640),Vector2(1600,632),Vector2(1600,670),Vector2(1086,672)],vinyl("3d3e44"))
	poly([Vector2(1488,740),Vector2(1600,734),Vector2(1600,900),Vector2(1496,900)],vinyl("3a3b40"))
	line(1484,736,1600,730,vinyl("5b5d64"),2)
	# Speaker and vent by the door.
	poly([Vector2(46,646),Vector2(196,640),Vector2(176,672),Vector2(20,680)],vinyl("1a1b1e"))
	vent(60,700,140,84,5)
	panel(40,812,200,90,"17181b",6)
	middle()
	# The arched brow.
	var brow = outline([Vector2(224,800),Vector2(246,706),Vector2(320,652),Vector2(460,624),Vector2(630,616),Vector2(800,622),Vector2(930,650),Vector2(1016,706),Vector2(1060,790)])
	var hood = PackedVector2Array(brow)
	hood.append(Vector2(1064,900))
	hood.append(Vector2(220,900))
	draw_colored_polygon(hood,vinyl("3a3b41"))
	draw_polyline(brow,vinyl("686a72"),2.4,true)
	var deep = outline([Vector2(262,820),Vector2(278,728),Vector2(340,680),Vector2(470,656),Vector2(630,648),Vector2(790,654),Vector2(910,678),Vector2(972,724),Vector2(996,810)])
	deep.append(Vector2(1000,900))
	deep.append(Vector2(258,900))
	draw_colored_polygon(deep,Color("0e0f11"))
	cluster()
	steering()
