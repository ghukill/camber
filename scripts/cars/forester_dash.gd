extends "res://scripts/cars/console.gd"

# The Forester’s dash. The green clock in its little hood, the phone arm, the
# compass in the mirror and the St. Christopher come from the player’s photos.
# Nobody took one of the gauges, so their faces are a guess. See
# docs/SIX_CARS.md.
const GREEN = Color("93e81c")
# Degrees Fahrenheit in each light.
const AIR = [47.,51.,38.]
var outside = 999.

func setup(scene):
	super.setup(scene)
	saint = true
	tach_top = 7600.

# The sensor is slow. It was 20 in the photo with frost on the glass.
func feel():
	var air = AIR[game.mood.look]-car.position.y*.0117-3.*game.weather.rain
	if game.road.terrain.sample(car.position).snow>.005: air = 20.
	if outside==999.: outside = air
	outside = lerpf(outside,air,1.-exp(-get_process_delta_time()*.12))

# A green window with dark figures, or a dark one with the key off.
func lcd(x,y,w,h,words,px,align=0):
	panel(x,y,w,h,GREEN if wake>0. else Color("27301c"),5)
	if wake>0.: glow(Vector2(x+w*.5,y+h*.5),w*.7,"9df02a",.05)
	label(x+4,y+h*.5+px*.36,words,px,Color("15240a") if wake>0. else Color("1b2214"),w-8)

func back_glass():
	# Auto-dimming mirror, with a compass letter in the corner.
	var way = car.basis.z
	var turn = fposmod(atan2(-way.x,way.z),TAU)
	if wake>0.: label(1418,104,["N","NE","E","SE","S","SW","W","NW"][int(round(turn/(TAU/8.)))%8],17,Color("49e6a0"),44)
	super.back_glass()

func cluster():
	var c = Vector2(622,780)
	poly([Vector2(300,900),Vector2(306,760),Vector2(350,708),Vector2(470,682),Vector2(622,674),Vector2(776,682),Vector2(894,708),Vector2(938,760),Vector2(944,900)],"0c0d0f")
	# Tach at left, the speedometer in the middle, fuel and heat at right.
	var t = Vector2(434,790)
	draw_arc(t,84,0,TAU,60,Color("3a3c42"),2.,true)
	var r = {"from":130.,"to":380.,"top":8000.,"step":1000.,"parts":2,"scale":1000.,"red":6500.,"px":18,"inset":.27,"light":"ff6a4a"}
	dial(t,80.,r)
	label(t.x-40,t.y+34,"x1000 rpm",9,ink,80)
	hand(t,70.,at_value(r,minf(absf(car.rpm),8100.)),10.)
	draw_circle(c,104,Color("08080a"),true,-1,true)
	draw_arc(c,104,0,TAU,70,Color("43464c"),2.4,true)
	var d = {"from":144.,"to":396.,"top":140.,"step":20.,"parts":4,"px":20,"inset":.25,"light":"ff6a4a"}
	dial(c,99.,d)
	metric(c,54.,d,220.,40.,10)
	label(c.x-30,c.y-22,"MPH",10,ink,60)
	hand(c,88.,at_value(d,minf(mph(),144.)),12.)
	var g = Vector2(810,790)
	draw_arc(g,84,0,TAU,60,Color("3a3c42"),2.,true)
	meter(g+Vector2(0,-4),62,PI*1.12,PI*1.88,.58*wake,5,0)
	label(g.x-66,g.y-2,"E",13,ink,20)
	label(g.x+46,g.y-2,"F",13,ink,20)
	draw_arc(g+Vector2(0,52),40,PI*1.2,PI*1.8,20,ink,1.4,true)
	hand(g+Vector2(0,52),34.,PI*lerpf(1.16,1.5,wake),5.,needle,3.)
	label(g.x-48,g.y+44,"C",11,ink,16)
	label(g.x+32,g.y+44,"H",11,ink,16)
	# Odometer and trip in one green window, and the outside air in another.
	var trip = "A  %.1f"%fposmod(161.2+game.metres()/1609.344,1000.)
	lcd(c.x-40,c.y+34,80,33,"",12)
	var dim = Color("15240a") if wake>0. else Color("1b2214")
	label(c.x-40,c.y+48,trip,12,dim,80)
	label(c.x-40,c.y+63,str(226935+int(game.metres()/1609.344)),13,dim,80)
	lcd(c.x-40,c.y+70,80,18,"OUT  %d°F"%roundi(outside),13)
	telltales(706,706)
	# AWD lives here full time.
	if wake>0.: label(470,712,"AWD",11,Color("8ce6ab"),60)

func middle():
	poly([Vector2(1060,660),Vector2(1420,656),Vector2(1436,700),Vector2(1436,900),Vector2(1056,900)],vinyl("26272b"))
	vent(1076,712,150,60,5)
	vent(1262,712,150,60,5)
	# A double-size radio, then three big heater knobs.
	panel(1072,786,350,54,"0d0e10",6)
	panel(1136,794,220,20,"171c12",3)
	if wake>0.: label(1136,810,"FM1   91.3",15,GREEN,220)
	for i in 6: panel(1136+i*37,820,31,13,"2a2c31",2)
	knob(Vector2(1102,812),16,-1.2,"1c1d21")
	knob(Vector2(1392,812),16,-1.9,"1c1d21")
	panel(1072,846,350,54,"17181b",5)
	heater_knobs(878,[1120,1247,1374],24)
	label(1086,858,"%d"%game.heat if game.heat else "OFF",10,lamp if game.heat and wake>0. else ink,22)

func top():
	# A lidded tray on top of the dash, with the clock in the front of it.
	var lid = outline([Vector2(1040,664),Vector2(1060,636),Vector2(1120,622),Vector2(1240,618),Vector2(1370,622),Vector2(1430,636),Vector2(1456,664)])
	lid.append(Vector2(1456,700))
	lid.append(Vector2(1040,700))
	draw_colored_polygon(lid,vinyl("2d2e33"))
	draw_polyline(outline([Vector2(1060,640),Vector2(1120,624),Vector2(1240,620),Vector2(1370,624),Vector2(1430,640)]),vinyl("54565d"),2.,true)
	var pod = outline([Vector2(1178,702),Vector2(1186,664),Vector2(1246,654),Vector2(1308,664),Vector2(1316,702)])
	draw_colored_polygon(pod,vinyl("1b1c1f"))
	lcd(1206,672,82,26,clock_words(),21)

func phone_arm():
	# An empty cradle on a bent arm. The phone is in your pocket.
	var pole = vinyl("1a1b1e")
	draw_set_transform(Vector2(1138,640),0.,Vector2(1.,.34))
	draw_circle(Vector2.ZERO,33,vinyl("101114"),true,-1,true)
	draw_arc(Vector2.ZERO,31,PI,TAU,30,vinyl("3c3e44"),3.,true)
	draw_set_transform(Vector2.ZERO)
	var bend = [Vector2(1138,638),Vector2(1142,610),Vector2(1126,597),Vector2(1108,612),Vector2(1100,646)]
	draw_polyline(outline(bend),pole,11.,true)
	draw_polyline(outline(bend.map(func(p): return p+Vector2(-2,-2))),vinyl("3c3e44"),2.,true)
	panel(1062,640,76,12,"0f1012",4)
	panel(1064,650,72,46,"0b0b0d",4)
	line(1068,694,1132,694,vinyl("3a3c42"),2)

func steering():
	on_wheel()
	for side in [-1,1]:
		poly([Vector2(150*side,-76),Vector2(426*side,-94),Vector2(436*side,26),Vector2(150*side,60)],vinyl("1f2024"))
		line(160*side,-76,424*side,-94,vinyl("4c4e55"),2)
	padded([Vector2(-178,90),Vector2(-188,-60),Vector2(-160,-122),Vector2(-60,-146),Vector2(60,-146),Vector2(160,-122),Vector2(188,-60),Vector2(178,90)],"2b2c31","565860")
	draw_set_transform_matrix(Transform2D(0.,Vector2(1.18,1.),0.,wheel)*Transform2D(-car.steer*12.,Vector2.ZERO)*Transform2D(0.,Vector2(1.,.6),0.,Vector2(0,-88)))
	draw_arc(Vector2.ZERO,38,0,TAU,40,vinyl("b6babf"),3.,true)
	for star in [[-16,2,9],[6,-10,4],[18,-4,4],[12,9,4],[24,10,4],[0,14,4]]:
		line(star[0]-star[2],star[1],star[0]+star[2],star[1],vinyl("c9cdd1"),2)
		line(star[0],star[1]-star[2],star[0],star[1]+star[2],vinyl("c9cdd1"),2)
	off_wheel()
	rim([[455,"0b0b0d",9],[447,"2a2b2f",12],[437,"383a40",13],[427,"292a2e",13],[418,"1a1b1e",12],[411,"0a0a0c",7]])

func instruments():
	ink = Color("ffb59e") if lit() else day
	needle = Color("ff3b2c")
	feel()
	poly([Vector2(0,624),Vector2(260,632),Vector2(900,634),Vector2(1600,628),Vector2(1600,900),Vector2(0,900)],vinyl("2c2d32"))
	shade()
	line(1456,706,1600,700,vinyl("4a4c53"),2)
	poly([Vector2(1470,716),Vector2(1600,710),Vector2(1600,830),Vector2(1476,836)],vinyl("27282c"))
	vent(40,690,130,74,5)
	middle()
	top()
	# One smooth arch over the gauges.
	var brow = outline([Vector2(226,900),Vector2(240,760),Vector2(300,674),Vector2(440,634),Vector2(622,622),Vector2(804,634),Vector2(944,674),Vector2(1008,760),Vector2(1024,900)])
	draw_colored_polygon(brow,vinyl("36373c"))
	draw_polyline(brow,vinyl("60626a"),2.4,true)
	draw_colored_polygon(outline([Vector2(268,900),Vector2(280,768),Vector2(334,696),Vector2(460,660),Vector2(622,650),Vector2(784,660),Vector2(910,696),Vector2(966,768),Vector2(980,900)]),Color("101113"))
	cluster()
	phone_arm()
	steering()
