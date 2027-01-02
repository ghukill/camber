extends Node

# The road, trees and traffic are seamless loops. The engine is live, from
# scripts/engine.gd, with the numbers in the car's voice. The older engine
# loops are still here to compare. 9 flips between them.
const RATE = 24000
const WORLD = ["road","pass","stones","grove","brush","crunch","spray"]
const OPEN = 20000.
var tracks = {}
var impacts = []
var voice
# Two paths into the cabin, through the firewall and through the glass.
# Outside the car both are fully open.
var firewall = make_path("Machine")
var glass = make_path("World")
var live = preload("res://scripts/engine.gd").new()
var hush = preload("res://scripts/hush.gd").new()
var rng = RandomNumberGenerator.new()
# Blower speed after the key, from 0 to 1. And what the engine was last doing.
var power = 1.
var was_turning = true
var was_running = true
var was_cranking = false
var quiet_knock = 0.

# Shared noise, smoothed to several depths for the recipes to draw from.
class Air:
	var n = 0.
	var low = 0.
	var mid = 0.
	var rumble = 0.
	var airflow = 0.
	var grit = 0.
	var spark = 0.

	func breathe(noise,chance):
		n = noise
		spark = chance
		low += .048*(n-low)
		mid += .31*(n-mid)
		rumble += .012*(n-rumble)

	# An occasional small knock that dies away.
	func knock(odds,least,most,fade):
		if spark<odds: grit = remap(n,-1.,1.,least,most)
		grit *= fade
		return grit

func _ready():
	rng.seed = 198803
	guard()
	make_impacts()
	add_child(live)
	live.setup(make_speaker("Machine"),make_speaker("Machine"))
	add_child(hush)
	for kind in WORLD: add_loop(kind,make_loop(kind,wave,8 if kind=="grove" else 2,rng),make_speaker("World"))

# Give the driver a different car. Replaces only the sounds it brought along.
func tune(next):
	if voice:
		for kind in voice.LOOPS:
			tracks[kind].free()
			tracks.erase(kind)
	voice = next
	live.tune(voice.LIVE)
	if DisplayServer.get_name()!="headless": live.start()
	var streams = record(voice)
	for kind in voice.LOOPS:
		add_loop(kind,streams[kind],AudioStreamPlayer.new() if kind in voice.VENTS else make_speaker("Machine"))

# Drawing a car's loops takes about a third of a second, so keep them. The
# other cars in the garage are drawn on a worker while you start to drive.
var shelf = {}
var shelf_lock = Mutex.new()
func record(next):
	var title = next.get_script().resource_path
	shelf_lock.lock()
	if not shelf.has(title):
		var luck = RandomNumberGenerator.new()
		luck.seed = 198803
		var streams = {}
		for kind in next.LOOPS: streams[kind] = make_loop(kind,next.wave,2,luck)
		shelf[title] = streams
	var found = shelf[title]
	shelf_lock.unlock()
	return found

func rehearse(paths):
	var task = func():
		for path in paths: record(load(path).new())
	rehearsal = WorkerThreadPool.add_task(task)

var rehearsal = -1

func add_loop(kind,stream,player):
	player.stream = stream
	add_child(player)
	player.volume_db = -65
	if DisplayServer.get_name() != "headless": player.play()
	tracks[kind] = player

func make_loop(kind,recipe,seconds,luck):
	var count = RATE*seconds
	var noise = PackedFloat32Array()
	var chance = PackedFloat32Array()
	noise.resize(count)
	chance.resize(count)
	for i in count:
		noise[i] = luck.randf_range(-1,1)
		chance[i] = luck.randf()
	var samples = PackedByteArray()
	samples.resize(count*2)
	var air = Air.new()
	# Run the end of the loop first so the smoothed noise is already in the
	# state it will be left in. The last sample then leads into the first.
	for i in range(-6000,count):
		var j = posmod(i,count)
		air.breathe(noise[j],chance[j])
		var v = recipe.call(kind,float(j)/RATE,air)
		if i>=0: samples.encode_s16(2*i,int(clampf(v,-1,1)*32767))
	var wav = AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = samples
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	return wav

func wave(kind,t,air):
	var a = TAU*t
	match kind:
		"grove":
			# Long, low swells through the trees. Reject the bright noise.
			air.airflow += .11*(air.low-air.airflow)
			return (air.airflow-air.rumble)*(.62+.21*sin(a*.375)+.14*cos(a*.875))
		"stones":
			return air.knock(.0011,.18,.88,.977)*(.55*sin(a*816)+.38*air.n+.24*cos(a*410))
		"crunch":
			return (.73*air.low+.19*air.mid+.18*air.rumble)*(.13+air.knock(.0026,.17,.84,.991)*2.2)*(.63+.15*sin(11*a)+.11*cos(7*a))
		"spray":
			air.airflow += .22*(air.mid-air.airflow)
			return (air.airflow-air.low)*(.72+.17*cos(a*1.5)+.09*sin(a*8))
		"brush":
			return (.31*air.low+.13*air.mid)*(.5+air.knock(.00046,.18,.78,.9975)*5.)*(.64+.23*cos(3.*a)+.13*sin(7.*a))
		"road": return .99*air.rumble+.36*air.mid+.054*air.n
		"pass": return air.low+.32*air.mid+.13*sin(98*a)+.12*sin(147*a)+.09*cos(196*a)
	return 0.

# Buses outlive the scene, so pick up an existing one by name.
func make_path(title):
	var bus = AudioServer.get_bus_index(title)
	if bus<0:
		bus = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,title)
		var muffle = AudioEffectLowPassFilter.new()
		muffle.db = AudioEffectFilter.FILTER_12DB
		muffle.cutoff_hz = OPEN
		AudioServer.add_bus_effect(bus,muffle)
	return AudioServer.get_bus_effect(bus,0)

# Move by ratio, the way pitch is heard.
func muffle_to(path,cutoff,dt):
	path.cutoff_hz *= pow(cutoff/path.cutoff_hz,1.-exp(-14*dt))

func make_speaker(path):
	var source = AudioStreamPlayer3D.new()
	source.bus = path
	# Godot pans relative to the active lens. We shape the falloff below,
	# retaining enough low end in chase and avoiding near-field gain spikes.
	source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	return source

func place(source,position,cabin):
	source.global_position = position
	source.panning_strength = 0. if cabin else .82

func presence(distance,scale):
	return 1./sqrt(1.+pow(distance/scale,2))

# A ceiling just under full scale for everything together.
func guard():
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i) is AudioEffectHardLimiter: return
	var limiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.
	AudioServer.add_bus_effect(0,limiter,0)

# Tell the live engine what the real one is doing.
func drive_engine(game,cabin,nose,tail,dt):
	var car = game.car
	var unit = car.unit
	var rpm = absf(car.rpm)
	var gas = unit.pedal
	var rest = lerpf(.24,.05,smoothstep(1300.,2500.,rpm))
	var work = lerpf(rest,1.,minf(1.,unit.breathing(gas,rpm))) if unit.running else 0.
	var overrun = smoothstep(1.7,2.7,rpm/car.spec.idle_target)*(1.-smoothstep(0.,.1,gas))
	# Reverse is cut straight across and sings. First sings a little.
	var output = absf(car.speed)*car.spec.final_drive/(TAU*car.spec.tire_radius)
	var song = {-1:1.,0:0.,1:.42,2:.24}.get(car.gear,.1)
	song *= smoothstep(.6,3.5,absf(car.speed))*(.3+.7*minf(1.,absf(unit.clutch_nm)/car.spec.torque))
	live.ask(PackedFloat32Array([rpm,work,1. if unit.running else 0.,.9*maxf(0.,unit.flare/car.spec.flare-.6),1. if unit.cranking else 0.,output*(41. if car.gear<0 else 37.),song*voice.LIVE.whine,1. if cabin else .15,overrun]))
	quiet_knock = maxf(0.,quiet_knock-dt)
	if unit.knock>.2 and quiet_knock==0.:
		live.knock(.22*unit.knock,96.)
		quiet_knock = .16
	unit.knock = 0.
	# The whole engine rocks on its mounts as it catches and as it stops.
	var heavy = car.burden
	if unit.cranking and not was_cranking: live.knock(.16,150.)
	if unit.running and not was_running:
		live.knock(.2,72.)
		game.head.nudge(.055*heavy)
	var turning = unit.running or unit.cranking or rpm>45.
	if was_turning and not turning:
		live.knock(.3,58./sqrt(heavy))
		game.head.nudge(-.075*heavy)
	was_cranking = unit.cranking
	was_running = unit.running
	was_turning = turning
	place(live.nose,car.to_global(voice.ENGINE),cabin)
	place(live.tail,car.to_global(voice.PIPE),cabin)
	var ease = 1.-exp(-10.*dt)
	var up = 1. if live.on else 0.
	live.nose.volume_linear = lerpf(live.nose.volume_linear,up*(voice.LIVE.level[0] if cabin else voice.LIVE.level[1]*nose),ease)
	live.tail.volume_linear = lerpf(live.tail.volume_linear,0. if cabin else up*voice.LIVE.level[2]*tail,ease)

func mix_loop(kind,volume,pitch,dt):
	var player = tracks[kind]
	player.volume_linear = lerpf(player.volume_linear,volume,1.-exp(-10*dt))
	player.pitch_scale = lerpf(player.pitch_scale,pitch,1.-exp(-19*dt))

func update(game,dt):
	var car = game.car
	var cabin = game.mode == 0
	var gas = car.throttle
	var speed = abs(car.speed)
	power = move_toward(power,1. if car.unit.running else 0.,dt*1.3)
	var fan = game.heat/3.0*power if cabin else 0.
	var listener = game.camera.global_position
	muffle_to(firewall,voice.firewall(absf(car.rpm),gas) if cabin else OPEN,dt)
	muffle_to(glass,voice.GLASS if cabin else OPEN,dt)
	var engine = car.to_global(voice.ENGINE)
	var pipe = car.to_global(voice.PIPE)
	for kind in voice.LOOPS:
		if kind not in voice.VENTS: place(tracks[kind],pipe if kind=="exhaust" else engine,cabin)
	var nose = presence(listener.distance_to(engine),2.8)
	var tail = presence(listener.distance_to(pipe),2.5)
	if car.unit.turbo: voice.blow = car.unit.boost
	var levels = voice.mix(car.rpm,gas,fan,cabin,nose,tail)
	drive_engine(game,cabin,nose,tail,dt)
	hush.update(game,dt)
	var loops = 0. if live.on else smoothstep(60.,520.,absf(car.rpm))
	for kind in levels:
		var vent = kind in voice.VENTS
		mix_loop(kind,levels[kind][0]*(1. if vent else loops),maxf(.05,levels[kind][1]),dt)
	# Weight each tire by ear distance. A single tire on gravel should be
	# easy to pick out beside that wheel, even if the other three are on tar.
	var grass = 0.
	var gravel = 0.
	var patch = 0.
	var damp = 0.
	var brush = 0.
	var powder = 0.
	var spray = 0.
	var total = 0.
	var nearest = INF
	var tire_center = Vector3.ZERO
	var gravel_center = Vector3.ZERO
	for i in 4:
		var hub = car.to_global(car.spec.hubs[i]+Vector3.DOWN*car.travel[i])
		var d = listener.distance_to(hub)
		var weight = 1. if cabin else 1./(.35+d*d)
		nearest = minf(nearest,d)
		tire_center += hub*weight
		gravel_center += hub*weight*car.wheel_gravel[i]
		grass += car.wheel_grass[i]*weight
		var bare = 1.
		patch += car.wheel_patch[i]*weight
		var soil = car.contacts[i]
		if soil and car.wheel_load[i]>0.:
			bare = 1.-soil.cover_fraction()
			powder += weight*(1.-bare)*(1.-.64*soil.pressed)*(1.-soil.slush)
			spray += weight*soil.slush
			damp += weight*(.31*soil.dirt+.89*soil.needles+.72*soil.mud)
			brush += weight*bare*(soil.grass+.42*soil.needles+.26*soil.mud)
		gravel += car.wheel_gravel[i]*weight*bare
		total += weight
	place(tracks.road,tire_center/total,cabin)
	place(tracks.stones,gravel_center/gravel if gravel>.0001 else tire_center/total,cabin)
	for source in [tracks.brush,tracks.crunch,tracks.spray]: place(source,tire_center/total,cabin)
	patch /= total
	grass /= total
	gravel /= total
	for axle in 2:
		var center = car.to_global(Vector3(0,-.22,car.spec.hubs[axle*2].z))
		place(impacts[axle],center,cabin)
	var tire_gain = presence(nearest,3.8)
	var roll = minf(speed/29.,1.)*(.34 if cabin else .84*tire_gain)
	mix_loop("brush",brush/total*minf(.16,speed*.048)*(.36 if cabin else tire_gain),.72+minf(.58,speed*.073),dt)
	var crunch = minf(.28,speed*.065)*(.5 if cabin else tire_gain)
	mix_loop("crunch",powder/total*crunch,.71+minf(.74,speed*.061),dt)
	mix_loop("spray",spray/total*crunch*.87,.83+minf(.48,speed*.037),dt)
	roll *= 1.-.79*powder/total
	mix_loop("road",roll*(1.-.36*patch+gravel*.64-.66*grass-damp/total),(.58+minf(speed/45.,.95))*(1.-.18*patch-.25*grass),dt)
	mix_loop("stones",gravel*minf(.43,speed*.051)*(1. if cabin else 1.5*tire_gain),.62+minf(.75,speed*.052),dt)
	# The uphill tree line stays on the bank as the listener circles the car.
	var station = game.road.station(listener)
	var grove = game.road.point(station,-9.,4.)
	place(tracks.grove,grove,cabin)
	var wind = (.07+.21*game.coast.canopy(station))*presence(listener.distance_to(grove),10.)
	mix_loop("grove",wind*1.5*hush.depth if cabin else wind*(1.+.5*hush.depth),1.,dt)
	var source = game.other
	if game.passing and listener.distance_to(game.other.position)>listener.distance_to(game.passer.position):
		source = game.passer
	place(tracks["pass"],source.position,cabin)
	var dist = source.position.distance_to(listener)
	var ahead = car.basis.z.dot(source.position-listener)
	var pitch = 1.0-clampf(ahead*.016,-.106,.106)*(1 if source==game.other else -1)
	mix_loop("pass",(.45 if cabin else .85)/(1+.009*dist*dist),pitch,dt)

func _exit_tree():
	if rehearsal>=0: WorkerThreadPool.wait_for_task_completion(rehearsal)
	for player in tracks.values(): player.stop()

func make_impacts():
	# A short chassis resonance with a small tire slap at the leading edge.
	var sample = AudioStreamWAV.new()
	sample.mix_rate = RATE
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	var data = PackedByteArray()
	data.resize(RATE/2)
	for i in range(RATE/4):
		var t = float(i)/RATE
		var v = .59*sin(TAU*t*(91.-65.*t))*exp(-24.*t)
		v += .25*sin(TAU*t*174.)*exp(-40.*t)+.14*rng.randf_range(-1.,1.)*exp(-150.*t)
		data.encode_s16(i*2,int(32767*v))
	sample.data = data
	for axle in 2:
		# Felt through the body, so it takes the same path as the engine.
		var speaker = make_speaker("Machine")
		speaker.stream = sample
		speaker.pitch_scale = 1. if axle==0 else .82
		add_child(speaker)
		impacts.append(speaker)

func hit_seam(axle,speed):
	impacts[axle].volume_linear = minf(speed*.008,.23)
	if DisplayServer.get_name()!="headless": impacts[axle].play()
