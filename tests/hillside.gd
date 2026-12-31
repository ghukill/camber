extends SceneTree

var road = preload("res://scripts/road.gd").new()
var car = preload("res://scripts/drive.gd").new()
var failed = false

func _initialize():
	road.terrain = preload("res://scripts/ground.gd").new(road)
	root.add_child(car)
	car.setup(road)
	car.test_driver = true
	review.call_deferred()

func ticks(count):
	for i in count: await physics_frame

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func review():
	# Release the launch hold across five different meadow slopes. A
	# stationary car should stay put in first when the grass can hold it.
	for s in [125.,145.,165.,185.,205.]:
		car.reset(s,31.)
		# Let the body settle on its springs first.
		await ticks(150)
		var start = car.position
		car.toggle_parking_brake()
		await ticks(600)
		var drift = car.position.distance_to(start)
		check(car.wheel_grass.min()>.99 and drift<.002,"Station %d, drift %.4f m in five seconds"%[s,drift])
	# Gravity must still be able to roll the car in neutral.
	car.reset(125.,31.)
	await ticks(30)
	car.shift(0)
	car.toggle_parking_brake()
	var start = car.position
	await ticks(240)
	check(car.position.distance_to(start)>.15 and car.parked_pose==null,"Neutral rolls downhill")
	car.test_brake = 1.
	await ticks(240)
	start = car.position
	await ticks(600)
	check(car.position.distance_to(start)<.002,"Foot brake holds on grass")
	car.toggle_parking_brake()
	car.test_brake = 0.
	await ticks(600)
	check(car.position.distance_to(start)<.002,"Parking brake takes over without creep")
	car.shift(1)
	car.toggle_parking_brake()
	car.test_gas = .55
	await ticks(120)
	check(car.speed>.5 and car.parked_pose==null,"Throttle releases hold")
	car.test_gas = 0.
	car.reset(205.,31.)
	await ticks(60)
	car.toggle_parking_brake()
	car.linear_velocity = car.basis.x*2.
	start = car.position
	await ticks(18)
	check(car.position.distance_to(start)>.12 and car.parked_pose==null,"Moving slide stays free")
	quit(1 if failed else 0)
