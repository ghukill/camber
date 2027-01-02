extends SceneTree

# The darkroom. Parks each car where its postcard says, takes the picture and
# prints the card. Run it after changing a car or adding one:
#   bin/run --audio-driver Dummy --script tools/postcards.gd
# Name cars to print only those:  ... -- eagle
# The lettering uses fonts that come with macOS. The game only needs the
# finished cards in postcards/.
const Rack = preload("res://scripts/postcards.gd")
const CARD = Rack.CARD
# A little air around the card keeps its edges smooth when it’s tilted.
const PAPER = Rect2(8,8,1784,1184)
const PHOTO = Rect2(62,62,1676,1026)
var game

func _initialize():
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(PHOTO.size)
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	work.call_deferred()

func frames(count):
	for i in count: await process_frame

func work():
	if DisplayServer.get_name()=="headless":
		print("The darkroom needs a window")
		quit(1)
		return
	await frames(4)
	game.display_mode = 0
	game.get_node("Display").hide()
	game.traffic = 900.
	var wanted = OS.get_cmdline_user_args()
	for i in game.garage.size():
		var spec = game.garage[i]
		if wanted and spec.name.to_lower().replace(" ","-") not in wanted: continue
		if spec.postcard.is_empty(): continue
		if game.chosen!=i: game.take(i)
		var photo = await shoot(spec.postcard)
		var card = await develop(photo,spec)
		var file = ProjectSettings.globalize_path(Rack.file(spec))
		print(error_string(card.save_webp(file,true,.9)),"   ",file,"   ",card.get_size())
	quit()

func shoot(shot):
	while game.mood.look!=shot.light: game.mood.cycle(game.coast)
	game.mode = 1
	var land = game.road.terrain
	var pose = Transform3D(game.road.frame(shot.at),game.road.point(shot.at,shot.side,.51)) if shot.route=="highway" else Transform3D(land.get(shot.route).frame(shot.at),land.get(shot.route).point(shot.at,shot.side))
	pose.basis *= Basis(Vector3.UP,deg_to_rad(shot.turn))
	game.car.place(pose)
	# Let it settle on its springs, and let the exhaust find its shape.
	await create_timer(1.6).timeout
	var lens = game.free_camera
	lens.enter()
	lens.hints = false
	var car = game.car
	var level = Basis(Vector3.UP,atan2(car.basis.z.x,car.basis.z.z))
	var around = deg_to_rad(shot.yaw)
	var spot = car.position+level*Vector3(sin(around),0.,cos(around))*shot.distance
	spot.y = maxf(car.position.y-.5+shot.high,game.road.height(spot)+.12)
	lens.global_position = spot
	lens.look_at(car.position+Vector3.UP*shot.aim)
	lens.fov = shot.fov
	await frames(8)
	await RenderingServer.frame_post_draw
	var photo = root.get_texture().get_image()
	lens.leave()
	photo.convert(Image.FORMAT_RGB8)
	# Printed a little brighter than life, as they always were.
	photo.adjust_bcs(1.08,1.05,1.04)
	return photo

func develop(photo,spec):
	var tray = SubViewport.new()
	tray.size = CARD
	tray.transparent_bg = true
	tray.msaa_2d = Viewport.MSAA_8X
	tray.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(tray)
	var sheet = Print.new()
	sheet.photo = ImageTexture.create_from_image(photo)
	sheet.spec = spec
	tray.add_child(sheet)
	await frames(3)
	await RenderingServer.frame_post_draw
	var card = tray.get_texture().get_image()
	tray.queue_free()
	card.convert(Image.FORMAT_RGBA8)
	return card

class Print extends Node2D:
	var photo
	var spec
	# Hold on to the fonts. Their letters vanish from the drawing if they go.
	var block = face(["Phosphate","Futura","Arial Black"],700)
	var brush = face(["SignPainter","Brush Script MT","Snell Roundhand"])
	var serif = face(["Baskerville","Georgia"],400,true)

	func face(names,weight=400,italic=false):
		var font = SystemFont.new()
		font.font_names = PackedStringArray(names)
		font.font_weight = weight
		font.font_italic = italic
		return font

	func _draw():
		var shot = spec.postcard
		var ink = Color(shot.ink)
		var paper = StyleBoxFlat.new()
		paper.bg_color = Color("f1e8d3")
		paper.set_corner_radius_all(16)
		paper.corner_detail = 12
		draw_style_box(paper,PAPER)
		draw_texture_rect(photo,PHOTO,false)
		# Big letters with a thick side, over a line in a sign painter’s hand.
		var word = spec.name.to_upper()
		var size = 300
		while block.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>PHOTO.size.x*.8: size -= 4
		var at = Vector2(PHOTO.position.x+58,PHOTO.position.y+150+size*.72)
		draw_set_transform(at,-.035)
		for i in range(18,0,-1): draw_string(block,Vector2(i,i),word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,ink.darkened(.35))
		draw_string_outline(block,Vector2.ZERO,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,12,ink.darkened(.35))
		draw_string(block,Vector2.ZERO,word,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("fff3d9"))
		var hello = Vector2(14,-size*.72-22)
		draw_string(brush,hello+Vector2(4,5),"Greetings from the",HORIZONTAL_ALIGNMENT_LEFT,-1,104,Color(ink.darkened(.6),.8))
		draw_string(brush,hello,"Greetings from the",HORIZONTAL_ALIGNMENT_LEFT,-1,104,Color("fff3d9"))
		draw_set_transform(Vector2.ZERO)
		draw_string(serif,Vector2(PHOTO.position.x+4,1148),shot.caption,HORIZONTAL_ALIGNMENT_LEFT,-1,40,Color("4b3b30"))
		draw_string(serif,Vector2(PHOTO.position.x,1148),"Olympic Peninsula, Washington",HORIZONTAL_ALIGNMENT_RIGHT,PHOTO.size.x-4,40,Color("4b3b30"))
