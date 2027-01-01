extends RefCounted

# Cruise control, and a second pair of hands that can keep the lane. It works
# the same gas, brake and steering wheel the driver does, so it can run short
# of power on a hill or wide on ice. The driver always wins: brake to switch
# it off, or steer and it waits until you let go.
const MPH = .44704
const SLOWEST = 10.*MPH
const FASTEST = 90.*MPH
# Keeping the lane also slows for a bend that can't be taken at the set speed.
# Turn this off to have it hold its speed and hope.
const SLOW_FOR_BENDS = true
# How hard it will lean on the tires in a bend, as a share of their grip, and
# how firmly it brakes for one in m/s². High, so it only slows when it must.
const LEAN = .5
const EASE = 1.9
# Metres it may be past the centre line and still find a lane.
const WIDEST = 5.3
# Where it pulls up before the pavement ends.
const SHORT = 22.

signal said(text)
var on = false
var lane = false
# The speed it holds, and the one it wants now, in m/s.
var target = 0.
var goal = 0.
# The angle it wants at the front wheels, when it's the one steering.
var steering = false
var angle = 0.
var trim = 0.
var lean = 0.
var push = 0.
var pedal = 0.
# Seconds since the driver let go of the wheel.
var idle = 0.
var wait = 0
# Which lane it keeps. 1 is the right-hand one, 0 the one by the centre.
var slot = 1
var limit = INF

func toggle(car):
	if on: return off("Cruise off")
	if car.gear<1 or not car.unit.running or car.speed<SLOWEST:
		said.emit("Cruise needs 10 mph")
		return
	on = true
	lane = false
	steering = false
	target = clampf(roundf(car.speed/MPH)*MPH,SLOWEST,FASTEST)
	goal = target
	push = 0.
	pedal = minf(car.throttle,.5)
	said.emit("Cruise   /   %d mph"%mph())

func mph(): return roundi(target/MPH)

func nudge(by):
	if on: target = clampf(roundf(target/MPH+by)*MPH,SLOWEST,FASTEST)

func keep_lane(car):
	if not on:
		said.emit("Set cruise first   /   O")
	elif lane: let_go("Lane keeping off")
	elif not find(car): said.emit("No lane to keep here")
	else:
		lane = true
		idle = 1.
		trim = 0.
		angle = car.steer
		wait = 0
		choose_lane(car,find(car))
		limit = INF
		said.emit("Keeping the lane")

func off(why=""):
	if on and why: said.emit(why)
	on = false
	lane = false
	steering = false

func let_go(why):
	lane = false
	steering = false
	goal = target
	said.emit(why)

# Which way along the road the car is headed, or 0 if it isn't on it. The
# back roads are too narrow to have lanes.
func find(car):
	var road = car.road
	var s = road.station(car.position)
	if s<road.terrain.START_PAVING or s>road.terrain.END_PAVING: return 0
	if absf(road.offset(car.position))>WIDEST+road.extra(s): return 0
	var facing = (-car.basis.z).dot(road.direction(s))
	return 0 if absf(facing)<.55 else (1 if facing>0. else -1)

# Once per physics tick while it's on. Takes the driver's own gas, brake and
# steering, and returns the gas and brake to use.
func drive(car,gas,brake,turn,dt):
	if brake>.04 or car.rear_locked or car.gear<1 or not car.unit.running or car.unit.clutch_input>.5:
		off("Cruise off")
		return Vector2(gas,brake)
	if car.speed<SLOWEST*.6 and not (lane and goal<SLOWEST):
		off("Cruise off")
		return Vector2(gas,brake)
	goal = target
	if lane:
		var way = find(car)
		if way==0: let_go("Lane keeping off")
		else:
			hold_lane(car,way,turn,dt)
			if arrived(car,way): return Vector2(gas,1.)
	return hold_speed(car,gas,dt)

func hold_speed(car,gas,dt):
	var spec = car.spec
	var error = goal-car.speed
	var moving = car.shift_time<=0.
	# The last of the error, such as a headwind it can't see.
	if moving and gas<=pedal and pedal<1. and absf(error)<2.5: push = clampf(push+error*.16*dt,-.5,.5)
	var wanted = clampf(error*.55,-EASE*1.3,1.3)+push
	var up = -car.basis.z.y
	var force = car.mass*(wanted+9.81*up)+spec.air_drag*car.speed*car.speed+spec.rolling_drag
	var need = gas_for(car,force)
	pedal = move_toward(pedal,need,dt*(1.3 if need>pedal else 2.6))
	var squeeze = 0.
	# Plain cruise never brakes. With the lane to keep, it may.
	if lane and gas<.05 and need<=0. and car.speed>goal+(.25 if goal<target else 2.5):
		var drag = car.mass*9.81*up+spec.air_drag*car.speed*car.speed+spec.rolling_drag+300.
		var stop = 0.
		for nm in spec.brakes: stop += nm/spec.tire_radius
		squeeze = clampf((-car.mass*wanted-drag)/stop,0.,.5)
		# An automatic leans on the brakes when it's nearly stopped.
		if goal<4.: squeeze = minf(.5,squeeze+.16*(car.speed-goal))
	return Vector2(maxf(gas,pedal),squeeze)

# How far to press the pedal for this much force at the tires. It runs the
# engine's own sums backward.
func gas_for(car,force):
	var spec = car.spec
	var unit = car.unit
	var through = absf(car.ratio(car.gear))*spec.final_drive/spec.tire_radius*spec.efficiency
	var rpm = maxf(car.rpm,700.)
	var friction = spec.friction+spec.friction_per_rpm*rpm
	var output = spec.eager*maxf(1.,spec.torque-spec.torque_fall*pow(rpm-spec.torque_rpm,2))
	var filled = (force/through+friction)/(output+friction)
	if filled<=.02: return 0.
	if filled>=.97: return 1.
	# With the throttle nearly shut the engine also pulls a vacuum.
	var supply = filled/pow(1.-filled*filled*filled,1./3.)
	return clampf(pow(supply*rpm/(2.4*spec.breath),2./3.),0.,1.)

static func heading(v): return atan2(v.x,-v.z)

# Turn of the road in radians per metre, right positive, going up the road.
func bend(road,s):
	return wrapf(heading(road.direction(s+3.))-heading(road.direction(s-3.)),-PI,PI)/6.

func hold_lane(car,way,turn,dt):
	var road = car.road
	var s = road.station(car.position)
	var pace = maxf(car.speed,4.)
	wait -= 1
	if wait<0:
		wait = 8
		limit = look_ahead(car,s,way)
	goal = minf(target,limit)
	# Your hands are on the wheel. Wait for them to come off.
	idle = 0. if absf(turn)>.03 else idle+dt
	steering = idle>.2
	if not steering:
		angle = car.steer
		trim = 0.
		choose_lane(car,way)
		return
	# Drift back to the middle of the lane no faster than a slow walk.
	var wide = way*road.offset(car.position)-road.lane_at(s,slot)
	# Where the road gains or loses a lane the paint moves over, so go with it.
	var next = s+way*pace*.22
	var ahead = road.lane_at(next+way*10.,slot)
	var behind = road.lane_at(next-way*10.,slot)
	var drift = clampf(-wide*.9,-.85,.85)+(ahead-behind)/20.*pace
	var along = road.direction(s)*way
	var course = (-car.basis.z).lerp(car.linear_velocity/pace,smoothstep(2.,8.,car.speed))
	var astray = wrapf(heading(course)-heading(along),-PI,PI)
	var curve = way*bend(road,next)+(ahead+behind-2.*road.lane_at(next,slot))/100.+2.1*(asin(clampf(drift/pace,-.3,.3))-astray)/pace
	var most = .8*grip(car)*9.81/(pace*pace)
	curve = clampf(curve,-most,most)
	# The tires slip a little, so wind on more until the car turns enough.
	var turning = -car.angular_velocity.dot(car.basis.y)/pace
	trim = clampf(trim+(curve-turning)*car.spec.wheelbase*2.2*dt,-.09,.09)
	angle = move_toward(angle,atan(car.spec.wheelbase*curve)+trim,dt*.6)

# Whichever lane you leave it in. Where there is only one, the right-hand one
# is next when the road widens.
func choose_lane(car,way):
	var road = car.road
	var s = road.station(car.position)
	var t = way*road.offset(car.position)
	var near = road.lane_at(s,0)
	var far = road.lane_at(s,1)
	slot = 0 if far-near>2. and absf(t-near)<absf(t-far) else 1

func grip(car):
	var least = INF
	for i in 2: least = minf(least,car.tire_grip(i))
	return least

# The fastest it can go now and still make every bend it can see, and stop
# before the road runs out.
func look_ahead(car,s,way):
	var road = car.road
	var end = road.terrain.END_PAVING if way>0 else road.terrain.START_PAVING
	var left = maxf(0.,(end-s)*way-SHORT)
	var most = sqrt(2.*EASE*left)
	if not SLOW_FOR_BENDS: return most
	var hold = LEAN*grip(car)*9.81
	var d = 0.
	while d<minf(left,20.+car.speed*car.speed/(2.*EASE)):
		var turn = absf(bend(road,s+way*d))
		most = minf(most,sqrt(hold/maxf(turn,.00001)+2.*EASE*d))
		d += 5.
	return most

# Roll to a stop at the barricade and hold it there.
func arrived(car,way):
	var road = car.road
	var end = road.terrain.END_PAVING if way>0 else road.terrain.START_PAVING
	if (end-road.station(car.position))*way>SHORT+4. or car.speed>1.: return false
	off("End of the road")
	car.parked = true
	car.launch_hold = true
	return true
