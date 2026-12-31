extends SceneTree

# A second car from its own numbers, beside the Corolla on the same pad.
const Drive = preload("res://scripts/drive.gd")
const Pad = preload("res://tests/pad.gd")
const Corolla = preload("res://scripts/cars/corolla.gd")
var failed = false

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func _initialize():
	go.call_deferred()

func add(x,spec):
	var car = Drive.new()
	root.add_child(car)
	var track = Pad.Track.new()
	track.terrain.soil = {"gravel":1.}
	car.setup(track,spec)
	car.test_driver = true
	car.place(Transform3D(Basis.IDENTITY,Vector3(x,.51,0.)))
	return car

func go():
	# A heavy car with five gears and its power at the back.
	var spec = Corolla.new()
	spec.name = "Test sedan"
	spec.mass = 1500.
	spec.inertia *= 1.5
	spec.springs = spec.springs.map(func(k): return k*1.46)
	spec.bump_damping *= 1.46
	spec.rebound_damping *= 1.46
	spec.tire_load = 3680.
	spec.driven = [2,3]
	spec.ratios = [0.,3.6,2.1,1.4,1.,.8]
	spec.final_drive = 3.6
	spec.torque = 210.
	spec.clutch = 380.
	var corolla = add(0.,null)
	var other = add(60.,spec)
	for i in 120: await physics_frame
	check(other.mass==1500. and corolla.mass==1030. and Corolla.new().mass==1030.,"Each car keeps its own numbers")
	check(absf(other.position.y-corolla.position.y)<.03,"Both sit level on their springs")
	var spin = {corolla:[0.,0.],other:[0.,0.]}
	for car in spin: car.test_gas = 1.
	for i in 240:
		await physics_frame
		for car in spin:
			spin[car][0] = maxf(spin[car][0],car.unit.slip[0])
			spin[car][1] = maxf(spin[car][1],car.unit.slip[2])
	check(spin[corolla][0]>2. and spin[corolla][1]<.5,"The Corolla spins its front tires")
	check(spin[other][1]>2. and spin[other][0]<.5,"Rear-wheel drive spins the back ones")
	check(other.speed>5. and corolla.speed>5.,"Both drive away")
	other.automatic = false
	other.shift(5)
	other.shift(6)
	check(other.gear==5,"Five gears means five gears")
	quit(1 if failed else 0)
