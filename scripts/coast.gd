extends "res://scripts/art.gd"

# Sky, water, far hills and trees. Meadow builds the land on top of this.

var road
var ferry = preload("res://scripts/ferry.gd").new()
var surf = ShaderMaterial.new()
var rng = RandomNumberGenerator.new()
var lamps = []
var sun = DirectionalLight3D.new()
var reflectors = {}
var stands = []
var env = Environment.new()
var reflection_env: Environment
var ridges = ShaderMaterial.new()
var mist = ShaderMaterial.new()
var woods = RandomNumberGenerator.new()
var mist_spots = [116,203,267,538,580]
# Share of the trees to show, from the Forest slider.
var forest = 100./140.

# How far there is anything to see.
var sight = 1250.

# A place that loads as you go does it here.
func follow(_p): pass

# The fog or the light has changed. Some materials keep their own copy.
func air_changed(): pass
# There are more or fewer trees now.
func sync_trunks(): pass

func build_environment(track):
	road = track
	rng.seed = 1988
	woods.seed = 1976
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ShaderMaterial.new()
	env.sky.sky_material.shader = preload("res://shaders/dusk.gdshader")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("97aed9")
	env.ambient_light_energy = 0.39
	env.fog_enabled = true
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 112.
	env.volumetric_fog_ambient_inject = .14
	env.volumetric_fog_temporal_reprojection_enabled = false
	env.fog_light_color = Color("485d82")
	env.fog_sky_affect = 0
	env.glow_enabled = true
	env.glow_intensity = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	add_child(sun)
	surf.shader = preload("res://shaders/surface.gdshader")
	var texture = NoiseTexture2D.new()
	var noise = FastNoiseLite.new()
	noise.frequency = 0.045
	texture.noise = noise
	texture.seamless = true
	surf.set_shader_parameter("grain",texture)
	env.sky.sky_material.set_shader_parameter("cloud_map",texture)
	ridges.shader = preload("res://shaders/ridge.gdshader")
	ridges.set_shader_parameter("grain",texture)
	mist.shader = preload("res://shaders/mist.gdshader")
	mist.set_shader_parameter("grain",texture)
	for s in mist_spots:
		var volume = FogVolume.new()
		volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		volume.size = Vector3(40,rng.randf_range(4.2,9.8),rng.randf_range(61,103))
		volume.transform = Transform3D(road.frame(s),road.point(s,rng.randf_range(-7,7),.48))
		volume.material = mist
		add_child(volume)

func build_water():
	var sea = surface()
	sea.set_color(Color.BLACK)
	sea.set_uv(Vector2(0,2))
	quad(sea,Vector3(-160,0,650),Vector3(1500,0,650),Vector3(1500,0,-2700),Vector3(-160,0,-2700))
	mesh_node(self,sea.commit(),surf)

func reflector(color):
	if not reflectors.has(color):
		var finish = ShaderMaterial.new()
		finish.shader = preload("res://shaders/reflector.gdshader")
		finish.set_shader_parameter("paint",Color(color))
		reflectors[color] = finish
	return reflectors[color]

func horizon():
	# Distinct ridgelines, with a low opening beneath the moon.
	var noise = FastNoiseLite.new()
	noise.seed = 132
	noise.frequency = .005
	for side in [-1,1]:
		for j in 3:
			var st = surface()
			var old
			for s in range(-1250,2850,3):
				var relief = noise.get_noise_2d(s,side*(214+j*145))
				var x = [243,419,705][j]
				if side<0: x += 720
				var h = [25,61,113][j]+relief*[18,37,54][j]
				if side<0: h += 152.+j*21.
				h += sin(s/(47.+j*41.)+j)*[7,17,29][j]
				h += rng.randf_range(0,3) if j==0 else 0.
				var p = Vector3(side*(x+10*sin(s/104.)),maxf(4,h),-s)
				p.y *= smoothstep(-1240,-780,s)*(1.-smoothstep(2200,2770,s))
				if old: quad(st,old,p,p*Vector3(1,0,1),old*Vector3(1,0,1))
				old = p
			mesh_node(self,st.commit(),ridges)
	var town = Image.create(2048,1,false,Image.FORMAT_R8)
	var lights = []
	for station in [-80,26,156,386,573,641,912,1123,1394,1460,1645]:
		for k in rng.randi_range(7,23):
			var s = station + rng.randf()*47
			var p = Vector3(228,rng.randf_range(1,5),-s)
			lights.append(Transform3D(Basis.IDENTITY,p))
			town.set_pixel(roundi(s)+200,0,Color.WHITE)
	surf.set_shader_parameter("town",ImageTexture.create_from_image(town))
	var window = BoxMesh.new()
	window.size = Vector3(.82,.54,.94)
	batch(window,mat("ffac62",4.2),lights,1100)

func pine(species):
	var st = surface()
	st.set_color(Color(2.9,.57,.32))
	st.set_uv(Vector2.ZERO)
	# Trees grow from slightly below the bank. A tapered trunk and thin bare
	# limbs remain visible below the first green boughs.
	for i in 6:
		var a = Vector3(.27,0,0).rotated(Vector3.UP,i*TAU/6)
		var b = a.rotated(Vector3.UP,TAU/6)
		quad(st,a,b,b*.22+Vector3.UP*19,a*.22+Vector3.UP*19)
	var base = [4.5,1.8,7.5][species]
	# A broken stub or two catches the beam below the live crown.
	for i in 9:
		var y = .9+i*.1*base
		var root = Vector3.UP*y
		var d = Vector3.RIGHT.rotated(Vector3.UP,2.4*i+species)
		var tip = root+d*(.4+.37*absf(sin(7.4*i)))-Vector3.UP*.12
		for p in [root,root+Vector3.UP*.14,tip,root+d.cross(Vector3.UP)*.09,tip,root]:
			st.add_vertex(p)
	st.set_color(Color.WHITE)
	for layer in 16:
		var y = lerpf(base,19.75,layer/15.)
		var radius = (20.-y)*[.19,.145,.21][species]+.18
		var phase = woods.randf()*TAU
		for j in 7:
			if layer < 8 and woods.randf()<.19: continue
			var d = Vector3.RIGHT.rotated(Vector3.UP,phase+j*TAU/7)
			var side = d.cross(Vector3.UP)
			var root = Vector3.UP*y
			var length = radius*woods.randf_range(.69,1.25)
			var tip = root + d*length - Vector3.UP*length*woods.randf_range(.13,.47)
			var top = root + Vector3.UP*min(1.6,length*.98)
			var mid = root.lerp(tip,.66)
			for sign_x in [-1,1]:
				var wing = mid+side*sign_x*length*.29
				var drop = mid.lerp(tip,.24)+side*sign_x*length*.24-Vector3.UP*length*.22
				for pt in [top,wing,tip,wing,mid,drop]: st.add_vertex(pt)
	return finish_mesh(st)

var firs = []
func batch(mesh,material,items,end_distance=410):
	var node = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size(): mm.set_instance_transform(i,items[i])
	node.multimesh = mm
	node.material_override = material
	node.visibility_range_end = end_distance
	add_child(node)
	return mm
