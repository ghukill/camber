extends SceneTree

# Measure vertical acceleration at the driver's eye, including pitch and roll.
# The highway should stay smooth while the gravel loop throws the car around.
const Road = preload("res://scripts/road.gd")
const Car = preload("res://scripts/drive.gd")
# Most the highway may shake the driver, RMS in m/s², at each speed in mph.
# Over half of it at 55 is the crest at station 211. Measured .28, .63 and .93.
const SMOOTH = {30:.32,45:.72,55:1.05}
var road = Road.new()
var runs = []

class Run:
	var car = Car.new()
	var road
	var fork
	var mph
	var gravel
	var ticks = 0
	var samples = 0
	var sum_sq = 0.
	var peak = 0.
	var last_v = 0.
	var done = false

	func _init(root,track,speed_mph,on_gravel):
		road = track
		fork = road.terrain.fork
		mph = speed_mph
		gravel = on_gravel
		root.add_child(car)
		car.setup(track)
		# The runs overlap on the road, so let them pass through each other.
		car.collision_layer = 0
		car.collision_mask = 0
		car.test_driver = true
		if gravel: car.place(Transform3D(fork.frame(40.),fork.point(40.)))
		else: car.reset(-75.)

	func measure(dt):
		if done: return
		ticks += 1
		if ticks<120: return
		var s = fork.curve.get_closest_offset(car.position) if gravel else -car.position.z
		var ahead = fork.point(s+4.+.55*car.speed) if gravel else road.point(s+11.,1.85,.51)
		var target = car.to_local(ahead)
		car.test_steer = clampf(4.9*target.x/target.length_squared()*(1+.014*car.speed*car.speed)/.53,-1,1)
		var difference = mph*.44704-car.speed
		car.test_gas = clampf(difference*.45,0,1)
		car.test_brake = clampf(-difference*.15,0.,1.)
		var v = (car.linear_velocity+car.angular_velocity.cross(car.basis*car.spec.seat)).y
		var accel = (v-last_v)/dt
		last_v = v
		if s>130.:
			samples += 1
			sum_sq += accel*accel
			peak = maxf(peak,absf(accel))
		if s>(500. if gravel else 460.) or ticks>7000:
			done = true
			car.set_physics_process(false)
			car.freeze = true

	func rms():
		return sqrt(sum_sq/maxi(1,samples))

func _initialize():
	road.terrain = preload("res://scripts/ground.gd").new(road)
	for mph in SMOOTH: runs.append(Run.new(root,road,mph,false))
	runs.append(Run.new(root,road,25,true))

func _physics_process(dt):
	for run in runs: run.measure(dt)
	if not runs.all(func(run): return run.done): return false
	var failed = false
	for run in runs:
		var ok = run.samples>0 and run.ticks<7000 and (run.rms()>2.*runs[0].rms() if run.gravel else run.rms()<SMOOTH[run.mph])
		if not ok: failed = true
		print("PASS " if ok else "FAIL ","%s at %d mph, RMS vertical %.3f m/s², peak %.2f, %d samples" % ["Gravel loop" if run.gravel else "Highway",run.mph,run.rms(),run.peak,run.samples])
	quit(1 if failed else 0)
	return false
