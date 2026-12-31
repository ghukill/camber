extends SceneTree

# The Camry with its center differential open and locked, beside the Corolla.
const Drive = preload("res://scripts/drive.gd")
const Pad = preload("res://tests/pad.gd")
const Corolla = preload("res://scripts/cars/corolla.gd")
const Camry = preload("res://scripts/cars/camry.gd")
const SOILS = {"asphalt":{},"gravel":{"gravel":1.},"mud":{"mud":1.},"snow":{"snow":.06}}
var failed = false
var cars = {}

# Level ground with a ditch under the front left wheel, wherever the car goes.
class Ditch extends Pad.Pad:
	var car
	func sample(p):
		var contact = super.sample(p)
		var at = car.global_transform.affine_inverse()*p
		if at.x<0. and at.z<0.: contact.height = -.32
		return contact

func _initialize():
	var x = 0.
	for soil in SOILS:
		for kind in ["corolla","open","lock"]:
			var car = Drive.new()
			root.add_child(car)
			var track = Pad.Track.new()
			track.terrain.soil = SOILS[soil]
			car.setup(track,Corolla.new() if kind=="corolla" else Camry.new())
			car.test_driver = true
			car.set_meta("x",x)
			x += 300.
			cars[soil+" "+kind] = car
			if kind=="lock": car.lock_center()
	go.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func hill(grade):
	var slope = atan(grade)
	PhysicsServer3D.area_set_param(root.world_3d.space,PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR,Vector3(0.,-cos(slope),sin(slope)))

func ready(car,z=0.):
	car.test_gas = 0.
	car.test_brake = 0.
	car.test_steer = 0.
	car.automatic = true
	car.place(Transform3D(Basis.IDENTITY,Vector3(car.get_meta("x"),.6,z)))

func line_up():
	hill(0.)
	for car in cars.values(): ready(car)
	for i in 150: await physics_frame

# Already rolling, in gear.
func roll(car,pace,gear):
	car.toggle_parking_brake()
	car.automatic = false
	car.shift(gear)
	car.linear_velocity = Vector3(0.,0.,-pace)
	car.unit.omega.fill(pace/car.spec.tire_radius)
	car.unit.engine = pace*car.ratio(gear)*car.spec.final_drive/car.spec.tire_radius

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

func bend(gas):
	await line_up()
	for car in cars.values():
		roll(car,15.,3 if car.mass<1100. else 2)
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

func apart(car): return absf(car.unit.omega[2]+car.unit.omega[3]-car.unit.omega[0]-car.unit.omega[1])*.5

func go():
	await line_up()
	var open = cars["asphalt open"]
	var lock = cars["asphalt lock"]
	check(absf(open.position.y-Camry.new().stance)<.02 and absf(open.rotation.x)<.01,"Sits level at its own height")
	check(absf(open.rpm-Camry.new().idle_target)<60.,"Idles at %d rpm" % open.rpm)
	check(open.unit.driven==[0,1,2,3] and not open.unit.joined and lock.unit.joined,"Drives all four, and the button locks the center")
	print("Full gas on the flat")
	var flat = await launch(0.,14)
	check(flat["asphalt open"].sixty>9. and flat["asphalt open"].sixty<13.,"60 mph in %.1f s" % flat["asphalt open"].sixty)
	check(flat["gravel open"].six>flat["gravel corolla"].six+3. and flat["snow open"].six>flat["snow corolla"].six+3.,"Leaves the Corolla behind on gravel and snow")
	print("Full gas up an 18% grade")
	var steep = await launch(.18,6)
	check(steep["snow open"].six>steep["snow corolla"].six+10. and steep["mud open"].six>steep["mud corolla"].six+8.,"Walks up snow and mud")
	check(absf(steep["snow lock"].six-steep["snow open"].six)<2.,"The button changes little when every wheel has the same grip")
	print("Full gas up a 45% grade")
	var wall = await launch(.45,6)
	check(minf(wall["gravel open"].six,wall["mud open"].six)>0. and maxf(wall["gravel corolla"].six,wall["mud corolla"].six)<0.,"Creeps up what the Corolla slides down")
	for gas in [.25,1.]:
		print("Full lock from 34 mph, gas %d%%" % (gas*100))
		var turn = await bend(gas)
		for name in turn:
			if turn[name].up<.9: check(false,name+" stays on its wheels")
		check(turn["asphalt open"].lean<10.5 and turn["asphalt open"].g>.7,"Corners flat enough and holds on")
	await ditch()
	await lever()
	await button()
	quit(1 if failed else 0)

# One wheel hangs in the air. An open center sends everything there.
func ditch():
	print("Front left wheel over a ditch, up a 12% grade")
	await line_up()
	var pair = [cars["gravel open"],cars["gravel lock"]]
	for car in pair:
		var gravel = car.road.terrain.soil
		car.road.terrain = Ditch.new()
		car.road.terrain.car = car
		car.road.terrain.soil = gravel
		ready(car)
	for i in 150: await physics_frame
	hill(.12)
	for car in pair: car.test_gas = 1.
	var from = pair.map(func(car): return car.position.z)
	var spun = [0.,0.]
	for i in 360:
		await physics_frame
		for j in 2: spun[j] = maxf(spun[j],apart(pair[j]))
	var gone = [from[0]-pair[0].position.z,from[1]-pair[1].position.z]
	print("  open %.1f m, axles %.0f rad/s apart   locked %.1f m, %.2f apart   load on the wheel %.0f and %.0f N" % [gone[0],spun[0],gone[1],spun[1],pair[0].wheel_load[0],pair[1].wheel_load[0]])
	check(gone[1]>gone[0]+2. and spun[0]>10. and spun[1]<3.,"Open, it spins. Locked, the back wheels push it out")
	for car in pair:
		var gravel = car.road.terrain.soil
		car.road.terrain = Pad.Pad.new()
		car.road.terrain.soil = gravel
	hill(0.)

# Open, the lever still locks only the back wheels. Locked, it catches all four.
func lever():
	await line_up()
	var pair = [cars["snow open"],cars["snow lock"]]
	for car in pair: roll(car,12.,2)
	for i in 30: await physics_frame
	for car in pair: car.toggle_parking_brake()
	for i in 60: await physics_frame
	var open = pair[0].unit
	var lock = pair[1].unit
	check(open.omega[2]==0. and open.omega[0]>5. and pair[0].rpm>500.,"Handbrake locks the back, the front rolls and the engine runs")
	check(lock.omega[2]==0. and absf(lock.omega[0]+lock.omega[1])<4.,"Locked in the center, it drags the front down too")

# The collar waits for the two driveshafts to agree.
func button():
	await line_up()
	var car = cars["snow open"]
	roll(car,8.,1)
	car.unit.omega = [90.,90.,27.,27.]
	check(car.lock_center() and not car.unit.joined,"Pressed with the front wheels spinning")
	await physics_frame
	check(not car.unit.joined,"It waits")
	for i in 240:
		await physics_frame
		if car.unit.joined: break
	check(car.unit.joined,"Then slides home")
	for i in 20: await physics_frame
	check(apart(car)<.5,"And front and rear turn together")
	car.lock_center()
	await physics_frame
	await physics_frame
	check(not car.unit.joined,"Press again to let go")
	check(not cars["snow corolla"].lock_center(),"The Corolla has no button")
