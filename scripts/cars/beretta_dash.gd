extends "res://scripts/cabin.gd"

# The Beretta’s dash, gray on gray. One wide hood over a big speedometer with
# the gear strip under it. The base car had no tachometer. A fat rotary knob
# on each side works the lights and the wipers. There is no photo of the
# player’s own, so the layout is a guess. See docs/BERETTA.md.
const HOOD = [Vector2(104,900),Vector2(106,744),Vector2(134,674),Vector2(240,643),Vector2(520,630),Vector2(780,630),Vector2(1000,643),Vector2(1078,670),Vector2(1106,744),Vector2(1108,900)]
const NEEDLE = Color("ff7a2c")
var edge = PackedVector2Array()
var face = PackedVector2Array()
var ink = Color("e9ebe6")
# The sparkles in the sun band, and the few the mirror catches. Each has a
# place, a size, a color and the way it is tilted.
var flecks = []
var behind = []

func setup(scene):
	super.setup(scene)
	var curve = Curve2D.new()
	for i in HOOD.size():
		var way = (HOOD[mini(i+1,HOOD.size()-1)]-HOOD[maxi(i-1,0)])/6.
		curve.add_point(HOOD[i],-way,way)
	edge = curve.tessellate(4,3.)
	for p in edge: face.append(Vector2(p.x+26.*clampf((625.-p.x)/330.,-1.,1.),p.y+(24. if p.y<899. else 0.)))
	var rng = RandomNumberGenerator.new()
	rng.seed = 96
	for i in 620:
		# They thin out toward the bottom of the band.
		var down = pow(rng.randf(),1.5)
		flecks.append(fleck(rng,Vector2(rng.randf()*1600.,24.+150.*down),1.-.75*down))
	for i in 60: behind.append(fleck(rng,Vector2(rng.randf_range(1110.,1380.),rng.randf_range(104.,166.)),.5))

func fleck(rng,at,strength):
	return {"at":at,"size":rng.randf_range(.8,1.9),"hue":rng.randf(),"tilt":Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized(),"strength":strength}

# A tiny mirror only lights up when it points the right way, so they come and
# go as the road turns. They need some sky to shine.
func twinkle(list):
	var toward = -game.camera.global_basis.z*11.
	var sky = [.8,.2,1.][game.mood.look]
	for f in list:
		var swing = toward.dot(f.tilt)+f.hue*TAU
		var shine = f.strength*sky*(.1+.93*pow(.5+.5*sin(swing),9.))
		draw_circle(f.at,f.size,Color.from_hsv(fposmod(f.hue+.06*swing,1.),.62,1.,shine),true,-1,true)

func sun_band():
	# Blue-green at the top edge, clear by the time it reaches the road.
	for i in 24:
		var down = i/24.
		panel(0,24+i*6.5,1600,6.5,Color(.035,.1,.15,.5*pow(1.-down,1.3)))
	twinkle(flecks)

func back_glass(): twinkle(behind)

func reflected(): return absf(car.speed)*2.23694/120.

func hand(c,r,angle,cap):
	var d = Vector2.from_angle(angle)
	draw_line(c-d*cap*1.2,c+d*r,Color(NEEDLE,.16),10,true)
	draw_line(c-d*cap*1.2,c+d*r,NEEDLE,3.8,true)
	draw_circle(c,cap,Color("131316"),true,-1,true)
	draw_arc(c,cap-1.,PI,TAU,20,Color("45464c"),1.3,true)

func speedometer(c,r):
	if game.headlights: glow(c,r+10.,"9fe0c0",.05)
	for i in 61:
		var d = Vector2.from_angle(deg_to_rad(150.+240.*i/60.))
		var big = i%10==0
		draw_line(c+d*(r-(17. if big else (12. if i%5==0 else 8.))),c+d*r,ink,3. if big else 1.5,true)
		if big:
			var p = c+d*(r-36.)
			label(p.x-26,p.y+8,str(i*2),22,ink,52)
	for i in 10:
		var p = c+Vector2.from_angle(deg_to_rad(150.+240.*i*20./193.1))*(r-62.)
		label(p.x-15,p.y+4,str(i*20),10,Color("8fb7c9"),30)
	label(c.x-30,c.y-26,"MPH",12,ink,60)
	hand(c,r-9.,deg_to_rad(150.+240.*clampf(absf(car.speed)*2.23694/120.,0.,1.02)),15.)
	var odo = 131996+int(game.metres()/1609.344)
	panel(c.x-38,c.y+30,76,19,"040405",2)
	for i in 6: label(c.x-33+i*11.4,c.y+45,str(odo)[i],14,ink)

func side_gauge(c,at,low,high,caption,hot):
	draw_arc(c,62,PI*1.16,PI*1.84,30,ink,1.6,true)
	for i in 5:
		var d = Vector2.from_angle(lerpf(PI*1.16,PI*1.84,i/4.))
		draw_line(c+d*50.,c+d*62.,Color("ff4a34") if i==hot else ink,2.6,true)
	label(c.x-76,c.y+2,low,15,ink,30)
	label(c.x+46,c.y+2,high,15,ink,30)
	label(c.x-40,c.y+26,caption,12,ink,80)
	hand(c,52.,lerpf(PI*1.16,PI*1.84,at),8.)

func strip():
	# The gear strip. A lit square sits behind the letter you are in.
	var at = Vector2(490,852)
	panel(at.x,at.y,264,30,"040405",4)
	var lever = car.unit.box.lever(car)
	var letters = ["P","R","N","D","2","1"]
	# Third by hand is the same as D.
	if lever=="3": lever = "D"
	for i in 6:
		var on = letters[i]==lever
		if on:
			panel(at.x+6+i*42,at.y+3,42,24,Color("e8a04a") if wake>0. else Color("5a4426"),3)
		label(at.x+6+i*42,at.y+22,letters[i],20,Color("1a0f05") if on else Color("9a9d9b"),42)

func cluster():
	side_gauge(Vector2(354,800),.66*wake,"E","F","FUEL",0)
	side_gauge(Vector2(896,800),.46*wake,"C","H","TEMP",4)
	speedometer(Vector2(622,778),122.)
	strip()
	if car.rear_locked: label(770,714,"BRAKE",14,Color("ff5440"),76)
	warning(770,736)
	if game.headlights: label(404,718,"HIGH" if game.high_beam else "LIGHTS",13,Color("7fcaff" if game.high_beam else "8ce6ab"),76)

# The fat knobs on the ends of the hood.
func knob(c,turn,marks,on):
	draw_circle(c,41,Color("0c0d10"),true,-1,true)
	draw_circle(c,35,vinyl("3c3e44"),true,-1,true)
	draw_arc(c,34,PI*1.05,PI*1.9,40,vinyl("7c7f86"),1.8,true)
	for i in 24:
		var d = Vector2.from_angle(TAU*i/24.)
		draw_line(c+d*30,c+d*35,vinyl("222328"),2,true)
	var d = Vector2.from_angle(turn)
	draw_line(c-d*25,c+d*25,vinyl("54575e"),17,true)
	draw_line(c+d*10,c+d*24,Color("f2f2ee"),3,true)
	for i in marks.size():
		var p = c+Vector2.from_angle(deg_to_rad(-140.+50.*i))*51.
		draw_circle(p,2.4,Color("ffb55f") if i==on else Color("8a8d90"),true,-1,true)

func pods():
	var lit = 2 if game.headlights else 0
	knob(Vector2(202,728),deg_to_rad(-140.+50.*lit),[0,1,2],lit)
	knob(Vector2(1060,728),deg_to_rad(-140.),[0,1,2],0)

func stack():
	poly([Vector2(1120,672),Vector2(1478,668),Vector2(1492,690),Vector2(1492,900),Vector2(1116,900)],vinyl("36383d"))
	line(1120,673,1478,669,vinyl("73767d"),2)
	for x in [1134,1312]:
		vent(x,686,162,58,5)
		for i in 6: line(x+24+i*23,689,x+24+i*23,740,"1f2025",2)
	# A Delco radio with the clock in it.
	panel(1130,758,348,62,"0b0c0e",6)
	panel(1196,765,170,28,"06100f",3)
	var minutes = game.mood.CLOCK[game.mood.look]+int(game.elapsed/60)
	if wake>0.:
		glow(Vector2(1281,779),42,"58e0c0",.05)
		label(1196,786,"%d:%02d"%[1+(int(minutes/60)-1)%12,minutes%60],22,Color("7ceccb"),170)
	for x in [1160,1446]:
		draw_circle(Vector2(x,786),17,vinyl("2c2e33"),true,-1,true)
		draw_arc(Vector2(x,786),16,PI,TAU,24,vinyl("75787f"),1.5,true)
	for i in 6: panel(1196+i*28.5,799,25,13,"2b2d32",2)
	label(1372,784,"Delco",13,Color("b9bcc0"),52)
	# Heater: a fan slider with the setting lit, and a blue to red one.
	panel(1130,830,348,62,"0f1013",6)
	for i in 4:
		var on = i==game.heat and wake>0.
		panel(1142+i*34,838,30,20,"2b2d32",3)
		label(1142+i*34,853,["OFF","LO","·","HI"][i],11,lamp if on else ink,30)
	for i in 16: panel(1294+i*10.6,845,11,6,Color("2f6fd0").lerp(Color("d03a2c"),i/15.))
	panel(1410,840,8,16,"d5d7d9",2)
	for i in 6: panel(1142+i*55,866,50,18,"222429",3)

func rim():
	var turn = -car.steer*12.
	var stretch = Transform2D(0.,Vector2(1.18,1.),0.,wheel)
	draw_set_transform_matrix(stretch*Transform2D(turn,Vector2.ZERO))
	for side in [-1,1]:
		poly([Vector2(150*side,-70),Vector2(300*side,-44),Vector2(424*side,-60),Vector2(428*side,60),Vector2(150*side,70)],vinyl("3f4147"))
		draw_polyline(PackedVector2Array([Vector2(150*side,-70),Vector2(300*side,-44),Vector2(424*side,-60)]),vinyl("72757c"),2,true)
	# The air bag pad, square shouldered, with a bow tie pressed in.
	var pad = [Vector2(-206,70),Vector2(-210,-70),Vector2(-196,-116),Vector2(-164,-140),Vector2(164,-140),Vector2(196,-116),Vector2(210,-70),Vector2(206,70)]
	poly(pad,vinyl("4b4d53"))
	draw_polyline(PackedVector2Array(pad),vinyl("85888f"),2.4,true)
	poly(pad.map(func(p): return Vector2(p.x*.93,p.y*.92+2.)),vinyl("42444a"))
	var tie = [Vector2(-34,8),Vector2(-12,8),Vector2(-14,15),Vector2(14,15),Vector2(12,8),Vector2(36,8),Vector2(31,-8),Vector2(12,-8),Vector2(14,-15),Vector2(-14,-15),Vector2(-12,-8),Vector2(-38,-8)]
	tie = tie.map(func(p): return p+Vector2(0,-98))
	draw_polyline(PackedVector2Array(tie+[tie[0]]),vinyl("a9acb2"),2,true)
	draw_set_transform_matrix(stretch)
	for band in [[454,"0e0e11",10],[446,"505258",12],[437,"4a4c52",13],[427,"3b3d43",13],[418,"2a2b30",12],[411,"101013",7]]:
		draw_arc(Vector2.ZERO,band[0],PI,TAU,155,vinyl(band[1]),band[2],true)
	draw_arc(Vector2.ZERO,451,3.8,5.66,110,vinyl("8f9298"),1.5,true)
	draw_set_transform(Vector2.ZERO)

func instruments():
	ink = Color("cfeadb") if game.headlights else Color("e9ebe6")
	poly([Vector2(0,616),Vector2(330,626),Vector2(900,628),Vector2(1600,618),Vector2(1600,900),Vector2(0,900)],vinyl("3a3c42"))
	for i in 9: panel(0,640+i*24,1600,24,Color(.04,.04,.055,.045*(i+1)))
	# A soft roll runs along the top, and a lighter lower half on the right.
	poly([Vector2(1090,646),Vector2(1180,630),Vector2(1600,624),Vector2(1600,652),Vector2(1086,662)],vinyl("4d4f56"))
	poly([Vector2(1492,700),Vector2(1600,696),Vector2(1600,900),Vector2(1492,900)],vinyl("54565c"))
	line(1492,790,1600,786,"1b1c20",3)
	label(1496,742,"SRS",13,vinyl("8a8d93"),100)
	vent(4,694,84,64,5)
	stack()
	poly(edge,vinyl("4a4c53"))
	draw_polyline(edge,vinyl("7c7f87"),2.4,true)
	poly(face,"0d0e11")
	pods()
	cluster()
	rim()
