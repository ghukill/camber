extends SceneTree

# The Eagle on flat ground and up hills, beside itself in 2WD.
const Drive = preload("res://scripts/drive.gd")
const Pad = preload("res://tests/pad.gd")
const Corolla = preload("res://scripts/cars/corolla.gd")
const Eagle = preload("res://scripts/cars/eagle.gd")
const SOILS = {"asphalt":{},"gravel":{"gravel":1.},"mud":{"mud":1.},"snow":{"snow":.06}}
var failed = false
var cars = {}

func _initialize():
	var x = 0.
	for soil in SOILS:
		for kind in ["corolla","two","four"]:
			var car = Drive.new()
			root.add_child(car)
			var track = Pad.Track.new()
			track.terrain.soil = SOILS[soil]
			car.setup(track,Corolla.new() if kind=="corolla" else Eagle.new())
			if kind=="two": car.unit.select(false)
			car.test_driver = true
			car.set_meta("x",x)
			x += 300.
			cars[soil+" "+kind] = car
	go.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func hill(grade):
	var slope = atan(grade)
	PhysicsServer3D.area_set_param(root.world_3d.space,PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR,Vector3(0.,-cos(slope),sin(slope)))

func line_up():
	hill(0.)
	for car in cars.values():
		car.test_gas = 0.
		car.test_brake = 0.
		car.test_steer = 0.
		car.automatic = true
		car.place(Transform3D(Basis.IDENTITY,Vector3(car.get_meta("x"),.6,0.)))
	for i in 150: await physics_frame

# Most slip at each axle, speed after six seconds and time to 60 mph.
func launch(grade,seconds):
	await line_up()
	hill(grade)
	var runs = {}
	for name in cars:
		cars[name].test_gas = 1.
		runs[name] = {"front":0.,"rear":0.,"six":0.,"sixty":INF}
	for i in seconds*120:
		await physics_frame
		for name in cars:
			var car = cars[name]
			var run = runs[name]
			if i>60 and i<360:
				run.front += maxf(car.unit.slip[0],car.unit.slip[1])/300.
				run.rear += maxf(car.unit.slip[2],car.unit.slip[3])/300.
			if i==719: run.six = car.speed*2.237
			if car.speed>26.82: run.sixty = minf(run.sixty,i/120.)
	for name in runs: print("  %-16s front %4.1f rear %4.1f m/s   six seconds %4.1f mph   60 in %.1f s" % [name,runs[name].front,runs[name].rear,runs[name].six,runs[name].sixty])
	return runs

func corner(gas):
	await line_up()
	for car in cars.values():
		car.toggle_parking_brake()
		car.automatic = false
		car.shift(3 if car.mass<1100. else 2)
		car.linear_velocity = Vector3(0.,0.,-15.)
		car.unit.omega.fill(15./car.spec.tire_radius)
		car.unit.engine = 15.*car.ratio(car.gear)*car.spec.final_drive/car.spec.tire_radius
		car.test_gas = gas
	for i in 30: await physics_frame
	var runs = {}
	for name in cars:
		cars[name].test_steer = 1.
		runs[name] = {"g":0.,"lean":0.,"slide":0.,"up":1.}
	for i in 300:
		await physics_frame
		for name in cars:
			var car = cars[name]
			var run = runs[name]
			if i>90: run.g = maxf(run.g,absf(car.angular_velocity.y)*car.linear_velocity.length()/9.81)
			run.lean = maxf(run.lean,rad_to_deg(asin(absf(car.basis.x.y))))
			run.slide = maxf(run.slide,-rad_to_deg(atan2(car.linear_velocity.dot(car.basis.x),absf(car.speed))))
			run.up = minf(run.up,car.basis.y.y)
	for name in runs: print("  %-16s %.2f g   leans %4.1f   tail out %4.1f degrees" % [name,runs[name].g,runs[name].lean,runs[name].slide])
	return runs

func go():
	await line_up()
	var four = cars["asphalt four"]
	check(absf(four.position.y-Eagle.new().stance)<.02 and absf(four.rotation.x)<.01,"Sits level at its own height")
	check(four.rpm>600. and four.rpm<760.,"Idles slowly, %d rpm" % four.rpm)
	print("Full gas on the flat")
	var flat = await launch(0.,14)
	check(flat["gravel two"].rear>2. and flat["gravel two"].front<.3,"2WD spins only the back tires")
	check(flat["gravel four"].front<2. and flat["gravel four"].rear<2.,"4WD puts it down")
	check(flat["gravel four"].six>flat["gravel two"].six+4.,"4WD gets away sooner on gravel")
	check(flat["asphalt two"].sixty>flat["asphalt corolla"].sixty,"Slower than the Corolla to 60 on the road")
	check(flat["asphalt four"].sixty<13.,"But no slug")
	print("Full gas up an 18% grade")
	var steep = await launch(.18,6)
	check(steep["snow four"].six>20. and steep["mud four"].six>15.,"4WD walks up snow and mud")
	check(steep["snow two"].six<12. and steep["mud two"].six<3.,"2WD digs a hole")
	# Nothing trims the power. Every wheel can still break loose.
	print("Full gas up a 45% grade")
	var wall = await launch(.45,6)
	check(wall["mud four"].front>2. and wall["mud four"].rear>2. and cars["mud four"].throttle==1.,"All four spin when it is steep enough")
	for gas in [.25,1.]:
		print("Full lock from 34 mph, gas %d%%" % (gas*100))
		var turn = await corner(gas)
		for name in turn:
			if turn[name].up<.9: check(false,name+" stays on its wheels")
		check(turn["asphalt four"].lean>turn["asphalt corolla"].lean+1. and turn["asphalt four"].lean<14.,"Leans more than the Corolla and stays up")
		if gas<1.: check(turn["asphalt four"].g>.7 and turn["asphalt four"].g<turn["asphalt corolla"].g+.02,"Lets go of the road first")
		if gas==1.: check(turn["gravel two"].slide>turn["gravel four"].slide+8.,"Power brings the tail around in 2WD")
	# A pulled lever locks the back wheels without stalling the engine.
	await line_up()
	var two = cars["asphalt two"]
	two.toggle_parking_brake()
	two.linear_velocity = Vector3(0.,0.,-12.)
	two.unit.omega.fill(12./two.spec.tire_radius)
	two.shift(2)
	for i in 30: await physics_frame
	two.toggle_parking_brake()
	for i in 60: await physics_frame
	check(two.unit.omega[2]==0. and two.unit.omega[0]>5. and two.rpm>500.,"Parking brake locks the back, engine keeps running")
	quit(1 if failed else 0)
