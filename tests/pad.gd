extends SceneTree

# A flat, endless pad with one Corolla on each surface, driven together.
# Targets come from published tests. See docs/milestones/04_CONTACT_PATCH.md.
const Drive = preload("res://scripts/drive.gd")
const Ground = preload("res://scripts/ground.gd")
const SOILS = {"asphalt":{},"gravel":{"gravel":1.},"dirt":{"dirt":1.},"grass":{"grass":1.},"needles":{"needles":1.},"mud":{"mud":1.},"snow":{"snow":.06}}
const LOOSE = ["gravel","dirt","grass","needles","snow"]
# Speed in mph after six seconds with W held up a 12% grade, from rest.
# These floors are ours. Holding W should still get you up. Fluttering is quicker.
const CLIMB = {"asphalt":25.,"gravel":19.,"dirt":19.,"grass":12.,"needles":10.,"mud":1.5,"snow":13.}
# Mean deceleration in g, wheels locked from 40 km/h. Noon (1994) and
# Cenek et al. for a dry field, a gravel road and snow.
const SLIDE = {"gravel":[.31,.44],"dirt":[.31,.44],"grass":[.32,.44],"snow":[.18,.3]}
var cars = {}
var failed = false

class Marks:
	var last = [null,null,null,null]
	func read(_p): return 0.
	func roll(_i,_p,_load): pass

class Pad:
	var tracks = Marks.new()
	var soil = {}
	func sample(_p):
		var contact = Ground.Contact.new()
		contact.normal = Vector3.UP
		for layer in soil: contact.set(layer,soil[layer])
		return contact
	func edge_force(_p,_velocity): return Vector3.ZERO

class Track:
	const RESURFACED = []
	var terrain = Pad.new()
	func offset(_p): return 0.
	func height(_p): return 0.
	func frame(_s): return Basis.IDENTITY
	func point(s,t=0.,h=0.): return Vector3(t,h,-s)

func _initialize():
	for soil in SOILS:
		var track = Track.new()
		track.terrain.soil = SOILS[soil]
		var car = Drive.new()
		root.add_child(car)
		car.setup(track)
		car.test_driver = true
		cars[soil] = car
	review.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

# Tilting gravity on a flat pad is the same as driving up a grade.
func hill(grade):
	var slope = atan(grade)
	PhysicsServer3D.area_set_param(root.world_3d.space,PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR,Vector3(0.,-cos(slope),sin(slope)))

func line_up():
	var x = 0.
	for car in cars.values():
		car.test_gas = 0.
		car.test_brake = 0.
		car.test_steer = 0.
		car.automatic = true
		car.place(Transform3D(Basis.IDENTITY,Vector3(x,.51,0.)))
		x += 60.
	for i in 90: await physics_frame

func launch(gas,seconds):
	await line_up()
	var runs = {}
	for soil in cars:
		runs[soil] = {"t20":INF,"t60":INF,"slip":0.,"at6":0.,"lifted":false}
		cars[soil].test_gas = gas
	var count = 0
	for i in int(seconds*120):
		await physics_frame
		# Skip the first half second while the clutch comes in.
		var settled = i>60 and i<360
		count += int(settled)
		for soil in cars:
			var car = cars[soil]
			var run = runs[soil]
			if car.speed>8.94: run.t20 = minf(run.t20,i/120.)
			if car.speed>26.82: run.t60 = minf(run.t60,i/120.)
			if i==719: run.at6 = car.speed*2.237
			if i>20 and car.throttle<gas: run.lifted = true
			if settled: run.slip += maxf(car.unit.slip[0],car.unit.slip[1])/maxf(2.8,car.speed)
	print("Gas %d%%" % roundi(gas*100))
	for soil in runs:
		runs[soil].slip /= count
		print("  %-8s 0-20 mph %5.2f s   0-60 mph %5.2f s   6 s %4.1f mph   wheelspin %3.0f%%" % [soil,runs[soil].t20,runs[soil].t60,runs[soil].at6,runs[soil].slip*100.])
	return runs

func roll_in(speed):
	await line_up()
	for car in cars.values():
		car.toggle_parking_brake()
		car.shift(0)
		car.linear_velocity = Vector3(0.,0.,-speed)
		car.unit.omega.fill(speed/.29)

func stop():
	await roll_in(11.11)
	var distance = {}
	for soil in cars:
		cars[soil].test_brake = 1.
		distance[soil] = 0.
	for i in 720:
		await physics_frame
		for soil in cars: distance[soil] += absf(cars[soil].speed)/120.
	print("Full braking from 40 km/h")
	for soil in cars:
		var g = 11.11*11.11/(2.*9.81*distance[soil])
		print("  %-8s %5.1f m   %.2f g" % [soil,distance[soil],g])
		if soil in SLIDE:
			check(g>=SLIDE[soil][0] and g<=SLIDE[soil][1],"%s stops like the measured cars, %.2f to %.2f g" % [soil.capitalize(),SLIDE[soil][0],SLIDE[soil][1]])

func turn():
	await roll_in(13.4)
	var held = {}
	for soil in cars:
		cars[soil].test_steer = 1.
		held[soil] = [0.,0.]
	for i in 180:
		await physics_frame
		for soil in cars:
			var car = cars[soil]
			if i>=90: held[soil][0] += absf(car.angular_velocity.y)*car.linear_velocity.length()/9.81/90.
			held[soil][1] = maxf(held[soil][1],absf(rad_to_deg(atan2(car.linear_velocity.dot(car.basis.x),maxf(1.,car.speed)))))
	print("Full lock from 30 mph")
	for soil in cars: print("  %-8s %.2f g   body slides %4.1f degrees" % [soil,held[soil][0],held[soil][1]])
	check(held.asphalt[0]>.7 and held.asphalt[0]<.95,"Asphalt corners like an ordinary car")
	check(held.gravel[1]>held.asphalt[1]+2. and held.gravel[1]<25.,"Gravel slides wider without spinning around")

# Hold W, or tap it about three times a second, up a hill for six seconds.
func flutter():
	var result = {}
	for style in ["hold","tap"]:
		await line_up()
		var highest = 0
		for i in 720:
			for car in cars.values(): car.test_gas = 1. if style=="hold" or i%36<24 else 0.
			await physics_frame
			for car in cars.values(): highest = maxi(highest,car.gear)
		for soil in cars: result[soil+style] = cars[soil].speed*2.237
		if style=="tap": check(highest==1,"Shift assist holds first through a flutter")
	for soil in cars: print("  %-8s held %4.1f mph   fluttered %4.1f mph" % [soil,result[soil+"hold"],result[soil+"tap"]])
	for soil in ["grass","needles","snow"]:
		check(result[soil+"tap"]>result[soil+"hold"]*1.3,"%s rewards fluttering" % soil.capitalize())

func review():
	await physics_frame
	var floored = await launch(1.,16.)
	var half = await launch(.5,8.)
	check(floored.asphalt.t60>9.5 and floored.asphalt.t60<13.,"An ordinary 1.6, 0 to 60 mph in 10 to 12 s or so")
	check(half.asphalt.t20<floored.asphalt.t20*1.6,"Half throttle moves off like it means it")
	check(floored.values().all(func(run): return not run.lifted),"Nothing lifts the pedal but the driver")
	for soil in LOOSE: check(floored[soil].slip>.25,"%s spins the front tires with W held" % soil.capitalize())
	print("Up a 12% grade")
	hill(.12)
	var climb = await launch(1.,6.)
	print("Up an 18% grade")
	hill(.18)
	await flutter()
	hill(0.)
	for soil in CLIMB: check(climb[soil].at6>CLIMB[soil],"%s climbs, past %d mph in 6 s" % [soil.capitalize(),CLIMB[soil]])
	await stop()
	await turn()
	quit(1 if failed else 0)
