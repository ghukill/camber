extends Node3D

var road = preload("res://scripts/road.gd").new()
const Coast = preload("res://scripts/coast.gd")
const Meadow = preload("res://scripts/meadow.gd")
const Ground = preload("res://scripts/ground.gd")
var coast
var ground_drive = "--ground" in OS.get_cmdline_user_args()
var inspect_ground = false
var car = preload("res://scripts/drive.gd").new()
var sedan = preload("res://scripts/sedan.gd").new()
var wagon = preload("res://scripts/wagon.gd").new()
var body = sedan
var other = preload("res://scripts/sedan.gd").new()
var camera = Camera3D.new()
var head = preload("res://scripts/head.gd").new()
var scrub
var free_camera = preload("res://scripts/free_camera.gd").new()
var look = preload("res://scripts/look_around.gd").new()
var mode = 0:
	set(value):
		look.reset()
		mode = value
var passer = preload("res://scripts/sedan.gd").new()
var passing_s = -100.0
var passing = false
var last_turnout = -300.0
var traffic = 245.0
var headlights = true
var high_beam = false
var heat = 2
var help = false
var mirror = SubViewport.new()
var rear = Camera3D.new()
var dash
var sound
var elapsed = 0.0
var glance = 0
var display_mode = 1
# Packaged play and the editor use the local save slots. Review scripts
# instantiate the scene outside the main scene and keep their own settings.
const Lighting = preload("res://scripts/blue_hour.gd")
var mood = Lighting.new("" if Engine.get_main_loop().get_script() else Lighting.SAVE_PATH)

func _enter_tree():
	if DisplayServer.get_name() == "headless" or "--resolution" in OS.get_cmdline_args():
		return
	var window = get_window()
	if window.mode != Window.MODE_WINDOWED or window.is_embedded():
		return
	var area = DisplayServer.screen_get_usable_rect(window.current_screen)
	var unit = floori(.8 * minf(area.size.x / 16., area.size.y / 9.))
	window.size = Vector2i(16, 9) * unit
	window.position = area.position + (area.size - window.size) / 2

# Keep the dash and CRT at window resolution. On large displays limit
# just the 3D pass in Backroads. Clean and photo views retain full detail.
func render_scale():
	var window = get_window()
	var limited = ground_drive and display_mode!=0 and not free_camera.active
	window.scaling_3d_scale = minf(1.,1800./maxi(window.size.y,1)) if limited else 1.

func _ready():
	get_window().size_changed.connect(render_scale)
	add_child(car)
	car.add_child(sedan)
	sedan.build(car,car.spec.bodies[0].paint,car.spec)
	car.add_child(wagon)
	wagon.build(car,car.spec.bodies[1].paint,car.spec)
	sedan.hide()
	wagon.hide()
	if "--wagon" in OS.get_cmdline_user_args(): body = wagon
	add_child(other)
	other.build(null,"beb398",car.spec)
	add_child(passer)
	passer.build(null,"345665",car.spec)
	passer.visible = false
	add_child(camera)
	camera.current = true
	camera.near = .045
	camera.far = 1250
	mirror.size = Vector2i(432,104)
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mirror)
	mirror.add_child(rear)
	rear.fov = 19
	rear.far = 270
	rear.current = true
	var layer = CanvasLayer.new()
	add_child(layer)
	dash = preload("res://scripts/cabin.gd").new()
	layer.add_child(dash)
	dash.setup(self)
	sound = preload("res://scripts/audio.gd").new()
	add_child(sound)
	scrub = preload("res://scripts/scrub.gd").new()
	add_child(scrub)
	car.seam_crossed.connect(sound.hit_seam)
	load_drive()
	add_child(free_camera)
	free_camera.setup(self)

func load_drive():
	render_scale()
	look.reset()
	inspect_ground = false
	if coast:
		for beam in coast.lamps: beam.free()
		coast.free()
	road.terrain = Ground.new(road) if ground_drive else null
	coast = Meadow.new() if ground_drive else Coast.new()
	add_child(coast)
	coast.build(road)
	car.setup(road)
	car.transform = car.pending_pose
	traffic = 245.
	passing = false
	last_turnout = -300.
	rear.environment = coast.env.duplicate()
	coast.reflection_env = rear.environment
	rear.environment.volumetric_fog_enabled = false
	rear.environment.glow_enabled = false
	for x in [-.58,.58]:
		var beam = SpotLight3D.new()
		car.add_child(beam)
		beam.position = Vector3(x,.13,-2.23)
		beam.rotation.x = -.05
		beam.spot_range = 40
		beam.spot_angle = 28
		beam.spot_attenuation = 1.6
		beam.light_energy = 7
		beam.light_color = Color("ffd097")
		coast.lamps.append(beam)
	mood.apply(coast)

func pull_over(index=0):
	var s = (148. if index==0 else 185.) if ground_drive else road.PULLOFFS[index]
	var side = (4.69 if index==0 else 28.) if ground_drive else 8.3
	car.reset(s,side)
	coast.ferry.travel = 34. if index==0 else 715.
	last_turnout = -300.0
	passing = false
	traffic = s+(190. if ground_drive else 350.)

func visit(route,d):
	look.reset()
	car.place(Transform3D(route.frame(d),route.point(d)))
	passing = false

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_EXIT_TREE]:
		look.release()

func _input(event):
	if free_camera.active: return
	look.handle(event,self)
	if not event is InputEventKey or not event.pressed: return
	if event.echo and event.keycode not in [KEY_MINUS,KEY_EQUAL]: return
	if mood.opened and mood.adjust(event.keycode,coast): return
	match event.keycode:
		KEY_TAB: mood.cycle(coast)
		KEY_V:
			display_mode = (display_mode+1)%3
			render_scale()
			$Display.visible = display_mode != 0
			$Display/Tube.material.set_shader_parameter("heavy_crt",display_mode == 2)
			$Display/Tube.material.set_shader_parameter("strength",1.36 if display_mode == 2 else 1.0)
		KEY_C: mode = (mode+1)%7
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7: mode = event.keycode-KEY_1
		KEY_8:
			body.hide()
			body = wagon if body==sedan else sedan
			mood.notify_driver("Corolla   /   Wagon" if body==wagon else "Corolla   /   Sedan")
		KEY_9:
			ground_drive = not ground_drive
			load_drive()
			mood.notify_driver("Ground   /   Backroads" if ground_drive else "Blue Hour   /   Mile")
		KEY_U:
			if ground_drive: visit(road.terrain.fork,road.terrain.climb.junction-17.)
		KEY_O:
			if ground_drive: visit(road.terrain.climb,road.terrain.climb.snow_line-25.)
		KEY_0:
			if ground_drive: visit(road.terrain.climb,road.terrain.climb.length-9.)
		KEY_K:
			if ground_drive: visit(road.terrain.fork,road.terrain.hollow.junction-16.)
		KEY_I:
			inspect_ground = not inspect_ground
		KEY_PERIOD:
			car.unit.wetness = 1. if car.unit.wetness==.4 else (0. if car.unit.wetness==1. else .4)
			mood.notify_driver("Pavement   /   "+car.unit.condition())
		KEY_BACKSLASH:
			var stopping = car.telemetry.file!=null
			var recording = car.telemetry.toggle()
			mood.notify_driver("Recording CSV" if recording else ("CSV saved" if stopping else "Recording failed"))
		KEY_T: pull_over()
		KEY_Y: pull_over(1)
		KEY_B:
			mood.opened = not mood.opened
			help = false
		KEY_H:
			help = not help
			mood.opened = false
		KEY_F: heat = (heat+1)%4
		KEY_L: headlights = not headlights
		KEY_J:
			high_beam = not high_beam
			headlights = true
		KEY_M: car.automatic = not car.automatic
		KEY_E,KEY_Q:
			car.automatic = false
			car.shift(car.gear+(1 if event.keycode==KEY_E else -1))
		KEY_N: car.shift(0)
		KEY_R: car.shift(1 if car.gear < 0 else -1)
		KEY_P: car.toggle_parking_brake()
		KEY_HOME,KEY_ENTER:
			look.reset()
			car.restart()
			passing = false
			last_turnout = -300.
			traffic = 245.0
			coast.ferry.travel = 0.
		KEY_BACKSPACE:
			look.reset()
			car.recover()

func _process(dt):
	elapsed += dt
	coast.ferry.update_route(dt)
	dash.queue_redraw()
	traffic -= dt*15.8
	glance = int(Input.is_key_pressed(KEY_X))-int(Input.is_key_pressed(KEY_Z))
	if not glance: glance = look.glance
	for beam in coast.lamps:
		beam.visible = headlights
		beam.spot_range = 78 if high_beam else 40
		beam.rotation.x = -.009 if high_beam else -.05
	coast.surf.set_shader_parameter("high_beam",high_beam)
	for finish in coast.reflectors.values():
		finish.set_shader_parameter("car",car.position)
		finish.set_shader_parameter("aim",-car.basis.z)
		finish.set_shader_parameter("reach",102. if high_beam else 59.)
		finish.set_shader_parameter("intensity",mood.values[3]*.01 if headlights else 0.)
	var s = -car.position.z
	# Let eyes settle in the shade over a few seconds. The cabin instruments
	# stay at constant brightness, independent of outdoor exposure.
	var cover = road.terrain.sample(car.position).cover if ground_drive else coast.canopy(s)
	var exposure = 1.0 + .14*cover
	coast.env.tonemap_exposure = lerpf(coast.env.tonemap_exposure,exposure,1.-exp(-dt*.72))
	if ground_drive:
		road.terrain.tracks.flush()
		coast.stems.set_shader_parameter("car",car.position)
		coast.stems.set_shader_parameter("aim",-car.basis.z)
	if not ground_drive and s<2:
		last_turnout = -300.0
		passing = false
	if not passing and road.offset(car.position)>5.4 and abs(car.speed)<7 and abs(s-last_turnout)>90 and (not ground_drive or s<455.):
		passing = true
		last_turnout = s
		passing_s = maxf(-85.,s-104) if ground_drive else s-104
	if passing:
		passing_s += dt*16.8
		passing = passing_s < s+140 and passing_s > s-180
		passer.transform = Transform3D(road.frame(passing_s),road.point(passing_s,1.83,.51))
	if ground_drive and passing_s>480.: passing = false
	passer.visible = passing
	if ground_drive:
		if traffic < -88.: traffic = 480.
	elif traffic < s-160 or traffic > s+900: traffic = s+randf_range(520,840)
	other.transform = Transform3D(road.frame(traffic).rotated(Vector3.UP,PI),road.point(traffic,-1.83,.51))
	coast.surf.set_shader_parameter("car",car.position)
	coast.surf.set_shader_parameter("aim",-car.basis.z)
	var nearest = other
	if passing and car.position.distance_to(passer.position)<car.position.distance_to(other.position):
		nearest = passer
	coast.surf.set_shader_parameter("other",nearest.position)
	coast.surf.set_shader_parameter("other_aim",-nearest.basis.z)
	coast.surf.set_shader_parameter("headlights",headlights)
	body.visible = mode != 0
	body.animate()
	for light in body.fronts: light.material_override = body.mat("ffe2ae",4.0 if headlights else 0.0)
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == 0 else SubViewport.UPDATE_DISABLED
	rear.global_transform = car.transform*Transform3D(Basis(Vector3.UP,PI),Vector3(0,.67,2.24))
	head.update(car,dt)
	camera.fov = 63
	camera.transform = car.transform
	match mode:
		0:
			camera.fov = 59
			camera.translate_object_local(car.spec.seat)
			head.seat(camera)
			if glance:
				camera.position.y += .16
				camera.rotate_object_local(Vector3.UP,-1.27*glance)
				camera.rotate_object_local(Vector3.RIGHT,-.07)
			else:
				camera.rotate_object_local(Vector3.RIGHT,.045)
		1:
			head.chase(camera,car)
		2:
			camera.translate_object_local(Vector3(-1.35,.37,1.88))
			camera.rotate_object_local(Vector3.UP,-.18)
			camera.rotate_object_local(Vector3.RIGHT,-.24)
		3:
			camera.translate_object_local(Vector3(-1.19,-.16,-.43))
			camera.rotate_object_local(Vector3.UP,-.39)
			camera.rotate_object_local(Vector3.RIGHT,-.19)
		4:
			camera.translate_object_local(Vector3(0,-.24,-2.28))
		5:
			camera.position = car.position-car.basis.z*5.6-car.basis.x*2.3+Vector3.UP*.59
			camera.look_at(car.position)
		6:
			var station = floor(s/65)*65+47
			camera.position = road.point(station,4.73,1.32)
			if ground_drive:
				var route = road.terrain.nearest(car.position,road.offset(car.position))
				if route:
					var fork = route[0]
					var d = route[1]
					var spot = minf(floor(d/46.)*46.+29.,fork.length-8.)
					camera.position = fork.point(spot,fork.half_width(spot,1.)+.42)
					camera.position.y = road.height(camera.position)+1.32
			camera.look_at(car.position)
			camera.fov = clampf(430/camera.position.distance_to(car.position),24,72)
	look.apply(self,dt)
	if ground_drive and mode!=0:
		camera.position.y = maxf(camera.position.y,road.height(camera.position)+.11)
	sound.update(self,dt)
	scrub.update(self,dt)

func metres():
	return car.trip_metres if ground_drive else road.distance(-car.position.z)
