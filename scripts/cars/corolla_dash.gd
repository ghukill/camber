extends "res://scripts/cabin.gd"

# The Corolla’s dash. Charcoal vinyl, one long brow that runs over the gauges
# and down around the radio, and a stitched gray cover on the wheel.
const BROW = [Vector2(120,900),Vector2(130,790),Vector2(178,696),Vector2(300,645),Vector2(480,630),Vector2(760,625),Vector2(1060,630),Vector2(1240,645),Vector2(1370,675),Vector2(1445,730),Vector2(1472,810),Vector2(1476,900)]
# How much of the sky reaches the vinyl in each light.
const SHADE = [Color(.76,.72,.82),Color(.62,.57,.69),Color(1.,.97,.98)]
var edge = PackedVector2Array()
var ink = Color("e8e4da")
var stitches = PackedVector2Array()
var pores = PackedVector2Array()

func setup(scene):
	super.setup(scene)
	var curve = Curve2D.new()
	for i in BROW.size():
		var way = (BROW[mini(i+1,BROW.size()-1)]-BROW[maxi(i-1,0)])/6.
		curve.add_point(BROW[i],-way,way)
	edge = curve.tessellate(4,3.)
	# The cover is perforated, with darker grained leather at each side. One
	# seam sits at each change and a row of thread follows the inner edge.
	for i in 150:
		var a = TAU*i/150.
		stitches.append(Vector2.from_angle(a)*411.)
		stitches.append(Vector2.from_angle(a+.021)*415.)
	for i in 264:
		var a = TAU*i/264.
		if absf(sin(a))<.62: continue
		for j in 3:
			var p = Vector2.from_angle(a+(j%2)*.012)*(425.+j*9.)
			pores.append(p)
			pores.append(p+Vector2(2.4,0))

func vinyl(col):
	return Color(col)*SHADE[game.mood.look]

# Shift the brow toward a point inside it, for the lip and the face below.
func brow(inset):
	var points = PackedVector2Array()
	for p in edge: points.append(Vector2(p.x+inset*clampf((760.-p.x)/500.,-1.,1.),p.y+(inset if p.y<899. else 0.)))
	return points

func meter(c,r,value,limit,step,minor,caption):
	draw_circle(c,r+7.,Color("0a0a0c"),true,-1,true)
	if game.headlights: glow(c,r+4.,"ff9a48",.075)
	draw_arc(c,r,deg_to_rad(143),deg_to_rad(397),70,Color(ink,.55),1.4,true)
	var count = roundi(limit/minor)
	for i in count+1:
		var d = Vector2.from_angle(deg_to_rad(143.+254.*i/count))
		var big = absf(fposmod(i*minor+.001,step))<.01
		draw_line(c+d*(r-(11. if big else 6.)),c+d*r,ink,2.3 if big else 1.1,true)
		if big:
			var p = c+d*(r-24.)
			label(p.x-20,p.y+6,str(roundi(i*minor)),16,ink,40)
	label(c.x-50,c.y+r*.62,caption,11,ink,100)
	pointer(c,r-5.,deg_to_rad(143.+254.*clampf(value/limit,0.,1.02)),12.)

func pointer(c,r,angle,cap):
	var d = Vector2.from_angle(angle)
	draw_line(c,c+d*r,Color(1.,.8,.55,.15),8,true)
	draw_line(c,c+d*r,Color("fff6e6"),3,true)
	draw_circle(c,cap,Color("1a1a1d"),true,-1,true)
	draw_arc(c,cap-1.,PI,TAU,20,Color("4a4a50"),1.3,true)

# Temperature on the far left, fuel on the far right.
func small(c,side,at,top,bottom):
	draw_circle(c,46,Color("0a0a0c"),true,-1,true)
	var a = deg_to_rad(-48. if side>0 else 228.)
	var b = deg_to_rad(48. if side>0 else 132.)
	draw_arc(c,38,minf(a,b),maxf(a,b),24,Color(ink,.7),1.3,true)
	for i in 5:
		var d = Vector2.from_angle(lerpf(a,b,i/4.))
		draw_line(c+d*31.,c+d*38.,Color("ff5a3c") if side>0 and i==0 else ink,2,true)
	label(c.x+side*18.-10,c.y-32,top,12,ink,20)
	label(c.x+side*18.-10,c.y+43,bottom,12,ink,20)
	pointer(c,32.,lerpf(b,a,at),7.)

func vent(x,y,w,h,rows):
	panel(x-3,y-3,w+6,h+6,"3d3e44",5)
	panel(x,y,w,h,"060608",4)
	for i in rows:
		var v = y+h*(i+.5)/rows
		line(x+4,v,x+w-4,v,"34353a",3)
		line(x+4,v-1.5,x+w-4,v-1.5,"5a5b61",1)

func cluster():
	small(Vector2(322,792),1.,.52*wake,"H","C")
	meter(Vector2(474,771),101.,absf(car.rpm)/1000.,8.,1.,.2,"x1000 r/min")
	meter(Vector2(738,771),101.,abs(car.speed)*2.23694,120.,20.,5.,"MPH")
	small(Vector2(936,800),-1.,.72*wake,"F","E")
	var odo = 148832+int(game.metres()/1609.344)
	panel(704,797,68,17,"030304",2)
	for i in 6: label(707+i*11,811,str(odo)[i],13,ink)
	# The bar wakes on a light foot and goes out when you lean on it.
	warning(566,840)
	var thrifty = car.unit.running and car.speed>4. and car.gear>0 and car.throttle<.6
	panel(860,696,84,42,"26262a",3)
	label(860,713,"ECONOMY",11,ink if thrifty else Color("77746e"),84)
	panel(870,721,64,7,"0a0a0b",2)
	if thrifty: panel(872,722,60.*(1.-car.throttle/.6),5,"ffa63d",2)
	var gear = "N" if car.gear==0 else ("R" if car.gear<0 else str(car.gear))
	label(580,772,gear,30,ink,52)
	label(580,791,"AUTO" if car.automatic else "MAN",12,honey,52)
	if game.headlights: label(580,728,"HIGH" if game.high_beam else "LOW",13,Color("7fcaff" if game.high_beam else "8ce6ab"),52)
	if car.rear_locked: label(571,814,"BRAKE",14,Color("ff5440"),70)

func radio():
	# A slanted window for the clock, then somebody’s later cassette deck.
	poly([Vector2(1118,655),Vector2(1224,657),Vector2(1304,671),Vector2(1356,690),Vector2(1118,690)],"070707")
	var minutes = game.mood.CLOCK[game.mood.look]+int(game.elapsed/60)
	glow(Vector2(1174,674),34,"ff9a48",.05)
	label(1126,682,"%d:%02d"%[1+(int(minutes/60)-1)%12,minutes%60],23,Color("ffc27c"),86)
	panel(1114,697,270,64,"0b0b0d",4)
	panel(1117,700,264,58,"64676b",4)
	line(1120,701,1378,701,"a2a5a8",1)
	draw_circle(Vector2(1146,734),19,Color("1b1c1f"),true,-1,true)
	draw_arc(Vector2(1146,734),14,0,TAU,30,Color("6f7276"),2,true)
	draw_circle(Vector2(1146,734),5,Color("888b8f"),true,-1,true)
	panel(1125,705,18,6,"25262a",3)
	panel(1190,704,102,15,"060607",2)
	line(1194,711,1288,711,"2b2c30",1)
	for x in [1172,1296]: panel(x,704,14,14,"4a4d51",3)
	panel(1186,725,98,29,"17181a",3)
	panel(1190,728,90,23,"3b4031" if not car.unit.running else ("a9b083" if not game.headlights else "97a765"),2)
	if game.headlights and car.unit.running: glow(Vector2(1235,739),52,"c6dc7e",.06)
	for i in 3: panel(1318+i*20,705,17,9,"25262a",4)
	for i in 6: panel(1296+(i%3)*27,725+int(i/3.)*15,22,11,"1a1b1e",2)
	panel(1390,725,30,30,"09090a",4)
	panel(1394,729,22,22,"6b211f",3)
	poly([Vector2(1405,734),Vector2(1411,745),Vector2(1399,745)],"a8453d")

func heater():
	vent(1120,778,124,46,5)
	vent(1272,778,124,46,5)
	panel(1251,778,14,46,"0c0c0e",3)
	for i in 7: line(1253,783+i*6,1263,783+i*6,"4c4d53",2)
	# Two rows of sliders. The lower left one is the blower, clear of the rim.
	panel(1108,836,300,28,"0c0c0e",4)
	panel(1108,867,300,40,"0c0c0e",4)
	for x in [1150,1282]: panel(x,843,96 if x==1150 else 114,5,"000000",2)
	for i in 5: draw_arc(Vector2(1290+i*22,858),3.5,PI,TAU,8,Color("aaa79e"),1.2,true)
	panel(1226,838,9,17,"b9bbbe",2)
	panel(1356,838,9,17,"b9bbbe",2)
	label(1170,882,"FAN",12,ink)
	panel(1200,873,82,5,"000000",2)
	for i in 4: label(1194+i*24,895,str(i),12,lamp if i==game.heat else ink,20)
	panel(1200+game.heat*24,868,9,17,"d5d7d9",2)
	for i in 10: panel(1302+i*9.6,884,8.6,6,Color("2f6fd0").lerp(Color("d03a2c"),i/9.))
	panel(1302,873,96,5,"000000",2)
	panel(1370,868,9,17,"b9bbbe",2)

func cover():
	var turn = -car.steer*12.
	var stretch = Transform2D(0.,Vector2(1.18,1.),0.,wheel)
	# The pad and spokes, gray around a darker middle.
	draw_set_transform_matrix(stretch*Transform2D(turn,Vector2.ZERO))
	poly([Vector2(-412,-70),Vector2(-300,-62),Vector2(-190,-118),Vector2(-108,-184),Vector2(-60,-198),Vector2(60,-198),Vector2(108,-184),Vector2(190,-118),Vector2(300,-62),Vector2(412,-70),Vector2(412,40),Vector2(-412,40)],vinyl("505157"))
	draw_polyline(PackedVector2Array([Vector2(-412,-70),Vector2(-300,-62),Vector2(-190,-118),Vector2(-108,-184),Vector2(-60,-198),Vector2(60,-198),Vector2(108,-184),Vector2(190,-118),Vector2(300,-62),Vector2(412,-70)]),vinyl("85868b"),2,true)
	poly([Vector2(-215,30),Vector2(-160,-70),Vector2(-82,-166),Vector2(-52,-178),Vector2(52,-178),Vector2(82,-166),Vector2(160,-70),Vector2(215,30)],vinyl("232429"))
	draw_polyline(PackedVector2Array([Vector2(-215,30),Vector2(-160,-70),Vector2(-82,-166),Vector2(-52,-178),Vector2(52,-178),Vector2(82,-166),Vector2(160,-70),Vector2(215,30)]),Color("0b0b0d"),2.4,true)
	panel(-55,-170,110,24,"8d8f94",7)
	panel(-53,-168,106,20,"121316",6)
	label(-53,-152,"COROLLA",16,Color("dcdcda"),106)
	# The rim itself stays lit from above. Only the leather turns.
	draw_set_transform_matrix(stretch)
	for band in [[455,"0a0a0c",10],[447,"5f6065",12],[437,"57585d",13],[427,"47484d",13],[417,"333439",12],[409,"101013",8]]:
		draw_arc(Vector2.ZERO,band[0],PI,TAU,155,vinyl(band[1]),band[2],true)
	draw_set_transform_matrix(stretch*Transform2D(turn,Vector2.ZERO))
	for side in [0.,PI]:
		draw_arc(Vector2.ZERO,431,side-.67,side+.67,50,Color("17181c96"),44,true)
		for edge in [-.67,.67]:
			var d = Vector2.from_angle(side+edge)
			draw_line(d*408.,d*454.,Color("0d0d0f"),3,true)
			draw_line(d.rotated(.006)*410.,d.rotated(.006)*452.,vinyl("84858a"),1.2,true)
	draw_multiline(pores,Color("1d1e2299"),2.4)
	draw_multiline(stitches,vinyl("b4b4b0c0"),1.7)
	draw_set_transform_matrix(stretch)
	draw_arc(Vector2.ZERO,452,3.8,5.66,110,vinyl("a2a3a8"),1.5,true)
	draw_set_transform(Vector2.ZERO)

func instruments():
	ink = Color("f3dcb8") if game.headlights else Color("e8e4da")
	# The padded top falls toward the passenger, with defroster slots along it.
	poly([Vector2(0,616),Vector2(341,628),Vector2(895,630),Vector2(1600,624),Vector2(1600,900),Vector2(0,900)],vinyl("33343a"))
	for i in 9: panel(0,640+i*24,1600,24,Color(.05,.05,.065,.045*(i+1)))
	for i in 7: panel(1180+i*58,634-i*.4,48,4,"101013",2)
	poly([Vector2(1488,846),Vector2(1600,838),Vector2(1600,900),Vector2(1488,900)],"1b1c20")
	line(1488,846,1600,838,"08080a",3)
	line(1488,849,1600,841,"4a4b51",1)
	vent(1520,694,120,82,6)
	vent(-40,712,132,72,6)
	# One brow over everything the driver reaches for.
	poly(edge,vinyl("3f4046"))
	draw_polyline(edge,vinyl("6d6e74"),2.2,true)
	poly(brow(11.),"17181b")
	poly(brow(17.),"0f0f12")
	line(1074,650,1074,768,"2f3035",2)
	# The ledge under the radio, and the vinyl around the vents.
	poly([Vector2(1076,768),Vector2(1440,768),Vector2(1456,820),Vector2(1459,900),Vector2(1076,900)],vinyl("2a2b30"))
	line(1076,768,1440,768,"5b5c63",2)
	cluster()
	radio()
	heater()
	cover()
