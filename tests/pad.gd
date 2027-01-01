extends SceneTree

# A flat, endless pad with one Corolla on each surface, driven together.
# Targets come from published tests. See docs/milestones/04_CONTACT_PATCH.md.
const Drive = preload("res://scripts/drive.gd")
const Ground = preload("res://scripts/ground.gd")
const Scrub = preload("res://scripts/scrub.gd")
const SOILS = {"asphalt":{},"gravel":{"gravel":1.},"dirt":{"dirt":1.},"grass":{"grass":1.},"needles":{"needles":1.},"mud":{"mud":1.},"snow":{"snow":.06}}
const LOOSE = ["gravel","dirt","grass","needles","snow"]
# Speed in mph after six seconds with W held up a 12% grade, from rest.
# These floors are ours. Holding W should still get you up. Fluttering is quicker.
const CLIMB = {"asphalt":25.,"gravel":19.,"dirt":19.,"grass":12.,"needles":10.,"mud":1.5,"snow":13.}
# Deceleration in g with the wheels locked at speed. Noon (1994) and Cenek
# et al. measured whole stops from 40 km/h. We match them over the first
# second from 60 mph, then let the tires bite harder than that as they slow.
const SLIDE = {"gravel":[.31,.46],"dirt":[.31,.46],"grass":[.32,.46],"snow":[.18,.32]}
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
	var home = 56.
	var terrain = Pad.new()
	func station(p): return -p.z
	func offset(_p): return 0.
	func height(_p): return 0.
	func extra(_s): return 0.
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
	await roll_in(26.82)
	for car in cars.values():
		car.test_brake = 1.
		car.toggle_parking_brake()
	# Leave out the air drag, which is small at the speed they measured.
	var air = 0.
	for i in 120:
		await physics_frame
		air += .42*pow(cars.grass.speed,2)/1030./9.81/120.
	print("Every brake on, first second from 60 mph, without %.2f g of air drag" % air)
	for soil in cars:
		var g = (26.82-cars[soil].linear_velocity.length())/9.81-air
		print("  %-8s %.2f g" % [soil,g])
		if soil in SLIDE:
			check(g>=SLIDE[soil][0] and g<=SLIDE[soil][1],"%s skims at speed, %.2f to %.2f g" % [soil.capitalize(),SLIDE[soil][0],SLIDE[soil][1]])
	# A quarter of the meadow is steeper than 30%.
	await roll_in(4.47)
	hill(-.3)
	var distance = {}
	for soil in cars:
		distance[soil] = 0.
		cars[soil].test_brake = 1.
		cars[soil].toggle_parking_brake()
	for i in 480:
		await physics_frame
		for soil in cars: distance[soil] += cars[soil].linear_velocity.length()/120.
	print("Every brake on, 10 mph down a 30% grade")
	for soil in cars:
		print("  %-8s %.1f m" % [soil,distance[soil]])
		check(distance[soil]<4. and cars[soil].linear_velocity.length()<.05,"%s bites and holds the hill" % soil.capitalize())
	hill(0.)

# Lift off at 9 mph in gear and wait. The car should stop by itself on level
# ground and gentle hills, and run on only where it is steep or slippery.
func roll_out():
	for grade in [0.,-.05,-.12,-.25]:
		await roll_in(4.02)
		hill(grade)
		var time = {}
		for soil in cars:
			cars[soil].gear = 2
			cars[soil].toggle_parking_brake()
			cars[soil].parked = false
			time[soil] = INF
		for i in 840:
			await physics_frame
			for soil in cars:
				if absf(cars[soil].speed)<.1: time[soil] = minf(time[soil],i/120.)
		print("Foot off at 9 mph, %d%% downhill" % roundi(-grade*100.))
		for soil in cars: print("  %-8s stops in %.1f s, then %.2f mph" % [soil,time[soil],cars[soil].speed*2.237])
		if grade==0.: check(time.values().max()<4.,"Stops soon by itself on the level")
		if grade==-.05: check(time.asphalt<5. and time.grass<4.,"Stops on a gentle hill too")
		if grade==-.12: check(time.snow>5.,"Snow on a hill keeps it rolling")
		if grade==-.25: check(time.asphalt==INF and time.snow==INF,"A steep hill keeps it rolling")
	hill(0.)

# Foot brake alone. The car should stop short in town and on a trail.
func slam():
	await roll_in(6.71)
	var time = {}
	for car in cars.values(): car.test_brake = 1.
	for i in 240:
		await physics_frame
		for soil in cars:
			if not time.has(soil) and cars[soil].speed<.1: time[soil] = i/120.
	print("Slam the foot brake at 15 mph")
	for soil in cars:
		print("  %-8s %.2f s" % [soil,time.get(soil,INF)])
		check(time.get(soil,INF)<(.65 if soil=="asphalt" else (.85 if soil=="snow" else .7)),"%s stops short" % soil.capitalize())
	# Locked mid-turn, the back still comes around.
	await roll_in(13.4)
	for car in cars.values(): car.test_steer = .7
	for i in 30: await physics_frame
	for car in cars.values(): car.test_brake = 1.
	var out = 0.
	for i in 240:
		await physics_frame
		var way = cars.asphalt.linear_velocity
		if way.length()>1.: out = maxf(out,rad_to_deg((-cars.asphalt.basis.z).angle_to(way)))
	print("Lock up mid-turn at 30 mph. Tail comes out %.0f degrees" % out)
	check(out>20. and out<60.,"A lockup still swings the tail")

# The nose dives, swings back past level and comes to rest.
func settle():
	await line_up()
	for i in 120: await physics_frame
	var level = cars.asphalt.basis.z.y
	await roll_in(8.94)
	cars.asphalt.test_brake = 1.
	var dive = 0.
	var back = 0.
	for i in 480:
		await physics_frame
		var pitch = rad_to_deg(cars.asphalt.basis.z.y-level)
		dive = maxf(dive,pitch)
		back = minf(back,pitch)
	var spot = cars.asphalt.position
	for i in 240: await physics_frame
	print("Stop from 20 mph. Nose dives %.2f degrees, rocks back %.2f" % [dive,-back])
	check(dive>2.8 and dive<5. and back< -.3 and cars.asphalt.position==spot,"The body rocks over planted tires, then rests")

func turn():
	await roll_in(13.4)
	for i in 30: await physics_frame
	check(Scrub.levels(cars.asphalt).length()<.02,"Tires roll quietly in a straight line")
	var heard = Vector3.ZERO
	var held = {}
	for soil in cars:
		cars[soil].test_steer = 1.
		held[soil] = [0.,0.]
	var lean = 0.
	var swing = []
	for i in 180:
		await physics_frame
		heard = heard.max(Scrub.levels(cars.asphalt))
		lean = maxf(lean,absf(rad_to_deg(cars.asphalt.basis.x.y)))
		swing.append(absf(cars.asphalt.angular_velocity.y))
		for soil in cars:
			var car = cars[soil]
			if i>=90: held[soil][0] += absf(car.angular_velocity.y)*car.linear_velocity.length()/9.81/90.
			held[soil][1] = maxf(held[soil][1],absf(rad_to_deg(atan2(car.linear_velocity.dot(car.basis.x),maxf(1.,car.speed)))))
	print("Full lock from 30 mph")
	for soil in cars: print("  %-8s %.2f g   body slides %4.1f degrees" % [soil,held[soil][0],held[soil][1]])
	var answer = 0
	while swing[answer]<.8*swing.max(): answer += 1
	print("  Answers the wheel in %.2f s and leans %.1f degrees" % [answer/120.,lean])
	print("  Scrub, sing, dig ",heard)
	check(heard.x>.3 and heard.x>heard.y,"Tires scrub in a hard corner before they slide")
	check(answer<30 and lean>7. and lean<10.5,"Turns in at once and leans into it")
	check(held.asphalt[0]>.8 and held.asphalt[0]<1.05,"Asphalt corners harder than the real car, but not like a racer")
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

# Pull the handbrake for 0.4 s mid-turn, then steer into the slide with the
# reactions of a person. The tail should come out and come back.
func flick():
	await roll_in(13.4)
	var seen = {}
	var out = {}
	var left = {}
	for soil in cars:
		seen[soil] = []
		out[soil] = 0.
	for i in 420:
		for soil in cars:
			var car = cars[soil]
			var tail = rad_to_deg(atan2(car.linear_velocity.dot(car.basis.x),maxf(1.,car.speed)))
			out[soil] = maxf(out[soil],absf(tail))
			left[soil] = absf(tail)
			seen[soil].append(tail+rad_to_deg(car.angular_velocity.y)*.25)
			var noticed = seen[soil][maxi(0,i-24)]
			car.test_steer = 1. if i<72 else (0. if absf(noticed)<5. else signf(noticed))
			car.launch_hold = false
			car.parked = i>=18 and i<66
		await physics_frame
	for soil in ["asphalt","gravel","grass"]:
		print("  %-8s tail comes out %.0f degrees, ends at %.0f" % [soil,out[soil],left[soil]])
		check(out[soil]>12. and out[soil]<60. and left[soil]<8.,"%s lets you flick it and catch it" % soil.capitalize())

func review():
	await physics_frame
	var floored = await launch(1.,16.)
	var half = await launch(.5,8.)
	# The real car took a rough 10 to 12 s. Ours sits at the eager end.
	check(floored.asphalt.t60>8.5 and floored.asphalt.t60<11.,"A keen 1.6, 0 to 60 mph in about 10 s")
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
	await slam()
	await settle()
	await roll_out()
	await turn()
	await flick()
	quit(1 if failed else 0)
