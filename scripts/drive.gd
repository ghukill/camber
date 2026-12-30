extends RigidBody3D

const GRASS_GRIP = .54
# Per tire in newtons. A little more force to get rolling than to keep rolling.
const GRASS_RESISTANCE = 120.
const GRASS_BREAKAWAY = 145.
const RATIOS = [0.0,3.55,2.05,1.39,1.03,0.82,0.68]
const HUBS = [Vector3(-0.71,0,-1.22), Vector3(0.71,0,-1.22), Vector3(-0.71,0,1.20), Vector3(0.71,0,1.20)]
var road
signal seam_crossed(axle: int, speed_mps: float)
var wheel_gravel = [0.,0.,0.,0.]
var wheel_grass = [0.,0.,0.,0.]
var wheel_load = [0.,0.,0.,0.]
var contacts = [null,null,null,null]
var trip_metres = 0.
var shell: CollisionShape3D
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
var test_gas = 0.
var test_creep = false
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
	if shell: shell.free()
	if road.terrain:
		shell = CollisionShape3D.new()
		shell.shape = BoxShape3D.new()
		shell.shape.size = Vector3(1.68,1.04,4.21)
		shell.position.y = .25
		add_child(shell)
	restart()

func restart():
	trip_metres = 0.
	contacts.fill(null)
	wheel_grass.fill(0.)
	reset(56. if road.terrain else 0.)

func recover():
	var station = -position.z
	if not road.terrain:
		reset(clampf(station,0,road.finish-10))
		return
	var route = road.terrain.nearest(position,road.offset(position))
	if route:
		var fork = route[0]
		var d = route[1]
		var facing = fork.frame(d)
		if facing.z.dot(basis.z)<0.: facing = facing*Basis(Vector3.UP,PI)
		place(Transform3D(facing,fork.point(d)))
		return
	station = clampf(station,road.terrain.START_PAVING+8,road.terrain.END_PAVING-8)
	var south = (-basis.z).dot(road.direction(station))<0.
	reset(station,-1.85 if south else 1.85)
	if south: pending_pose.basis = pending_pose.basis*Basis(Vector3.UP,PI)

func reset(s,lane=1.85):
	place(Transform3D(road.frame(s),road.point(s,lane,0.51)))

func place(pose):
	pending_pose = pose
	if road.terrain:
		road.terrain.tracks.last.fill(null)
		# A parked shortcut should already rest on the slope when the
		# handbrake catches. Fit the body to the four contact heights.
		var corners = []
		var center = 0.
		for hub in HUBS:
			var p = pending_pose*hub
			p.y = road.height(p)
			center += p.y*.25
			corners.append(p)
		var forward = (corners[0]+corners[1]-corners[2]-corners[3]).normalized()
		var side = (corners[1]+corners[3]-corners[0]-corners[2]).normalized()
		pending_pose.basis = Basis.looking_at(forward,side.cross(forward).normalized())
		pending_pose.origin.y = center+.511/pending_pose.basis.y.y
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

func can_rest(state):
	if gear!=0 and throttle>0.: return false
	if state.angular_velocity.length()>=.05: return false
	var velocity = state.linear_velocity.length()
	if not road.terrain: return rear_locked and velocity<.09
	if velocity>=(.18 if braking or rear_locked else .085): return false
	# No automatic hill hold for a free-rolling car in neutral.
	if not braking and not rear_locked and (gear==0 or shift_time>0.): return false
	var support = Vector3.ZERO
	var grip = 0.
	var rolling = 0.
	var rear_grip = 0.
	for i in 4:
		if not contacts[i] or wheel_load[i]<=0.: return false
		support += contacts[i].normal*wheel_load[i]
		var capacity = tire_grip(i)*wheel_load[i]
		grip += capacity
		if i>=2: rear_grip += capacity
		rolling += minf(capacity,GRASS_BREAKAWAY*wheel_grass[i]+contacts[i].drag())
	var normal = support.normalized()
	var downhill = state.total_gravity.slide(normal)*mass
	if downhill.length()>grip: return false
	if braking: return true
	if not rear_locked and rolling==0.: return false
	# Across the slope, all four tires can resist slip. Along the slope,
	# only the locked rears and rolling resistance can keep us still.
	var forward = (-state.transform.basis.z).slide(normal).normalized()
	return absf(downhill.dot(forward)) <= rolling + (rear_grip if rear_locked else 0.)

func wheel_steer(i):
	if i>=2: return 0.
	if not road.terrain: return steer
	# Inner front tire follows the smaller circle at parking speeds.
	return atan2(2.42*tan(steer),2.42-signf(HUBS[i].x)*.775*tan(steer))

func tire_grip(i):
	var base = lerpf(lerpf(.92,.58,wheel_gravel[i]),GRASS_GRIP,wheel_grass[i])
	return contacts[i].grip(base) if contacts[i] else base

func _integrate_forces(state):
	if pending_pose != null:
		state.transform = pending_pose
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		pending_pose = null
	# Static hold after the tires settle. Never pin a powered or sliding car.
	elif can_rest(state):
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
	if road.terrain:
		trip_metres += absf(speed)*dt
		apply_central_force(road.terrain.edge_force(position,linear_velocity))
		# Rest on the roof after a roll. Recovery is explicitly requested.
		if basis.y.y<.35:
			var clearance = position.y-road.height(position)
			wheel_load.fill(0.)
			if clearance<1.:
				apply_central_force(Vector3.UP*maxf(0.,(.93-clearance)*90000.-linear_velocity.y*11500.))
				apply_central_force(-Vector3(linear_velocity.x,0,linear_velocity.z)*3300.)
				apply_torque(-angular_velocity*3100.)
			return
	elif side < -5.7 or side > road.edge(s)+0.45 or s < -60 or basis.y.y < 0.45:
		reset(clampf(s-3,0,road.finish-3))
		return
	if not road.terrain and s >= road.finish and not finished:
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
	# Feather the clutch in first or reverse. Never add power on release.
	if road.terrain and abs(gear)==1 and (test_creep if test_driver else Input.is_key_pressed(KEY_SHIFT)):
		gas *= clampf(.34+.42*(1.45-speed*sign(gear)),0.,.66)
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
		var normal: Vector3
		var length: float
		if road.terrain:
			# Follow the tilted strut to the contact patch. The terrain sample
			# corrects the height where that strut crosses the ground triangle.
			# The outside model places each wheel center 65 mm beyond its mount.
			arm += basis.x*signf(HUBS[i].x)*.065
			hub = position+arm
			var foot = hub-basis.y*(travel[i]+.29)
			var contact = road.terrain.sample(foot)
			contacts[i] = contact
			normal = contact.normal
			contact.pressed = road.terrain.tracks.read(foot)
			foot.y = contact.height-contact.sink()
			length = ((hub-foot).dot(normal)-.29)/maxf(.4,basis.y.dot(normal))
			wheel_grass[i] = contact.grass
			wheel_gravel[i] = contact.gravel
			wheel_patch[i] = contact.patch
		else:
			var ground = road.height(hub)
			normal = Vector3(ground-road.height(hub+Vector3.RIGHT*0.1),0.1,ground-road.height(hub+Vector3.BACK*0.1)).normalized()
			length = hub.y-ground-.29
			wheel_gravel[i] = road.gravel(road.offset(hub))
			wheel_patch[i] = road.repair_at(-hub.z).x
		var v = linear_velocity+angular_velocity.cross(arm-basis.y*0.48)
		travel[i] = clampf(length,0.08,0.36)
		var load_n = clampf((0.355-travel[i])*18800 - 1970*v.dot(normal),0,8500)
		if road.terrain:
			if length>.36: load_n = 0.
			elif length<.08: load_n += minf(25000.,(.08-length)*82000.)
		wheel_load[i] = load_n
		if road.terrain and load_n>0. and linear_velocity.length()>.06:
			var soil = contacts[i]
			if soil.grass+soil.loose()>.15 or soil.snow>.003:
				road.terrain.tracks.roll(i,position+arm-basis.y*(travel[i]+.29),load_n)
		var fwd = forward.rotated(basis.y,-wheel_steer(i)).slide(normal).normalized()
		var right = fwd.cross(normal)
		# One impact per axle even if a wheel skips over a seam between ticks.
		if i%2==0 and abs(side)<5. and abs(speed)>1. and wheel_gravel[i]+wheel_grass[i]<.5 and (not contacts[i] or contacts[i].loose()<.5):
			for repair in road.RESURFACED:
				for joint in [repair.x,repair.y]:
					if (previous_station[i]<joint)!=(-hub.z<joint):
						seam_crossed.emit(i >> 1,abs(speed))
		previous_station[i] = -hub.z
		var grip = tire_grip(i)
		var speed_at_tire = v.dot(fwd)
		var resistance = wheel_gravel[i]*135.*clampf(speed_at_tire,-1.,1.)
		# Let grass slow the last few centimetres per second in gear.
		var fade = .12 if gear!=0 and throttle==0. else 1.
		resistance += wheel_grass[i]*GRASS_RESISTANCE*clampf(speed_at_tire/fade,-1.,1.)
		if road.terrain: resistance += contacts[i].drag()*clampf(speed_at_tire,-1.,1.)
		var longitudinal = (drive*0.5 if i<2 else 0) - resistance - clampf(speed_at_tire*2000,-1950,1950)*brake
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
