extends SceneTree

# A flat, endless pad with one Corolla on each surface, driven together.
# Targets come from published tests. See docs/milestones/04_CONTACT_PATCH.md.
# LATER marks a target that waits on the tire model. It does not fail the run.
const Drive = preload("res://scripts/drive.gd")
const Ground = preload("res://scripts/ground.gd")
const SOILS = {"asphalt":{},"gravel":{"gravel":1.},"dirt":{"dirt":1.},"grass":{"grass":1.},"needles":{"needles":1.},"mud":{"mud":1.},"snow":{"snow":.06}}
const LOOSE = ["gravel","dirt","grass","needles","snow"]
# Mean deceleration in g, wheels locked from 40 km/h. Noon (1994) and
# Cenek et al. for a dry field, a gravel road and snow.
const SLIDE = {"gravel":[.31,.42],"dirt":[.31,.42],"grass":[.32,.42],"snow":[.18,.28]}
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

func check(ok,what,later=false):
	print("PASS " if ok else ("LATER " if later else "FAIL "),what)
	if not ok and not later: failed = true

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

func launch(gas,help,seconds):
	await line_up()
	var runs = {}
	for soil in cars:
		runs[soil] = {"t20":INF,"t60":INF,"slip":0.}
		cars[soil].test_gas = gas
		cars[soil].test_help = help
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
			if settled: run.slip += maxf(car.unit.slip[0],car.unit.slip[1])/maxf(2.8,car.speed)
	print("Gas %d%%, traction help %s" % [roundi(gas*100),"on" if help else "off"])
	for soil in runs:
		runs[soil].slip /= count
		print("  %-8s 0-20 mph %5.2f s   0-60 mph %5.2f s   wheelspin %3.0f%%" % [soil,runs[soil].t20,runs[soil].t60,runs[soil].slip*100.])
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
			check(g>=SLIDE[soil][0] and g<=SLIDE[soil][1],"%s stops like the measured cars, %.2f to %.2f g" % [soil.capitalize(),SLIDE[soil][0],SLIDE[soil][1]],true)

func review():
	await physics_frame
	var floored = await launch(1.,true,16.)
	var half = await launch(.5,true,8.)
	var raw = await launch(1.,false,6.)
	check(floored.asphalt.t60>9.5 and floored.asphalt.t60<13.,"An ordinary 1.6, 0 to 60 mph in 10 to 12 s or so")
	check(half.asphalt.t20<floored.asphalt.t20*1.6,"Half throttle moves off like it means it")
	for soil in LOOSE:
		check(floored[soil].slip<.4 and raw[soil].slip>.8,"%s hooks up with help and spins without it" % soil.capitalize())
		check(floored[soil].t20<=raw[soil].t20*1.06,"%s is no slower for lifting" % soil.capitalize())
		check(half[soil].t20<floored[soil].t20*1.5,"%s pulls away at half throttle" % soil.capitalize())
	await stop()
	quit(1 if failed else 0)
