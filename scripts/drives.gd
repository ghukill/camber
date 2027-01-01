extends Control

# Pick a drive: where, which way, and under which sky. A paper map of the
# whole peninsula shows the loop in pencil. The stretches you can drive are
# inked over it, so the map fills in as they are built. The sandbox isn't a
# real place, so it has its own corner of the sheet.
# tools/bake_map.py prints the map and tools/snapshots.gd takes the pictures.
const SHEET = Rect2(64,92,748,748)
const CORNER = Rect2(82,640,170,160)
const PHOTO = Vector2(620,372)
const INK = Color("17110c")
const PAPER = Color("e9dcb9")
const RED = Color("a32b17")
const AMBER = Color("ffb55f")
const PLACES = [
	{"stretch":"","file":"sandbox","title":"The Sandbox","where":"Nowhere in particular",
		"about":"A third of a mile of highway above an inlet, The Fork, The Hollow, and the climb to the snow. Made up, and still growing.",
		"ways":["North, past the meadow","South, back toward The Fork"]},
	{"stretch":"lake_crescent","file":"lake","title":"Lake Crescent","where":"Highway 101, west of Port Angeles",
		"about":"Two real miles at the water’s edge, between Mount Storm King and Barnes Point.",
		"ways":["West, toward Forks","East, toward Port Angeles"]},
]
# Where a town's name sits beside its dot. Left means it ends there.
const TOWNS = {"Port Townsend":[-10,-9,true],"Port Angeles":[-4,-9,false],"Forks":[-10,5,true],"Kalaloch":[-9,5,true],"Lake Quinault":[10,2,false],"Aberdeen":[8,-9,false],"Shelton":[-10,5,true],"Olympia":[-4,18,true],"Quilcene":[-10,5,true]}
const SAVE_PATH = "user://drive.cfg"
var game
var selected = 0
var way = 1
var sky = 0
var rise = 0.
var going = -1
var loading = -1
var loaded = {}
var sheet
var pictures = {}
var chart = {}
var loop = []
var built = {}
var corner = PackedVector2Array()
var path = ""
var font = ThemeDB.fallback_font

static func file(place,light): return "res://postcards/drives/%s-%d.webp"%[place.file,light]

func setup(scene):
	game = scene
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	chart = JSON.parse_string(FileAccess.get_file_as_string("res://roads/peninsula.json"))
	for leg in chart.loop: loop.append(line(leg))
	for name in chart.built: built[name] = line(chart.built[name].line)
	# The sandbox's highway, drawn small, from the road itself.
	var road = load("res://scripts/road.gd").new()
	for s in range(-88,481,16): corner.append(CORNER.position+Vector2(112.+road.x(s)*.24,146.-(s+88.)*.165))
	loading = WorkerThreadPool.add_task(load_pictures)
	# Remember the last drive, but only in the real game.
	if not Engine.get_main_loop().get_script():
		path = SAVE_PATH
		recall()

func line(points):
	var out = PackedVector2Array()
	for p in points: out.append(SHEET.position+Vector2(p[0],p[1])*SHEET.size/Vector2(chart.size[0],chart.size[1]))
	return out

func load_pictures():
	var wanted = {"sheet":"res://roads/peninsula.webp"}
	for place in PLACES:
		for light in 3: wanted[file(place,light)] = file(place,light)
	for key in wanted:
		if not FileAccess.file_exists(wanted[key]): continue
		var image = Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(wanted[key]))!=OK: continue
		image.generate_mipmaps()
		loaded[key] = image

func finish():
	WorkerThreadPool.wait_for_task_completion(loading)
	loading = -1
	for key in loaded: pictures[key] = ImageTexture.create_from_image(loaded[key])
	sheet = pictures.get("sheet")
	loaded.clear()

func _exit_tree():
	if loading>=0: WorkerThreadPool.wait_for_task_completion(loading)

func recall():
	var config = ConfigFile.new()
	if config.load(path)!=OK: return
	for i in PLACES.size():
		if PLACES[i].file==config.get_value("drive","place",""): selected = i
	way = -1 if config.get_value("drive","way",1) is int and config.get_value("drive","way",1)<0 else 1
	var light = config.get_value("drive","sky",0)
	if light is int and light>=0 and light<3: sky = light

func remember():
	if path.is_empty(): return
	var config = ConfigFile.new()
	config.set_value("drive","place",PLACES[selected].file)
	config.set_value("drive","way",way)
	config.set_value("drive","sky",sky)
	config.save(path)

func open():
	if visible or get_tree().paused: return
	if game.arrived:
		game.look.release()
		game.car.starter = false
		for i in PLACES.size():
			if PLACES[i].stretch==game.stretch: selected = i
		way = game.car.way
		sky = game.mood.look
	rise = 0.
	going = -1
	visible = true
	get_tree().paused = true

func close():
	visible = false
	get_tree().paused = false

func back():
	close()
	# Nowhere to go back to yet but the cards.
	if not game.arrived: game.postcards.open()

func pick():
	if going<0: going = 0

func go():
	remember()
	var place = PLACES[selected]
	game.mood.choose(sky)
	game.travel(place.stretch,way)
	game.mood.apply(game.coast)
	close()
	game.mood.notify_driver(place.title)

func step(by):
	var next = clampi(selected+by,0,PLACES.size()-1)
	if next!=selected:
		selected = next
		way = 1

func _input(event):
	if not visible: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo or going>=0: return
		match event.keycode:
			KEY_RIGHT,KEY_D: step(1)
			KEY_LEFT,KEY_A: step(-1)
			KEY_S,KEY_DOWN: way = -way
			KEY_TAB: sky = (sky+1)%3
			KEY_ENTER,KEY_KP_ENTER,KEY_W,KEY_UP: pick()
			KEY_ESCAPE,KEY_0: back()
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		if event.button_index!=MOUSE_BUTTON_LEFT or going>=0: return
		var hit = under(event.position)
		match hit[0]:
			"go": pick()
			"way": way = -way
			"sky": sky = hit[1]
			"place":
				if hit[1]==selected: pick()
				else: step(hit[1]-selected)

# What is under the pointer, and which one.
func under(at):
	for i in PLACES.size():
		if PLACES[i].stretch.is_empty():
			if CORNER.has_point(at): return ["place",i]
		else:
			for p in built[PLACES[i].stretch]:
				if at.distance_to(p)<26.: return ["place",i]
	for i in 3:
		if sky_box(i).has_point(at): return ["sky",i]
	if Rect2(880,668,640,44).has_point(at): return ["way"]
	if Rect2(880,112,PHOTO.x+20.,PHOTO.y+20.).has_point(at): return ["go"]
	return [""]

func sky_box(i): return Rect2(1020+i*168,722,158,40)

func _process(dt):
	if loading>=0 and WorkerThreadPool.is_task_completed(loading): finish()
	if not visible: return
	rise = move_toward(rise,1.,dt*2.6)
	queue_redraw()
	# Put the sign up first, then build the world. That takes a few seconds.
	if going>=0:
		going += 1
		if going>3: go()

func words(at,text,px,color,wide=-1.,align=HORIZONTAL_ALIGNMENT_LEFT): draw_string(font,at,text,align,wide,px,color)

func label(at,text,px,left=false):
	if left: at.x -= font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,px,5,Color(PAPER*.6,.8))
	words(at,text,px,INK)

func arrow(at,ahead,size,color):
	var side = ahead.orthogonal()
	draw_colored_polygon(PackedVector2Array([at+ahead*size,at-ahead*size*.65+side*size*.6,at-ahead*size*.3,at-ahead*size*.65-side*size*.6]),color)

func _draw():
	var lit = Color(.6,.62,.66)
	var up = 1.-pow(1.-rise,3.)
	draw_rect(Rect2(0,0,1600,900),Color(.02,.02,.045,.95 if game.arrived else 1.))
	draw_set_transform(Vector2(0,60.*(1.-up)))
	words(Vector2(0,52),"CAMBER     /     PICK A DRIVE",19,AMBER,1600.,HORIZONTAL_ALIGNMENT_CENTER)
	draw_map(lit)
	draw_choice(lit)
	draw_set_transform(Vector2.ZERO)
	if going>=0:
		draw_rect(Rect2(0,0,1600,900),Color(.02,.02,.045,.72))
		words(Vector2(0,440),PLACES[selected].title,40,Color("f9e7cf"),1600.,HORIZONTAL_ALIGNMENT_CENTER)
		words(Vector2(0,482),"On the way...",20,AMBER,1600.,HORIZONTAL_ALIGNMENT_CENTER)

func draw_map(lit):
	var edge = SHEET.grow(13)
	draw_rect(Rect2(edge.position+Vector2(7,9),edge.size),Color(0,0,0,.5))
	draw_rect(edge,PAPER*lit)
	if sheet: draw_texture_rect(sheet,SHEET,false,lit)
	for i in range(1,4):
		var x = edge.position.x+edge.size.x*i/4.
		draw_line(Vector2(x,edge.position.y),Vector2(x,edge.end.y),Color(0,0,0,.1),3.)
		draw_line(Vector2(x+2,edge.position.y),Vector2(x+2,edge.end.y),Color(1,1,1,.07),1.5)
	draw_line(Vector2(edge.position.x,edge.get_center().y),Vector2(edge.end.x,edge.get_center().y),Color(0,0,0,.1),3.)
	draw_rect(SHEET,Color(INK,.7),false,1.5)
	# The loop in pencil, for the roads still to come.
	for leg in loop: pencil(leg)
	for name in chart.towns:
		if name not in TOWNS: continue
		var p = line([chart.towns[name]])[0]
		var place = TOWNS[name]
		draw_circle(p,3.,INK,true,-1,true)
		label(p+Vector2(place[0],place[1]),name,13,place[2])
	words(Vector2(118,420),"PACIFIC",15,Color("d5e4e8")*lit*1.4)
	words(Vector2(122,438),"OCEAN",15,Color("d5e4e8")*lit*1.4)
	label(SHEET.position+Vector2(428,300),"OLYMPIC MOUNTAINS",14)
	for i in PLACES.size():
		var name = PLACES[i].stretch
		if name: inked(built[name],i==selected)
	words(Vector2(SHEET.position.x,SHEET.end.y+32),"The loop is 360 miles. Red is built, pencil is still to come.",14,Color("b9a98f"))
	words(Vector2(SHEET.position.x,SHEET.end.y+32),"© OpenStreetMap contributors",12,Color("8d8272"),SHEET.size.x,HORIZONTAL_ALIGNMENT_RIGHT)
	# The corner that isn't on any real map.
	draw_rect(Rect2(CORNER.position+Vector2(4,5),CORNER.size),Color(0,0,0,.3))
	draw_rect(CORNER,Color("dccb9c")*lit)
	draw_rect(CORNER,Color(INK,.8),false,1.5)
	words(CORNER.position+Vector2(10,22),"THE SANDBOX",13,INK)
	words(CORNER.position+Vector2(10,38),"Not to scale",11,Color(INK,.75))
	inked(corner,PLACES[selected].stretch.is_empty())

func pencil(points):
	var dash = 7.
	var left = dash
	var down = true
	for i in points.size()-1:
		var a = points[i]
		var b = points[i+1]
		var far = a.distance_to(b)
		var at = 0.
		while at<far:
			var take = minf(left,far-at)
			if down: draw_line(a.lerp(b,at/far),a.lerp(b,(at+take)/far),Color(.13,.12,.13,.8),2.,true)
			at += take
			left -= take
			if left<=.001:
				down = not down
				left = dash if down else 4.

func inked(points,chosen):
	draw_polyline(points,INK,7.5,true)
	draw_polyline(points,RED,5.,true)
	if not chosen: return
	var at = points[0] if way>0 else points[-1]
	var on = points[mini(3,points.size()-1)] if way>0 else points[-mini(4,points.size())]
	var middle = points[points.size()/2]
	var beat = fposmod(Time.get_ticks_msec()*.001,1.6)/1.6
	draw_arc(middle,20.+20.*beat,0.,TAU,48,Color(.85,.16,.08,.85*(1.-beat)),3.,true)
	var ahead = (on-at).normalized()
	arrow(at,ahead,15.,Color("efe6d2"))
	arrow(at,ahead,11.,Color("c01c0a"))

func draw_choice(lit):
	var place = PLACES[selected]
	var print_at = Rect2(Vector2(890,112),PHOTO).grow(10)
	draw_rect(Rect2(print_at.position+Vector2(6,8),print_at.size),Color(0,0,0,.5))
	draw_rect(print_at,Color("f1e8d3")*lit)
	var photo = pictures.get(file(place,sky))
	if photo: draw_texture_rect(photo,print_at.grow(-10),false,lit*1.15)
	else: draw_rect(print_at.grow(-10),Color("3a3f4c"))
	words(Vector2(880,552),place.title,34,Color("f9e7cf"))
	words(Vector2(880,584),place.where,17,AMBER)
	draw_multiline_string(font,Vector2(880,616),place.about,HORIZONTAL_ALIGNMENT_LEFT,640,17,-1,Color("d9cabe"))
	words(Vector2(880,697),"Heading",17,AMBER)
	words(Vector2(1024,697),place.ways[0 if way>0 else 1],18,Color("f9e7cf"))
	words(Vector2(880,748),"Sky",17,AMBER)
	for i in 3:
		var box = sky_box(i)
		var on = i==sky
		draw_rect(box,Color("402a22") if on else Color("17151d"))
		draw_rect(box,AMBER if on else Color("4a4550"),false,1.5,true)
		words(box.position+Vector2(0,26),game.mood.LOOKS[i],16,Color("f9e7cf") if on else Color("a79f9c"),box.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	words(Vector2(880,812),"A  /  D   Place     ·     S   Turn around     ·     Tab   Sky",17,AMBER)
	words(Vector2(880,844),"W   "+("Start here again" if game.arrived and place.stretch==game.stretch else "Drive")+"     ·     Esc   "+("Back to the road" if game.arrived else "Back to the cards"),17,AMBER)
