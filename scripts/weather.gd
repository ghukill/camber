extends Node

# What falls out of the sky, how far you can see, and how wet the road is.
# The wet you see is the wet the tires feel. It comes on gradually, and the
# road takes longer to dry than it took to get wet.
const KINDS = ["Clear","Drizzle","Rain","Fog","Changing"]
# Rain, fog and cloud for each, from 0 to 1.
const SKY = [[0.,0.,0.],[.3,.16,.85],[1.,.2,1.],[0.,1.,.8]]
# How wet the pavement is on a clear evening here. It rained earlier.
const DAMP = .4
const DROPS = 3200
const RATE = 24000
# What was asked for, and what it is doing now.
var kind = 0
var now = 0
var rain = 0.
var murk = 0.
var cloud = 0.
var soak = 0.
# Seconds a full change takes, and until the next one when it's changing.
var pace = 9.
var spell = 0.
# 0 leaves the wipers to the rain, 1 is off, 2 is on.
var wipers = 0
var sweep = 0.
var stroke = 0.
var curtain = MultiMeshInstance3D.new()
var streaks = ShaderMaterial.new()
var voices = {}
var loops = {}
var making = -1
var luck = RandomNumberGenerator.new()

func _ready():
	luck.randomize()
	streaks.shader = preload("res://shaders/rain.gdshader")
	var quad = QuadMesh.new()
	quad.size = Vector2.ONE
	var many = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = quad
	many.instance_count = DROPS
	for i in DROPS: many.set_instance_transform(i,Transform3D.IDENTITY)
	curtain.multimesh = many
	curtain.material_override = streaks
	curtain.custom_aabb = AABB(Vector3.ONE*-4000.,Vector3.ONE*8000.)
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	curtain.visible = false
	add_child(curtain)
	making = WorkerThreadPool.add_task(make_sounds)

func choose(which,at_once=false):
	kind = which
	pace = 9.
	spell = 0.
	if kind<SKY.size(): now = kind
	elif at_once: now = luck.randi_range(0,SKY.size()-1)
	if at_once:
		var to = SKY[now]
		rain = to[0]
		murk = to[1]
		cloud = to[2]
		soak = minf(1.,rain*1.6)

func name_now(): return KINDS[kind] if kind<SKY.size() else KINDS[kind]+"   /   "+KINDS[now]

func wiping():
	if wipers==1: return 0.
	if wipers==2: return 1.
	return 0. if rain<.04 else (.45 if rain<.55 else 1.)

# Ease toward what was asked for. True while anything is still changing.
func drift(car,dt):
	if kind>=SKY.size():
		spell -= dt
		if spell<=0.:
			if spell<-dt*1.5 or pace>20.: now = (now+luck.randi_range(1,SKY.size()-1))%SKY.size()
			spell = luck.randf_range(150.,330.)
			pace = 45.
	var to = SKY[now]
	var before = [rain,murk,cloud,soak]
	rain = move_toward(rain,to[0],dt/pace)
	murk = move_toward(murk,to[1],dt/pace)
	cloud = move_toward(cloud,to[2],dt/pace)
	var was = soak
	var wet = minf(1.,rain*1.6)
	soak = move_toward(soak,wet,dt/(pace*1.2 if wet>soak else 70.))
	if soak>0. or was>0.: car.unit.wetness = lerpf(DAMP,1.,soak)
	return before!=[rain,murk,cloud,soak]

func update(game,dt):
	if making>=0 and WorkerThreadPool.is_task_completed(making): finish_sounds()
	if drift(game.car,dt): game.mood.tint(game.coast)
	fall(game)
	wipe(dt)
	listen(game,dt)

func fall(game):
	curtain.visible = rain>.01
	if not curtain.visible: return
	curtain.multimesh.visible_instance_count = roundi(DROPS*clampf(rain*1.1,.12,1.))
	var car = game.car
	streaks.set_shader_parameter("car",car.position)
	streaks.set_shader_parameter("aim",-car.basis.z)
	streaks.set_shader_parameter("rush",-car.linear_velocity)
	streaks.set_shader_parameter("other",game.other.position)
	streaks.set_shader_parameter("other_aim",-game.other.basis.z)
	streaks.set_shader_parameter("hour",game.mood.look)
	streaks.set_shader_parameter("brightness",game.mood.values[0]*.01)
	streaks.set_shader_parameter("lamp",game.mood.values[3]*.01 if game.headlights else 0.)

# The blades go up and back, and wait between strokes in a light rain.
func wipe(dt):
	var hurry = wiping()
	if hurry==0. and stroke==0.: return
	var last = stroke
	stroke += dt/1.25
	if stroke>=1.:
		# Parked until the next one is due.
		sweep = 0.
		if hurry==0.: stroke = 0.
		elif hurry==1. or stroke>=3.6: stroke = fmod(stroke,1.)
		if stroke<1.: swish(.9)
	else:
		if last==0.: swish(.9)
		if last<.5 and stroke>=.5: swish(1.06)
		sweep = .5-.5*cos(stroke*TAU)

func swish(pitch):
	if not voices.has("wiper") or DisplayServer.get_name()=="headless": return
	voices.wiper.pitch_scale = pitch
	voices.wiper.play()

# Rain on the roof from inside, a wide hiss from outside, and the tires
# lifting water off the road.
func listen(game,dt):
	if voices.is_empty(): return
	var cabin = 1. if game.mode==0 else 0.
	var speed = absf(game.car.speed)
	var wet = soak*clampf(1.-game.car.wheel_grass[0]-game.car.wheel_gravel[0],0.,1.)
	level("roof",pow(rain,.7)*(.5*cabin+.05),1.,dt)
	level("hiss",pow(rain,.7)*lerpf(.34,.09,cabin),1.,dt)
	level("tires",wet*minf(1.,speed/24.)*lerpf(.42,.2,cabin),.7+minf(speed/50.,.6),dt)
	voices.wiper.volume_linear = .16*cabin

func level(name,volume,pitch,dt):
	var voice = voices[name]
	voice.volume_linear = lerpf(voice.volume_linear,volume,1.-exp(-5.*dt))
	voice.pitch_scale = pitch
	var wanted = voice.volume_linear>.0005
	if wanted!=voice.playing and DisplayServer.get_name()!="headless":
		if wanted: voice.play()
		else: voice.stop()

func make_sounds():
	var rng = RandomNumberGenerator.new()
	rng.seed = 101
	for name in ["roof","hiss","tires","wiper"]:
		var count = RATE*2 if name!="wiper" else int(RATE*.55)
		var lap = RATE/8 if name!="wiper" else 0
		var wave = PackedFloat32Array()
		wave.resize(count+lap)
		var low = 0.
		var mid = 0.
		var tap = 0.
		var ring = 0.
		var tone = 0.
		for i in count+lap:
			var n = rng.randf_range(-1.,1.)
			low += .05*(n-low)
			mid += .35*(n-mid)
			match name:
				"roof":
					# Each drop is a dull tap on sheet metal over a headliner.
					if rng.randf()<.011:
						tap = rng.randf_range(.1,.7)*rng.randf()
						ring = TAU*rng.randf_range(260.,900.)/RATE
					tap *= .986
					tone += ring
					wave[i] = tap*sin(tone)+.5*tap*mid+.9*low
				"hiss": wave[i] = .5*(n-mid)*.55+.35*(mid-low)
				"tires": wave[i] = .6*(mid-low)+.28*(n-mid)
				"wiper":
					var u = float(i)/count
					wave[i] = (1.6*low+.35*(mid-low)*(.7+.3*sin(u*210.)))*sin(PI*u)*.8+.5*sin(TAU*74.*i/RATE)*exp(-u*26.)
		var bytes = PackedByteArray()
		bytes.resize(count*2)
		for i in count:
			var v = wave[i]
			if i<lap: v = v*sqrt(float(i)/lap)+wave[count+i]*sqrt(1.-float(i)/lap)
			bytes.encode_s16(i*2,int(clampf(v,-1.,1.)*32000.))
		loops[name] = bytes

func finish_sounds():
	WorkerThreadPool.wait_for_task_completion(making)
	making = -1
	for name in loops:
		var wav = AudioStreamWAV.new()
		wav.mix_rate = RATE
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.data = loops[name]
		if name!="wiper":
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = loops[name].size()/2
		var voice = AudioStreamPlayer.new()
		voice.stream = wav
		voice.volume_linear = 0.
		add_child(voice)
		voices[name] = voice
	loops.clear()

func _exit_tree():
	if making>=0: WorkerThreadPool.wait_for_task_completion(making)
	for voice in voices.values(): voice.stop()
