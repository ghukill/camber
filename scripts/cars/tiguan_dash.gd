extends "res://scripts/cars/console.gd"

# The Tiguan’s dash: black, with a screen where the gauges used to be and
# another in the middle. The player has no photo of it, so the layout follows
# others of its year. See docs/SIX_CARS.md.
const SHEET = "0a0d12"
const BLUE = Color("6fb6ff")
var air = 999.

func setup(scene):
	super.setup(scene)
	tach_top = 7600.

func screen_dial(c,r,d,value,words,small):
	# A ring that fills as the needle goes round.
	var from = deg_to_rad(d.from)
	var at = at_value(d,clampf(value,0.,d.top))
	draw_arc(c,r,from,deg_to_rad(d.to),90,Color("2a3340"),3.,true)
	draw_arc(c,r-9,from,at,90,Color(BLUE,.28),16.,true)
	if d.has("red"): draw_arc(c,r,at_value(d,d.red),deg_to_rad(d.to),20,Color("ff4438"),4.,true)
	var count = int(d.top/d.step)
	for i in count*2+1:
		var v = d.step*i*.5
		var way = Vector2.from_angle(at_value(d,v))
		var big = i%2==0
		draw_line(c+way*(r-(16. if big else 9.)),c+way*(r-2.),Color("e9eef4") if big else Color("7f8a97"),2.4 if big else 1.4,true)
		if big:
			var p = c+way*(r-32.)
			label(p.x-20,p.y+6,str(int(v/d.get("scale",1.))),16,Color("e9eef4"),40)
	var way = Vector2.from_angle(at)
	draw_line(c+way*(r*.5),c+way*(r-4.),Color("ff5a4c"),4.,true)
	draw_circle(c,r*.47,Color("10151d"),true,-1,true)
	draw_arc(c,r*.47,0,TAU,50,Color("33405020"),1.4,true)
	label(c.x-50,c.y+10,words,34,Color.WHITE,100)
	label(c.x-50,c.y+28,small,11,Color("9fb0c2"),100)

func cluster():
	panel(300,684,650,216,"040506",12)
	if wake<.02: return
	# It wakes all at once, and the needles sweep up.
	var glow_up = smoothstep(0.,.5,wake)
	panel(306,690,638,210,Color(Color(SHEET),glow_up),9)
	if glow_up<.9: return
	var gear = ""
	if car.unit.box:
		gear = car.unit.box.lever(car)
		if gear=="D": gear = "D%d"%maxi(1,car.gear)
	screen_dial(Vector2(424,790),96,{"from":140.,"to":400.,"top":8000.,"step":1000.,"scale":1000.,"red":6250.},absf(car.rpm),gear,"x1000 rpm")
	screen_dial(Vector2(826,790),96,{"from":140.,"to":400.,"top":160.,"step":20.},mph(),str(roundi(mph())),"mph")
	# The middle: a trip page with the road ahead as a ribbon.
	var x = 540
	label(x,718,clock_words(),18,Color("e9eef4"),80)
	label(x+84,718,"%d°F"%roundi(air),18,Color("e9eef4"),80)
	line(x,728,x+170,728,"2a3340",1.4)
	label(x,750,"Trip",13,Color("9fb0c2"))
	label(x+60,750,"%.1f mi"%(game.metres()/1609.344),15,Color.WHITE,110)
	label(x,774,"Boost",13,Color("9fb0c2"))
	panel(x+62,765,104,8,"1d2733",4)
	panel(x+62,765,104*clampf(car.unit.boost,.02,1.),8,BLUE,4)
	label(x,798,"Drive",13,Color("9fb0c2"))
	label(x+60,798,"4MOTION",14,Color.WHITE,110)
	label(x,824,str(21480+int(game.metres()/1609.344))+" mi",13,Color("9fb0c2"),170)
	# Fuel as a row of small lights.
	for i in 8: panel(x+18+i*17,833,13,6,Color("e9eef4") if i<5 else Color("2a3340"),2)
	telltales(588,874)

func feel():
	var now = [47.,51.,38.][game.mood.look]-car.position.y*.0117-3.*game.weather.rain
	if game.road.terrain.sample(car.position).snow>.005: now = 20.
	if air==999.: air = now
	air = lerpf(air,now,1.-exp(-get_process_delta_time()*.12))

func middle():
	# An eight-inch screen over two vents and a strip you touch.
	panel(1090,672,372,128,"050608",10)
	if wake>.2:
		panel(1098,680,356,112,Color(SHEET),6)
		label(1110,704,clock_words(),16,Color("9fb0c2"))
		label(1330,704,"88.5 FM",16,Color("9fb0c2"),110)
		label(1098,746,"Radio",26,Color.WHITE,356)
		for i in 6: panel(1118+i*54,762,46,20,"1a222d",5)
		panel(1118,779,46,3,BLUE,1)
	vent(1100,812,166,34,3)
	vent(1286,812,166,34,3)
	panel(1100,858,352,30,"0b0c0e",6)
	for i in 4: panel(1206+i*36,866,28,13,BLUE if wake>0. and i<game.heat else Color("22262c"),3)
	label(1106,879,"70°",15,Color("e9eef4") if wake>0. else Color("4a4d52"),60)
	label(1386,879,"70°",15,Color("e9eef4") if wake>0. else Color("4a4d52"),60)

func steering():
	on_wheel()
	for side in [-1,1]:
		poly([Vector2(140*side,-70),Vector2(424*side,-84),Vector2(432*side,24),Vector2(140*side,56)],vinyl("1a1b1f"))
		panel(minf(190*side,330*side),-58,140,66,vinyl("0c0c0f"),12)
		line(150*side,-70,420*side,-84,vinyl("c3c7cb"),3)
		for i in 3: panel(minf(214*side,306*side)+i*34,-36,24,20,vinyl("2c2f35"),4)
	padded([Vector2(-148,90),Vector2(-156,-64),Vector2(-116,-120),Vector2(116,-120),Vector2(156,-64),Vector2(148,90)],"222327","4c4e55")
	# A ring with the V and the W in it.
	var c = Vector2(0,-64)
	draw_arc(c,35,0,TAU,40,vinyl("d5d8db"),3.,true)
	for run in [[[-10,-27],[0,-5],[10,-27]],[[-26,-15],[-12,25],[0,0],[12,25],[26,-15]]]:
		var path = PackedVector2Array()
		for p in run: path.append(c+Vector2(p[0],p[1]))
		draw_polyline(path,vinyl("d5d8db"),3.4,true)
	off_wheel()
	rim([[456,"08080a",9],[448,"222327",13],[437,"2d2e33",14],[426,"1f2024",14],[415,"141518",12],[408,"08080a",6]])

func instruments():
	feel()
	poly([Vector2(0,626),Vector2(300,634),Vector2(900,632),Vector2(1600,624),Vector2(1600,900),Vector2(0,900)],vinyl("27292d"))
	shade()
	# Gloss and a thin silver line run across to the far door.
	poly([Vector2(1470,706),Vector2(1600,700),Vector2(1600,752),Vector2(1470,758)],vinyl("0f1013"))
	line(1470,760,1600,754,vinyl("b9bdc2"),3)
	if lit(): line(1470,764,1600,758,Color(.75,.87,1.,.5),2)
	label(1500,738,"R-Line",14,vinyl("8d9298"),90)
	vent(40,694,140,74,4)
	line(36,780,210,786,vinyl("b9bdc2"),3)
	middle()
	var brow = outline([Vector2(240,900),Vector2(252,740),Vector2(290,666),Vector2(420,640),Vector2(624,634),Vector2(830,640),Vector2(960,666),Vector2(1000,740),Vector2(1012,900)])
	draw_colored_polygon(brow,vinyl("2e3034"))
	draw_polyline(brow,vinyl("565960"),2.4,true)
	cluster()
	steering()
