extends "res://scripts/map.gd"

# The same folded paper, for a real road. It opens to where the car is and is
# painted again when you've driven off that part of it.
const SCALE = 8.
# Metres the car may be from the middle of the sheet before it's refolded.
const FOLD = 2000.
var corner = Vector2.ZERO
# The middle of the sheet, in the road's own metres.
var middle = Vector2.INF
var towns = []

func setup(scene):
	game = scene
	land = game.road.terrain
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	unfold()

func here(): return Vector2(game.car.position.x+game.road.east,game.car.position.z+game.road.south)

func unfold():
	if painting>=0: return
	middle = here()
	corner = middle-SHEET.size*SCALE*.5
	sheet = null
	highway = PackedVector2Array()
	towns = []
	var road = game.road
	var s = road.station(game.car.position)
	# As much of the road as is on this sheet, and a bit past its edge.
	var sheet_ = SHEET.grow(30.)
	for way in [-1,1]:
		var run = PackedVector2Array()
		var d = 0.
		while s+d*way>=land.START_PAVING and s+d*way<=land.END_PAVING:
			var p = place(road.at(s+d*way,0.,0.))
			if not sheet_.has_point(p): break
			run.append(p)
			d += 16.
		if way<0:
			run.reverse()
			highway = run
		else: highway.append_array(run.slice(1))
	for town in road.pack.head.towns:
		var p = place(road.at(float(road.pack.head.towns[town]),0.,0.))
		if SHEET.grow(-20.).has_point(p): towns.append([p,town])
	if DisplayServer.get_name()!="headless": begin()

func toggle():
	visible = not visible
	turn_over()

# A fresh sheet once the car is well off this one. The last one may still be
# drying after a jump down the road.
func turn_over():
	if not visible or painting>=0: return
	if here().distance_to(middle)>FOLD: unfold()
	begin()

func _process(dt):
	super(dt)
	turn_over()

func place(p): return SHEET.position+(p-corner)/SCALE
func flat(p): return (Vector2(p.x+game.road.east,p.z+game.road.south)-corner)/SCALE

func paint():
	var w = int(SHEET.size.x)/GRAIN
	var h = int(SHEET.size.y)/GRAIN
	var sheet_ = land.sheet
	var wide = int(sheet_.w)
	var deep = int(sheet_.h)
	var heights = PackedFloat32Array()
	heights.resize(w*h)
	for y in h:
		for x in w:
			var p = corner+Vector2(x+.5,y+.5)*GRAIN*SCALE
			heights[y*w+x] = land.bilinear(land.hills,wide,sheet_.res,p.x-sheet_.x,p.y-sheet_.z).x
	var image = Image.create(w,h,false,Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var i = y*w+x
			var here_ = heights[i]
			var p = corner+Vector2(x+.5,y+.5)*GRAIN*SCALE
			var level = land.levels[clampi(roundi((p.y-sheet_.z)/sheet_.res),0,deep-1)*wide+clampi(roundi((p.x-sheet_.x)/sheet_.res),0,wide-1)]
			if here_<level-1.:
				image.set_pixel(x,y,Color("6fa3bd"))
				continue
			var east = heights[i+1] if x<w-1 else here_
			var south = heights[i+w] if y<h-1 else here_
			var tone = PAPER.lerp(Color("b9c790"),.75).darkened(clampf((east-here_+south-here_)*.012,-.1,.2))
			# A line every 50 m, and a darker one every 250.
			for step in [50.,250.]:
				var line = floorf(here_/step)
				if line!=floorf(east/step) or line!=floorf(south/step): tone = tone.lerp(Color("9a6f45"),.3 if step==50. else .45)
			image.set_pixel(x,y,tone)
	painted = image

func _draw():
	lit = [Color(.5,.52,.56),Color(.42,.44,.48),Color(.6,.62,.65)][game.mood.look]
	draw_rect(Rect2(0,0,1600,900),Color(.02,.02,.04,.45))
	var edge = SHEET.grow(14)
	draw_rect(Rect2(edge.position+Vector2(6,8),edge.size),Color(0,0,0,.4))
	draw_rect(edge,PAPER*lit)
	if sheet: draw_texture_rect(sheet,SHEET,false,lit)
	else: words(SHEET.get_center()-Vector2(70,0),"Unfolding...",22)
	for i in range(1,4):
		var x = edge.position.x+edge.size.x*i/4.
		draw_line(Vector2(x,edge.position.y),Vector2(x,edge.end.y),Color(0,0,0,.1),3.)
	draw_line(Vector2(edge.position.x,450),Vector2(edge.end.x,450),Color(0,0,0,.09),3.)
	var line = PackedVector2Array()
	for p in highway: line.append(p.clamp(SHEET.position,SHEET.end))
	if line.size()>1:
		draw_polyline(line,INK,7.,true)
		draw_polyline(line,Color("8f2a1a"),4.6,true)
	for town in towns:
		draw_circle(town[0],4.,INK,true,-1,true)
		words(town[0]+Vector2(10,-8),town[1],17)
	draw_rect(SHEET,Color(INK,.7),false,1.5)
	var start = SHEET.position+Vector2(30,SHEET.size.y-40)
	draw_rect(Rect2(start-Vector2(18,62),Vector2(390,86)),Color(PAPER*lit,.92))
	words(start-Vector2(6,36),game.road.pack.head.title.to_upper(),17)
	words(start-Vector2(6,18),"Contours every 50 m.  © OpenStreetMap contributors",12)
	draw_line(start,start+Vector2(1609.34/SCALE,0),INK,2.)
	for x in [0.,804.67/SCALE,1609.34/SCALE]: draw_line(start+Vector2(x,-5),start+Vector2(x,5),INK,2.)
	words(start+Vector2(86,16),"1 mile",11)
	var north = Vector2(SHEET.end.x-34,SHEET.position.y+58)
	draw_line(north,north-Vector2(0,34),INK,2.,true)
	draw_colored_polygon(PackedVector2Array([north-Vector2(0,44),north+Vector2(-6,-28),north+Vector2(6,-28)]),INK)
	words(north+Vector2(-6,16),"N",17)
	marker()
