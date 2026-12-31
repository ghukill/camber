extends RefCounted

# A screen can't push you into the seat, so the view does it. The driver's
# head swings against the car on a soft neck and the eyes lead into a turn.
# The chase camera trails behind. Only the picture moves, never the car.
const NECK = 13.
const DAMP = .62
var sway = Vector3.ZERO
var motion = Vector3.ZERO
var push = Vector3.ZERO
var last_velocity = Vector3.ZERO
var last_position = Vector3.INF
var trail = 0.
var lead = 0.
var rush = 0.

func reset():
	sway = Vector3.ZERO
	motion = Vector3.ZERO
	push = Vector3.ZERO
	trail = 0.
	lead = 0.
	rush = 0.

func update(car,dt):
	if dt<=0.: return
	if car.position.distance_to(last_position)>4.+car.linear_velocity.length()*dt*2.:
		reset()
		last_velocity = car.linear_velocity
	last_position = car.position
	var felt = car.basis.inverse()*(car.linear_velocity-last_velocity)/dt
	last_velocity = car.linear_velocity
	push = push.lerp(felt.limit_length(25.),1.-exp(-18.*dt))
	# Small steps keep the spring steady through a slow frame.
	var steps = ceili(dt*120.)
	var h = minf(dt,.1)/steps
	for i in steps:
		var target = -push*Vector3(.0058,.0075,.0072)
		motion += ((target-sway)*NECK*NECK-motion*2.*DAMP*NECK)*h
		sway += motion*h
	sway = sway.clamp(Vector3(-.075,-.06,-.085),Vector3(.075,.06,.085))
	var yaw = car.angular_velocity.dot(car.basis.y)
	lead = lerpf(lead,clampf(yaw*.075,-.09,.09),1.-exp(-9.*dt))
	trail = lerpf(trail,clampf(yaw*.17,-.3,.3),1.-exp(-6.*dt))
	rush = lerpf(rush,smoothstep(4.,31.,absf(car.speed)),1.-exp(-3.*dt))

# The engine rocks the car as it starts and stops. A sideways kick, in m/s.
func nudge(kick): motion += Vector3(kick,-absf(kick)*.35,0.)

# From the driver's seat. Call it with the camera already in the car.
func seat(camera):
	camera.translate_object_local(sway)
	camera.rotate_object_local(Vector3.UP,lead)
	camera.rotate_object_local(Vector3.RIGHT,sway.z*.32)
	camera.rotate_object_local(Vector3.BACK,-sway.x*.35)
	camera.fov += 9.*rush

# Behind the car. The tail swings out first and the camera comes after.
func chase(camera,car):
	var back = car.basis.z.rotated(Vector3.UP,-trail)
	var stretch = 6.85+clampf(sway.z*7.,-.5,.5)
	camera.position = car.position+back*stretch+Vector3.UP*(2.15+sway.y*1.5)
	camera.look_at(car.position-car.basis.z*4.)
	camera.fov += 8.*rush
