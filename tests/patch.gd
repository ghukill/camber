extends SceneTree

var game
var car
var failed = false
var rendered = DisplayServer.get_name()!="headless"

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	car = game.car
	car.test_driver = true
	review.call_deferred()

func key(code):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._input(event)

func check(ok,what):
	if not ok: failed = true
	print("PASS " if ok else "FAIL ",what)

func ticks(count):
	for i in count: await physics_frame

func stop():
	car.reset(146.)
	car.automatic = false
	car.test_brake = 0.
	await ticks(48)
	car.shift(0)
	car.toggle_parking_brake()
	car.linear_velocity = game.road.direction(146.)*14.
	car.unit.omega.fill(14./.29)
	car.test_brake = 1.
	var distance = 0.
	var slip = 0.
	for i in 520:
		await physics_frame
		distance += absf(car.speed)/120.
		slip = minf(slip,car.unit.slip.min())
		if i>6 and absf(car.speed)<.12: break
	print(car.unit.condition()," 14 m/s stop ",distance," m, peak slip ",slip," m/s")
	check(slip< -1. and absf(car.speed)<.15 and distance>7. and distance<26.,"Rolling tires transition to slip and arrest the car")
	return distance

func review():
	if rendered: root.size = Vector2i(1440,810)
	# The wheels roll a hair while the body settles. They should then be still.
	await ticks(120)
	check(car.unit.clutch_nm==0. and car.unit.omega.all(func(w): return absf(w)<.002),"Assisted clutch releases at idle")
	key(KEY_PERIOD)
	var wet = await stop()
	key(KEY_PERIOD)
	var dry = await stop()
	check(wet>dry*1.035,"More room to brake on wet pavement")
	key(KEY_PERIOD)
	car.test_brake = 0.
	car.reset(145.)
	await ticks(48)
	car.unit.clutch_input = 1.
	car.test_gas = .68
	await ticks(55)
	check(car.rpm>1650. and car.unit.clutch_nm==0. and absf(car.speed)<.5,"Clutch pedal disconnects flywheel")
	car.unit.clutch_input = 0.
	await ticks(114)
	check(car.speed>1. and car.unit.clutch_nm>0.,"Clutch takes up drive")
	car.unit.parking_mask = 0b0100
	var angles = car.wheel_angles.duplicate()
	car.toggle_parking_brake()
	await ticks(12)
	check(car.wheel_angles[2]==angles[2] and car.wheel_angles[3]!=angles[3],"Single rear cable only arrests its selected wheel")
	car.toggle_parking_brake()
	car.unit.parking_mask = 0b1100
	car.shift(0)
	await ticks(32)
	car.test_gas = 0.
	# Wait for the pedal to return before measuring the free flywheel.
	await ticks(12)
	var rpm = car.rpm
	await ticks(6)
	check(car.rpm>950. and car.rpm<rpm and car.unit.clutch_nm==0.,"Uncoupled flywheel spins down over time")
	key(KEY_I)
	key(KEY_BACKSLASH)
	await ticks(30)
	key(KEY_BACKSLASH)
	var log_file = FileAccess.open(car.telemetry.path,FileAccess.READ)
	if log_file:
		var headings = log_file.get_csv_line()
		var row = log_file.get_csv_line()
		check(headings.size()==33 and row.size()==33 and row[2].to_float()>800. and row[12].to_float()>0.,"CSV has wheel travel and live engine speed")
		log_file.close()
	else: check(false,"CSV opens")
	check(game.inspect_ground,"Contact panel available on original mile")
	if rendered:
		game.mood.message_until = 0
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("/private/tmp/camber-patch.png")==OK,"Captured contact panel")
	quit(1 if failed else 0)
