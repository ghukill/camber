extends Node

# A bank of seamless mono loops. Changing pitch preserves the engine orders.
const RATE = 24000
var tracks = {}
var impacts = []
const ENGINE = Vector3(0,.08,-1.48)
const PIPE = Vector3(-.51,-.29,2.16)
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 198803
	make_impacts()
	for kind in ["motor","intake","fan","bearing","road","pass","stones","exhaust","grove","brush","crunch","spray"]:
		var samples = PackedByteArray()
		var count = RATE*(8 if kind=="grove" else 2)
		samples.resize(count*2)
		var low = 0.0
		var mid = 0.0
		var rumble = 0.0
		var grit = 0.0
		var airflow = 0.0
		for i in count:
			var t = float(i)/RATE
			var a = TAU*t
			var n = rng.randf_range(-1,1)
			low += .048*(n-low)
			mid += .31*(n-mid)
			rumble += .012*(n-rumble)
			var v = 0.0
			match kind:
				"motor":
					var phase = a*40+.046*sin(10*a)+.023*cos(3*a)
					v = .35*sin(phase)+.22*sin(2*phase+.67)+.13*cos(phase*3)+.085*sin(phase*5)+.08*sin(1.5*phase)+low*.08
				"exhaust":
					# A softer second firing order, with uneven pulses at idle.
					var pulse = 40*a+.07*sin(10*a)+.03*sin(3*a)
					v = (.34*sin(pulse+.45)+.27*sin(2*pulse-.5)+.09*cos(3*pulse)+.65*rumble)*(.84+.13*cos(10*a))
				"grove":
					# Long, low swells through the trees. Reject the bright noise.
					airflow += .11*(low-airflow)
					v = (airflow-rumble)*(.62+.21*sin(a*.375)+.14*cos(a*.875))
				"intake":
					v = (.24*sin(120*a)+.17*sin(160*a+.6)+.13*cos(200*a)+.09*sin(280*a)+.51*low)*(.78+.2*cos(40*a))
				"fan":
					# A second low-pass stage softens the air coming through the vents.
					airflow += .095*(low-airflow)
					v = airflow*.85+.022*sin(182*a)+.006*sin(364*a)
				"bearing": v = .19*sin(397*a+.12*cos(a*2))+.047*sin(794*a)
				"stones":
					if rng.randf()<.0011: grit = rng.randf_range(.18,.88)
					grit *= .977
					v = grit*(.55*sin(a*816)+.38*n+.24*cos(a*410))
				"crunch":
					if rng.randf()<.0026: grit = rng.randf_range(.17,.84)
					grit *= .991
					v = (.73*low+.19*mid+.18*rumble)*(.13+grit*2.2)*(.63+.15*sin(11*a)+.11*cos(7*a))
				"spray":
					airflow += .22*(mid-airflow)
					v = (airflow-low)*(.72+.17*cos(a*1.5)+.09*sin(a*8))
				"brush":
					if rng.randf()<.00046: grit = rng.randf_range(.18,.78)
					grit *= .9975
					v = (.31*low+.13*mid)*(.5+grit*5.)*(.64+.23*cos(3.*a)+.13*sin(7.*a))
				"road": v = .99*rumble+.36*mid+.054*n
				"pass": v = low+.32*mid+.13*sin(98*a)+.12*sin(147*a)+.09*cos(196*a)
			var fade = min(1.,min(i,count-1-i)/120.0)
			samples.encode_s16(2*i,int(clampf(v,-1,1)*32767*fade))
		var wav = AudioStreamWAV.new()
		wav.mix_rate = RATE
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = samples
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
		var player = AudioStreamPlayer.new() if kind in ["fan","bearing"] else make_speaker()
		player.stream = wav
		add_child(player)
		player.volume_db = -65
		if DisplayServer.get_name() != "headless": player.play()
		tracks[kind] = player

func make_speaker():
	var source = AudioStreamPlayer3D.new()
	# Godot pans relative to the active lens. We shape the falloff below,
	# retaining enough low end in chase and avoiding near-field gain spikes.
	source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	return source

func place(source,position,cabin):
	source.global_position = position
	source.panning_strength = 0. if cabin else .82

func presence(distance,scale):
	return 1./sqrt(1.+pow(distance/scale,2))

func mix_loop(kind,volume,pitch,dt):
	var player = tracks[kind]
	player.volume_linear = lerpf(player.volume_linear,volume,1.-exp(-10*dt))
	player.pitch_scale = lerpf(player.pitch_scale,pitch,1.-exp(-19*dt))

func update(game,dt):
	var car = game.car
	var cabin = game.mode == 0
	var gas = car.throttle
	var speed = abs(car.speed)
	var fan = game.heat/3.0 if cabin else 0.
	var rpm = car.rpm/1200.
	var listener = game.camera.global_position
	var engine = car.to_global(ENGINE)
	var pipe = car.to_global(PIPE)
	place(tracks.motor,engine,cabin)
	place(tracks.intake,engine,cabin)
	place(tracks.exhaust,pipe,cabin)
	var nose = presence(listener.distance_to(engine),2.8)
	var tail = presence(listener.distance_to(pipe),2.5)
	mix_loop("motor",(.19+gas*.08) if cabin else (.39+gas*.08)*nose,rpm,dt)
	mix_loop("intake",(.04+gas*.26)*(1. if cabin else 1.48*nose),rpm,dt)
	mix_loop("exhaust",0. if cabin else (.31+.16*gas)*tail,rpm,dt)
	mix_loop("fan",fan*.23,.71+fan*.42,dt)
	mix_loop("bearing",fan*(.012+.034*gas),.68+fan*.29+.02*rpm+.035*gas,dt)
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
	var station = -listener.z
	var grove = game.road.point(station,-9.,4.)
	place(tracks.grove,grove,cabin)
	var wind = (.07+.21*game.coast.canopy(station))*presence(listener.distance_to(grove),10.)
	mix_loop("grove",0. if cabin else wind,1.,dt)
	var source = game.other
	if game.passing and listener.distance_to(game.other.position)>listener.distance_to(game.passer.position):
		source = game.passer
	place(tracks["pass"],source.position,cabin)
	var dist = source.position.distance_to(listener)
	var ahead = car.basis.z.dot(source.position-listener)
	var pitch = 1.0-clampf(ahead*.016,-.106,.106)*(1 if source==game.other else -1)
	mix_loop("pass",(.45 if cabin else .85)/(1+.009*dist*dist),pitch,dt)

func _exit_tree():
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
		var speaker = make_speaker()
		speaker.stream = sample
		speaker.pitch_scale = 1. if axle==0 else .82
		add_child(speaker)
		impacts.append(speaker)

func hit_seam(axle,speed):
	impacts[axle].volume_linear = minf(speed*.008,.23)
	if DisplayServer.get_name()!="headless": impacts[axle].play()
