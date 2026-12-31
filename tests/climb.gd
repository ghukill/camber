extends "res://tests/fork.gd"

const Tire = preload("res://scripts/tire.gd")

var climb
var land

func check_route():
	var high_grade = 0.
	var last = climb.point(0.)
	var first = {}
	var under = {}
	var depth = 0.
	for d in int(climb.length):
		var p = climb.point(d)
		var tire = land.sample(p)
		p.y = tire.height
		high_grade = maxf(high_grade,absf(last.y-p.y))
		last = p
		if not first.has(tire.surface_name()): first[tire.surface_name()] = d
		var verge = land.sample(climb.point(d,4.3))
		if verge.snow>.015 and not first.has("Bank"): first["Bank"] = d
		for hit in [tire,verge]:
			if hit.snow>.01:
				if hit.grass>.75: under["grass"] = true
				elif hit.gravel>.75: under["gravel"] = true
				elif hit.grass+hit.gravel<.1: under["tar"] = true
		depth = maxf(depth,tire.snow)
	print("Length ",climb.length," line ",climb.snow_line," grade ",high_grade," peak depth ",depth," first ",first," below ",under)
	check(high_grade<.19 and climb.length>1100.,"Continuous mountain grade")
	check(first.get("Bank",INF)<first.get("Slush",-1) and first.get("Slush",INF)<first.get("Snow",-1),"Snow in shade before slush and full lane cover")
	check(under.size()==3 and depth>.1,"Snow over pavement, gravel and grass")
	var soil = land.sample(climb.point(climb.length-62.))
	var resistance = soil.drag()
	var grip = Tire.surface(soil,0.,0.,.4)[Tire.PEAK]
	soil.pressed = .92
	check(soil.drag()<resistance and Tire.surface(soil,0.,0.,.4)[Tire.PEAK]<grip,"Packed tracks roll easier and grip less")

func there_and_back():
	game.mode = 1
	game.visit(fork,climb.junction-22.)
	await frames()
	if not await follow(fork.point(climb.junction-6.),3.6,2.4): return false
	if not await follow(climb.point(2.),3.2,2.5): return false
	var samples = 0
	var packed = 0
	for d in range(6,int(climb.length)-22,3):
		var speed = 6.6 if d>35 and d<climb.length-45. else 3.6
		if not await follow(climb.point(d),speed,4.5 if d>12 else 2.6): return false
		if car.contacts[2].snow>.04:
			samples += 1
			if car.contacts[2].pressed>.2: packed += 1
	print("Packed behind front wheel ",packed," / ",samples)
	check(samples>100 and packed>samples*.4,"Rear tires follow compressed snow")
	var top = climb.length-4.
	if not await follow(climb.point(top-7.,-4.7),3.,2.3): return false
	var at = climb.point(top)
	var facing = climb.frame(top)
	for j in 11:
		var angle = PI*j/10.
		var target = at+facing*Vector3(-6.6*cos(angle),0.,-6.6*sin(angle))
		if not await follow(target,2.4,2.35): return false
	print("Turned around at lake ",car.position)
	if not await follow(climb.point(top-9.,4.),2.7,2.4): return false
	for d in range(int(top)-18,4,-3):
		if not await follow(climb.point(d),5.6 if d>25 else 3.2,4.4 if d>12 else 2.5): return false
	if not await follow(climb.point(1.),3.,2.2): return false
	if not await follow(fork.point(climb.junction-9.),3.,2.8): return false
	for d in range(int(climb.junction)-14,6,-4):
		if not await follow(fork.point(d),6.8 if d>28 else 3.3,4.6): return false
	if not await follow(road.point(fork.START+2.,-2.7),3.,2.): return false
	if not await follow(road.point(fork.START+12.,1.85),3.,2.): return false
	print("Round trip ",car.trip_metres," metres")
	return car.contacts[0].surface_name()=="Asphalt" and car.wheel_gravel.max()<.01 and car.trip_metres>climb.length*2.

func study():
	game.mode = 1
	game.visit(climb,climb.snow_line-216.)
	await capture("patches",-.41,.34,6.6)
	game.visit(climb,climb.snow_line)
	await capture("slush",.28,.3,6.2)
	game.visit(climb,climb.length-190.)
	car.test_gas = .68
	for i in 600:
		var d = climb.curve.get_closest_offset(car.position)
		var to = car.to_local(climb.point(d+5.))
		car.test_steer = clampf(4.85*to.x/to.length_squared()*(1.+.014*car.speed*car.speed)/.53,-1.,1.)
		if d>climb.length-167.: break
		await physics_frame
	car.test_gas = 0.
	car.test_steer = 0.
	car.test_brake = 1.
	await frames(35)
	await capture("tracks",-.32,.38,7.6)
	for i in 3:
		game.mode = 0
		game.mood.message_until = 0
		await capture("snow"+str(i))
		game.mode = 1
		game.visit(climb,climb.length-8.)
		car.test_brake = 0.
		var west = climb.frame(climb.length-8.).inverse()*Vector3.RIGHT
		await capture("lake"+str(i),atan2(west.x,west.z)-.32,.3,7.2)
		game.mood.cycle(game.coast)
		game.visit(climb,climb.length-165.)

func shortcuts():
	for pair in [[KEY_K,fork.point(land.hollow.junction-16.)],[KEY_U,fork.point(climb.junction-17.)],
			[KEY_O,climb.point(climb.snow_line-25.)],[KEY_0,climb.point(climb.length-9.)]]:
		var event = InputEventKey.new()
		event.keycode = pair[0]
		event.pressed = true
		game._input(event)
		await frames(12)
		check(car.position.distance_to(pair[1])<1. and car.parked and car.wheel_load.min()>0.,"Parked shortcut "+OS.get_keycode_string(pair[0]))
	var start = car.position
	await frames(30)
	check(car.position.distance_to(start)<.04,"No slide while parked by the lake")

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames()
	land = road.terrain
	fork = land.fork
	climb = land.climb
	check_route()
	await shortcuts()
	if rendered: await study()
	if not rendered or "--drive" in OS.get_cmdline_user_args():
		check(await there_and_back(),"From gravel to the lake, turn under power and descend to the highway")
	quit(1 if failed else 0)
