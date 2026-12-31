extends SceneTree

var game
var car
var road
var failed = false
var rendered = DisplayServer.get_name()!="headless"

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	car = game.car
	road = game.road
	car.test_driver = true
	review.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func tap(code):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func park(s,side):
	car.reset(s,side)
	game.last_turnout = -300.
	game.passing = false
	game.traffic = s+190.

func frames(count=24):
	for i in count: await process_frame

func capture(label):
	if not rendered: return
	await RenderingServer.frame_post_draw
	var path = "/private/tmp/camber-ground-"+label+".png"
	check(root.get_texture().get_image().save_png(path)==OK,path)

func around(angle,pitch,distance,label):
	var look = game.look
	look.active = true
	look.desired_yaw = angle
	look.desired_pitch = pitch
	look.desired_distance = distance
	await frames(32)
	await capture(label)

func mesh_test():
	var land = road.terrain
	var error = 0.
	var min_dot = 1.
	var worst = Vector3.ZERO
	for panel in land.PANELS.size()-1:
		var mesh = land.mesh(600,panel)
		var data = mesh.surface_get_arrays(0)
		var points = data[Mesh.ARRAY_VERTEX]
		var indices = data[Mesh.ARRAY_INDEX]
		for i in range(0,indices.size(),123):
			var a = points[indices[i]]
			var b = points[indices[i+1]]
			var c = points[indices[i+2]]
			var p = a*.19+b*.37+c*.44
			var hit = land.sample(p)
			# At the far ridge a weighted sum of float32 world positions can
			# drift off the plane. Evaluate that plane at the exact sampled XZ.
			var n = (b-a).cross(c-a).normalized()
			var y = a.y-((p.x-a.x)*n.x+(p.z-a.z)*n.z)/n.y
			if absf(hit.height-y)>error: worst = p
			error = maxf(error,absf(hit.height-y))
			min_dot = minf(min_dot,absf(hit.normal.dot(n)))
	print("Triangle check ",error," m at ",worst," and minimum normal alignment ",min_dot)
	check(error<.0001 and min_dot>.9999,"Tires match both triangles of the drawn terrain")

func follow(s,t,speed):
	var target = road.point(s,t)
	for i in 1800:
		var to = car.to_local(target)
		to.y = 0
		if to.length()<2.1: return true
		car.test_steer = clampf(4.85*to.x/to.length_squared()*(1.+.014*car.speed*car.speed)/.53,-1,1)
		car.test_gas = clampf((speed-car.speed)*.65,0.,1.)
		car.test_brake = clampf((car.speed-speed)*.28,0.,1.)
		await physics_frame
		if car.pending_pose or car.basis.y.y<.7: break
	print("Missed ",s,", ",t," at ",-car.position.z,", ",road.offset(car.position)," speed ",car.speed," normal ",road.terrain.sample(car.position).normal," gear ",car.gear," loads ",car.wheel_load)
	return false

func excursion():
	car.reset(126.)
	await frames()
	var route = [[137,2.4],[147,6.8],[155,18],[161,32],[156,43],[144,46],[135,37],[135,20],[132,9],[125,.4],[114,-1.85]]
	var distance_before = car.trip_metres
	for step in route:
		if not await follow(step[0],step[1],3.2): return false
		if step[1]==32:
			check(car.wheel_grass.min()>.98 and car.wheel_load.min()>0,"Four loaded tires on grass")
			check(car.wheel_patch.max()==0. and car.wheel_gravel.max()==0.,"No false gravel or repair on grass")
	car.test_gas = 0.
	car.test_brake = 0.
	car.test_steer = 0.
	return car.wheel_grass.max()==0. and car.wheel_gravel.max()==0. and car.trip_metres-distance_before>80. and (-car.basis.z).dot(road.direction(-car.position.z))<-.7

func back_over_lip():
	car.reset(136.,2.8)
	car.pending_pose.basis = car.pending_pose.basis*Basis(Vector3.UP,-.38)
	await frames()
	for i in 800:
		car.test_gas = clampf((1.6-car.speed)*.7,0.,1.)
		await physics_frame
		if road.offset(car.position)>4.37: break
	car.test_gas = 0.
	car.test_brake = 1.
	await frames()
	print("Stopped across verge ",road.offset(car.position)," at ",car.speed," m/s, grass ",car.wheel_grass)
	check(absf(car.speed)<.15 and car.wheel_grass.max()>.3 and car.wheel_grass.min()<.1,"Brake halfway across the shoulder")
	car.test_brake = 0.
	car.shift(-1)
	for i in 900:
		car.test_gas = clampf((1.55+car.speed)*.6,0.,1.)
		await physics_frame
		if road.offset(car.position)<2.35: break
	check(car.speed<0 and car.wheel_grass.max()<.01 and car.wheel_gravel.max()<.01,"Reverse onto the pavement")
	car.test_gas = 0.

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames()
	mesh_test()
	await capture("start")
	tap(KEY_2)
	park(148.,4.69)
	tap(KEY_I)
	await frames()
	print("Verge ",car.wheel_grass," gravel ",car.wheel_gravel," loads ",car.wheel_load)
	check(game.inspect_ground and car.wheel_grass[0]<.01 and car.wheel_grass[1]>.5 and car.wheel_grass[2]<.01 and car.wheel_grass[3]>.5,"Left wheels on asphalt and right on grass")
	await around(1.06,.29,5.5,"verge")
	tap(KEY_I)
	park(185.,28.)
	await frames()
	check(game.passing and car.wheel_grass.min()>.95,"Pass on highway while parked in field")
	await around(-1.04,.14,6.,"meadow")
	# Catch the passing car from above the grass, looking toward the highway.
	for i in 550:
		if game.passing_s>168.: break
		await process_frame
	if rendered: await around(1.33,.42,8.,"road")
	for i in 150:
		if game.passing_s>190.: break
		await process_frame
	check(game.passing_s>185. and car.parked,"Traffic crosses behind the parked car")
	tap(KEY_TAB)
	await around(-.9,.2,6.7,"night")
	tap(KEY_TAB)
	await around(-1.18,.13,5.8,"dawn")
	tap(KEY_1)
	await frames()
	await capture("inside")
	if not rendered or "--drive" in OS.get_cmdline_user_args():
		tap(KEY_TAB)
		tap(KEY_2)
		await back_over_lip()
		check(await excursion(),"Leave highway, loop in field and rejoin facing south")
		tap(KEY_BACKSPACE)
		await frames()
		check(car.parked and road.offset(car.position)<0.,"Recover in direction of travel")
		for code in [KEY_8,KEY_8,KEY_ENTER]: tap(code)
		check(await excursion(),"Repeat in the Eagle")
		car.reset(470.)
		await frames()
		check(await follow(512.,1.85,7.) and car.wheel_grass.min()>.9,"Drive through the end of paving")
		car.test_gas = 0.
		tap(KEY_ENTER)
		await frames()
		check(car.parked and game.metres()<.1,"Restart clears trip")
		var count = game.coast.trunks.get_child_count()
		game.mood.values[5] = 60
		game.mood.apply(game.coast)
		check(game.coast.trunks.get_child_count()<count,"Tree collision follows density")
		game.mood.values[5] = 100
		game.mood.apply(game.coast)
		var spot = car.position
		for code in [KEY_U,KEY_O,KEY_0]: tap(code)
		await frames()
		check(car.position.distance_to(spot)<.05 and game.road==road,"One world, and no key jumps across it")
	quit(1 if failed else 0)
