extends SceneTree

# Measure vertical acceleration at the driver's eye, including pitch and roll.
# Run identical cars over the mile and discard launch and end-stop transients.
const Road = preload("res://scripts/road.gd")
const Car = preload("res://scripts/drive.gd")
const EYE = Vector3(-.36,.68,-.24)

class Run:
	var car = Car.new()
	var target_mph
	var label
	var ticks = 0
	var samples = 0
	var sum_sq = 0.
	var pitch_sq = 0.
	var peak = 0.
	var last_v = 0.
	var done = false

	func _init(root,track,mph,name):
		target_mph = mph
		label = name
		root.add_child(car)
		car.setup(track)
		car.test_driver = true

	func measure(dt):
		if done: return
		ticks += 1
		if ticks<120: return
		var s = -car.position.z
		var target = car.to_local(car.road.point(s+11,1.85,.51))
		car.test_steer = clampf(4.9*target.x/target.length_squared()*(1+.014*car.speed*car.speed)/.53,-1,1)
		var difference = target_mph*.44704-car.speed
		car.test_gas = clampf(difference*.45,0,1)
		car.test_brake = clampf(-difference*.15,0.,1.)
		var v = (car.linear_velocity+car.angular_velocity.cross(car.basis*EYE)).y
		var accel = (v-last_v)/dt
		last_v = v
		if s>160 and s<1450:
			samples += 1
			sum_sq += accel*accel
			peak = maxf(peak,absf(accel))
			pitch_sq += pow(rad_to_deg(car.angular_velocity.dot(car.basis.x)),2)
		if car.finished or ticks>22000:
			done = true
			print("%s %d mph, %d samples, RMS vertical %.3f m/s², peak %.3f, RMS pitch rate %.2f deg/s" % [label,target_mph,samples,rms(),peak,sqrt(pitch_sq/maxi(1,samples))])
			car.set_physics_process(false)
			car.freeze = true

	func rms():
		return sqrt(sum_sq/maxi(1,samples))

var runs = []
func _initialize():
	for mph in [30,45,55]:
		runs.append(Run.new(root,Road.new(Road.Ride.BACK_ROAD),mph,"back road"))
		runs.append(Run.new(root,Road.new(),mph,"highway"))

func _physics_process(dt):
	var complete = true
	for run in runs:
		run.measure(dt)
		complete = complete and run.done
	if complete:
		for i in range(0,runs.size(),2):
			var rough = runs[i]
			var paved = runs[i+1]
			if not rough.car.finished or not paved.car.finished or paved.samples==0 or paved.rms()>.50*rough.rms() or paved.peak>=rough.peak:
				push_error("Ride comparison failed at %d mph"%rough.target_mph)
				quit(1)
				return false
		quit()
	return false
