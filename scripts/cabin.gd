extends Control

var game
var car
var lamp = Color("ffb55f")
var honey = Color("ff923c")
var dark = Color("09080d")
var font = ThemeDB.fallback_font
var droplets = []
var droplet: ImageTexture
var wheel = Vector2(656,1040)

func setup(scene):
	game = scene
	car = scene.car
	# One small reusable sprite lets the renderer batch all drops on the glass.
	var sprite = Image.create(32,32,false,Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var uv = (Vector2(x,y)-Vector2(15.5,15.5))/13.
			var r = uv.length()
			var col = Color("10142644")
			if r>1.09: continue
			if uv.distance_to(Vector2(-.32,-.32))<.27: col = Color("ffffff77")
			if r>.71 and uv.y>.36: col = Color("ccd9ff77")
			sprite.set_pixel(x,y,col)
	sprite.generate_mipmaps()
	droplet = ImageTexture.create_from_image(sprite)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var rng = RandomNumberGenerator.new()
	rng.seed = 88
	for i in 460:
		var p = Vector2(rng.randf()*1600,rng.randf()*633)
		if p.distance_to(Vector2(800,449))<532 and p.y<595 and rng.randf()>.065: continue
		droplets.append(Vector3(p.x,p.y,rng.randf_range(.7,3.2)))

func panel(x,y,w,h,color,r=0):
	if r==0:
		draw_rect(Rect2(x,y,w,h),Color(color))
		return
	var style = StyleBoxFlat.new()
	style.bg_color = Color(color)
	style.set_corner_radius_all(r)
	style.anti_aliasing = true
	draw_style_box(style,Rect2(x,y,w,h))

func label(x,y,words,px=17,color=Color("ffb55f"),width=0):
	draw_string(font,Vector2(x,y),str(words),HORIZONTAL_ALIGNMENT_CENTER if width else HORIZONTAL_ALIGNMENT_LEFT,width if width else -1,px,color)

func poly(points,color):
	draw_colored_polygon(PackedVector2Array(points),Color(color))

func line(x,y,u,v,color,w=1):
	draw_line(Vector2(x,y),Vector2(u,v),Color(color),w,true)

func glow(p,r,color,power):
	for j in range(1,10):
		draw_circle(p,r*j*.11,Color(Color(color),power*(10-j)/45.))

func dial(c,limit,value,caption,divisions,step):
	for ring in [[128,"302831"],[125,"08090d"],[118,"191418"],[115,"0d0c10"]]:
		draw_circle(c,ring[0],Color(ring[1]),true,-1,true)
	glow(c,130,honey,.076)
	for i in range(divisions*5+1):
		var a = deg_to_rad(143+i*254.0/(divisions*5))
		var d = Vector2.from_angle(a)
		var big = i%5==0
		var col = Color("ff4e2b") if limit==8 and i>=33 else lamp
		draw_line(c+d*(95 if big else 103),c+d*110,col,2.65 if big else 1.3,true)
		if big:
			var p = c+d*81
			label(p.x-22,p.y+7,str(int(i/5.0*step)),20,col,44)
	label(c.x-63,c.y-33,caption,13,honey,126)
	if limit>8:
		panel(c.x-46,c.y+29,92,22,"050508",3)
		var odo = 1488320+int(game.metres()/160.9344)
		for i in 7:
			label(c.x-41+i*12,c.y+46,str(odo)[i],16,lamp if i<6 else honey)
	var needle = Vector2.from_angle(deg_to_rad(143+254*clampf(value/limit,0,1)))
	draw_line(c-needle*20,c+needle*98,Color("ff401929"),10,true)
	draw_line(c-needle*20,c+needle*98,Color("ff6433"),4,true)
	draw_line(c,c+needle*98,Color("ffe4b7"),1,true)
	draw_circle(c,15,Color("08070c"),true,-1,true)
	draw_arc(c,14,PI,TAU,30,Color("50373a"),2,true)

func windshield():
	for drop in droplets:
		var p = Vector2(drop.x,drop.y)
		var extent = Vector2.ONE*drop.z*1.24
		draw_texture_rect(droplet,Rect2(p-extent,extent*2.),false)
	if game.glance:
		panel(-8,694,1616,216,"1c1720")
		panel(-8,682,1616,20,"38313b",6)
		panel(-8,655,1616,32,"110f14")
		panel(843,748,328,115,"0e0c11",12)
		panel(859,764,281,44,"3f3741",6)
		panel(859,764,281,7,"807278",3)
		panel(0,0,1600,40,"100f16")
		var x = 15 if game.glance>0 else 1425
		poly([Vector2(x-100,0),Vector2(x+50,0),Vector2(x+173,655),Vector2(x,655)],"191820")
		return
	# The reflected tach needle follows revs. The oncoming light slides over
	# the old wiper scratches as the two cars approach one another.
	var reflection = Vector2(482,556)
	var amber = Color(1.,.56,.21,[.044,.074,.014][game.mood.look])
	draw_arc(reflection,102,3.55,5.7,60,amber,2.4,true)
	var angle = deg_to_rad(143.+254.*car.rpm/8000.)
	draw_line(reflection,reflection+Vector2.from_angle(-angle)*77.,amber,3.,true)
	var passing = game.other.position-game.camera.position
	var d = passing.length()
	if d<93. and -game.camera.basis.z.dot(passing.normalized())>.54:
		var pixel = game.camera.unproject_position(game.other.position)
		var screen = game.camera.get_viewport().get_visible_rect().size
		var center = pixel*Vector2(1600,900)/screen
		var flare = (1.-smoothstep(6.,93.,d))*.24
		glow(center,135.,"ffd594",flare)
		line(center.x-136.,center.y+6.,center.x+136.,center.y-6.,Color(1.,.78,.53,flare*.44),1.4)
	for i in 4:
		draw_arc(Vector2(621,677),502+i*2.7,3.39,3.92,52,Color("ffdfc507"),.85,true)
	poly([Vector2(0,650),Vector2(260,613),Vector2(720,602),Vector2(1310,604),Vector2(1600,616),Vector2(1600,723),Vector2(0,723)],"8e8990" if game.body==game.wagon else "502734")
	line(268,613,740,602,"e4cbb1" if game.body==game.wagon else "a77377",2)
	line(740,602,1310,604,"cec5c1" if game.body==game.wagon else "936570",2)
	for x in [297,1014]:
		line(x,649,x+350,619,"100f16",8)
		line(x+130,623,x+572,611,"0e0d11",5)
		line(x+130,621,x+572,609,"60606b",1)
	poly([Vector2(0,0),Vector2(67,0),Vector2(190,648),Vector2(0,660)],"14141e")
	line(66,0,190,638,"08070b",17)
	line(13,0,153,640,"35303a",7)
	poly([Vector2(0,0),Vector2(1600,0),Vector2(1600,39),Vector2(820,18),Vector2(0,51)],"100f16")
	panel(1226,0,40,86,"0a0b10",8)
	panel(1007,61,474,144,"393340",27)
	panel(1008,63,472,144,"100f14",26)
	panel(1019,74,450,120,"05060a",18)
	draw_texture_rect(game.mirror.get_texture(),Rect2(1028,81,-432,104),false)
	panel(1195,194,97,14,"1b1921",5)
	for i in 27:
		var p = Vector2(1034+(i*173)%419,86+(i*37)%93)
		draw_circle(p,1+i%3,Color("ecdeca26"))
	line(1335,181,1358,153,"ffeded4a",1)
	line(1050,103,1084,88,"ebeefd35",1)

func instruments():
	poly([Vector2(0,616),Vector2(341,634),Vector2(895,636),Vector2(1600,628),Vector2(1600,900),Vector2(0,900)],"302833")
	panel(-5,657,1640,280,"19161c",23)
	panel(169,631,949,356,"57424a",70)
	panel(168,635,949,356,"211c24",69)
	panel(194,651,902,340,"08080c",56)
	panel(212,667,864,314,"110e12",43)
	dial(Vector2(479,810),8,car.rpm/1000.0,"x1000 r/min",8,1)
	dial(Vector2(762,810),120,abs(car.speed)*2.23694,"MPH",12,10)
	for i in 2:
		var p = Vector2(961,793+i*97)
		draw_arc(p,76,3.99,5.43,30,honey,1.6,true)
		for j in 5:
			var v = Vector2.from_angle(3.99+j*.36)
			draw_line(p+v*67,p+v*77,lamp,2,true)
		var d = Vector2.from_angle(5.21 if i==0 else 4.65)
		draw_line(p,p+d*72,Color("ff5e32"),3,true)
		label(905,p.y-29,"E            F" if i==0 else "C           H",16,lamp,112)
		label(905,p.y-5,"FUEL" if i==0 else "TEMP",12,honey,112)
	var gear = "N" if car.gear==0 else ("R" if car.gear<0 else str(car.gear))
	label(588,798,gear,35,lamp,58)
	label(588,823,"AUTO" if car.automatic else "MAN",13,honey,58)
	if car.rear_locked: label(582,858,"BRAKE",15,Color("ff5440"),70)
	if game.headlights: label(584,747,"HIGH" if game.high_beam else "LOW",18,Color("7fcaff" if game.high_beam else "8ce6ab"),65)
	for x in [-76,1140,1370]:
		panel(x,687,211,95,"413741",7)
		panel(x+1,685,209,94,"07070c",7)
		for j in 6:
			panel(x+9,694+j*14,194,6,"2c2932",2)
			line(x+9,694+j*14,x+203,694+j*14,"4a4248",1)
		panel(x+86,720,43,17,"51444a",4)
		panel(x+87,722,41,15,"26232a",4)
	panel(1140,798,441,124,"08070a",10)
	panel(1151,809,420,108,"231c21",5)
	panel(1166,823,119,56,"0a090d",5)
	glow(Vector2(1222,848),85,"ff8125",.14)
	var minutes = game.mood.CLOCK[game.mood.look]+int(game.elapsed/60)
	label(1167,862,"%d:%02d"%[1+(int(minutes/60)-1)%12,minutes%60],32,lamp,117)
	label(1312,842,"FAN     0      1      2      3",16)
	panel(1310,854,228,9,"060407",3)
	panel(1360+game.heat*36,848,23,24,"574449",4)
	panel(1363+game.heat*36,850,17,3,lamp)
	# Steering wheel rim stays centered while the spokes rotate.
	draw_set_transform(wheel, -car.steer*12)
	for side in [-1,1]:
		var spoke = [Vector2(64*side,-65),Vector2(399*side,-204),Vector2(405*side,-123),Vector2(130*side,19)]
		poly(spoke,"100e13")
		draw_line(spoke[0],spoke[1],Color("39292a"),3,true)
	draw_set_transform(Vector2(-118,0),0,Vector2(1.18,1))
	for band in [[452,"0a090e"],[447,"41333a"],[441,"36292d"],[428,"241a1d"],[417,"161218"],[409,"0a090c"]]:
		draw_arc(wheel,band[0],PI,TAU,155,Color(band[1]),17,true)
	draw_arc(wheel,451,3.8,5.66,110,Color("796063"),1.6,true)

	draw_set_transform(Vector2.ZERO)

func _draw():
	if game.mode==0:
		windshield()
		if not game.glance: instruments()
		if game.mood.look==2:
			# Morning light on the upper trim, falling away in the footwell.
			for i in 24:
				panel(0,626+12*i,1600,12,Color(.94,.74,.58,.09*(1.-i/24.)))
	if game.mood.opened:
		var m = game.mood
		panel(64,68,446,506,"0c0e17ed",18)
		label(94,114,"CAMBER     /     "+m.LOOKS[m.look].to_upper(),21)
		for i in m.NAMES.size():
			var y = 161+i*41
			var col = lamp if i==m.selected else Color("c7c7c9")
			if i==m.selected: panel(83,y-26,375,34,"402a22",6)
			label(96,y,m.NAMES[i],18,col)
			var pct = float(m.values[i]-m.LIMITS[i][0])/(m.LIMITS[i][1]-m.LIMITS[i][0])
			panel(235,y-10,120,4,"54505a")
			panel(235,y-10,120*pct,4,col)
			label(372,y,str(m.values[i])+"%",17,col,74)
		label(94,423,"[   ]   Select       −  /  =   Adjust",17)
		label(94,455,"Tab   Change light       0   Factory settings",17)
		label(94,487,"U   Save     O   Recall     B   Close",17)
		label(94,542,m.message if Time.get_ticks_msec()<m.message_until else "Each light has its own save slot.",16,Color("d9cabe"))
	elif game.help:
		panel(99,112,578,665,"101018f5",21)
		label(132,167,"CAMBER    /    DRIVER’S GUIDE",24)
		var rows = ["W   /   S        Accelerate   /   brake","A   /   D        Steer     ·     Arrow keys also work","Q   /   E        Shift down   /   up    ·    Auto clutch","M   /   N   /   R     Shift assist   /   neutral   /   reverse","P                  Rear lock   ·   Space to hold","F   /   L   /   J    Fan   /   lights   /   high beams","C   /   1–7    Cameras     ·     8    Wagon / sedan","Backspace    Recover here     ·     Enter to restart","Z / X    Glance    ·    T / Y    "+("Verge / meadow" if game.ground_drive else "Turnouts"),"V                  Screen    ·    "+["Clean","Soft CRT","Heavy CRT"][game.display_mode],"Right drag    Orbit outside   /   glance inside","Scroll    Distance     ·     Esc or middle click    Reset","G                  Pause and use free camera","9    Mile / Ground     ·     I    Tires     ·     .    Wet grip","Tab   /   B   /   H    Light   /   tune   /   close guide"]
		for i in rows.size(): label(132,215+i*37,rows[i],19,Color("f5ddc3"))
	elif Time.get_ticks_msec()<game.mood.message_until:
		panel(103,78,275,58,"0c0b12d9",11)
		label(106,115,game.mood.message,19,lamp,269)
	elif car.finished:
		panel(467,240,666,132,"0b0a10ec",14)
		label(467,300,"ONE MILE    /    1.00 mi",28,lamp,666)
		label(467,340,"Press Enter to drive it again",19,Color("eadbc6"),666)
	elif car.parked and game.mode!=0 and not game.look.active:
		panel(103,78,510,60,"0c0b12d9",12)
		label(125,116,"Right drag to orbit    ·    Scroll for distance    ·    Esc to reset",17)
	elif game.ground_drive and car.parked and game.mode==0 and not game.glance:
		panel(103,78,555,114,"0c0b12d9",12)
		label(126,113,"BACKROADS    /    Shift + W   Crawl",19)
		label(126,144,"K   Dirt turn     ·     U   Climb     ·     O   Snow     ·     0   Lake",17,Color("f9e7cf"))
		label(126,173,"T   Verge     ·     Y   Meadow     ·     I   Tires     ·     9   First Mile",17,Color("f9e7cf"))
	elif car.parked and game.mode==0 and game.road.offset(car.position)>5 and not game.glance:
		panel(103,78,485,60,"0c0b12d9",12)
		label(125,116,"Hold X for the water    ·    Z for the road    ·    W to go",17)
	elif car.parked and game.mode==0 and -car.position.z<1 and not game.glance:
		panel(103,78,520,86,"0c0b12d9",12)
		label(126,113,"CAMBER     /     OLYMPIC PENINSULA",19)
		label(126,144,"W   Drive     ·     9   Ground     ·     H   Controls",17,Color("f9e7cf"))
	elif game.mode!=0:
		panel(52,812,355,52,"0c0b12d9",10)
		label(72,846,"%02d mph    /    %s %s    /    %.2f mi"%[abs(car.speed)*2.23694,"AUTO" if car.automatic else "MAN",str(car.gear) if car.gear>0 else ("R" if car.gear<0 else "N"),game.metres()/1609.344],19)

	if game.inspect_ground and not game.help and not game.mood.opened:
		ground_panel()

func ground_panel():
	var u = car.unit
	panel(965,222,589,353,"0c0e17e8",13)
	label(992,259,"CONTACT PATCH     /     "+u.condition().to_upper()+("     /     REC" if car.telemetry.file else ""),19)
	label(992,295,"Tire",16,lamp)
	label(1050,295,"Surface",16,lamp)
	label(1176,295,"Slip m/s",16,lamp)
	label(1301,295,"Travel",16,lamp)
	label(1420,295,"Load",16,lamp)
	var snow = []
	for i in 4:
		var contact = car.contacts[i]
		var ground = contact.surface_name() if contact else ("Gravel" if car.wheel_gravel[i]>.5 else "Asphalt")
		var y = 329+i*32
		label(992,y,["FL","FR","RL","RR"][i],17)
		label(1050,y,ground if car.wheel_load[i]>0 else "Air",17,Color("eee4d5"))
		label(1176,y,"%+.2f"%u.slip[i],17,Color("eee4d5"))
		label(1301,y,"%3d mm"%roundi(1000*car.travel[i]),17,Color("eee4d5"))
		label(1420,y,"%4d N"%roundi(car.wheel_load[i]),17,Color("eee4d5"))
		if contact: snow.append("%d"%roundi(contact.snow*100.))
	label(992,466,"%.1f mph    ·    %d rpm    ·    Clutch  %+.0f Nm    ·    Gas  %d%%"%[car.speed*2.23694,roundi(car.rpm),u.clutch_nm,roundi(u.pedal*100.)],17)
	if game.ground_drive:
		var soil = game.road.terrain.sample(car.position)
		label(992,502,"Height  %.2f m     ·     Slope  %.1f°"%[soil.height,rad_to_deg(soil.normal.angle_to(Vector3.UP))],17)
		label(992,540,"Snow (cm)    FL / FR / RL / RR     "+"   ".join(snow),16,Color("c8d3df"))
	else:
		label(992,510,"Period   Wet grip      ·      Backslash   Record CSV",16,Color("c8d3df"))
