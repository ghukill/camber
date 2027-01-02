extends RefCounted

# A real automatic, for a car whose spec has a converter. There is no clutch.
# A fan on the engine throws fluid at a second fan on the gearbox, so the
# engine can idle in gear with the car stopped, and the car creeps. Pulling
# away, the fluid multiplies the torque. Shifts slide from one ratio to the
# next with the power on. See scripts/cars/beretta.gd for the numbers.
# The drivetrain owns this, so only point back at it loosely.
var owner
var unit:
	get: return owner.get_ref()
var spec
var parts
# The gearing the wheels feel now, on its way to the one selected.
var ratio = 0.
var pace = 0.
var aim = 0.
# How far the gearbox has taken hold, and the clutch that ties the two fans
# together at a steady speed. Both from 0 to 1.
var hold = 0.
var lockup = 0.
# How fast the governor thinks the car is going, from the driven wheels, and
# how long your foot has been on the floor.
var governor = 0.
var floored = 0.
# First gear in D runs over a one-way clutch, so lifting just lets it roll.
var freewheel = false

func setup(drivetrain):
	owner = weakref(drivetrain)
	spec = drivetrain.spec
	parts = spec.converter
	reset()

func reset():
	hold = 0.
	lockup = 0.
	governor = 0.
	floored = 0.
	ratio = 0.
	aim = 0.

func in_park(car):
	return car.launch_hold or (car.parked and absf(car.speed)<.6)

# In gear with the engine running, it wants to roll.
func creeping(car):
	return unit.running and car.gear!=0 and not in_park(car)

# What the lever says.
func lever(car):
	if in_park(car): return "P"
	if car.gear<=0: return "R" if car.gear else "N"
	return "D" if car.automatic else str(car.gear)

func revs_in(gear):
	return governor*spec.ratios[gear]*unit.revs

# Hold a lower gear only once the engine can take it.
func allows(gear):
	return gear<1 or revs_in(gear)<spec.limiter[0]

# The governor weighs road speed against your right foot. Flooring it asks for
# a lower gear, but a quick jab is ignored.
func choose(car,dt):
	var turning = 0.
	for i in unit.driven: turning += unit.omega[i]*spec.tire_radius/unit.driven.size()
	governor = lerpf(governor,turning,1.-exp(-dt*7.))
	floored = floored+dt if car.throttle>.92 else 0.
	if not car.automatic or car.gear<1 or car.shift_time>0.: return
	var g = car.gear
	if g<spec.ratios.size()-1 and revs_in(g)>parts.up[g-1][0]+parts.up[g-1][1]*car.effort: car.shift(g+1)
	elif g>1 and (governor<parts.down[g-2] or (floored>parts.wait and revs_in(g-1)<parts.kick[g-2])): car.shift(g-1)

# Once per tick: slide between ratios, take hold or let go.
func select(car,wanted,dt):
	# The gearbox pump runs off the engine, so it lets go when that stops.
	var held = wanted!=0. and unit.running and not in_park(car) and unit.engine>30.
	if hold>0. and ratio*wanted<0.: hold = 0.
	if hold==0.: ratio = wanted
	if wanted!=aim:
		aim = wanted
		pace = absf(wanted-ratio)/spec.shift_time[0]
	if held:
		ratio = move_toward(ratio,wanted,pace*dt)
		if hold==0.: unit.knock = maxf(unit.knock,.35)
		hold = move_toward(hold,1.,dt/parts.engage)
	else: hold = move_toward(hold,0.,dt*9.)
	freewheel = car.gear==1 and car.automatic
	var steady = held and car.gear>=parts.get("from",spec.ratios.size()-1) and car.shift_time<=0. and governor>parts.lock and not car.braking
	if floored>0. and floored<1.5: steady = false
	lockup = move_toward(lockup,1. if steady else 0.,dt*(1.8 if steady else 6.))

# Torque through the fluid. It returns the share for each driven wheel.
func couple(h):
	var unit = self.unit
	unit.clutch_nm = 0.
	if hold<=0.: return 0.
	var turning = 0.
	for i in unit.driven: turning += unit.omega[i]
	var share = unit.driven.size()
	var turbine = ratio*turning/share
	var engine = unit.engine
	var pump = 0.
	var out = 0.
	if engine>=turbine:
		# The further the gearbox lags, the harder the fluid pushes.
		var s = clampf(turbine/maxf(engine,1.),0.,1.)
		pump = parts.capacity*engine*engine*(1.-pow(s,6.))*(1.+.2*s)
		out = pump*lerpf(parts.stall,1.,minf(1.,s/.86))
	elif not freewheel:
		var s = maxf(engine,0.)/turbine
		pump = -.7*parts.capacity*turbine*turbine*(1.-pow(s,6.))
		out = pump
	if lockup>0.:
		var grip = clampf((engine-turbine)*8.,-parts.clutch,parts.clutch)*lockup
		pump += grip
		out += grip
	unit.clutch_nm = pump*hold
	unit.engine -= unit.clutch_nm*h/spec.flywheel
	return ratio*out*hold*(spec.efficiency if out>=0. else 1./spec.efficiency)/share
