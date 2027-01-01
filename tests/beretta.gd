extends SceneTree

# The Beretta’s torque converter and three speeds.
const Drive = preload("res://scripts/drive.gd")
const Pad = preload("res://tests/pad.gd")
const Beretta = preload("res://scripts/cars/beretta.gd")
var failed = false
var spot = 0.

func _initialize(): go.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func hill(grade):
	var slope = atan(grade)
	PhysicsServer3D.area_set_param(root.world_3d.space,PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR,Vector3(0.,-cos(slope),sin(slope)))

func fresh(soil={}):
	var car = Drive.new()
	root.add_child(car)
	var track = Pad.Track.new()
	track.terrain.soil = soil
	car.setup(track,Beretta.new())
	car.test_driver = true
	car.place(Transform3D(Basis.IDENTITY,Vector3(spot,.6,0.)))
	spot += 300.
	return car

func seconds(time):
	for i in roundi(time*120): await physics_frame

# Rolling along in D at a steady pace.
func roll(car,pace,gear):
	car.place(Transform3D(Basis.IDENTITY,car.position))
	await seconds(.1)
	car.launch_hold = false
	car.parked = false
	car.automatic = true
	car.gear = gear
	car.linear_velocity = Vector3(0.,0.,-pace)
	car.unit.omega.fill(pace/car.spec.tire_radius)
	car.unit.engine = pace*car.ratio(gear)*car.spec.final_drive/car.spec.tire_radius
	car.unit.box.governor = pace

func go():
	var car = fresh()
	var box = car.unit.box
	await seconds(1.5)
	check(absf(car.position.y-car.spec.stance)<.02 and absf(car.rotation.x)<.01,"Sits level at its own height")
	check(box.lever(car)=="P" and car.speed==0. and absf(car.rpm-car.spec.idle_target)<80.,"Idles in park at %d rpm" % car.rpm)
	car.toggle_parking_brake()
	await seconds(8.)
	check(box.lever(car)=="D" and car.speed>1.3 and car.speed<3.2,"Let off the brake and it creeps, %.1f mph" % (car.speed*2.237))
	car.test_brake = 1.
	await seconds(2.)
	check(absf(car.speed)<.02 and car.rpm>600.,"The brake holds it in D and the engine runs on")
	car.test_gas = 1.
	await seconds(1.5)
	check(absf(car.speed)<.3 and car.rpm>1700. and car.rpm<2500.,"Both feet down, it stalls at %d rpm" % car.rpm)
	car.test_gas = 0.
	await seconds(1.)
	car.test_brake = 0.
	car.test_gas = 1.
	var last = 1
	var shifts = []
	var sixty = INF
	var low = INF
	for i in 1700:
		await physics_frame
		if car.gear!=last: shifts.append(car.speed*2.237)
		last = car.gear
		if car.speed>26.82: sixty = minf(sixty,i/120.)
		if i>60: low = minf(low,car.unit.clutch_nm)
	print("  shifts at %s mph" % [shifts])
	check(shifts.size()==2 and shifts[0]>33. and shifts[1]>62.,"Two shifts, each near the redline")
	check(low>100.,"The power stays on through them")
	check(sixty>9.5 and sixty<12.,"60 mph in %.1f s" % sixty)
	car.test_gas = 0.
	car.test_brake = .5
	for i in 2400:
		await physics_frame
		if absf(car.speed)<.05: break
	await seconds(1.)
	check(car.gear==1 and car.rpm>600.,"Stops in first without stalling")
	await lockup(car)
	await kickdown(car)
	await grades(car)
	await key(car)
	await lever(car)
	quit(1 if failed else 0)

func lockup(car):
	car.test_brake = 0.
	car.test_gas = .2
	await roll(car,22.,3)
	await seconds(3.)
	var turbine = car.speed*car.unit.revs
	check(car.unit.box.lockup==1. and absf(car.rpm-turbine)<60.,"Locks up on the highway, %.0f rpm of slip" % (car.rpm-turbine))
	car.test_brake = .3
	await seconds(.4)
	check(car.unit.box.lockup==0.,"And lets go for the brake")
	car.test_brake = 0.

func kickdown(car):
	car.test_gas = 0.
	await roll(car,20.,3)
	await seconds(1.)
	# Fluttering the gas shouldn’t set it off.
	for i in 4:
		car.test_gas = 1.
		await seconds(.2)
		car.test_gas = 0.
		await seconds(.3)
	check(car.gear==3,"A quick jab at 45 mph holds third")
	car.test_gas = 1.
	await seconds(.8)
	check(car.gear==2 and car.rpm>2900.,"Floor it and it kicks down to second")

func grades(car):
	for grade in [[.05,true],[.3,false]]:
		hill(0.)
		car.test_gas = 0.
		car.place(Transform3D(Basis.IDENTITY,car.position))
		await seconds(1.2)
		hill(grade[0])
		await seconds(.5)
		var from = car.position.z
		check(absf(car.speed)<.02,"Park holds a %d%% hill" % (grade[0]*100))
		car.toggle_parking_brake()
		await seconds(3.)
		var gone = from-car.position.z
		check(gone>.2 if grade[1] else gone<-.2,"In D it %s, %.1f m" % ["creeps up" if grade[1] else "rolls back",gone])
	hill(0.)

func key(car):
	car.test_gas = 0.
	await roll(car,14.,2)
	car.unit.stop()
	await seconds(3.5)
	check(car.unit.box.hold==0. and car.speed>8. and car.rpm<400.,"Engine off, it coasts free")
	car.test_brake = 1.
	await seconds(4.)
	car.test_brake = 0.
	await seconds(1.)
	check(car.unit.box.lever(car)=="P" and absf(car.speed)<.02,"Stopped with the key off, it goes into park")
	car.starter = true
	await seconds(3.)
	car.starter = false
	check(car.unit.running and absf(car.speed)<.02,"Starts in park and stays there")

func lever(car):
	car.test_gas = 1.
	await seconds(2.)
	check(car.unit.box.lever(car)=="D" and car.speed>3.,"Give it gas and it leaves park")
	await roll(car,22.,3)
	car.automatic = false
	car.shift(1)
	check(car.gear==3,"It won’t take first at 49 mph")
	car.shift(2)
	await seconds(1.)
	check(car.gear==2 and car.unit.box.lever(car)=="2","It holds second when you ask")
	car.test_gas = 0.
	car.shift(0)
	await seconds(.6)
	check(car.unit.box.hold==0. and car.unit.box.lever(car)=="N","Neutral lets go")
	car.test_brake = 1.
	await seconds(5.)
	car.test_brake = 0.
	car.shift(-1)
	await seconds(5.)
	check(car.speed<-1. and car.speed>-4.,"Creeps backward in reverse")
