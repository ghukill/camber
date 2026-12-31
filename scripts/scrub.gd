extends Node

# What your hands and seat would tell you about grip. A tire starts to scrub
# before it lets go, sings once it slides, and tears at loose ground.
const Tire = preload("res://scripts/tire.gd")
const RATE = 24000
var voices = {}
var landed = [0.,0.]

func _ready():
	var rng = RandomNumberGenerator.new()
	rng.seed = 88
	for kind in ["scrub","sing","dig"]:
		# Blend the tail into the head so the noise has no seam.
		var count = RATE*2
		var lap = RATE/8
		var wave = PackedFloat32Array()
		wave.resize(count+lap)
		var low = 0.
		var mid = 0.
		var stone = 0.
		for i in count+lap:
			var a = TAU*i/RATE
			var n = rng.randf_range(-1.,1.)
			low += .035*(n-low)
			mid += .16*(n-mid)
			match kind:
				"scrub": wave[i] = 1.5*(mid-low)*(.8+.2*sin(a*23.))+.05*sin(a*310.+2.*sin(a*7.))
				"sing":
					var phase = a*640.+3.1*sin(a*9.)+1.7*sin(a*31.)
					wave[i] = (.2*sin(phase)+.12*sin(phase*1.5+.8)+.07*sin(phase*2.))*(.8+.2*sin(a*17.))+.5*(mid-low)
				"dig":
					if rng.randf()<.004: stone = rng.randf_range(.3,1.)
					stone *= .985
					wave[i] = 1.5*low+(.35+stone)*mid
		var samples = PackedByteArray()
		samples.resize(count*2)
		for i in count:
			var v = wave[i]
			if i<lap: v = v*sqrt(float(i)/lap)+wave[count+i]*sqrt(1.-float(i)/lap)
			samples.encode_s16(i*2,int(clampf(v,-1.,1.)*32000.))
		var wav = AudioStreamWAV.new()
		wav.mix_rate = RATE
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = samples
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = count
		var voice = AudioStreamPlayer.new()
		voice.stream = wav
		voice.volume_linear = 0.
		add_child(voice)
		if DisplayServer.get_name()!="headless": voice.play()
		voices[kind] = voice

# Loudness from 0 to 1 of scrubbing, singing and digging, over all four tires.
static func levels(car):
	var out = Vector3.ZERO
	for i in 4:
		var on = car.unit.ground[i]
		var load_n = car.wheel_load[i]
		if not on or load_n<200.: continue
		var over = Vector2(car.unit.rolling[i],car.unit.cross_speed[i])
		var pull = Vector2(car.unit.longitudinal[i],car.unit.lateral[i]).length()
		var used = pull/(load_n*Tire.best(on,over.length()))
		var slide = Vector2(car.unit.slip[i],car.unit.cross_speed[i]).length()
		var moving = smoothstep(.6,4.,maxf(over.length(),slide))
		var soil = car.contacts[i]
		var loose = clampf(car.wheel_gravel[i]+car.wheel_grass[i],0.,1.)
		if soil: loose = clampf(loose+soil.loose()+soil.cover_fraction(),0.,1.)
		var weight = clampf(load_n/(4500.*car.burden),.2,1.)*moving
		out.x += weight*(1.-loose)*smoothstep(.6,.95,used)
		out.y += weight*(1.-loose)*smoothstep(1.4,5.,slide)
		out.z += weight*loose*maxf(smoothstep(.7,5.,slide),.3*smoothstep(.7,1.,used))
	return (out*.5).min(Vector3.ONE)

func voice_to(kind,volume,pitch,dt):
	var voice = voices[kind]
	voice.volume_linear = lerpf(voice.volume_linear,volume,1.-exp(-16.*dt))
	voice.pitch_scale = lerpf(voice.pitch_scale,pitch,1.-exp(-10.*dt))

func update(game,dt):
	var car = game.car
	var level = levels(car)
	var near = .8 if game.mode==0 else 1./sqrt(1.+pow(game.camera.global_position.distance_to(car.position)/9.,2))
	# Damp pavement hushes a tire that would howl in the dry.
	var dry = 1.-.7*car.unit.wetness
	var pace = minf(absf(car.speed)/25.,1.)
	voice_to("scrub",level.x*.3*near,.8+.35*pace,dt)
	voice_to("sing",level.y*.3*dry*near,.86+.22*pace,dt)
	voice_to("dig",level.z*.42*near,.75+.4*pace+.2*level.z,dt)
	for axle in 2:
		landed[axle] = maxf(0.,landed[axle]-dt)
		var hit = maxf(car.wheel_load[axle*2],car.wheel_load[axle*2+1])
		hit /= car.burden
		if hit>6300. and landed[axle]==0. and absf(car.speed)>1.5:
			game.sound.hit_seam(axle,clampf((hit-4800.)*.006,0.,29.))
			landed[axle] = .25

func _exit_tree():
	for voice in voices.values(): voice.stop()
