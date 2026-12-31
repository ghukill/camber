extends RefCounted

# SI throughout. The two front wheels share equal differential torque.
# Resolve the small rotating masses faster than the 120 Hz chassis.
const RADIUS = .29
const FLYWHEEL = .145
const WHEEL = 1.12
const FINAL_DRIVE = 4.04
const RAD_PER_RPM = TAU/60.
const PLAY = .041
const EFFICIENCY = .87
const STEPS = 8
# Slip the assisted foot settles on, as a share of road speed. Close to
# the most the driven tires can pull with.
const EASY_SLIP = .2
var omega = [0.,0.,0.,0.]
var rolling = [0.,0.,0.,0.]
var cross_speed = [0.,0.,0.,0.]
var slip = [0.,0.,0.,0.]
var capacity = [0.,0.,0.,0.]
var resistance = [0.,0.,0.,0.]
var longitudinal = [0.,0.,0.,0.]
var lateral = [0.,0.,0.,0.]
var clutch_nm = 0.
var lash = 0.
var catching = false
var engine = 850.*RAD_PER_RPM
var clutch_input = 0.
# Pedal position after the assisted foot. Shown in the contact panel.
var pedal = 0.
var foot = 1.
var wetness = .4
# Bits in FL, FR, RL, RR order. A vehicle can pull one cable or two.
var parking_mask = 0b1100

func condition():
	return "Damp" if wetness==.4 else ("Wet" if wetness>0. else "Dry")

func reset():
	catching = false
	engine = 850.*RAD_PER_RPM
	clutch_nm = 0.
	lash = 0.
	foot = 1.
	for a in [omega,slip,rolling,cross_speed,longitudinal,lateral]: a.fill(0.)

func locked(i,lever):
	return lever and (parking_mask & (1<<i))!=0

func shift():
	catching = engine>3000.*RAD_PER_RPM
	lash = 0.
	clutch_nm = 0.

# Share of full-throttle torque behind a partly open throttle plate. At low
# revs the engine needs little air, so a small opening nearly fills it.
# Higher up the same opening starves it.
func breathing(gas,rpm):
	var supply = 2.4*pow(gas,1.5)*6000./maxf(rpm,700.)
	return supply/pow(1.+supply*supply*supply,1./3.)*lerpf(1.,1.024,gas)

# Hold the pedal down and the driver still lifts a little when the front
# tires spin up, then feeds the power back in as they bite.
func lift(gas,direction,dt):
	var spin = 0.
	for i in 2: spin = maxf(spin,slip[i]*direction/maxf(2.8,absf(rolling[i])))
	var error = EASY_SLIP-spin
	foot = clampf(foot+error*(22. if error<0. else 7.)*dt,.06,1.)
	return minf(gas,foot)

func motor(h,ratio,gas,engagement):
	var rpm = engine/RAD_PER_RPM
	var idle = clampf((905.-rpm)*.19,0.,76.)
	var output = maxf(0.,118.-.0000042*pow(rpm-3900.,2))
	var friction = 8.2+.00265*rpm
	var combustion = (output+friction)*breathing(gas,rpm)*(1.-smoothstep(6320.,6690.,rpm))
	engine += (idle+combustion-friction)*h/FLYWHEEL
	if ratio==0. or engagement<=0.:
		clutch_nm = 0.
		return 0.
	var mismatch = engine-ratio*(omega[0]+omega[1])*.5
	# Take up the gap between the two faces of the teeth on torque reversal.
	var next = clampf(lash+mismatch*h,-PLAY,PLAY)
	var contact_speed = mismatch-(next-lash)/h
	lash = next
	# Impulse to synchronise the flywheel with both reflected wheel inertias.
	# Cap it at the torque available through the assisted friction clutch.
	# Gear losses oppose power flow on both drive and overrun.
	var transfer = EFFICIENCY if contact_speed>=0. else 1./EFFICIENCY
	var inverse = 1./FLYWHEEL+transfer*ratio*ratio/(2.*WHEEL)
	var assist = smoothstep(865.,1060.+gas*425.,rpm) if mismatch>0. else 1.
	var limit = 174.*engagement*assist
	clutch_nm = clampf(contact_speed/(h*inverse),-limit,limit)
	engine -= clutch_nm*h/FLYWHEEL
	return .5*ratio*clutch_nm*transfer

func step(car,dt,brake):
	var ratio = car.ratio(car.gear)*signf(car.gear)*FINAL_DRIVE
	var duration = .33 if car.automatic else .12
	var engagement = (1.-clutch_input)*(1.-smoothstep(0.,duration,car.shift_time))
	# Depress the assisted clutch during a hard stop before the flywheel
	# can drag a locked tire. A light pedal retains engine braking.
	engagement *= 1.-smoothstep(.61,.97,brake)
	var gas = car.throttle
	if car.easing and ratio!=0.: gas = lift(gas,signf(ratio),dt)
	else: foot = 1.
	pedal = gas
	# Soften the take-up in reverse and unload the flywheel during a shift.
	if ratio<0.: gas *= .72
	if ratio!=0.:
		gas *= 1.-smoothstep(0.,duration,car.shift_time)
		# The assisted driver lifts while the clutch absorbs a large
		# positive rev mismatch. Stored flywheel energy still drives the axle.
		var overspeed = engine-car.speed*ratio/RADIUS
		if overspeed<850.*RAD_PER_RPM: catching = false
		if catching: gas *= 1.-smoothstep(850.,1780.,overspeed/RAD_PER_RPM)
	var h = dt/STEPS
	longitudinal.fill(0.)
	lateral.fill(0.)
	for j in STEPS:
		var axle = motor(h,ratio,gas,engagement)
		for i in 4:
			var hold = locked(i,car.rear_locked)
			var speed = rolling[i]
			var grip = capacity[i]
			if hold: omega[i] = 0.
			var delta = omega[i]*RADIUS-speed
			# Low-speed creep regularises slip near rest. The stiffness limit
			# also keeps a hard landing stable at this substep size.
			var scale_speed = maxf(absf(speed),maxf(2.8,grip*.00086))
			var demand = 10.5*delta/scale_speed
			var fx = grip*demand/sqrt(1.+demand*demand)
			var fy = -cross_speed[i]*minf(3900.,20600./maxf(1.,absf(speed)))
			var scrub = smoothstep(.15,.95,absf(delta)/scale_speed)
			var limit = grip*(1.-.155*scrub)
			# Share a finite contact patch. A locked wheel slides in the
			# direction of travel, including sideways on a handbrake turn.
			var force = Vector2(fx-resistance[i],fy)
			if hold:
				force = -Vector2(speed,cross_speed[i])*5200.
			var magnitude = force.length()
			if magnitude>limit*.78 and magnitude>0.:
				var excess = (magnitude-.78*limit)/maxf(.01,.22*limit)
				force *= limit*(.78+.22*excess/sqrt(1.+excess*excess))/magnitude
			longitudinal[i] += force.x/STEPS
			lateral[i] += force.y/STEPS
			if not hold:
				var reaction = (force.x+resistance[i])*RADIUS
				omega[i] += h*((axle if i<2 else 0.)-reaction)/WHEEL
				var brake_nm = brake*(843. if i<2 else 497.)
				omega[i] = move_toward(omega[i],0.,brake_nm*h/WHEEL)
				car.wheel_angles[i] = fmod(car.wheel_angles[i]+omega[i]*h,TAU)
			slip[i] = omega[i]*RADIUS-speed
	car.rpm = engine/RAD_PER_RPM
