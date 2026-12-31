extends SceneTree

var game
var car
var failed = false

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	car = game.car
	run.call_deferred()

func verify(condition,description):
	print("PASS " if condition else "FAIL ", description)
	if not condition: failed = true

func press(key,down=true):
	var event = InputEventKey.new()
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(key):
	press(key)
	press(key,false)

func park(s,side):
	game.car.reset(s,side)
	game.last_turnout = -300.
	game.passing = false
	game.traffic = s+190.

func ticks(count):
	for i in count: await physics_frame

func run():
	await ticks(60)
	verify(car.parked and abs(car.speed)<.01,"Starts parked")
	for mode in [2,0,1]:
		tap(KEY_V)
		verify(game.display_mode==mode and game.get_node("Display").visible==(mode!=0),"Display mode %d"%mode)
	tap(KEY_B)
	verify(game.mood.opened,"Blue Hour panel opens")
	for i in game.mood.NAMES.size():
		tap(KEY_MINUS)
		verify(game.mood.values[i]==game.mood.DEFAULTS[i]-5,"Adjust "+game.mood.NAMES[i])
		tap(KEY_BRACKETRIGHT)
	verify(game.coast.surf.get_shader_parameter("wetness")<.4 and game.coast.lamps[0].light_energy<9,"Tuning reaches shader and lights")
	tap(KEY_0)
	tap(KEY_B)
	verify(not game.mood.opened and game.mood.values==game.mood.DEFAULTS,"Reset and close Blue Hour panel")
	tap(KEY_J)
	await ticks(4)
	verify(game.high_beam and game.coast.lamps[0].spot_range>70 and game.coast.surf.get_shader_parameter("high_beam"),"High beams on pavement and scenery")
	tap(KEY_J)
	tap(KEY_TAB)
	verify(game.mood.look==1 and game.coast.ridges.get_shader_parameter("hour")==1,"Last Ferry")
	tap(KEY_B)
	var path = "user://test-light-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	game.mood.path = path
	tap(KEY_MINUS)
	tap(KEY_U)
	tap(KEY_0)
	verify(game.mood.values==game.mood.FACTORY[1],"Restore without overwriting")
	tap(KEY_O)
	verify(game.mood.values[0]==game.mood.FACTORY[1][0]-5,"Recall saved light")
	tap(KEY_TAB)
	verify(game.mood.look==2 and game.mood.values==game.mood.FACTORY[2],"First Light has its own settings")
	tap(KEY_MINUS)
	tap(KEY_U)
	var restored = preload("res://scripts/blue_hour.gd").new(path)
	verify(restored.session==game.mood.session,"Multiple saved looks survive a fresh load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	game.mood.path = ""
	tap(KEY_TAB)
	tap(KEY_B)
	verify(not game.map.visible,"Map starts folded")
	tap(KEY_M)
	verify(game.map.visible and car.automatic,"M unfolds the map and leaves the gearbox alone")
	while not game.map.sheet: await ticks(2)
	var paper = game.map.sheet.get_image()
	var there = func(p): return paper.get_pixelv(Vector2i(game.map.flat(p)/game.map.GRAIN))
	var lake = there.call(Vector3(-730.,0.,-82.))
	var field = there.call(Vector3(-100.,0.,-300.))
	verify(lake.b>lake.r and field.r>field.b,"Lake and land in the right places")
	var land = game.road.terrain
	verify(Rect2(Vector2.ZERO,game.map.SHEET.size).has_point(game.map.flat(car.position)) and game.map.on_sheet(land.climb.point(400.)).x<game.map.on_sheet(car.position).x,"The car and the mountain are on the sheet, west to the left")
	tap(KEY_H)
	verify(game.help and not game.map.visible,"One sheet at a time")
	tap(KEY_M)
	tap(KEY_ESCAPE)
	verify(not game.help and not game.map.visible,"Esc folds it")
	park(185.,28.)
	await ticks(100)
	var spot = car.position
	verify(abs(game.road.offset(spot)-28.)<.1 and game.passing and game.passing_s<185.,"Parked in the meadow, traffic coming")
	await ticks(900)
	verify(game.passing_s>185. and car.position.distance_to(spot)<.01,"Traffic passes stationary car")
	tap(KEY_ENTER)
	await ticks(20)
	verify(abs(car.position.z+56.)<.05,"Restart")
	tap(KEY_R)
	await ticks(52)
	press(KEY_W)
	await ticks(120)
	verify(car.gear==-1 and car.speed < -1,"Reverse")
	tap(KEY_N)
	await ticks(86)
	verify(car.gear==0 and car.speed<-.7 and car.rpm>5000,"Rev in neutral while rolling backward")
	tap(KEY_E)
	verify(car.gear==1 and car.speed<-.7,"Select first during rollback")
	await ticks(148)
	verify(car.speed>.5 and car.unit.slip[0]>2.,"Clutch catches and spins the front tires forward")
	press(KEY_W,false)
	# A full burnout has a spinning flywheel to bleed off first.
	await ticks(96)
	verify(car.speed>.5 and absf(car.unit.slip[0])<.5,"Lift and the tires grip")
	press(KEY_W)
	await ticks(12)
	tap(KEY_E)
	tap(KEY_E)
	tap(KEY_Q)
	verify(car.gear==2,"Interrupt an unfinished shift")
	tap(KEY_R)
	verify(car.gear==-1 and car.speed>.5,"Select reverse while moving forward")
	press(KEY_W,false)
	tap(KEY_T)
	tap(KEY_ENTER)
	await ticks(45)
	tap(KEY_T)
	press(KEY_W)
	await ticks(240)
	verify(car.speed>3 and car.gear==1 and not car.automatic,"Manual launch")
	var angles = car.wheel_angles.duplicate()
	tap(KEY_P)
	await ticks(24)
	verify(car.rear_locked and car.throttle>.9 and not car.braking,"Latched handbrake allows throttle")
	verify(car.wheel_angles[2]==angles[2] and car.wheel_angles[3]==angles[3],"Both rear wheels locked")
	verify(car.wheel_angles[0]!=angles[0] and car.wheel_angles[1]!=angles[1],"Front wheels still rolling")
	tap(KEY_P)
	await ticks(12)
	verify(not car.rear_locked and car.wheel_angles[2]!=angles[2],"Release rear wheels")
	press(KEY_W,false)
	# Let the pedal come up and the drive go slack before timing the brake.
	await ticks(18)
	press(KEY_SPACE)
	var entry_speed = car.speed
	await ticks(72)
	verify(car.rear_locked and car.speed<entry_speed-1,"Momentary rear lock slows the car")
	press(KEY_SPACE,false)
	press(KEY_W)
	for g in range(2,6):
		tap(KEY_E)
		await ticks(46)
		verify(car.gear==g,"Manual gear %d"%g)
	press(KEY_W,false)
	tap(KEY_Q)
	await ticks(46)
	verify(car.gear==4,"Downshift")
	press(KEY_S)
	await ticks(380)
	verify(abs(car.speed)<.1,"Brake to stop")
	press(KEY_S,false)
	tap(KEY_F)
	tap(KEY_L)
	await ticks(40)
	verify(game.heat==3 and not game.coast.lamps[0].visible,"Fan and headlights")
	quit(1 if failed else 0)
