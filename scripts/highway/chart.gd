extends "res://scripts/map.gd"

# The same folded paper, for a real road. It follows the car along.
const SCALE = 5.
var corner = Vector2.ZERO

func setup(scene):
	game = scene
	land = game.road.terrain
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	var box = Rect2(game.road.points[0],Vector2.ZERO)
	for p in game.road.points: box = box.expand(p)
	corner = box.get_center()-SHEET.size*SCALE*.5
	for s in range(int(land.START_PAVING),int(land.END_PAVING)+1,10): highway.append(on_sheet(game.road.center(s)))
	if DisplayServer.get_name()!="headless": begin()

func flat(p):
	return (Vector2(p.x,p.z)-corner)/SCALE

func paint():
	var w = int(SHEET.size.x)/GRAIN
	var h = int(SHEET.size.y)/GRAIN
	var sheet_ = land.sheet
	var heights = PackedFloat32Array()
	heights.resize(w*h)
	for y in h:
		for x in w:
			var p = corner+Vector2(x+.5,y+.5)*GRAIN*SCALE
			heights[y*w+x] = land.bilinear(land.hills,int(sheet_.w),sheet_.res,p.x-sheet_.x,p.y-sheet_.z).x
	var image = Image.create(w,h,false,Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var i = y*w+x
			var here = heights[i]
			if here<land.level-1.:
				image.set_pixel(x,y,Color("6fa3bd"))
				continue
			var east = heights[i+1] if x<w-1 else here
			var south = heights[i+w] if y<h-1 else here
			var tone = PAPER.lerp(Color("b9c790"),.75).darkened(clampf((east-here+south-here)*.014,-.1,.2))
			# A line every 50 m, and a darker one every 250.
			for step in [50.,250.]:
				var line = floorf(here/step)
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
	draw_rect(SHEET,Color(INK,.7),false,1.5)
	for i in range(1,4):
		var x = edge.position.x+edge.size.x*i/4.
		draw_line(Vector2(x,edge.position.y),Vector2(x,edge.end.y),Color(0,0,0,.1),3.)
	draw_line(Vector2(edge.position.x,450),Vector2(edge.end.x,450),Color(0,0,0,.09),3.)
	draw_polyline(highway,INK,8.,true)
	draw_polyline(highway,Color("8f2a1a"),5.5,true)
	var start = SHEET.position+Vector2(30,SHEET.size.y-40)
	draw_rect(Rect2(start-Vector2(18,62),Vector2(360,86)),Color(PAPER*lit,.92))
	words(start-Vector2(6,36),game.road.pack.head.title.to_upper(),17)
	words(start-Vector2(6,18),"Contours every 50 m.  © OpenStreetMap contributors",12)
	draw_line(start,start+Vector2(1609.34/SCALE,0),INK,2.)
	for x in [0.,804.67/SCALE,1609.34/SCALE]: draw_line(start+Vector2(x,-5),start+Vector2(x,5),INK,2.)
	words(start+Vector2(140,16),"1 mile",11)
	var north = Vector2(SHEET.end.x-34,SHEET.position.y+58)
	draw_line(north,north-Vector2(0,34),INK,2.,true)
	draw_colored_polygon(PackedVector2Array([north-Vector2(0,44),north+Vector2(-6,-28),north+Vector2(6,-28)]),INK)
	words(north+Vector2(-6,16),"N",17)
	marker()
