extends SceneTree

var game
var failed = false
var rendered = DisplayServer.get_name()!="headless"

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func tap(code):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func park(s,side):
	game.car.reset(s,side)
	game.last_turnout = -300.
	game.passing = false
	game.traffic = s+190.

func frames(count=5):
	for i in count: await process_frame

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func view(label,yaw,pitch,distance):
	var look = game.look
	look.active = true
	look.desired_yaw = yaw
	look.desired_pitch = pitch
	look.desired_distance = distance
	await frames(36)
	if rendered:
		await RenderingServer.frame_post_draw
		var path = "/private/tmp/camber-wagon-"+label+".png"
		check(root.get_texture().get_image().save_png(path)==OK,path)

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames()
	check(game.body==game.wagon if "--wagon" in OS.get_cmdline_user_args() else game.body==game.sedan,"Launch body")
	if game.body==game.sedan: tap(KEY_8)
	await frames()
	check(not game.sedan.visible and not game.wagon.visible,"Cabin hides both exteriors")
	park(148.,4.69)
	tap(KEY_2)
	game.mood.message_until = 0
	await frames()
	check(game.wagon.visible and not game.sedan.visible and game.body.tails.size()==2,"Only wagon visible")
	await view("quarter",-1.03,.16,4.73)
	await view("side",-PI/2,.033,4.68)
	await view("hatch",-.13,.118,3.83)
	game.mood.cycle(game.coast)
	game.mood.message_until = 0
	await view("night",-.69,.12,4.9)
	game.mood.cycle(game.coast)
	game.mood.message_until = 0
	await view("morning",-2.1,.19,5.)
	var car = game.car
	car.test_driver = true
	car.test_gas = .6
	await frames(40)
	var spot = car.position
	var speed = car.speed
	var angle = game.look.yaw
	tap(KEY_8)
	check(game.body==game.sedan and not game.wagon.visible and car.position==spot and speed>0 and car.speed==speed and game.look.yaw==angle,"Body swap preserves drive and framing")
	await frames(2)
	check(game.sedan.visible and not game.wagon.visible,"Red sedan available")
	tap(KEY_8)
	car.test_gas = 0.
	car.test_brake = 1.
	tap(KEY_L)
	await frames(4)
	check(game.body.tails[0].material_override.emission_energy_multiplier==5. and not game.body.fronts[0].material_override.emission_enabled,"Brake and headlight states follow car")
	# process_frame fires before the camera and wheel animation. Sample
	# after that pass and before the next pair of 120 Hz physics ticks.
	await physics_frame
	check(is_equal_approx(game.body.wheels[0].position.y,-car.travel[0]),"Suspension travel reaches wagon")
	tap(KEY_ENTER)
	await frames()
	check(game.body==game.wagon and not game.sedan.visible,"Restart keeps body selection")
	tap(KEY_1)
	await frames()
	tap(KEY_G)
	await frames()
	check(game.free_camera.active and game.wagon.visible and not game.sedan.visible,"Photo camera uses current body")
	tap(KEY_G)
	await frames()
	check(not game.wagon.visible and not game.sedan.visible,"Cabin restored")
	quit(1 if failed else 0)
