extends Control

# What every cabin shares: the windshield, mirror, guides and readouts.

# How much of the sky reaches the vinyl in each light.
const SHADE = [Color(.76,.72,.82),Color(.62,.57,.69),Color(1.,.97,.98)]
var game
var car
var lamp = Color("ffb55f")
var honey = Color("ff923c")
var dark = Color("09080d")
var font = ThemeDB.fallback_font
var droplets = []
var droplet: ImageTexture
var wheel = Vector2(656,1040)
var glass = preload("res://scripts/glass.gd").new()
# Where the tach in the reflection runs out, in rpm.
var tach_top = 8000.
# The gauges wake with the key and drop when it goes off, from 0 to 1.
var wake = 1.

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

func vinyl(col):
	return Color(col)*SHADE[game.mood.look]

func pointer(c,r,angle,cap):
	var d = Vector2.from_angle(angle)
	draw_line(c,c+d*r,Color(1.,.8,.55,.15),8,true)
	draw_line(c,c+d*r,Color("fff6e6"),3,true)
	draw_circle(c,cap,Color("1a1a1d"),true,-1,true)
	draw_arc(c,cap-1.,PI,TAU,20,Color("4a4a50"),1.3,true)

func vent(x,y,w,h,rows):
	panel(x-3,y-3,w+6,h+6,"3d3e44",5)
	panel(x,y,w,h,"060608",4)
	for i in rows:
		var v = y+h*(i+.5)/rows
		line(x+4,v,x+w-4,v,"34353a",3)
		line(x+4,v-1.5,x+w-4,v-1.5,"5a5b61",1)

func glow(p,r,color,power):
	for j in range(1,10):
		draw_circle(p,r*j*.11,Color(Color(color),power*(10-j)/45.))

func windshield():
	for drop in droplets:
		var p = Vector2(drop.x,drop.y)
		var extent = Vector2.ONE*drop.z*1.24
		draw_texture_rect(droplet,Rect2(p-extent,extent*2.),false)
	for bead in glass.beads:
		var extent = Vector2.ONE*bead.z*1.24
		draw_texture_rect(droplet,Rect2(Vector2(bead.x,bead.y)-extent,extent*2.),false)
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
	var angle = deg_to_rad(143.+254.*reflected())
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
	sun_band()
	var hood = car.spec.hood
	poly([Vector2(0,650),Vector2(260,613),Vector2(720,602),Vector2(1310,604),Vector2(1600,616),Vector2(1600,723),Vector2(0,723)],hood[0])
	line(268,613,740,602,hood[1],2)
	line(740,602,1310,604,hood[2],2)
	for pivot in glass.PIVOTS if glass.moving() else []:
		var blade = Vector2.from_angle(glass.angle)
		var off = blade.orthogonal()
		var tip = pivot+blade*glass.OUTER
		line(pivot.x,pivot.y,pivot.x+blade.x*350,pivot.y+blade.y*350,"100f16",8)
		line(pivot.x+blade.x*120,pivot.y+blade.y*120,tip.x,tip.y,"0e0d11",6)
		line(pivot.x+blade.x*120-off.x*3,pivot.y+blade.y*120-off.y*3,tip.x-off.x*3,tip.y-off.y*3,"3c3c44",1)
	for x in [] if glass.moving() else [297,1014]:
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
	back_glass()
	panel(1195,194,97,14,"1b1921",5)
	for i in 27:
		var p = Vector2(1034+(i*173)%419,86+(i*37)%93)
		draw_circle(p,1+i%3,Color("ecdeca26"))
	line(1335,181,1358,153,"ffeded4a",1)
	line(1050,103,1084,88,"ebeefd35",1)

# The needle that shows in the windshield, from 0 to 1. Usually the tach.
func reflected(): return absf(car.rpm)/tach_top

# Tinted glass along the top of the windshield, and whatever the mirror sees
# of the back window, for a car that had something there.
func sun_band(): pass
func back_glass(): pass

# Each car draws its own dash and steering wheel here.
func instruments():
	pass

# Lamps that prove their bulbs while the starter turns.
func warning(x,y):
	if car.unit.cranking: label(x,y,"OIL   BATT",12,Color("ff5440"),80)

func _draw():
	wake = move_toward(wake,1. if car.unit.running or car.unit.cranking else 0.,get_process_delta_time()*1.8)
	glass.update(game.weather,absf(car.speed),get_process_delta_time())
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
	elif game.board.opened:
		var b = game.board
		panel(64,68,446,520,"0c0e17ed",18)
		label(94,114,"ENGINE SOUND     /     "+b.car.to_upper(),21)
		label(94,140,"Live engine" if game.sound.live.on else "Old engine loops. Press 9 to go live",16,Color("d9cabe"))
		for i in b.NAMES.size():
			var y = 180+i*37
			var col = lamp if i==b.selected else Color("c7c7c9")
			if i==b.selected: panel(83,y-25,375,33,"402a22",6)
			label(96,y,b.NAMES[i],18,col)
			panel(235,y-10,120,4,"54505a")
			panel(235,y-10,120.*b.values()[i]/b.MOST,4,col)
			label(372,y,str(b.values()[i])+"%",17,col,74)
		label(94,455,"[   ]   Select       −  /  =   Adjust",17)
		label(94,485,"9   Compare the old loops       0   Factory",17)
		label(94,515,"U   Save     O   Recall     ,   Close",17)
		label(94,556,game.mood.message if Time.get_ticks_msec()<game.mood.message_until else "Each car has its own save slot.",16,Color("d9cabe"))
	elif game.help:
		panel(99,92,578,740,"101018f5",21)
		label(132,147,"CAMBER    /    DRIVER’S GUIDE",24)
		var rows = ["W   /   S        Accelerate   /   brake","A   /   D        Steer     ·     Arrow keys also work","Q   /   E        Shift down   /   up    ·    Auto clutch","T   /   N   /   R     Shift assist   /   neutral   /   reverse","K                  Engine off   ·   Hold to start","P                  Rear lock   ·   Space to hold","F   /   L   /   J    Fan   /   lights   /   high beams",";   /   '          Weather   /   wipers","O   /   U        Cruise   /   keep the lane     ·     −   =    Speed","C   /   1–7    Cameras     ·     8    Cars     ·     0    Drives","Backspace    Recover here     ·     Enter to restart","Z / X    Glance left / right     ·     M    Map","Y                  4WD or diff lock   ·   V    "+["Clean","Soft CRT","Heavy CRT"][game.display_mode],"Right drag    Orbit outside   /   glance inside","Scroll    Distance     ·     Esc or middle click    Reset","G                  Pause and use free camera","I    Tires     ·     .    Wet grip     ·     \\    Record","Tab   /   B   /   ,   /   H    Light   /   tune   /   sound   /   close"]
		for i in rows.size(): label(132,192+i*35,rows[i],19,Color("f5ddc3"))
	elif Time.get_ticks_msec()<game.mood.message_until:
		panel(103,78,275,58,"0c0b12d9",11)
		label(106,115,game.mood.message,19,lamp,269)
	elif car.parked and game.mode!=0 and not game.look.active:
		panel(103,78,510,60,"0c0b12d9",12)
		label(125,116,"Right drag to orbit    ·    Scroll for distance    ·    Esc to reset",17)
	elif car.parked and game.mode==0 and not game.glance:
		panel(103,78,655 if car.unit.running else 560,86,"0c0b12d9",12)
		label(126,113,"CAMBER     /     OLYMPIC PENINSULA",19)
		label(126,144,("W   Drive   ·   K   Engine off   ·   8   Cars   ·   0   Drives   ·   M   Map   ·   H   Controls" if car.unit.running else "K   Hold to start   ·   8   Cars   ·   0   Drives   ·   M   Map   ·   H   Controls"),17,Color("f9e7cf"))
	elif game.mode!=0:
		var drive = "" if not car.spec.four_wheel else ("    /    4WD" if car.unit.four else "    /    2WD")
		if car.spec.center_lock: drive = "    /    LOCK" if car.unit.joined else "    /    AWD"
		panel(52,812,435 if drive else 355,52,"0c0b12d9",10)
		var shown = str(car.gear) if car.gear>0 else ("R" if car.gear<0 else "N")
		# A real automatic says where the lever is.
		if car.unit.box: shown = car.unit.box.lever(car)
		label(72,846,"%02d mph    /    %s %s    /    %.2f mi%s"%[abs(car.speed)*2.23694,"GEAR" if car.unit.box else ("AUTO" if car.automatic else "MAN"),shown,game.metres()/1609.344,drive],19)

	if car.cruise.on and not (game.help or game.mood.opened or game.board.opened): cruise_lamp()
	if game.inspect_ground and not game.help and not game.mood.opened:
		ground_panel()

# Green while it holds the speed. The lane half dims while you steer.
func cruise_lamp():
	var set_to = car.cruise
	var x = 103 if game.mode==0 else 52
	var y = 78 if game.mode==0 else 764
	if game.mode==0 and Time.get_ticks_msec()<game.mood.message_until: y = 142
	var green = Color("9fe6a0")
	panel(x,y,262 if set_to.lane else 168,40,"0c0b12d9",10)
	label(x+18,y+27,"CRUISE  %d"%set_to.mph(),18,green)
	if set_to.lane: label(x+168,y+27,"LANE",18,green if set_to.steering else Color(green,.35))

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
	label(992,466,"%.1f mph     ·     %d rpm     ·     Clutch  %+.0f Nm"%[car.speed*2.23694,roundi(car.rpm),u.clutch_nm],17)
	var soil = game.road.terrain.sample(car.position)
	label(992,502,"Height  %.2f m     ·     Slope  %.1f°"%[soil.height,rad_to_deg(soil.normal.angle_to(Vector3.UP))],17)
	label(992,540,"Snow (cm)    FL / FR / RL / RR     "+"   ".join(snow),16,Color("c8d3df"))
