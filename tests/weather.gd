extends SceneTree

# Rain, fog, wipers, and a road as slick as it looks.
#   bin/run --headless --fixed-fps 60 --script tests/weather.gd
var game
var failed = false

func check(ok,text):
	print("PASS " if ok else "FAIL ",text)
	if not ok: failed = true

func _initialize():
	game = load("res://mile.tscn").instantiate()
	root.add_child(game)
	begin.call_deferred()

func seconds(t): for i in int(t*60.): await process_frame

func tap(code):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

# Metres it takes to stop from 45 mph, all tires at their limit.
func stop():
	var car = game.car
	car.reset(200.,1.85)
	await physics_frame
	await physics_frame
	car.parked = false
	car.launch_hold = false
	car.linear_velocity = -car.basis.z*20.
	for i in 4: car.unit.omega[i] = 20./car.spec.tire_radius
	await physics_frame
	var from = car.position
	car.test_brake = 1.
	while car.speed>.3: await physics_frame
	car.test_brake = 0.
	return from.distance_to(car.position)

# Drops where the blades can reach.
func covered(glass):
	var count = 0
	for bead in glass.beads:
		for pivot in glass.PIVOTS:
			var d = Vector2(bead.x,bead.y)-pivot
			if d.length()>glass.INNER and d.length()<glass.OUTER and d.angle()<glass.REST and d.angle()>glass.TOP:
				count += 1
				break
	return count

func begin():
	var weather = game.weather
	var car = game.car
	car.test_driver = true
	for i in 4: await physics_frame
	check(weather.kind==0 and weather.rain==0. and weather.soak==0. and not weather.curtain.visible and car.unit.wetness==.4,"A clear evening, with the road as damp as ever")
	var calm = game.coast.env.fog_density
	var damp = await stop()
	tap(KEY_SEMICOLON)
	tap(KEY_SEMICOLON)
	check(weather.kind==2 and weather.name_now()=="Rain","; picks the rain")
	await seconds(3.)
	check(weather.rain>.1 and weather.rain<.9 and weather.soak<1. and weather.curtain.visible,"It comes on gradually, %.2f after three seconds"%weather.rain)
	await seconds(9.)
	check(weather.rain==1. and weather.soak==1. and is_equal_approx(car.unit.wetness,1.),"then pours, and the road is soaked")
	var wet = await stop()
	check(wet>damp*1.08,"Stopping from 45 mph takes %.1f m in the rain, %.1f on a clear evening"%[wet,damp])
	tap(KEY_PERIOD)
	check(is_equal_approx(car.unit.wetness,1.),". can't dry the road while it rains")
	# The wipers.
	var glass = game.dashes[game.chosen].get("glass")
	check(glass!=null and weather.wiping()==1.,"The wipers run by themselves")
	if glass:
		await seconds(2.)
		var swept = covered(glass)
		tap(KEY_APOSTROPHE)
		check(weather.wipers==1 and weather.wiping()==0.,"' switches them off")
		await seconds(12.)
		check(covered(glass)>swept*1.8 and weather.sweep==0.,"and the glass covers over, %d drops in the way instead of %d"%[covered(glass),swept])
		tap(KEY_APOSTROPHE)
		check(weather.wipers==2,"' again keeps them on")
		tap(KEY_APOSTROPHE)
	tap(KEY_SEMICOLON)
	await seconds(10.)
	check(weather.rain==0. and weather.murk==1. and game.coast.env.fog_density>calm*3. and weather.soak>.5,"Then fog, with the road still wet")
	tap(KEY_SEMICOLON)
	check(weather.name_now().begins_with("Changing"),"or let it change by itself")
	var seen = {}
	for i in 60*60*12:
		weather.drift(car,1./60.)
		seen[weather.now] = true
	check(seen.size()>=2,"Twelve minutes of that bring %d kinds"%seen.size())
	weather.choose(0)
	for i in 60*200: weather.drift(car,1./60.)
	game.mood.tint(game.coast)
	check(weather.soak==0. and car.unit.wetness==.4 and weather.rain==0. and is_equal_approx(game.coast.env.fog_density,calm),"It clears, and the road is back exactly where it was")
	car.unit.wetness = 0.
	await seconds(1.)
	check(car.unit.wetness==0.,"Dry pavement stays dry once the weather is done with it")
	quit(1 if failed else 0)
