extends RefCounted

# SI throughout. The two front wheels share equal differential torque.
# Resolve the small rotating masses faster than the 120 Hz chassis.
const RADIUS = .29
const FLYWHEEL = .115
# A little more than the car in the driveway. Holding back is up to the driver.
const EAGER = 1.14
const VACUUM = 44.
const WHEEL = .9
const FINAL_DRIVE = 4.04
const RAD_PER_RPM = TAU/60.
const PLAY = .041
const EFFICIENCY = .87
const STEPS = 8
const Tire = preload("res://scripts/tire.gd")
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
var engine = 850.*RAD_PER_RPM
var clutch_input = 0.
var wetness = .4
# Bits in FL, FR, RL, RR order. A vehicle can pull one cable or two.
var parking_mask = 0b1100

func condition():
	return "Damp" if wetness==.4 else ("Wet" if wetness>0. else "Dry")

func reset():
	engine = 850.*RAD_PER_RPM
	clutch_nm = 0.
	lash = 0.
	for a in [omega,dug,slip,rolling,cross_speed,longitudinal,lateral]: a.fill(0.)

func locked(i,lever):
	return lever and (parking_mask & (1<<i))!=0

func shift():
	lash = 0.
	clutch_nm = 0.

# Share of full-throttle torque behind a partly open throttle plate. At low
# revs the engine needs little air, so a small opening nearly fills it.
# Higher up the same opening starves it.
func breathing(gas,rpm):
	var supply = 2.4*pow(gas,1.5)*6000./maxf(rpm,700.)
	return supply/pow(1.+supply*supply*supply,1./3.)*lerpf(1.,1.024,gas)

func motor(h,ratio,gas,engagement):
	var rpm = engine/RAD_PER_RPM
	var idle = clampf((905.-rpm)*.25,0.,76.)
	var output = EAGER*maxf(0.,118.-.0000042*pow(rpm-3900.,2))
	var friction = 10.4+.0035*rpm
	# A closed throttle makes the engine pull against its own vacuum. Lifting
	# drags the revs down and tips the car onto its nose.
	var filled = breathing(gas,rpm)
	friction += VACUUM*(1.-minf(filled,1.))*smoothstep(1300.,4200.,rpm)
	var combustion = (output+friction)*filled*(1.-smoothstep(6320.,6690.,rpm))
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
	var limit = 215.*engagement*assist
	clutch_nm = clampf(contact_speed/(h*inverse),-limit,limit)
	engine -= clutch_nm*h/FLYWHEEL
	return .5*ratio*clutch_nm*transfer

func step(car,dt,brake):
	var ratio = car.ratio(car.gear)*signf(car.gear)*FINAL_DRIVE
	var duration = .26 if car.automatic else .12
	var engagement = (1.-clutch_input)*(1.-smoothstep(0.,duration,car.shift_time))
	# Depress the assisted clutch during a hard stop before the flywheel
	# can drag a locked tire. A light pedal retains engine braking.
	engagement *= 1.-smoothstep(.61,.97,brake)
	var gas = car.throttle
	# Soften the take-up in reverse and unload the flywheel during a shift.
	if ratio<0.: gas *= .72
	if ratio!=0.:
		gas *= 1.-smoothstep(0.,duration,car.shift_time)
	for i in 4: dug[i] = Tire.wear(dug[i],rolling[i],omega[i]*RADIUS,dt)
	var h = dt/STEPS
	longitudinal.fill(0.)
	lateral.fill(0.)
	for j in STEPS:
		var axle = motor(h,ratio,gas,engagement)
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
				force = Tire.force(ground[i],loads[i],speed,cross_speed[i],omega[i]*RADIUS,dug[i])
				# Rolling drag comes from the ground, not from the axle.
				force.x -= resistance[i]
			longitudinal[i] += force.x/STEPS
			lateral[i] += force.y/STEPS
			if not hold:
				var reaction = (force.x+resistance[i])*RADIUS
				omega[i] += h*((axle if i<2 else 0.)-reaction)/WHEEL
				var brake_nm = brake*(1010. if i<2 else 590.)
				omega[i] = move_toward(omega[i],0.,brake_nm*h/WHEEL)
				car.wheel_angles[i] = fmod(car.wheel_angles[i]+omega[i]*h,TAU)
			slip[i] = omega[i]*RADIUS-speed
	car.rpm = engine/RAD_PER_RPM
