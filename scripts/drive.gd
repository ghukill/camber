extends RigidBody3D

const Tire = preload("res://scripts/tire.gd")
# Per tire in newtons. A little more force to get rolling than to keep rolling.
const GRASS_RESISTANCE = 120.
const GRASS_BREAKAWAY = 145.
# The numbers for this car. See scripts/cars.
var spec = preload("res://scripts/cars/corolla.gd").new()
# A heavier car sinks in and drags more. The Corolla is 1.
var burden = 1.
var road
var controls = preload("res://scripts/analog.gd").new()
var cruise = preload("res://scripts/cruise.gd").new()
var telemetry = preload("res://scripts/telemetry.gd").new()
var unit = preload("res://scripts/drivetrain.gd").new()
var force_points = [null,null,null,null]
var normals = [null,null,null,null]
var headings = [null,null,null,null]
signal seam_crossed(axle: int, speed_mps: float)
var wheel_gravel = [0.,0.,0.,0.]
var wheel_grass = [0.,0.,0.,0.]
var wheel_load = [0.,0.,0.,0.]
var contacts = [null,null,null,null]
var trip_metres = 0.
# Which way along the road a trip begins.
var way = 1
# Where a trip the other way begins, or 0 for the far end of the road.
var away = 0.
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
# Shift assist remembers how hard you were driving, so a quick lift on a
# hill holds the gear. It drops away over a second or so.
var effort = 0.
var braking = false
var shift_time = 0.0
var wheel_angles = [0.0,0.0,0.0,0.0]
var rear_locked = true
var launch_hold = true
var parked = true
var pending_pose
var parked_pose
var still = 0
var test_driver = false
var test_steer = 0.0
var test_gas = 0.
var test_creep = false
var test_brake = 0.0
# The key held over to the starter.
var starter = false

func setup(track,car_spec=null):
	road = track
	if car_spec: spec = car_spec
	unit.setup(spec)
	burden = spec.tire_load/Tire.LOAD
	mass = spec.mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = spec.center_of_mass
	# Tire contact is sampled directly against the road at each hub.
	inertia = spec.inertia
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0
	angular_damp_mode = DAMP_MODE_REPLACE
	angular_damp = 0.55
	if shell: shell.free()
	shell = CollisionShape3D.new()
	shell.shape = BoxShape3D.new()
	shell.shape.size = spec.shell_size
	shell.position.y = spec.shell_height
	add_child(shell)
	restart()

func restart():
	trip_metres = 0.
	contacts.fill(null)
	wheel_grass.fill(0.)
	if way>0: reset(road.home,1.85+road.extra(road.home))
	else:
		var end = minf(road.terrain.END_PAVING-24.,away) if away else road.terrain.END_PAVING-24.
		reset(end,-1.85-road.extra(end))
		pending_pose.basis = pending_pose.basis*Basis(Vector3.UP,PI)

# Put the car back on the road. If the engine was off, it stays off.
func recover():
	var quiet = not unit.running
	settle_on_road()
	if quiet: hush()

# Engine off and already still.
func hush():
	unit.stop()
	unit.engine = 0.
	rpm = 0.

func settle_on_road():
	var station = road.station(position)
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
	var t = 1.85+road.extra(station)
	reset(station,-t if south else t)
	if south: pending_pose.basis = pending_pose.basis*Basis(Vector3.UP,PI)

func reset(s,lane=1.85):
	place(Transform3D(road.frame(s),road.point(s,lane,0.51)))

func place(pose):
	cruise.off()
	unit.reset()
	pending_pose = pose
	road.terrain.tracks.last.fill(null)
	# A parked shortcut should already rest on the slope when the
	# handbrake catches. Fit the body to the four contact heights.
	var corners = []
	var center = 0.
	for hub in spec.hubs:
		var p = pending_pose*hub
		p.y = road.height(p)
		center += p.y*.25
		corners.append(p)
	var forward = (corners[0]+corners[1]-corners[2]-corners[3]).normalized()
	var side = (corners[1]+corners[3]-corners[0]-corners[2]).normalized()
	pending_pose.basis = Basis.looking_at(forward,side.cross(forward).normalized())
	pending_pose.origin.y = center+spec.stance/pending_pose.basis.y.y
	for i in 4: previous_station[i] = -(pending_pose*spec.hubs[i]).z
	parked_pose = null
	still = 0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	gear = 1
	parked = true
	launch_hold = true
	rear_locked = true
	rpm = spec.idle_rpm
	shift_time = 0
	speed = 0
	steer = 0
	throttle = 0
	effort = 0.

# The scene's zero has moved. Come along without noticing.
func shift_by(move):
	position -= move
	if pending_pose!=null: pending_pose.origin -= move
	if parked_pose!=null: parked_pose.origin -= move

func can_rest(state):
	if gear!=0 and throttle>0. and unit.running: return false
	# An automatic in gear creeps until something holds it.
	if unit.box and unit.box.creeping(self) and not braking and not rear_locked: return false
	# The body may still be rocking on its springs after a stop.
	if state.angular_velocity.length()>=.6: return false
	var velocity = state.linear_velocity.length()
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
		if unit.locked(i,true): rear_grip += capacity
		rolling += minf(capacity,(GRASS_BREAKAWAY*wheel_grass[i]+contacts[i].drag())*burden+settling(i,0.))
	var normal = support.normalized()
	var downhill = state.total_gravity.slide(normal)*mass
	if downhill.length()>grip: return false
	if braking: return true
	if not rear_locked and rolling==0.: return false
	# Across the slope, all four tires can resist slip. Along the slope,
	# only the locked rears and rolling resistance can keep us still.
	var forward = (-state.transform.basis.z).slide(normal).normalized()
	return absf(downhill.dot(forward)) <= rolling + (rear_grip if rear_locked else 0.)

# Newtons that slow one rolling tire once the car is nearly stopped.
func settling(i,pace):
	if gear==0 or (unit.box and unit.box.creeping(self)): return 0.
	var bite = tire(i)[Tire.HOLD]/Tire.DRY[Tire.HOLD]
	# Wait out a quick lift, so fluttering the gas costs nothing.
	var lifted = (1.-smoothstep(0.,.12,throttle))*(1.-smoothstep(.55,.85,effort))
	return spec.settle*wheel_load[i]*bite*bite*(1.-smoothstep(3.2,6.,absf(pace)))*lifted

func wheel_steer(i):
	if i>=2: return 0.
	# Inner front tire follows the smaller circle at parking speeds.
	return atan2(spec.wheelbase*tan(steer),spec.wheelbase-signf(spec.hubs[i].x)*spec.half_track*tan(steer))

func tire(i):
	var on = Tire.surface(contacts[i],wheel_gravel[i],wheel_grass[i],unit.wetness)
	# How well this car's own tires hold pavement. Loose ground is the limit
	# everywhere else.
	if spec.paved_grip!=1.:
		var loose = wheel_gravel[i]+wheel_grass[i]
		if contacts[i]: loose += contacts[i].loose()+contacts[i].cover_fraction()
		var hold = lerpf(spec.paved_grip,1.,clampf(loose,0.,1.))
		for k in [Tire.PEAK,Tire.SLIDE,Tire.SPIN,Tire.HOLD]: on[k] *= hold
	return on

func tire_grip(i):
	return Tire.best(tire(i),0.)

func _integrate_forces(state):
	if pending_pose != null:
		state.transform = pending_pose
		state.linear_velocity = Vector3.ZERO
		state.angular_velocity = Vector3.ZERO
		pending_pose = null
	# Static hold. The tires stay planted while the body swings over them and
	# settles on its springs. Then rest. Never pin a powered or sliding car.
	elif can_rest(state):
		if still<18:
			var heave = state.linear_velocity.dot(state.transform.basis.y)
			still = still+1 if absf(heave)<.012 and state.angular_velocity.length()<.02 else 0
			parked_pose = state.transform
		else:
			state.transform = parked_pose
			state.linear_velocity = Vector3.ZERO
			state.angular_velocity = Vector3.ZERO
	else:
		parked_pose = null
		still = 0

func ratio(g):
	return spec.reverse_ratio if g == -1 else spec.ratios[g]

func toggle_parking_brake():
	launch_hold = false
	parked = not parked

# The front axle joins or drops out only at a standstill.
func select_drive():
	if not spec.four_wheel or absf(speed)>.5: return false
	unit.select(not unit.four)
	return true

# The button for the center differential lock works at any speed.
func lock_center():
	if not spec.center_lock: return false
	unit.asked = not unit.asked
	return true

func shift(g):
	if g < -1 or g >= spec.ratios.size() or g == gear: return
	if unit.box and not unit.box.allows(g): return
	# A new selection interrupts the clutch, even during a previous shift.
	unit.shift()
	gear = g
	shift_time = 0.0 if g == 0 else (spec.shift_time[0] if automatic else spec.shift_time[1])

func _physics_process(dt):
	if pending_pose != null: return
	var forward = -basis.z
	speed = linear_velocity.dot(forward)
	var side = road.offset(position)
	trip_metres += absf(speed)*dt
	apply_central_force(road.terrain.edge_force(position,linear_velocity)*burden)
	# Rest on the roof after a roll. Recovery is explicitly requested.
	if basis.y.y<.35:
		var clearance = position.y-road.height(position)
		wheel_load.fill(0.)
		if clearance<1.:
			apply_central_force(Vector3.UP*maxf(0.,(.93-clearance)*90000.-linear_velocity.y*11500.)*burden)
			apply_central_force(-Vector3(linear_velocity.x,0,linear_velocity.z)*3300.*burden)
			apply_torque(-angular_velocity*3100.*burden)
		return
	var gas = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var brake = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	var turn = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if test_driver:
		gas = test_gas
		brake = test_brake
		turn = test_steer
	else:
		controls.poll(self)
		gas = maxf(gas,controls.accelerator)
		brake = maxf(brake,controls.brake)
		if not turn: turn = controls.steering
		unit.clutch_input = controls.clutch
	if cruise.on:
		var pedals = cruise.drive(self,gas,brake,turn,dt)
		gas = pedals.x
		brake = pedals.y
	# Feather the clutch in first or reverse. Never add power on release.
	if abs(gear)==1 and (test_creep if test_driver else Input.is_key_pressed(KEY_SHIFT)):
		gas *= clampf(.34+.42*(1.45-speed*sign(gear)),0.,.66)
	if launch_hold and gas > 0 and gear != 0 and unit.running:
		launch_hold = false
		parked = false
	rear_locked = parked or (not test_driver and (controls.handbrake or Input.is_key_pressed(KEY_SPACE)))
	braking = brake > 0
	throttle = move_toward(throttle,gas,dt*(8. if gas>throttle else 12.))
	var limit = spec.lock/(1+spec.lock_fade*speed*speed)
	# Into a slide the wheel can go further, as far as the tail has come out.
	# The driver still has to steer there.
	var slide = atan2(linear_velocity.dot(basis.x),maxf(3.,absf(speed)))
	if speed>3. and turn*slide>0.: limit = minf(spec.lock,limit+absf(slide))
	if cruise.steering: turn = clampf(cruise.angle/limit,-1.,1.)
	effort = maxf(throttle,effort-dt*.8)
	steer = move_toward(steer,turn*limit,dt*limit*(spec.steer_in if turn else spec.steer_back+spec.steer_back_fast*smoothstep(2.,18.,absf(speed))))
	shift_time = max(0,shift_time-dt)
	if unit.box:
		unit.box.choose(self,dt)
		# You put it in park to take the key out.
		if not unit.running and not parked and absf(speed)<.1 and (braking or rear_locked or gear!=0):
			parked = true
			launch_hold = true
	var coupled = speed*ratio(gear)*unit.revs*sign(gear)
	if automatic and not unit.box and gear > 0 and shift_time <= 0:
		if coupled > spec.shift_points[0]+spec.shift_points[1]*effort: shift(gear+1)
		elif coupled < spec.shift_points[2] and gear > 1: shift(gear-1)
	var drag = (spec.air_drag*speed*speed+spec.rolling_drag)*clampf(speed,-1.,1.)
	apply_central_force(-forward*drag)
	var arms = [null,null,null,null]
	var lengths = [0.,0.,0.,0.]
	for i in 4:
		var arm = basis*spec.hubs[i]
		var hub = position+arm
		# Follow the tilted strut to the contact patch. The terrain sample
		# corrects the height where that strut crosses the ground triangle.
		# The outside model places each wheel center 65 mm beyond its mount.
		arm += basis.x*signf(spec.hubs[i].x)*spec.wheel_offset
		hub = position+arm
		var foot = hub-basis.y*(travel[i]+spec.tire_radius)
		var contact = road.terrain.sample(foot)
		contacts[i] = contact
		var normal = contact.normal
		contact.pressed = road.terrain.tracks.read(foot)
		wheel_grass[i] = contact.grass
		wheel_gravel[i] = contact.gravel
		unit.ground[i] = tire(i)
		foot.y = contact.height-contact.sink()+Tire.bump(unit.ground[i],foot)
		var length = ((hub-foot).dot(normal)-spec.tire_radius)/maxf(.4,basis.y.dot(normal))
		wheel_patch[i] = contact.patch
		travel[i] = clampf(length,spec.travel_limits[0],spec.travel_limits[1])
		arms[i] = arm
		lengths[i] = length
		normals[i] = normal
	var pitch = .25*(travel[2]+travel[3]-travel[0]-travel[1])
	for i in 4:
		var arm = arms[i]
		var hub = position+arm
		var normal = normals[i]
		var length = lengths[i]
		var v = linear_velocity+angular_velocity.cross(arm-basis*center_of_mass-basis.y*spec.ride_height)
		var rate = v.dot(normal)
		var spring = spec.springs[i]
		var damping = (spec.bump_damping if rate<0. else spec.rebound_damping)*spec.damping[i]
		var lean = .5*(travel[i^1]-travel[i])
		var squash = spec.spring_length-travel[i]-spec.lean[i>>1]*lean-spec.dive*(pitch if i<2 else -pitch)
		var load_n = clampf(squash*spring-damping*rate,0.,spec.load_limit)
		if length>spec.travel_limits[1]: load_n = 0.
		elif length<spec.travel_limits[0]: load_n += minf(25000.,(spec.travel_limits[0]-length)*spec.bump_stop)
		wheel_load[i] = load_n
		if load_n>0. and linear_velocity.length()>.06:
			var soil = contacts[i]
			if soil.grass+soil.loose()>.15 or soil.snow>.003:
				road.terrain.tracks.roll(i,position+arm-basis.y*(travel[i]+spec.tire_radius),load_n)
		var fwd = forward.rotated(basis.y,-wheel_steer(i)).slide(normal).normalized()
		var right = fwd.cross(normal)
		# One impact per axle even if a wheel skips over a seam between ticks.
		if i%2==0 and abs(side)<5. and abs(speed)>1. and wheel_gravel[i]+wheel_grass[i]<.5 and (not contacts[i] or contacts[i].loose()<.5):
			for repair in road.RESURFACED:
				for joint in [repair.x,repair.y]:
					if (previous_station[i]<joint)!=(-hub.z<joint):
						seam_crossed.emit(i >> 1,abs(speed))
		previous_station[i] = -hub.z
		unit.loads[i] = load_n
		var speed_at_tire = v.dot(fwd)
		var resistance = wheel_gravel[i]*55.*clampf(speed_at_tire,-1.,1.)
		# Let grass slow the last few centimetres per second in gear.
		var fade = .12 if gear!=0 and throttle==0. else 1.
		resistance += wheel_grass[i]*GRASS_RESISTANCE*clampf(speed_at_tire/fade,-1.,1.)
		resistance += contacts[i].drag()*clampf(speed_at_tire,-1.,1.)
		resistance *= burden
		resistance += settling(i,speed_at_tire)*clampf(speed_at_tire/.06,-1.,1.)
		headings[i] = fwd
		force_points[i] = arm-basis.y*spec.pull_height
		unit.rolling[i] = speed_at_tire
		unit.cross_speed[i] = v.dot(right)
		unit.capacity[i] = unit.ground[i][Tire.PEAK]*load_n
		unit.resistance[i] = minf(1.,load_n/500.)*resistance
	unit.ignite(starter,throttle,dt)
	unit.step(self,dt,brake)
	for i in 4:
		var right = headings[i].cross(normals[i])
		var tire = headings[i]*unit.longitudinal[i]+right*unit.lateral[i]
		apply_force(normals[i]*wheel_load[i]+tire,force_points[i])
	if telemetry.file: telemetry.sample(self,dt,brake)
