extends Node3D

var road = preload("res://scripts/road.gd").new()
const Meadow = preload("res://scripts/meadow.gd")
const Ground = preload("res://scripts/ground.gd")
# Real roads, by the name that goes on the command line.
const STRETCHES = {"lake":"olympic"}
var stretch = ""
# Where on it to begin, in metres, or less than 0 for the near end. The
# second is for setting off the other way.
var begin_at = [-1.,-1.]
var coast
var inspect_ground = false
var car = preload("res://scripts/drive.gd").new()
# The cars you can drive, each with a body and a dash of its own.
var garage = [preload("res://scripts/cars/corolla.gd").new(),preload("res://scripts/cars/eagle.gd").new(),preload("res://scripts/cars/camry.gd").new(),preload("res://scripts/cars/beretta.gd").new(),
	preload("res://scripts/cars/volvo240.gd").new(),preload("res://scripts/cars/volvo940.gd").new(),
	preload("res://scripts/cars/forester.gd").new(),preload("res://scripts/cars/impreza.gd").new(),
	preload("res://scripts/cars/van.gd").new(),preload("res://scripts/cars/tiguan.gd").new()]
var bodies = []
var dashes = []
var chosen = 0
var body
var other = preload("res://scripts/sedan.gd").new()
var camera = Camera3D.new()
var head = preload("res://scripts/head.gd").new()
var scrub
var free_camera = preload("res://scripts/free_camera.gd").new()
var look = preload("res://scripts/look_around.gd").new()
var weather = preload("res://scripts/weather.gd").new()
var mode = 0:
	set(value):
		look.reset()
		mode = value
var passer = preload("res://scripts/sedan.gd").new()
var passing_s = -100.0
var passing = false
var last_turnout = -300.0
var traffic = 245.0
# Which way along the road the other car drives.
var traffic_way = -1
var headlights = true
var high_beam = false
var heat = 2
var help = false
var mirror = SubViewport.new()
var rear = Camera3D.new()
var dash
var backup = SpotLight3D.new()
var sag = 1.
var map
var postcards
var drives
# Start with the cards and the map. Checks and review scripts drive right away.
var ask_first = not Engine.get_main_loop().get_script()
# False until there is a world to drive in.
var arrived = false
var layer = CanvasLayer.new()
var sound
var board = preload("res://scripts/sound_board.gd").new("" if Engine.get_main_loop().get_script() else "user://engine-sound.cfg")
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
# just the 3D pass. Clean and photo views retain full detail.
func render_scale():
	var window = get_window()
	var limited = display_mode!=0 and not free_camera.active
	window.scaling_3d_scale = minf(1.,1800./maxi(window.size.y,1)) if limited else 1.

func _ready():
	get_window().size_changed.connect(render_scale)
	add_child(car)
	car.add_child(backup)
	car.cruise.said.connect(mood.notify_driver)
	for spec in garage:
		var shape = load(spec.body).new()
		car.add_child(shape)
		shape.build(car,spec.paint,spec)
		shape.hide()
		bodies.append(shape)
	# Name a car to go straight to it, as in bin/run -- --eagle
	var named = false
	for i in garage.size():
		if "--"+garage[i].name.to_lower().replace(" ","-") in OS.get_cmdline_user_args():
			chosen = i
			named = true
	for name in STRETCHES:
		if "--"+name in OS.get_cmdline_user_args():
			stretch = STRETCHES[name]
			begin_at = [103928.,-1.]
	body = bodies[chosen]
	add_child(other)
	other.build(null,"beb398",garage[0])
	add_child(passer)
	passer.build(null,"345665",garage[0])
	passer.visible = false
	add_child(camera)
	camera.current = true
	camera.near = .045
	mirror.size = Vector2i(432,104)
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(mirror)
	mirror.add_child(rear)
	rear.fov = 19
	rear.far = 270
	rear.current = true
	add_child(layer)
	for spec in garage:
		var panel = load(spec.dash).new()
		layer.add_child(panel)
		panel.setup(self)
		panel.hide()
		dashes.append(panel)
	sound = preload("res://scripts/audio.gd").new()
	add_child(sound)
	scrub = preload("res://scripts/scrub.gd").new()
	add_child(scrub)
	mood.storm = weather
	add_child(weather)
	car.seam_crossed.connect(sound.hit_seam)
	# Start with the cards out, then the map. The world is only built once you
	# pick a drive.
	var picking = not named and ask_first
	if not picking: load_drive()
	postcards = preload("res://scripts/postcards.gd").new()
	layer.add_child(postcards)
	postcards.setup(self)
	drives = preload("res://scripts/drives.gd").new()
	layer.add_child(drives)
	drives.setup(self)
	add_child(free_camera)
	free_camera.setup(self)
	if picking: postcards.open()

# A car is picked and there is nowhere to drive it yet.
func set_off():
	if stretch: travel(stretch,1)
	else: drives.open()

# Go to another road, or back to the start of this one. Only one world is
# ever loaded.
func travel(where,way,from=[-1.,-1.]):
	if arrived and where!=stretch: leave_drive()
	stretch = where
	begin_at = from
	car.way = way
	if not arrived: load_drive()
	else:
		look.reset()
		set_start()
		car.restart()
		if stretch: settle_in()
		if coast.ferry: coast.ferry.travel = 0.
	begin_trip()

# Where this trip begins, whichever way it goes.
func set_start():
	if stretch:
		road.home = begin_at[0] if begin_at[0]>=0. else road.pack.head.open[0]+24.
		car.away = maxf(0.,begin_at[1])

# Have the ground ready under a car that has jumped along the road.
func settle_in():
	recenter(car.pending_pose.origin if car.pending_pose!=null else car.position)
	if car.pending_pose!=null: car.transform = car.pending_pose
	coast.fill(car.position)

# Numbers get coarse far from zero, so on a long road zero comes along.
func recenter(p):
	var move = road.astray(p)
	if move==Vector3.ZERO: return
	road.east += move.x
	road.south += move.z
	coast.rebase()
	car.shift_by(move)
	head.last_position -= move
	camera.position -= move

func _physics_process(_dt):
	if arrived and stretch and maxf(absf(car.position.x),absf(car.position.z))>1400.: recenter(car.position)

func begin_trip():
	passing = false
	passing_s = -100.
	last_turnout = -300.
	traffic_way = -car.way
	traffic = road.home+(400. if stretch else 189.)
	if car.way<0: traffic = (road.station(car.pending_pose.origin if car.pending_pose!=null else car.position)-400.) if stretch else road.terrain.END_PAVING-213.

func leave_drive():
	arrived = false
	for beam in coast.lamps: beam.free()
	# Out of the tree first. They wait there for their work on other threads.
	for old in [map,coast]:
		old.get_parent().remove_child(old)
		old.free()
	car.contacts.fill(null)
	road = load("res://scripts/road.gd").new()

func load_drive():
	render_scale()
	look.reset()
	if stretch:
		road = load("res://scripts/highway/route.gd").new(load("res://scripts/highway/pack.gd").new(stretch))
		road.terrain = load("res://scripts/highway/land.gd").new(road)
		coast = load("res://scripts/highway/shore.gd").new()
		set_start()
	else:
		road.terrain = Ground.new(road)
		coast = Meadow.new()
	add_child(coast)
	coast.build(road)
	camera.far = coast.sight
	rear.environment = coast.env.duplicate()
	coast.reflection_env = rear.environment
	rear.environment.volumetric_fog_enabled = false
	rear.environment.glow_enabled = false
	for i in 2:
		var beam = SpotLight3D.new()
		car.add_child(beam)
		beam.rotation.x = -.05
		beam.spot_range = 40
		beam.spot_angle = 28
		beam.spot_attenuation = 1.6
		beam.light_energy = 7
		beam.light_color = Color("ffd097")
		coast.lamps.append(beam)
	# Two small bulbs behind clear glass, close enough to share one light.
	backup.rotation = Vector3(-.16,PI,0.)
	backup.spot_range = 11.
	backup.spot_angle = 58.
	backup.spot_attenuation = 1.4
	backup.light_energy = 2.4
	backup.light_color = Color("fff6e8")
	take(chosen)
	car.transform = car.pending_pose
	if stretch:
		settle_in()
		begin_trip()
	if sound.rehearsal<0: sound.rehearse(garage.map(func(spec): return spec.voice))
	mood.apply(coast)
	map = load("res://scripts/highway/chart.gd" if stretch else "res://scripts/map.gd").new()
	layer.add_child(map)
	# Under the cards and the drive map, if they are out.
	if postcards: layer.move_child(map,postcards.get_index())
	map.setup(self)
	arrived = true

# Get into a car. Everything that belongs to it comes along.
func take(which):
	chosen = which
	var spec = garage[which]
	if body: body.hide()
	if dash: dash.hide()
	body = bodies[which]
	dash = dashes[which]
	dash.show()
	car.setup(road,spec)
	sound.tune(load(spec.voice).new())
	board.tune(spec.name,sound.live)
	for i in 2: coast.lamps[i].position = spec.lamp*Vector3(2*i-1,1.,1.)
	var lens = body.backups[0]
	backup.position = Vector3(0.,.2,lens.position.z+lens.get_aabb().get_center().z+.2)
	head.reset()

# Trade cars on the spot, parked and facing the same way.
func swap(which=(chosen+1)%garage.size()):
	var pose = car.transform
	var trip = car.trip_metres
	var upright = pose.basis.y.y>.5
	var quiet = not car.unit.running
	take(which)
	car.trip_metres = trip
	car.place(pose)
	if not upright:
		car.position = pose.origin
		car.recover()
	if quiet: car.hush()
	mood.notify_driver(car.spec.name)

# Park on any route. Shortcuts are gone from the keys. A location picker can
# call this, and the checks do.
func visit(route,d):
	look.reset()
	car.place(Transform3D(route.frame(d),route.point(d)))
	passing = false

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_EXIT_TREE]:
		look.release()
		car.starter = false

func _input(event):
	if free_camera.active: return
	look.handle(event,self)
	if event is InputEventKey and event.keycode==KEY_K and not event.pressed: car.starter = false
	if not event is InputEventKey or not event.pressed: return
	if event.echo and event.keycode not in [KEY_MINUS,KEY_EQUAL]: return
	if mood.opened and mood.adjust(event.keycode,coast): return
	if board.opened and board.adjust(event.keycode,sound.live,mood): return
	match event.keycode:
		KEY_K:
			# Off with a tap. Hold it over to start.
			if car.unit.running: car.unit.stop()
			else: car.starter = true
		KEY_W,KEY_UP:
			if not car.unit.running and not car.starter: mood.notify_driver("Hold K to start")
		KEY_9:
			sound.live.on = not sound.live.on
			mood.notify_driver("Live engine" if sound.live.on else "Old engine loops")
		KEY_COMMA:
			board.opened = not board.opened
			map.visible = false
			mood.opened = false
			help = false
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
			map.visible = false
			mood.opened = false
			board.opened = false
			help = false
			postcards.open()
		KEY_0:
			map.visible = false
			mood.opened = false
			board.opened = false
			help = false
			drives.open()
		KEY_Y:
			if car.lock_center(): mood.notify_driver("Center diff   /   "+("Lock" if car.unit.asked else "Open"))
			elif not car.spec.four_wheel: mood.notify_driver("Front-wheel drive only")
			elif car.select_drive(): mood.notify_driver("4WD   /   All four" if car.unit.four else "2WD   /   Rear wheels")
			else: mood.notify_driver("Stop to change 2WD / 4WD")
		KEY_I:
			inspect_ground = not inspect_ground
		KEY_SEMICOLON:
			weather.choose((weather.kind+1)%weather.KINDS.size())
			mood.notify_driver(weather.name_now())
		KEY_APOSTROPHE:
			weather.wipers = (weather.wipers+1)%3
			mood.notify_driver("Wipers   /   "+["Auto","Off","On"][weather.wipers])
		KEY_PERIOD:
			if weather.soak>0.:
				mood.notify_driver("Wet from the rain")
				return
			car.unit.wetness = 1. if car.unit.wetness==.4 else (0. if car.unit.wetness==1. else .4)
			mood.notify_driver("Pavement   /   "+car.unit.condition())
		KEY_BACKSLASH:
			var stopping = car.telemetry.file!=null
			var recording = car.telemetry.toggle()
			mood.notify_driver("Recording CSV" if recording else ("CSV saved" if stopping else "Recording failed"))
		KEY_M:
			map.toggle()
			board.opened = false
			help = false
			mood.opened = false
		KEY_ESCAPE: map.visible = false
		KEY_B:
			map.visible = false
			mood.opened = not mood.opened
			board.opened = false
			help = false
		KEY_H:
			map.visible = false
			help = not help
			board.opened = false
			mood.opened = false
		KEY_F: heat = (heat+1)%4
		KEY_L: headlights = not headlights
		KEY_J:
			high_beam = not high_beam
			headlights = true
		KEY_T: car.automatic = not car.automatic
		KEY_E,KEY_Q:
			car.automatic = false
			car.shift(car.gear+(1 if event.keycode==KEY_E else -1))
		KEY_O: car.cruise.toggle(car)
		KEY_U: car.cruise.keep_lane(car)
		KEY_MINUS: car.cruise.nudge(-1)
		KEY_EQUAL: car.cruise.nudge(1)
		KEY_N: car.shift(0)
		KEY_R: car.shift(1 if car.gear < 0 else -1)
		KEY_P: car.toggle_parking_brake()
		KEY_HOME,KEY_ENTER:
			look.reset()
			car.restart()
			if stretch: settle_in()
			begin_trip()
			if coast.ferry: coast.ferry.travel = 0.
		KEY_BACKSPACE:
			look.reset()
			car.recover()

func _process(dt):
	elapsed += dt
	if coast.ferry: coast.ferry.update_route(dt)
	dash.queue_redraw()
	traffic += traffic_way*dt*15.8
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
	var s = road.station(car.position)
	# Let eyes settle in the shade over a few seconds. The cabin instruments
	# stay at constant brightness, independent of outdoor exposure.
	var cover = road.terrain.sample(car.position).cover
	var exposure = 1.0 + .14*cover
	coast.env.tonemap_exposure = lerpf(coast.env.tonemap_exposure,exposure,1.-exp(-dt*.72))
	road.terrain.tracks.flush()
	coast.stems.set_shader_parameter("car",car.position)
	coast.stems.set_shader_parameter("aim",-car.basis.z)
	if not passing and road.offset(car.position)-road.extra(s)>5.4 and abs(car.speed)<7 and abs(s-last_turnout)>90 and s<road.terrain.END_PAVING-25.:
		passing = true
		last_turnout = s
		passing_s = maxf(road.terrain.START_PAVING+3.,s-104)
	if passing:
		passing_s += dt*16.8
		passing = passing_s < s+140 and passing_s > s-180
		passer.transform = Transform3D(road.frame(passing_s),road.point(passing_s,road.lane_at(passing_s),.51))
	if passing_s>road.terrain.END_PAVING: passing = false
	passer.visible = passing
	meet(s)
	coast.surf.set_shader_parameter("car",car.position)
	coast.surf.set_shader_parameter("aim",-car.basis.z)
	var nearest = other
	if passing and car.position.distance_to(passer.position)<car.position.distance_to(other.position):
		nearest = passer
	coast.surf.set_shader_parameter("other",nearest.position)
	coast.surf.set_shader_parameter("other_aim",-nearest.basis.z)
	coast.surf.set_shader_parameter("headlights",headlights)
	backup.visible = car.gear<0 and car.unit.running
	# The starter takes most of the battery.
	var dim = .5 if car.unit.cranking else 1.
	if dim!=sag:
		sag = dim
		coast.surf.set_shader_parameter("lamp_power",mood.values[3]*.01*sag)
		for beam in coast.lamps: beam.light_energy = 9.*mood.values[3]*.01*sag
	coast.surf.set_shader_parameter("backing",backup.visible)
	coast.follow(car.position)
	body.visible = mode != 0
	body.animate()
	for light in body.fronts: light.material_override = body.mat("ffe2ae",4.0 if headlights else 0.0)
	mirror.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == 0 else SubViewport.UPDATE_DISABLED
	rear.global_transform = car.transform*Transform3D(Basis(Vector3.UP,PI),car.spec.mirror)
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
			camera.translate_object_local(car.spec.wheel_view)
			camera.rotate_object_local(Vector3.UP,-.39)
			camera.rotate_object_local(Vector3.RIGHT,-.19)
		4:
			camera.translate_object_local(car.spec.nose_view)
		5:
			camera.position = car.position-car.basis.z*5.6-car.basis.x*2.3+Vector3.UP*.59
			camera.look_at(car.position)
		6:
			var station = floor(s/65)*65+47
			camera.position = road.point(station,4.73+road.extra(station),1.32)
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
	if mode!=0:
		camera.position.y = maxf(camera.position.y,road.height(camera.position)+.11)
	sound.update(self,dt)
	scrub.update(self,dt)
	weather.update(self,dt)

# The other car comes toward you, whichever way you are headed. It only turns
# around at the end of its run, and never right in front of you.
func meet(s):
	var next = road.next_traffic(traffic,s,traffic_way)
	if next!=traffic:
		var toward = -1 if (-car.basis.z).dot(road.direction(s))>=0. else 1
		if toward!=traffic_way: next = road.next_traffic(toward*1e6,s,toward)
		if absf(next-s)>=160.:
			traffic_way = toward
			traffic = next
	other.visible = traffic>=road.terrain.START_PAVING-5. and traffic<=road.terrain.END_PAVING+5.
	var facing = road.frame(traffic)
	other.transform = Transform3D(facing.rotated(Vector3.UP,PI) if traffic_way<0 else facing,road.point(traffic,traffic_way*road.lane_at(traffic),.51))

func metres():
	return car.trip_metres
