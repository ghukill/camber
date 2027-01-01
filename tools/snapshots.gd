extends SceneTree

# Takes the pictures for the drive picker, one for each place under each sky:
#   bin/run --audio-driver Dummy --script tools/snapshots.gd -- sandbox
#   bin/run --audio-driver Dummy --script tools/snapshots.gd -- lake
# and the same with angeles, sequim, discovery and townsend.
# Each place loads its own world, so they can run side by side.
const Drives = preload("res://scripts/drives.gd")
const SIZE = Vector2i(1240,744)
# Where the camera stands and what it looks at: station, offset and height.
const SHOTS = {
	"sandbox":[Vector3(150.,2.6,2.3),Vector3(225.,-6.,1.6),52.],
	"lake":[Vector3(104924.,-2.,3.2),Vector3(105024.,6.,1.),58.],
	"angeles":[Vector3(88700.,-5.,4.),Vector3(88900.,2.,0.),58.],
	"sequim":[Vector3(56100.,-9.,4.),Vector3(56220.,0.,1.),58.],
	"discovery":[Vector3(24100.,-5.,4.),Vector3(24250.,40.,1.),58.],
	"townsend":[Vector3(1150.,-5.,4.),Vector3(1050.,20.,1.),58.],
}
var game
var place

func _initialize():
	var asked = OS.get_cmdline_user_args()
	for p in Drives.PLACES:
		if p.file in asked: place = p
	if not place or DisplayServer.get_name()=="headless":
		print("Name a place, with a window open")
		quit(1)
		return
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = SIZE
	game = load("res://mile.tscn").instantiate()
	game.stretch = place.stretch
	root.add_child(game)
	work.call_deferred()

func frames(count):
	for i in count: await process_frame

func work():
	await frames(4)
	game.display_mode = 0
	game.get_node("Display").hide()
	var shot = SHOTS[place.file]
	for word in OS.get_cmdline_user_args():
		if word.contains(","):
			var n = Array(word.split_floats(","))
			shot = [Vector3(n[0],n[1],n[2]),Vector3(n[3],n[4],n[5]),n[6]]
	# Park out of the picture, close enough to keep the ground loaded.
	if place.stretch:
		# Stand back from the way the camera looks.
		var back = shot[0].x-14.*signf(shot[1].x-shot[0].x)
		game.travel(place.stretch,1,[back,-1.])
	else: game.car.reset(shot[0].x-14.)
	game.headlights = false
	game.traffic = -9999.
	await create_timer(1.5).timeout
	var lens = game.free_camera
	lens.enter()
	lens.hints = false
	game.other.hide()
	lens.global_position = game.road.point(shot[0].x,shot[0].y)+Vector3.UP*shot[0].z
	lens.look_at(game.road.point(shot[1].x,shot[1].y)+Vector3.UP*shot[1].z)
	lens.fov = shot[2]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://postcards/drives"))
	# Name a file to try a view there, without touching the real ones.
	var trying = ""
	for word in OS.get_cmdline_user_args():
		if word.ends_with(".png"): trying = word
	for light in 3:
		if trying and light: break
		game.mood.choose(light)
		game.mood.apply(game.coast)
		await frames(12)
		await RenderingServer.frame_post_draw
		var photo = root.get_texture().get_image()
		photo.convert(Image.FORMAT_RGB8)
		photo.adjust_bcs([1.15,1.5,1.05][light],1.04,1.04)
		photo.resize(930,558,Image.INTERPOLATE_LANCZOS)
		if trying:
			photo.save_png(trying)
			break
		var file = ProjectSettings.globalize_path(Drives.file(place,light))
		print(error_string(photo.save_webp(file,true,.86)),"   ",file)
	quit()
