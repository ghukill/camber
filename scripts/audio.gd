extends Node

# A bank of seamless mono loops. Changing pitch preserves the engine orders.
const RATE = 24000
var tracks = {}
var impacts = []
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 198803
	make_impacts()
	for kind in ["motor","intake","fan","bearing","road","pass","stones"]:
		var samples = PackedByteArray()
		var count = RATE*2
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
		var player = AudioStreamPlayer.new()
		player.stream = wav
		add_child(player)
		player.volume_db = -65
		if DisplayServer.get_name() != "headless": player.play()
		tracks[kind] = player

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
	mix_loop("motor",(.19 if cabin else .35)+gas*.08,rpm,dt)
	mix_loop("intake",(.04+gas*.26)*(1.0 if cabin else 1.48),rpm,dt)
	mix_loop("fan",fan*.23,.71+fan*.42,dt)
	mix_loop("bearing",fan*(.012+.034*gas),.68+fan*.29+.02*rpm+.035*gas,dt)
	var gravel = 0.
	var patch = 0.
	for i in 4:
		gravel += car.wheel_gravel[i]*.25
		patch += car.wheel_patch[i]*.25
	var roll = minf(speed/29.,1.)*(.34 if cabin else .63)
	mix_loop("road",roll*(1.-.36*patch+gravel*.64),(.58+minf(speed/45.,.95))*(1.-.18*patch),dt)
	mix_loop("stones",gravel*minf(.43,speed*.051),.62+minf(.75,speed*.052),dt)
	var source = game.other
	if game.passing and car.position.distance_to(game.other.position)>car.position.distance_to(game.passer.position):
		source = game.passer
	var dist = source.position.distance_to(car.position)
	var ahead = car.to_local(source.position).z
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
		var speaker = AudioStreamPlayer.new()
		speaker.stream = sample
		speaker.pitch_scale = 1. if axle==0 else .82
		add_child(speaker)
		impacts.append(speaker)

func hit_seam(axle,speed):
	impacts[axle].volume_linear = minf(speed*.008,.23)
	if DisplayServer.get_name()!="headless": impacts[axle].play()
