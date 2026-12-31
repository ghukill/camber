extends Node

# What was there all along. With the engine off, hot metal ticks as it
# shrinks and water finds its way down through the branches.
const RATE = 32000
const METAL = 5
const ROOF = 6
const WET = 5
var samples = {"metal":[],"roof":[],"wet":[]}
var speakers = []
var turn = 0
# From 0 with the engine on to 1 once your ears have settled.
var depth = 0.
var still = 0.
var next_tick = 0.
var next_drip = 0.
var rng = RandomNumberGenerator.new()
# How many of each have sounded, for the checks.
var heard = {"metal":0,"roof":0,"wet":0}

func _ready():
	rng.seed = 1988
	for i in METAL: samples.metal.append(strike("metal"))
	for i in ROOF: samples.roof.append(strike("roof"))
	for i in WET: samples.wet.append(strike("wet"))
	for i in 8:
		var speaker = AudioStreamPlayer3D.new()
		speaker.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		speaker.panning_strength = .8
		add_child(speaker)
		speakers.append(speaker)

func strike(kind):
	var count = int(RATE*(.12 if kind=="metal" else .24))
	var data = PackedByteArray()
	data.resize(count*2)
	var pitch = {"metal":rng.randf_range(2300.,4600.),"roof":rng.randf_range(330.,620.),"wet":rng.randf_range(620.,1150.)}[kind]
	var skew = rng.randf_range(1.42,1.61)
	var phase = 0.
	var low = 0.
	for i in count:
		var t = float(i)/RATE
		low += .35*(rng.randf_range(-1.,1.)-low)
		var v = 0.
		match kind:
			"metal": v = .5*sin(TAU*pitch*t)*exp(-150.*t)+.28*sin(TAU*pitch*skew*t)*exp(-230.*t)
			"roof":
				# A fat drop on thin painted steel, over your head.
				v = .42*sin(TAU*pitch*t)*exp(-52.*t)+.3*sin(TAU*pitch*.41*t)*exp(-30.*t)+.2*sin(TAU*pitch*skew*1.6*t)*exp(-120.*t)+.55*low*exp(-260.*t)
			"wet":
				phase += TAU*pitch*(1.+7.*t)/RATE
				v = .4*sin(phase)*exp(-62.*t)+.4*low*exp(-190.*t)
		v *= minf(1.,i/12.)*minf(1.,(count-i)/400.)
		data.encode_s16(i*2,int(clampf(v,-1.,1.)*32000.))
	var wav = AudioStreamWAV.new()
	wav.mix_rate = RATE
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.data = data
	return wav

func sound(kind,position,volume,bus,pitch=1.):
	heard[kind] += 1
	var speaker = speakers[turn]
	turn = (turn+1)%speakers.size()
	speaker.stream = samples[kind][rng.randi()%samples[kind].size()]
	speaker.bus = bus
	speaker.global_position = position
	speaker.volume_linear = volume
	speaker.pitch_scale = pitch*rng.randf_range(.93,1.08)
	if DisplayServer.get_name()!="headless": speaker.play()

func update(game,dt):
	var car = game.car
	var off = not car.unit.running and not car.unit.cranking
	depth = move_toward(depth,1. if off else 0.,dt*(.3 if off else 1.6))
	still = still+dt if off else 0.
	if depth<=0.: return
	var cabin = game.mode==0
	var listener = game.camera.global_position
	# Quick at first, then a tick now and then, then none.
	next_tick -= dt*car.unit.heat*4.2*exp(-still/48.)
	if still>1.8 and next_tick<=0.:
		next_tick = -log(maxf(rng.randf(),.001))
		var along = rng.randf()
		var spot = car.to_global(car.spec.tailpipe.lerp(Vector3(0.,-.1,car.spec.hubs[0].z),along))
		var near = 1./sqrt(1.+pow(listener.distance_to(spot)/2.6,2))
		# From the seat it comes up through the floor.
		sound("metal",spot,depth*rng.randf_range(.25,1.)*(.05 if cabin else .3*near),"Master",.62 if cabin else 1.)
	var contact = game.road.terrain.sample(car.position)
	var wood = contact.cover
	next_drip -= dt*(.16+1.35*wood)*(.15 if contact.snow>.015 else 1.)
	if next_drip<=0. and absf(car.speed)<2.:
		next_drip = -log(maxf(rng.randf(),.001))
		var spot = car.to_global(Vector3(rng.randf_range(-.6,.6),.82,rng.randf_range(-.7,1.5)))
		if cabin: sound("roof",spot,depth*rng.randf_range(.05,.2),"Master")
		else:
			if rng.randf()<.6: spot = car.position+Vector3(rng.randf_range(-6.,6.),-.4,rng.randf_range(-6.,6.))
			var near = 1./sqrt(1.+pow(listener.distance_to(spot)/3.5,2))
			sound("wet",spot,depth*rng.randf_range(.1,.34)*near,"Master")

func _exit_tree():
	for speaker in speakers: speaker.stop()
