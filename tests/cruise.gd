extends SceneTree

# Cruise control and lane keeping, with the real physics. Run the parts side
# by side. A part is a car and a place, with a speed in mph and maybe grip:
#   bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- corolla lake 35
#   ... -- eagle sandbox 40 wet        ... -- corolla rules
#   ... -- camry highway 55 out 40000-54000        ... -- corolla lanes
# Add out or back to drive only one way. The highway is long, so give it the
# stations to drive between. Without them it starts at the lake.
const Cruise = preload("res://scripts/cruise.gd")
const MPH = Cruise.MPH
var game
var car
var road
var failed = 0
var heard = ""
# The stretch to drive, from the low station to the high one.
var part = [-INF,INF]

func check(ok,text):
	print("PASS " if ok else "FAIL ",text)
	if not ok: failed += 1

func _initialize():
	var asked = OS.get_cmdline_user_args()
	game = load("res://mile.tscn").instantiate()
	for word in asked:
		if word in ["lake","highway","lanes"]: game.stretch = "olympic"
		if word.contains("-") and word.get_slice("-",0).is_valid_float(): part = [float(word.get_slice("-",0)),float(word.get_slice("-",1))]
	if "lake" in asked: part = [103948.,INF]
	root.add_child(game)
	begin.call_deferred(asked)

func begin(asked):
	for i in 4: await physics_frame
	car = game.car
	road = game.road
	if part[0]<road.terrain.START_PAVING+30.: part[0] = -INF
	if part[1]>road.terrain.END_PAVING-30.: part[1] = INF
	for i in game.garage.size():
		if game.garage[i].name.to_lower().replace(" ","-") in asked and game.chosen!=i: game.take(i)
	car.cruise.said.connect(func(text): heard = text)
	car.test_driver = true
	if "wet" in asked: car.unit.wetness = 1.
	if "rules" in asked: await rules()
	elif "lanes" in asked: await lanes()
	else:
		var mph = 35.
		for word in asked:
			if word.is_valid_float(): mph = float(word)
		for way in [1,-1]:
			if ("back" if way>0 else "out") not in asked: await tour(way,mph)
	quit(1 if failed else 0)

func seconds(t): for i in int(t*Engine.physics_ticks_per_second): await physics_frame

func start(way,mph,side=1.):
	var land = road.terrain
	var s = maxf(part[0],maxf(road.home if not game.stretch else 0.,land.START_PAVING+20.)) if way>0 else minf(part[1],land.END_PAVING-24.)
	car.test_gas = 0.
	car.test_brake = 0.
	car.test_steer = 0.
	car.reset(s,road.lane_at(s)*way*side)
	if way<0: car.pending_pose.basis = car.pending_pose.basis*Basis(Vector3.UP,PI)
	if game.stretch: game.settle_in()
	await physics_frame
	await physics_frame
	car.parked = false
	car.launch_hold = false
	# A rolling start.
	car.linear_velocity = -car.basis.z*mph*MPH
	for i in 4: car.unit.omega[i] = mph*MPH/car.spec.tire_radius
	car.gear = clampi(ceili(mph/13.),1,car.spec.ratios.size()-1)
	for i in 3: await physics_frame

# The whole road, hands off, until it stops itself at the end.
func tour(way,mph):
	await start(way,mph)
	car.cruise.toggle(car)
	car.cruise.target = mph*MPH
	car.cruise.keep_lane(car)
	check(car.cruise.on and car.cruise.lane,"%s: cruise and lane keeping on"%car.spec.name)
	if not car.cruise.lane: return
	var rate = Engine.physics_ticks_per_second
	var wide = 0.
	var top = 0.
	var low = INF
	var slow = INF
	var nods = 0
	var tug = 0.
	var last = 0.
	var swing = 0.
	var side = 0
	var shifts = 0
	var gear = car.gear
	var ticks = 0
	var end = 0.
	var worst = 0.
	var light = 0
	var lifted = 0.
	var slowest = 0.
	while car.cruise.on and ticks<rate*900:
		await physics_frame
		ticks += 1
		var s = road.station(car.position)
		end = (road.terrain.END_PAVING-s) if way>0 else s-road.terrain.START_PAVING
		if (s>part[1] if way>0 else s<part[0]): break
		if ticks<rate*3: continue
		for load_n in car.wheel_load:
			if load_n<=0.:
				light += 1
				lifted = s
		var off = absf(road.offset(car.position)*way-road.lane_at(s,car.cruise.slot))
		if off>wide:
			wide = off
			worst = s
		top = maxf(top,car.speed)
		if car.cruise.goal==car.cruise.target: low = minf(low,car.speed)
		if end>150. and car.speed<slow:
			slow = car.speed
			slowest = s
		if car.gear!=gear: shifts += 1
		gear = car.gear
		if ticks>rate*3 and car.cruise.on: tug = maxf(tug,absf(car.steer-last)*rate)
		last = car.steer
		# Count the times the gas changes its mind by more than a little.
		if absf(car.cruise.pedal-swing)>.12:
			var now = signi(int(signf(car.cruise.pedal-swing)))
			if now!=side: nods += 1
			side = now
			swing = car.cruise.pedal
	var what = "%s %s at %d mph"%[car.spec.name,"out" if way>0 else "back",mph]
	check(wide<.6,"%s: at most %.2f m off line, at %d m"%[what,wide,worst])
	check(top<(mph+4.)*MPH,"%s: %.1f mph at most, %.1f at least at %d, %.1f when nothing was in the way"%[what,top/MPH,slow/MPH,slowest,low/MPH])
	check(light<30,"%s: wheels stay on the road, %d ticks light, at %d"%[what,light,lifted])
	check(tug<.7,"%s: the wheel never jerks, %.2f rad/s. %d shifts, %d changes of pedal in %d s"%[what,tug,shifts,nods,ticks/rate])
	if is_finite(part[1 if way>0 else 0]):
		check(car.cruise.on and car.cruise.lane,"%s: still going after %.1f km. %s"%[what,absf(part[1]-part[0])*.001,heard])
		return
	check(heard=="End of the road" and end>12. and end<30.,"%s: pulls up %.0f m short. %s"%[what,end,heard])
	await seconds(2.)
	check(absf(car.speed)<.1 and car.parked,"%s: and stays there"%what)

func tap(code):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

# Rolling at a steady speed with cruise on, and the lane too if asked.
func cruising(mph,lane=false,side=1.):
	await start(1,mph,side)
	heard = ""
	tap(KEY_O)
	if lane: tap(KEY_U)

func out(): return road.offset(car.position)-road.lane_at(road.station(car.position))

# Two lanes each way. It keeps whichever one you leave it in.
func lanes():
	var cruise = car.cruise
	part = [57000.,INF]
	check(road.extra(57000.)>3. and road.lane_at(57000.,1)-road.lane_at(57000.,0)>3.,"Two lanes each way here")
	await cruising(50,true)
	await seconds(2.)
	check(cruise.slot==1 and absf(out())<.3,"It keeps the right-hand lane")
	for to_left in [true,false]:
		car.test_steer = -.05 if to_left else .05
		var slot = 0 if to_left else 1
		var ticks = 0
		while ticks<1200:
			await physics_frame
			ticks += 1
			var t = road.offset(car.position)
			var s = road.station(car.position)
			if absf(t-road.lane_at(s,slot))<1.2: break
		car.test_steer = 0.
		await seconds(7.)
		var s = road.station(car.position)
		check(cruise.lane and cruise.slot==slot and absf(road.offset(car.position)-road.lane_at(s,slot))<.35,"Steer to the %s lane and it keeps that one, %.2f m off"%["left" if to_left else "right",absf(road.offset(car.position)-road.lane_at(s,slot))])

func rules():
	var cruise = car.cruise
	await start(1,6)
	tap(KEY_O)
	check(not cruise.on and heard=="Cruise needs 10 mph","Not at a walking pace")
	tap(KEY_U)
	check(not cruise.on and heard.begins_with("Set cruise first"),"U by itself only says what to do")
	await cruising(35)
	check(cruise.on and not cruise.lane and cruise.mph()==35 and heard=="Cruise   /   35 mph","O holds the speed you're going, %d mph"%cruise.mph())
	await seconds(4.)
	check(absf(car.speed-35.*MPH)<1. and car.steer==0.,"It holds %.1f mph and leaves the wheel alone"%(car.speed/MPH))
	await cruising(30,true)
	for i in 5: tap(KEY_EQUAL)
	tap(KEY_MINUS)
	check(cruise.mph()==34,"= and − change it one mph at a time")
	await seconds(5.)
	check(absf(car.speed-34.*MPH)<.7,"and the car follows, %.1f mph"%(car.speed/MPH))
	car.test_gas = .9
	await seconds(2.5)
	var fast = car.speed
	check(cruise.on and fast>cruise.target+2.,"Your foot wins, %.1f mph"%(fast/MPH))
	car.test_gas = 0.
	await seconds(9.)
	check(cruise.on and absf(car.speed-34.*MPH)<1.2,"and it settles back to %.1f mph"%(car.speed/MPH))
	# Every way out.
	for way in ["brake","handbrake","neutral","reverse","key","clutch","again","backspace"]:
		await cruising(32,true)
		await seconds(.5)
		var before = cruise.on and cruise.lane
		match way:
			"brake": car.test_brake = .2
			"handbrake": tap(KEY_P)
			"neutral": tap(KEY_N)
			"reverse": tap(KEY_R)
			"key": tap(KEY_K)
			"clutch": car.unit.clutch_input = 1.
			"again": tap(KEY_O)
			"backspace": tap(KEY_BACKSPACE)
		await seconds(.1)
		check(before and not cruise.on and not cruise.lane and not cruise.steering,"Off by way of the %s"%way)
		car.test_brake = 0.
		car.unit.clutch_input = 0.
	await cruising(32,true)
	tap(KEY_E)
	await seconds(1.)
	check(cruise.on and cruise.lane and not car.automatic,"Shifting for yourself doesn't end it")
	car.automatic = true
	# Steer left for a moment, then let go.
	await cruising(35,true)
	await seconds(1.)
	car.test_steer = -.22
	var ticks = 0
	while out()>-1.8 and ticks<400:
		ticks += 1
		await physics_frame
	check(not cruise.steering and cruise.lane and out()<=-1.8,"You can steer out of the lane, %.1f m"%-out())
	car.test_steer = 0.
	var quick = 0.
	var over = 0.
	var back = 0.
	var was = out()
	var rate = Engine.physics_ticks_per_second
	for i in int(rate*9.):
		await physics_frame
		if i>rate*1.5: quick = maxf(quick,absf(out()-was)*rate)
		was = out()
		over = maxf(over,out())
		if back==0. and absf(out())<.3: back = float(i)/rate
	check(back>0. and quick<1.3 and over<.3,"Let go and it eases back in %.1f s, at most %.2f m/s sideways and %.2f m past"%[back,quick,over])
	# All the way off the pavement. The lake has a rail in the way.
	if not game.stretch:
		await cruising(30,true)
		car.test_steer = .3
		ticks = 0
		while cruise.lane and ticks<800:
			ticks += 1
			await physics_frame
		check(not cruise.lane and heard=="Lane keeping off" and absf(road.offset(car.position))>5.,"Off the road it gives up the lane")
		car.test_steer = 0.
	# From the wrong side of the road.
	await cruising(30,true,-1.)
	await seconds(9.)
	check(cruise.lane and absf(out())<.3,"It picks the right-hand lane, %.2f m off"%absf(out()))
	# Out on a back road there is no lane.
	var fork = road.terrain.get("fork")
	if fork:
		game.visit(fork,300.)
		for i in 4: await physics_frame
		car.parked = false
		car.launch_hold = false
		car.linear_velocity = -car.basis.z*7.
		for i in 3: await physics_frame
		tap(KEY_O)
		tap(KEY_U)
		check(cruise.on and not cruise.lane and heard=="No lane to keep here","No lane on The Fork, but cruise works")
		await seconds(3.)
		check(cruise.on and absf(car.speed-cruise.target)<1.,"Holding %.1f mph on gravel"%(car.speed/MPH))
	# A hill too steep for the gear.
	if not car.unit.box:
		await cruising(25)
		car.automatic = false
		car.shift(car.spec.ratios.size()-1)
		await seconds(6.)
		print("     top gear at 25 mph: %.1f mph, %d rpm, pedal %.2f"%[car.speed/MPH,car.rpm,cruise.pedal])
		car.automatic = true
