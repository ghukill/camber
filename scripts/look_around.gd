extends RefCounted

# Driving view only. The selected mount is rebuilt every frame, so a reset
# can blend back to its live position even while the car is turning.
var dragging := false
var previous_mouse_mode
var glance := 0
var glance_motion := 0.
var active := false
var blend := 0.
var yaw := 0.
var pitch := 0.
var distance := 0.
var desired_yaw := 0.
var desired_pitch := 0.
var desired_distance := 0.
var mount_yaw := 0.

func release():
	if dragging:
		dragging = false
		Input.mouse_mode = previous_mouse_mode
	glance = 0
	glance_motion = 0.

func reset():
	release()
	active = false
	blend = 0.

func handle(event,game):
	if event is InputEventKey:
		if event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			release()
			active = false
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed and not dragging:
				previous_mouse_mode = Input.mouse_mode
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				dragging = true
			elif not event.pressed:
				release()
		elif event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
			release()
			active = false
		elif game.mode and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			begin(game)
			var steps = -event.factor if event.button_index == MOUSE_BUTTON_WHEEL_UP else event.factor
			desired_distance = clampf(desired_distance*exp(clampf(steps*.16,-3.,3.)),1.75,10.)
	if event is InputEventMouseMotion and dragging:
		# Relative motion uses the same logical 1600-wide viewport at every window size.
		var delta = event.relative
		if game.mode == 0:
			glance_motion = clampf(glance_motion+delta.x,-150.,150.)
			glance = int(signf(glance_motion)) if absf(glance_motion)>60 else 0
		elif delta.length_squared()>0:
			begin(game)
			desired_yaw -= delta.x*.005
			desired_pitch = clampf(desired_pitch+delta.y*.004,-.28,1.35)

func pivot(game):
	# Wheel view follows the axle as the body rises and falls around it.
	if game.mode == 3:
		return game.car.to_global(Vector3(0,-.215,-1.22))
	return game.car.to_global(Vector3(0,.04,0))

func begin(game):
	if active: return
	active = true
	if blend>0.: return
	var offset = game.car.basis.inverse()*(game.camera.position-pivot(game))
	yaw = atan2(offset.x,offset.z)
	pitch = clampf(atan2(offset.y,Vector2(offset.x,offset.z).length()),-.28,1.35)
	distance = clampf(offset.length(),1.75,10.)
	desired_yaw = yaw
	mount_yaw = yaw
	desired_pitch = pitch
	desired_distance = distance

func apply(game,dt):
	if not active and blend==0.: return
	var ease = 1.-exp(-16.*dt)
	yaw = lerpf(yaw,desired_yaw,ease)
	pitch = lerpf(pitch,desired_pitch,ease)
	distance = lerpf(distance,desired_distance,ease)
	blend = move_toward(blend,1. if active else 0.,dt*3.4)
	if blend==0.: return
	var weight = smoothstep(0.,1.,blend)
	var camera = game.camera
	var car = game.car
	var focus = pivot(game)
	# Move along an arc on the way in and out. Interpolating the two
	# positions directly can take the camera straight through the car.
	var base = car.basis.inverse()*(camera.position-focus)
	# Keep the same side of the arc during the blend, even across ±π.
	var home = atan2(base.x,base.z)
	mount_yaw = (yaw if blend==1. else mount_yaw)
	mount_yaw += angle_difference(mount_yaw,home)
	var heading = lerpf(mount_yaw,yaw,weight)
	var elevation = lerpf(atan2(base.y,Vector2(base.x,base.z).length()),pitch,weight)
	var lens = Vector3(sin(heading)*cos(elevation),sin(elevation),cos(heading)*cos(elevation))
	# A rounded box gives the ends of the car more clearance than the doors.
	var wheel = game.mode==3
	var end = (4.68 if lens.z>0 else 2.24) if wheel else 3.46
	var top = 1.97 if wheel else 1.72
	var scaled = lens/Vector3(1.75,top,end)
	var squared = scaled*scaled
	var minimum = pow(squared.length_squared(),-.25)
	# Keep scrolling responsive even when close to the long ends of the car.
	var clearance = maxf(0.,minimum-1.75)*(1.-smoothstep(1.75,6.,distance))
	var radius = lerpf(base.length(),maxf(minimum,distance+clearance),weight)
	var pos = focus + car.basis*lens*radius
	# The forest bank rises beyond the left ditch. Keep the lens above
	# the graded road, and lift over the guardrail on the water side.
	var road = game.road
	var t = road.offset(pos)
	var s = -pos.z
	var lift = 0.
	if not road.terrain:
		lift = maxf(0.,-t-5.2)*(.67+.17*sin(s/28.))
		if not road.driveway(s): lift += .86*smoothstep(road.edge(s)-.72,road.edge(s),t)
	pos.y += weight*maxf(0.,road.height(pos)+.14+lift-pos.y)
	var offset = Basis.looking_at((focus-camera.position).normalized()).inverse()*camera.basis
	camera.position = pos
	if wheel:
		# Aim across the face of the near tire at close range.
		focus += car.basis.x*.77*lens.x*(1.-smoothstep(2.,4.,radius))*weight
	var aim = Basis.looking_at((focus-pos).normalized())
	camera.basis = aim*offset.slerp(Basis.IDENTITY,weight)
	camera.fov = lerpf(camera.fov,55.,weight)
