extends RefCounted

# SI throughout. The driven wheels share equal differential torque. The
# numbers come from the car’s specification in scripts/cars.
# Resolve the small rotating masses faster than the 120 Hz chassis.
const RAD_PER_RPM = TAU/60.
const STEPS = 8
# The back goes light under braking, so its tires dig in less than the front
# pair. Lock them mid-turn and they skate wide.
const REAR_BITE = .6
const Tire = preload("res://scripts/tire.gd")
var spec
# Engine rpm for each metre per second in a 1:1 gear.
var revs = 0.
# Which wheels the engine turns now, and whether all four are selected.
var driven = []
var four = false
var powered = [false,false,false,false]
# The center differential lock, on a car that has one. Asked is the button.
# Joined is whether the collar has slid home.
var asked = false
var joined = false
var omega = [0.,0.,0.,0.]
var rolling = [0.,0.,0.,0.]
var cross_speed = [0.,0.,0.,0.]
var slip = [0.,0.,0.,0.]
var capacity = [0.,0.,0.,0.]
# What each tire is on, and the load it carries.
var ground = [null,null,null,null]
var loads = [0.,0.,0.,0.]
var dug = [0.,0.,0.,0.]
var resistance = [0.,0.,0.,0.]
var longitudinal = [0.,0.,0.,0.]
var lateral = [0.,0.,0.,0.]
var clutch_nm = 0.
var lash = 0.
var engine = 0.
var clutch_input = 0.
var wetness = .4
# The key. Running fires on its own. Cranking turns the starter. Flare is the
# extra idle speed just after it catches, in rpm. Knock is how hard the slack
# in the gears was last taken up, from 0 to 1, for the ears only.
var running = true
var cranking = false
var cranked = 0.
var needed = 0.
var flare = 0.
var heat = 1.
var knock = 0.
# The gas that reaches the engine, less during a shift.
var pedal = 0.
# The torque converter and its gearbox, on a car that has one.
var box
# A turbo, on a car that has one, and how hard it is blowing from 0 to 1.
var turbo
var boost = 0.
# Drives all four wheels all the time, with fluid or plates between the axles.
var always = false
var luck = RandomNumberGenerator.new()
# Bits in FL, FR, RL, RR order. A vehicle can pull one cable or two.
var parking_mask = 0b1100

func setup(car_spec):
	spec = car_spec
	revs = roundf(spec.final_drive/(spec.tire_radius*RAD_PER_RPM))
	parking_mask = spec.parking_mask
	asked = false
	joined = false
	select(spec.four_wheel)
	turbo = spec.get("turbo")
	boost = 0.
	always = spec.driven.size()==4 and spec.get("coupling")!=null
	box = null
	if spec.converter:
		box = preload("res://scripts/automatic.gd").new()
		box.setup(self)

# Join or release the front axle of a car that has the choice.
func select(all):
	four = all
	driven = [0,1,2,3] if four else spec.driven
	for i in 4: powered[i] = i in driven

func condition():
	return "Damp" if wetness==.4 else ("Wet" if wetness>0. else "Dry")

func reset():
	engine = spec.idle_rpm*RAD_PER_RPM
	running = true
	cranking = false
	flare = 0.
	knock = 0.
	clutch_nm = 0.
	lash = 0.
	boost = 0.
	if box: box.reset()
	for a in [omega,dug,slip,rolling,cross_speed,longitudinal,lateral]: a.fill(0.)

# Turn the key off. The flywheel carries on for a second.
func stop():
	running = false
	cranking = false
	cranked = 0.
	flare = 0.
	needed = spec.crank_time[0]*luck.randf_range(.85,1.2)

# Hold the key over. A warm engine catches sooner, and so does one that is
# already being turned by the road. A carburetor likes a little gas.
func ignite(turn,gas,dt):
	heat = clampf(heat+dt*((1.-heat)/60. if running else -heat/170.),0.,1.)
	flare = move_toward(flare,0.,dt*(120.+flare*spec.flare_fade)) if flare>0. else 0.
	if running: return
	cranking = turn
	if not turn:
		cranked = maxf(0.,cranked-dt*.4)
		return
	cranked += dt*(spec.crank_time[1] if gas>.1 else 1.)
	if cranked>needed*lerpf(1.5,1.,heat) or engine>1.6*spec.crank_rpm*RAD_PER_RPM:
		running = true
		cranking = false
		flare = spec.flare

func locked(i,lever):
	return lever and (parking_mask & (1<<i))!=0

func shift():
	lash = 0.
	clutch_nm = 0.

# Share of full-throttle torque behind a partly open throttle plate. At low
# revs the engine needs little air, so a small opening nearly fills it.
# Higher up the same opening starves it.
func breathing(gas,rpm):
	var supply = 2.4*pow(gas,1.5)*spec.breath/maxf(rpm,700.)
	return supply/pow(1.+supply*supply*supply,1./3.)*lerpf(1.,1.024,gas)

# The exhaust has to spin the turbo up before it can push any air. That takes
# revs, an open throttle and a moment. Lift and it is gone.
func spool(dt):
	var rpm = engine/RAD_PER_RPM
	var push = smoothstep(turbo.wake,turbo.full,rpm)*minf(1.,breathing(pedal,rpm)) if running else 0.
	boost += (push-boost)*(1.-exp(-dt/(turbo.lag if push>boost else turbo.drop)))

func motor(h,ratio,gas,engagement):
	var rpm = engine/RAD_PER_RPM
	if not running: return coast(h,ratio,engagement)
	var idle = clampf((spec.idle_target+flare-rpm)*spec.idle_gain,0.,spec.idle_torque)
	var output = spec.eager*maxf(0.,spec.torque-spec.torque_fall*pow(rpm-spec.torque_rpm,2))
	if turbo: output *= lerpf(turbo.off,1.,boost)
	var friction = spec.friction+spec.friction_per_rpm*rpm
	# A closed throttle makes the engine pull against its own vacuum. Lifting
	# drags the revs down and tips the car onto its nose.
	var filled = breathing(gas,rpm)
	friction += spec.vacuum*(1.-minf(filled,1.))*smoothstep(spec.vacuum_range[0],spec.vacuum_range[1],rpm)
	var combustion = (output+friction)*filled*(1.-smoothstep(spec.limiter[0],spec.limiter[1],rpm))
	engine += (idle+combustion-friction)*h/spec.flywheel
	return couple(h,ratio,gas,engagement,rpm)

# With no spark the engine is only a pump. The starter turns it, or the road
# does through the clutch, and it holds a car parked in gear.
func coast(h,ratio,engagement):
	var rpm = absf(engine)/RAD_PER_RPM
	var drag = .65*(spec.friction+spec.friction_per_rpm*rpm)+spec.vacuum*smoothstep(spec.vacuum_range[0],spec.vacuum_range[1],rpm)
	if cranking: engine = move_toward(engine,spec.crank_rpm*RAD_PER_RPM,spec.crank_torque*h/spec.flywheel)
	else: engine = move_toward(engine,0.,drag*h/spec.flywheel)
	return couple(h,ratio,0.,engagement,rpm)

# Pass torque through the clutch and the slack in the gears.
func couple(h,ratio,gas,engagement,rpm):
	if box: return box.couple(h)
	if ratio==0. or engagement<=0.:
		clutch_nm = 0.
		return 0.
	var turning = 0.
	for i in driven: turning += omega[i]
	var share = driven.size()
	var mismatch = engine-ratio*turning/share
	# Take up the gap between the two faces of the teeth on torque reversal.
	var next = clampf(lash+mismatch*h,-spec.play,spec.play)
	var contact_speed = mismatch-(next-lash)/h
	if absf(next)==spec.play and absf(lash)<spec.play: knock = maxf(knock,engagement*minf(1.,absf(contact_speed)*.05))
	lash = next
	# Impulse to synchronise the flywheel with both reflected wheel inertias.
	# Cap it at the torque available through the assisted friction clutch.
	# Gear losses oppose power flow on both drive and overrun.
	var transfer = spec.efficiency if contact_speed>=0. else 1./spec.efficiency
	var inverse = 1./spec.flywheel+transfer*ratio*ratio/(share*spec.wheel_inertia)
	var assist = smoothstep(spec.bite[0],spec.bite[1]+gas*spec.bite[2],rpm) if mismatch>0. else 1.
	var limit = spec.clutch*engagement*assist
	clutch_nm = clampf(contact_speed/(h*inverse),-limit,limit)
	engine -= clutch_nm*h/spec.flywheel
	return ratio*clutch_nm*transfer/share

# A drum of thick fluid between the front and rear driveshafts. It drags the
# faster pair of wheels back and the slower pair along. Left and right stay
# open, so a wheel can still spin. Returns the torque added to each front wheel.
func fluid(h):
	var apart = .5*(omega[2]+omega[3]-omega[0]-omega[1])
	var drag = spec.coupling*apart/sqrt(1.+absf(apart)/spec.coupling_fade)
	# Never more than would bring the two shafts together this step.
	var most = .5*absf(apart)*spec.wheel_inertia/h
	return clampf(drag,-most,most)

# The collar only slides in while both driveshafts turn at about the same
# speed, so lift for a moment if the wheels are already spinning.
func slide_collar():
	if not asked: joined = false
	elif not joined: joined = absf(omega[2]+omega[3]-omega[0]-omega[1])<4.

# With the collar home the front and rear driveshafts are one piece. Left and
# right stay open. Returns the torque added to each front wheel.
func solid(h):
	return .25*(omega[2]+omega[3]-omega[0]-omega[1])*spec.wheel_inertia/h

func step(car,dt,brake):
	if spec.center_lock: slide_collar()
	var ratio = car.ratio(car.gear)*signf(car.gear)*spec.final_drive
	var radius = spec.tire_radius
	var spin = spec.wheel_inertia
	var duration = spec.shift_time[0] if car.automatic else spec.shift_time[1]
	var engagement = (1.-clutch_input)*(1.-smoothstep(0.,duration,car.shift_time))
	# Depress the assisted clutch during a hard stop before the flywheel
	# can drag a locked tire. A light pedal retains engine braking.
	engagement *= 1.-smoothstep(.61,.97,brake)
	# The driver clutches in when the lever holds the wheels that drive.
	for i in driven:
		if locked(i,car.rear_locked): engagement = 0.
	# Clutch in to start, and until the revs settle, unless there is gas.
	if cranking or (flare>0. and car.throttle<.05): engagement = 0.
	var gas = car.throttle
	# Soften the take-up in reverse and unload the flywheel during a shift.
	# An automatic keeps the power on.
	if ratio<0.: gas *= .72
	if ratio!=0. and not box:
		gas *= 1.-smoothstep(0.,duration,car.shift_time)
	pedal = gas if running else 0.
	for i in 4: dug[i] = Tire.wear(dug[i],rolling[i],omega[i]*radius,dt)
	if box: box.select(car,ratio,dt)
	if turbo: spool(dt)
	var h = dt/STEPS
	longitudinal.fill(0.)
	lateral.fill(0.)
	for j in STEPS:
		var axle = motor(h,ratio,gas,engagement)
		var tied = four or joined or always
		var shared = fluid(h) if four or always else (solid(h) if joined else 0.)
		for i in 4:
			var hold = locked(i,car.rear_locked)
			var speed = rolling[i]
			if hold: omega[i] = 0.
			var force: Vector2
			if hold:
				# A cable holds until the tire breaks away, then it slides.
				var slide = Vector2(speed,cross_speed[i])
				force = -slide*9000.
				var limit = loads[i]*Tire.skid(ground[i],slide.length())
				var magnitude = force.length()
				if magnitude>limit*.78 and magnitude>0.:
					var excess = (magnitude-.78*limit)/maxf(.01,.22*limit)
					force *= limit*(.78+.22*excess/sqrt(1.+excess*excess))/magnitude
			else:
				force = Tire.force(ground[i],loads[i],speed,cross_speed[i],omega[i]*radius,dug[i],spec.tire_load,brake if i<2 else brake*REAR_BITE)
				# Rolling drag comes from the ground, not from the axle.
				force.x -= resistance[i]
			longitudinal[i] += force.x/STEPS
			lateral[i] += force.y/STEPS
			if not hold:
				var reaction = (force.x+resistance[i])*radius
				omega[i] += h*((axle if powered[i] else 0.)-reaction)/spin
				if tied: omega[i] += h*(shared if i<2 else -shared)/spin
				var brake_nm = brake*spec.brakes[i]
				omega[i] = move_toward(omega[i],0.,brake_nm*h/spin)
				car.wheel_angles[i] = fmod(car.wheel_angles[i]+omega[i]*h,TAU)
			slip[i] = omega[i]*radius-speed
	car.rpm = engine/RAD_PER_RPM
