extends Control

# A folded paper map of the whole world, drawn from the same terrain the car
# drives on. One pixel on the 1600 by 900 screen is one metre. North is up.
const Mountain = preload("res://scripts/climb.gd")
# Metres of ground per texel of the painted sheet.
const GRAIN = 2
const INK = Color("17110c")
const PAPER = Color("e9dcb9")
const SHEET = Rect2(296,56,1008,800)
var game
var land
var sheet: ImageTexture
var painting = -1
var painted: Image
var woods = PackedVector2Array()
var highway = PackedVector2Array()
var lines = {}
var places = []
var lit = Color.WHITE
var font = ThemeDB.fallback_font

func setup(scene):
	game = scene
	land = game.road.terrain
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	for stand in game.coast.stands:
		for i in stand.instance_count: woods.append(flat(stand.get_instance_transform(i).origin))
	for s in range(int(land.START_PAVING),int(land.END_PAVING)+1,4): highway.append(on_sheet(game.road.center(s)))
	for route in [land.fork,land.hollow,land.climb]:
		var path = PackedVector2Array()
		for d in range(0,int(route.length),4): path.append(on_sheet(route.point(d)))
		path.append(on_sheet(route.point(route.length)))
		lines[route] = path
	var snow = land.climb.snow_line
	places = [
		["The Fork",land.fork.point(930.),Vector2(26,-8)],
		["Overlook",land.fork.point(land.fork.OVERLOOK),Vector2(14,-9)],
		["The Hollow",land.hollow.point(land.hollow.length),Vector2(12,-2)],
		["The Climb",land.climb.point(300.),Vector2(14,2)],
		["Snow line",land.climb.point(snow),Vector2(12,16)],
		["Meadow",Vector3(52,0,-190),Vector2(24,5)],
	]
	# Paint in the background so the drive starts without a wait.
	if DisplayServer.get_name()!="headless": begin()

func begin():
	if painting<0 and not sheet: painting = WorkerThreadPool.add_task(paint)

func toggle():
	visible = not visible
	if visible: begin()

func flat(p):
	return Vector2(p.x-land.WEST,land.NORTH+p.z)

func on_sheet(p):
	return SHEET.position+flat(p)

# Heights and ground cover first, then shade, contours and trees over them.
func paint():
	var w = int(SHEET.size.x)/GRAIN
	var h = int(SHEET.size.y)/GRAIN
	var heights = PackedFloat32Array()
	heights.resize(w*h)
	var colors = PackedColorArray()
	colors.resize(w*h)
	for y in h:
		var row = int((land.NORTH-(y+.5)*GRAIN-land.SOUTH)/land.STEP)
		for x in w:
			var i = land.column(row,land.WEST+(x+.5)*GRAIN)
			var p = land.vertices[i]
			var grass = land.layers[i].g
			var snow = smoothstep(.01,.07,land.extra[i*4+3])
			heights[y*w+x] = p.y
			var tone = PAPER.lerp(Color("cdd0a0"),.75*grass)
			tone = tone.lerp(Color("f3f1ea"),snow*.9)
			var lake = p.x< -640. and p.y<Mountain.WATER and Mountain.shoreline(p.x,p.z)<1.2
			if p.y<0. or lake: tone = Color("6fa3bd")
			colors[y*w+x] = tone
	var image = Image.create(w,h,false,Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var i = y*w+x
			var tone = colors[i]
			var here = heights[i]
			var east = heights[i+1] if x<w-1 else here
			var south = heights[i+w] if y<h-1 else here
			if tone.b<tone.r:
				tone = tone.darkened(clampf((east-here+south-here)*.05,-.09,.16))
				# A line every 10 m, and a darker one every 50.
				for step in [10.,50.]:
					var level = floorf(here/step)
					if level!=floorf(east/step) or level!=floorf(south/step):
						tone = tone.lerp(Color("9a6f45"),.3 if step==10. else .45)
			elif (heights[i-1] if x>0 else here)<here-.8 or east>here+.8:
				tone = tone.darkened(.16)
			image.set_pixel(x,y,tone)
	for tree in woods:
		var x = int(tree.x)/GRAIN
		var y = int(tree.y)/GRAIN
		if x>=0 and y>=0 and x<w and y<h: image.set_pixel(x,y,image.get_pixel(x,y).lerp(Color("6f8a5e"),.55))
	painted = image

func _process(_dt):
	if painting>=0 and WorkerThreadPool.is_task_completed(painting): finish()
	if visible: queue_redraw()

func finish():
	WorkerThreadPool.wait_for_task_completion(painting)
	painting = -1
	painted.generate_mipmaps()
	sheet = ImageTexture.create_from_image(painted)

func _exit_tree():
	if painting>=0: WorkerThreadPool.wait_for_task_completion(painting)

func words(at,text,size_px,color=INK):
	if color==INK: draw_string_outline(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,5,Color(PAPER*lit,.85))
	draw_string(font,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,color)

func _draw():
	# Paper under a dim dome light. The screen adds its own warmth and glow,
	# so keep it darker and cooler here than it should look.
	lit = [Color(.5,.52,.56),Color(.42,.44,.48),Color(.6,.62,.65)][game.mood.look]
	draw_rect(Rect2(0,0,1600,900),Color(.02,.02,.04,.45))
	draw_set_transform(Vector2.ZERO)
	var edge = SHEET.grow(14)
	draw_rect(Rect2(edge.position+Vector2(6,8),edge.size),Color(0,0,0,.4))
	draw_rect(edge,PAPER*lit)
	if sheet: draw_texture_rect(sheet,SHEET,false,lit)
	else: words(SHEET.get_center()-Vector2(70,0),"Unfolding...",22)
	draw_rect(SHEET,Color(INK,.7),false,1.5)
	# Creases from years in the glovebox.
	for i in range(1,4):
		var x = edge.position.x+edge.size.x*i/4.
		draw_line(Vector2(x,edge.position.y),Vector2(x,edge.end.y),Color(0,0,0,.1),3.)
		draw_line(Vector2(x+2,edge.position.y),Vector2(x+2,edge.end.y),Color(1,1,1,.1),1.5)
	draw_line(Vector2(edge.position.x,450),Vector2(edge.end.x,450),Color(0,0,0,.09),3.)
	for route in [land.climb,land.hollow,land.fork]:
		var dirt = route==land.hollow
		draw_polyline(lines[route],INK,3.5 if dirt else 5.5,true)
		draw_polyline(lines[route],Color("d9b98a")*lit if dirt else Color("fff8e2")*lit*1.25,1.6 if dirt else 3.,true)
	draw_polyline(highway,INK,8.,true)
	draw_polyline(highway,Color("8f2a1a"),5.5,true)
	for place in places:
		var p = on_sheet(place[1])
		if place[0] in ["Overlook","Snow line"]: draw_circle(p,3.5,INK,true,-1,true)
		words(p+place[2],place[0],17)
	var lake = on_sheet(Vector3(Mountain.LAKE.x,0,Mountain.LAKE.y))
	words(lake+Vector2(-26,-2),"Lake",17,Color("cfe0e4"))
	words(lake+Vector2(-23,16),"%d ft"%roundi(Mountain.WATER*3.2808),13,Color("cfe0e4"))
	legend()
	marker()

func legend():
	var corner = SHEET.position+Vector2(18,SHEET.size.y-104)
	draw_rect(Rect2(corner,Vector2(232,86)),Color(PAPER*lit,.92))
	draw_rect(Rect2(corner,Vector2(232,86)),Color(INK,.7),false,1.)
	words(corner+Vector2(12,25),"OLYMPIC PENINSULA",17)
	words(corner+Vector2(12,44),"Contours every 10 m",12)
	var start = corner+Vector2(12,66)
	# A quarter mile is 402 m, so 402 pixels. Show an eighth.
	draw_line(start,start+Vector2(201,0),INK,2.)
	for x in [0,100.5,201]: draw_line(start+Vector2(x,-5),start+Vector2(x,5),INK,2.)
	words(start+Vector2(82,-6),"1/8 mile",11)
	var north = Vector2(SHEET.end.x-34,SHEET.position.y+58)
	draw_line(north,north-Vector2(0,34),INK,2.,true)
	draw_colored_polygon(PackedVector2Array([north-Vector2(0,44),north+Vector2(-6,-28),north+Vector2(6,-28)]),INK)
	words(north+Vector2(-6,16),"N",17)

func marker():
	var at = on_sheet(game.car.position)
	var ahead = Vector2(-game.car.basis.z.x,-game.car.basis.z.z).normalized()
	var side = ahead.orthogonal()
	at = at.clamp(SHEET.position,SHEET.end)
	var beat = fposmod(game.elapsed,1.6)/1.6
	draw_arc(at,12.+16.*beat,0.,TAU,40,Color(.78,.12,.08,.75*(1.-beat)),2.5,true)
	draw_colored_polygon(PackedVector2Array([at+ahead*17.,at-ahead*11.+side*10.,at-ahead*6.,at-ahead*11.-side*10.]),Color("d8d2c2"))
	draw_colored_polygon(PackedVector2Array([at+ahead*13.,at-ahead*8.+side*6.5,at-ahead*4.5,at-ahead*8.-side*6.5]),Color("b01808"))
