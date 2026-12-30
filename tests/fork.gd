extends SceneTree

var game
var car
var road
var fork
var failed = false
var rendered = DisplayServer.get_name()!="headless"

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	game.ground_drive = true
	root.add_child(game)
	car = game.car
	road = game.road
	car.test_driver = true
	review.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func frames(n=24):
	for i in n: await process_frame

func capture(label,yaw=0.,pitch=.29,dist=6.4):
	if game.mode==1:
		game.look.active = true
		game.look.desired_yaw = yaw
		game.look.desired_pitch = pitch
		game.look.desired_distance = dist
	await frames(36)
	await RenderingServer.frame_post_draw
	var path = "/private/tmp/camber-fork-"+label+".png"
	check(root.get_texture().get_image().save_png(path)==OK,path)
	game.look.reset()

func stills():
	game.mode = 1
	car.reset(fork.START-12.)
	await capture("turn",.48,.45,8.)
	car.place(Transform3D(fork.frame(13.),fork.point(13.)))
	await capture("mouth",-.59,.34,7.)
	game.mode = 0
	await capture("inside")
	game.mode = 1
	car.place(Transform3D(fork.frame(154.),fork.point(154.)))
	await capture("woods",-.32,.22,5.65)
	var d = fork.OVERLOOK
	car.place(Transform3D(fork.frame(d),fork.point(d,3.65)))
	var east = fork.frame(d).inverse()*Vector3.LEFT
	await capture("overlook",atan2(east.x,east.z)-.24,.46,8.2)
	check(car.wheel_gravel.min()>.95 and car.wheel_load.min()>0.,"Park with four loaded tires in the pullout")
	car.place(Transform3D(fork.frame(fork.length-18.),fork.point(fork.length-18.)))
	await capture("return",-.32,.32)
	game.mood.cycle(game.coast)
	game.mode = 0
	car.place(Transform3D(fork.frame(246.),fork.point(246.)))
	await capture("night")
	game.mood.cycle(game.coast)
	game.mode = 1
	car.place(Transform3D(fork.frame(842.),fork.point(842.)))
	await capture("dawn",.37,.22,6.)
	game.mood.cycle(game.coast)

func survey():
	var max_grade = 0.
	var min_gravel = 1.
	var join_grade = 0.
	var high = 0.
	for side in [-.775,0.,.775]:
		var prev = fork.point(0.,side)
		prev.y = road.height(prev)
		for i in range(1,ceili(fork.length*2.)):
			var d = i*.5
			var p = fork.point(d,side)
			var hit = road.terrain.sample(p)
			p.y = hit.height
			high = maxf(high,p.y)
			var slope = absf(p.y-prev.y)/Vector2(p.x-prev.x,p.z-prev.z).length()
			max_grade = maxf(max_grade,slope)
			var end = minf(d,fork.length-d)
			if end<14.: join_grade = maxf(join_grade,slope)
			if end>6.: min_gravel = minf(min_gravel,hit.gravel)
			prev = p
	print("Fork metres ",fork.length," high ",high," grade ",max_grade," junction ",join_grade," gravel ",min_gravel)
	check(fork.length>1000. and min_gravel>.5,"Continuous gravel under the centre and both tire paths")
	check(max_grade<.22 and join_grade<.17,"No abrupt grade at the mouths or along the curve")
	var clear = true
	for stand in game.coast.stands:
		for i in stand.instance_count:
			var p = stand.get_instance_transform(i).origin
			if road.terrain.sample(p).gravel>.1: clear = false
	check(clear,"Even at maximum forest density all trunks clear the gravel")
	var pullout = true
	for i in range(-4,5):
		for t in [2.7,4.55]:
			var p = fork.point(fork.OVERLOOK+i,t)
			if road.terrain.sample(p).gravel<.95: pullout = false
	check(pullout,"Space for a car on the outside of the high bend")
	var error = 0.
	for s in range(-80,480):
		for t in [-3.75,-1.75,0.,1.75,3.75]:
			var y = road.elevation(s,t,road.profile(s),road.repair_at(s))
			error = maxf(error,absf(road.point(s,t).y-y))
	check(error<.003,"Highway retains its smooth profile")

func follow(target,speed,reach):
	for i in 900:
		var to = car.to_local(target)
		to.y = 0.
		if to.length()<reach: return true
		car.test_steer = clampf(4.85*to.x/to.length_squared()*(1.+.014*car.speed*car.speed)/.53,-1,1)
		car.test_gas = clampf((speed-car.speed)*.65,0.,1.)
		car.test_brake = clampf((car.speed-speed)*.28,0.,1.)
		await physics_frame
		if car.pending_pose or car.finished or car.basis.y.y<.7: break
	print("Missed ",target," at ",car.position," speed ",car.speed," gear ",car.gear," loads ",car.wheel_load)
	return false

func loop_drive(direction):
	var entry = fork.START if direction>0 else fork.RETURN
	var exit = fork.RETURN if direction>0 else fork.START
	var lane = 1.85*direction
	car.reset(entry-30.*direction,lane)
	if direction<0: car.pending_pose.basis = car.pending_pose.basis*Basis(Vector3.UP,PI)
	await frames()
	var before = car.trip_metres
	if not await follow(road.point(entry-7.*direction,lane),4.,2.5): return false
	if not await follow(road.point(entry-2.4*direction,-1.9),3.5,2.): return false
	var gravel = 0
	for i in range(7,int(fork.length)-5,2):
		var d = i if direction>0 else fork.length-i
		var end = minf(d,fork.length-d)
		if not await follow(fork.point(d),3.8 if end<22. else 8.6,3. if end<14. else 5.): return false
		if car.wheel_gravel.min()>.5: gravel += 1
	print("Four tires on gravel at ",gravel," samples")
	if gravel<fork.length*.45: return false
	if not await follow(road.point(exit-2.*direction,-3.),3.5,2.): return false
	if not await follow(road.point(exit-8.*direction,-lane),3.5,2.): return false
	for i in range(14,int(absf(exit-entry))+24,4):
		if not await follow(road.point(exit-i*direction,-lane),9.,5.): return false
	car.test_gas = 0.
	car.test_brake = 0.
	car.test_steer = 0.
	print("Trip ",car.trip_metres-before," m")
	return car.trip_metres-before>fork.length+230. and car.wheel_gravel.max()<.01 and car.wheel_grass.max()<.01

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames()
	fork = road.terrain.fork
	survey()
	if rendered: await stills()
	game.mode = 6
	var facing = fork.frame(530.)
	car.place(Transform3D(facing*Basis(Vector3.UP,PI),fork.point(530.,2.)))
	await frames()
	car.recover()
	await frames()
	check(car.parked and car.position.distance_to(fork.point(530.))<1. and car.basis.z.dot(facing.z)<-.98,"Recovery stays on the branch facing back down the road")
	check(game.camera.position.distance_to(car.position)<32.,"Roadside camera follows the gravel")
	game.mode = 1
	if not rendered or "--drive" in OS.get_cmdline_user_args():
		check(await loop_drive(1),"Left onto gravel, back south on the highway")
		check(await loop_drive(-1),"Reverse loop and return north")
	quit(1 if failed else 0)
