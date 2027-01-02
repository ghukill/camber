extends SceneTree

# The six later cars, driven side by side on an endless pad. Published numbers
# and how far each may stray from them are in docs/SIX_CARS.md.
const Drive = preload("res://scripts/drive.gd")
const Pad = preload("res://tests/pad.gd")
# Seconds to 60 mph, sideways g, turning circle in metres at the middle of the
# car, and mph after six seconds up a 12% grade on snow.
const WANT = {
	"volvo240":{"sixty":[11.,14.],"grip":[.76,.9],"circle":[7.5,8.8],"snow":[11.,22.]},
	"volvo940":{"sixty":[8.2,9.8],"grip":[.8,.95],"circle":[7.8,9.2],"snow":[11.,22.]},
	"forester":{"sixty":[8.6,10.4],"grip":[.78,.92],"circle":[8.8,10.4],"snow":[28.,40.]},
	"impreza":{"sixty":[10.,12.5],"grip":[.78,.92],"circle":[8.6,10.2],"snow":[22.,36.]},
	"van":{"sixty":[10.,12.5],"grip":[.66,.8],"circle":[10.6,12.6],"snow":[10.,22.]},
	"tiguan":{"sixty":[7.5,9.],"grip":[.85,1.],"circle":[9.6,11.4],"snow":[30.,46.]},
}
var cars = {}
var failed = false

func _initialize(): go.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func within(value,span): return value>=span[0] and value<=span[1]

func seconds(time):
	for i in roundi(time*120): await physics_frame

func hill(grade):
	var slope = atan(grade)
	PhysicsServer3D.area_set_param(root.world_3d.space,PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR,Vector3(0.,-cos(slope),sin(slope)))

func rest(soil={}):
	hill(0.)
	for car in cars.values():
		car.road.terrain.soil = soil
		car.test_gas = 0.
		car.test_brake = 0.
		car.test_steer = 0.
		car.automatic = true
		car.place(Transform3D(Basis.IDENTITY,Vector3(car.position.x,car.spec.stance+.02,0.)))
	await seconds(1.3)

# Rolling along in gear at a steady pace.
func roll(pace,gear):
	for car in cars.values():
		if car.parked: car.toggle_parking_brake()
		car.launch_hold = false
		car.gear = mini(gear,car.spec.ratios.size()-1)
		car.linear_velocity = Vector3(0.,0.,-pace)
		car.unit.omega.fill(pace/car.spec.tire_radius)
		car.unit.engine = pace*car.ratio(car.gear)*car.spec.final_drive/car.spec.tire_radius
		if car.unit.box: car.unit.box.governor = pace

func go():
	var x = 0.
	for name in WANT:
		var car = Drive.new()
		root.add_child(car)
		car.setup(Pad.Track.new(),load("res://scripts/cars/%s.gd"%name).new())
		car.test_driver = true
		car.position.x = x
		x += 400.
		cars[name] = car
	await rest()
	for name in cars:
		var car = cars[name]
		check(absf(car.position.y-car.spec.stance)<.02 and absf(car.rotation.x)<.01 and absf(car.rpm-car.spec.idle_target)<80.,"%s sits level and idles at %d rpm"%[car.spec.title,car.rpm])
	await creep()
	await run()
	await corner()
	await circle()
	await snow()
	await boost()
	quit(1 if failed else 0)

func creep():
	for car in cars.values(): if car.parked: car.toggle_parking_brake()
	await seconds(6.)
	for name in cars:
		var car = cars[name]
		if car.unit.box: check(car.speed>.8 and car.speed<3.2,"%s creeps in D, %.1f mph"%[name,car.speed*2.237])
		else: check(absf(car.speed)<.1,"%s waits for you"%name)

func run():
	await rest()
	var sixty = {}
	var stop = {}
	for car in cars.values(): car.test_gas = 1.
	for i in 1900:
		await physics_frame
		for name in cars: if cars[name].speed>26.82 and not sixty.has(name): sixty[name] = i/120.
	for car in cars.values():
		car.test_gas = 0.
		car.test_brake = 1.
	var from = {}
	for i in 1500:
		await physics_frame
		for name in cars:
			var car = cars[name]
			if car.speed<26.82 and not from.has(name): from[name] = car.position.z
			if car.speed<.1 and not stop.has(name): stop[name] = from[name]-car.position.z
	for name in cars:
		check(within(sixty.get(name,99.),WANT[name].sixty),"%s reaches 60 mph in %.1f s"%[name,sixty.get(name,99.)])
		check(within(stop.get(name,99.),[32.,48.]) and cars[name].rpm>500.,"%s stops from there in %.0f m, still running"%[name,stop.get(name,99.)])

# Full lock at 55 mph. They should lean, hold on, and keep their feet down.
func corner():
	await rest()
	roll(24.6,2)
	for car in cars.values():
		car.test_steer = 1.
		car.test_gas = .35
	var grip = {}
	var lean = {}
	var was = {}
	for i in 420:
		await physics_frame
		for name in cars:
			var car = cars[name]
			lean[name] = maxf(lean.get(name,0.),absf(rad_to_deg(car.rotation.z)))
			if i%12==0:
				if i>120: grip[name] = maxf(grip.get(name,0.),(car.linear_velocity-was[name]).length()/.981)
				was[name] = car.linear_velocity
	for name in cars: check(within(grip[name],WANT[name].grip) and lean[name]<13.,"%s holds %.2f g and leans %.1f degrees"%[name,grip[name],lean[name]])

func circle():
	await rest()
	roll(2.5,1)
	var span = {}
	for car in cars.values(): car.test_steer = 1.
	for i in 1500:
		await physics_frame
		for name in cars:
			var car = cars[name]
			car.test_gas = .12 if car.speed<2.6 else 0.
			var at = car.position.x
			if i==200: span[name] = [at,at]
			if i>200: span[name] = [minf(span[name][0],at),maxf(span[name][1],at)]
	for name in cars: check(within(span[name][1]-span[name][0],WANT[name].circle),"%s turns around in %.1f m"%[name,span[name][1]-span[name][0]])

func snow():
	await rest({"snow":.06})
	hill(.12)
	for car in cars.values(): car.test_gas = 1.
	await seconds(6.)
	for name in cars: check(within(cars[name].speed*2.237,WANT[name].snow),"%s climbs in the snow, %d mph after six seconds"%[name,cars[name].speed*2.237])
	# Floor it in a bend. Rear drive swings out, all-wheel drive doesn’t.
	await rest({"snow":.06})
	roll(10.,1)
	for car in cars.values(): car.test_steer = .7
	await seconds(.8)
	var slid = {}
	for car in cars.values(): car.test_gas = 1.
	for i in 360:
		await physics_frame
		for name in cars:
			var car = cars[name]
			var v = car.linear_velocity
			slid[name] = maxf(slid.get(name,0.),absf(rad_to_deg(atan2(v.dot(car.basis.x),-v.dot(car.basis.z)))))
	for name in cars:
		if cars[name].spec.driven.size()==2: check(within(slid[name],[9.,50.]),"%s swings its tail out %d degrees"%[name,slid[name]])
		else: check(slid[name]<9.,"%s stays in line, %d degrees"%[name,slid[name]])

func boost():
	await rest()
	roll(13.4,2)
	await seconds(1.)
	var took = {}
	for car in cars.values(): car.test_gas = 1.
	for i in 480:
		await physics_frame
		for name in ["volvo940","tiguan"]: if cars[name].unit.boost>.6 and not took.has(name): took[name] = i/120.
	check(within(took.get("volvo940",9.),[.7,2.]) and took.get("tiguan",9.)<.5,"Floored at 30 mph, the 940 makes you wait %.1f s for its boost. The Tiguan takes %.1f s"%[took.get("volvo940",9.),took.get("tiguan",9.)])
	for car in cars.values(): car.test_gas = 0.
	await seconds(.7)
	check(cars.volvo940.unit.boost<.05 and cars.forester.unit.boost==0.,"Lift and it’s gone")
