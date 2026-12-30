extends RigidBody3D

const RATIOS = [0.0,3.55,2.05,1.39,1.03,0.82,0.68]
const HUBS = [Vector3(-0.71,0,-1.22), Vector3(0.71,0,-1.22), Vector3(-0.71,0,1.20), Vector3(0.71,0,1.20)]
var road
signal seam_crossed(axle: int, speed_mps: float)
var wheel_gravel = [0.,0.,0.,0.]
var wheel_patch = [0.,0.,0.,0.]
var previous_station = [0.,0.,0.,0.]
var travel = [0.22,0.22,0.22,0.22]
var rpm = 850.0
var speed = 0.0
var steer = 0.0
var gear = 1
var automatic = true
var throttle = 0.0
var braking = false
var shift_time = 0.0
var wheel_angles = [0.0,0.0,0.0,0.0]
var rear_locked = true
var launch_hold = true
var parked = true
var finished = false
var pending_pose
var parked_pose
var test_driver = false
var test_steer = 0.0
var test_gas = 0.0
var test_brake = 0.0

func setup(track):
	road = track
	mass = 1030
	# Tire contact is sampled directly against the road at each hub.
	inertia = Vector3(1270,1550,480)
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 0.55
	reset(0)

func reset(s,lane=1.85):
	pending_pose = Transform3D(road.frame(s),road.point(s,lane,0.51))
	for i in 4: previous_station[i] = -(pending_pose*HUBS[i]).z
	parked_pose = null
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gear = 1
	parked = true
	launch_hold = true
	rear_locked = true
	rpm = 850.0
	finished = false
	shift_time = 0
	speed = 0
	steer = 0
	throttle = 0

func _integrate_forces(state):
	if pending_pose != null:
		state.transform = pending_pose
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		pending_pose = null
	# Static hold after the tires settle. Never pin a powered or sliding car.
	elif rear_locked and (gear == 0 or throttle == 0) and state.linear_velocity.length() < .09 and state.angular_velocity.length() < .05:
		if parked_pose == null:
			parked_pose = state.transform
		state.transform = parked_pose
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
	else:
		parked_pose = null

func ratio(g):
	return 3.32 if g == -1 else RATIOS[g]

func toggle_parking_brake():
	launch_hold = false
	parked = not parked

func shift(g):
	if g < -1 or g > 6 or g == gear: return
	# A new selection interrupts the clutch, even during a previous shift.
	gear = g
	shift_time = 0.0 if g == 0 else (0.33 if automatic else 0.12)

func _physics_process(dt):
	if pending_pose != null: return
	var forward = -basis.z
	speed = linear_velocity.dot(forward)
	var s = -position.z
	var side = road.offset(position)
	if side < -5.7 or side > road.edge(s)+0.45 or s < -60 or basis.y.y < 0.45:
		reset(clampf(s-3,0,road.finish-3))
		return
	if s >= road.finish and not finished:
		reset(road.finish)
		finished = true
		return
	var gas = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var brake = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	var turn = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if test_driver:
		gas = test_gas
		brake = test_brake
		turn = test_steer
	if finished:
		parked = true
		gas = 0.0
	elif launch_hold and gas > 0 and gear != 0:
		launch_hold = false
		parked = false
	rear_locked = parked or Input.is_key_pressed(KEY_SPACE)
	braking = brake > 0
	throttle = move_toward(throttle,gas,dt*3.6)
	var limit = 0.53/(1+0.014*speed*speed)
	steer = move_toward(steer,turn*limit,dt*limit*(3.2 if turn else 5.0))
	shift_time = max(0,shift_time-dt)
	var coupled = speed*ratio(gear)*133*sign(gear)
	if automatic and gear > 0 and shift_time <= 0:
		if coupled > 2550+1450*throttle: shift(gear+1)
		elif coupled < 1570 and gear > 1: shift(gear-1)
		coupled = speed*ratio(gear)*133*sign(gear)
	var duration = 0.33 if automatic else 0.12
	var clutch = 0.0 if gear == 0 else 1.0-smoothstep(0.0,duration,shift_time)
	clutch *= min(1.0,abs(coupled)/1300+1.0/max(1,gear))
	# The clutch absorbs the speed mismatch. A revved engine can pull the
	# car forward even if the driver lifts while dropping it into first.
	var free_rpm = 850+throttle*5600
	var target = clampf(coupled,850+throttle*790,6800)
	if gear == 0: target = free_rpm
	elif automatic and shift_time > .12: target = 900
	elif not automatic: target = lerpf(free_rpm,target,clutch)
	rpm = move_toward(rpm,target,dt*(8800 if gear != 0 and not automatic else 5500))
	var torque = 134-0.000005*pow(rpm-3900,2)
	var combustion = torque*throttle if rpm < 6550 else 0.0
	var mismatch = max(1650.0,rpm) - max(1650.0,coupled)
	var impulse_torque = clampf(mismatch*.041,-105,135)
	if coupled < 0: impulse_torque += min(100.0,-coupled*.075)
	var drive = (combustion+impulse_torque)*ratio(gear)*12.1*sign(gear)*clutch
	var drag = (0.42*speed*speed + 130 + (1-throttle)*ratio(gear)*118*clutch)*clampf(speed,-1,1)
	apply_central_force(-forward*drag)
	for i in 4:
		var arm = basis*HUBS[i]
		var hub = position+arm
		var ground = road.height(hub)
		var normal = Vector3(ground-road.height(hub+Vector3.RIGHT*0.1),0.1,ground-road.height(hub+Vector3.BACK*0.1)).normalized()
		var v = linear_velocity+angular_velocity.cross(arm-basis.y*0.48)
		travel[i] = clampf(hub.y-ground-0.29,0.08,0.36)
		var load_n = clampf((0.355-travel[i])*18800 - 1970*v.dot(normal),0,8500)
		var fwd = forward.rotated(basis.y,-steer if i<2 else 0).slide(normal).normalized()
		var right = fwd.cross(normal)
		wheel_gravel[i] = road.gravel(road.offset(hub))
		wheel_patch[i] = road.repair_at(-hub.z).x
		# One impact per axle even if a wheel skips over a seam between ticks.
		if i%2==0 and abs(speed)>1. and wheel_gravel[i]<.5:
			for repair in road.RESURFACED:
				for joint in [repair.x,repair.y]:
					if (previous_station[i]<joint)!=(-hub.z<joint):
						seam_crossed.emit(i >> 1,abs(speed))
		previous_station[i] = -hub.z
		var grip = lerpf(.92,.58,wheel_gravel[i])
		var longitudinal = (drive*0.5 if i<2 else 0) - wheel_gravel[i]*135.*clampf(v.dot(fwd),-1.,1.) - clampf(v.dot(fwd)*2000,-1950,1950)*brake
		var lateral = -v.dot(right)*min(3900,20600/max(1,abs(speed)))
		var tire = (fwd*longitudinal + right*lateral).limit_length(grip*load_n)
		if rear_locked and i >= 2:
			# A locked contact patch scrubs against its full ground velocity.
			# As it slides, less lateral grip is available to resist yaw.
			var slip = v.slide(normal)
			tire = (-slip*5200).limit_length(grip*load_n*.82)
		else:
			wheel_angles[i] = fmod(wheel_angles[i]+v.dot(fwd)*dt/.29,TAU)
		apply_force(normal*load_n+tire,arm-basis.y*0.45)
	if brake and linear_velocity.length() < 0.12:
		linear_velocity = Vector3.ZERO
		angular_velocity *= 0.92
