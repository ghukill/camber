extends "res://scripts/art.gd"

var road
var surf = ShaderMaterial.new()
var rng = RandomNumberGenerator.new()
var lamps = []
func build(track):
	road = track
	rng.seed = 1988
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ShaderMaterial.new()
	env.sky.sky_material.shader = preload("res://shaders/dusk.gdshader")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("97aed9")
	env.ambient_light_energy = 0.39
	env.fog_enabled = true
	env.fog_density = 0.0025
	env.fog_light_color = Color("405477")
	env.fog_sky_affect = 0
	env.glow_enabled = true
	env.glow_intensity = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world = WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var moon = DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-29,155,0)
	moon.light_color = Color("c8dbff")
	moon.light_energy = 0.38
	add_child(moon)
	surf.shader = preload("res://shaders/surface.gdshader")
	var texture = NoiseTexture2D.new()
	var noise = FastNoiseLite.new()
	noise.frequency = 0.045
	texture.noise = noise
	texture.seamless = true
	surf.set_shader_parameter("grain",texture)
	for chunk in range(-200,1900,100):
		var st = surface()
		for s in range(chunk,chunk+100,2):
			var a = section(s)
			var b = section(s+2)
			for i in a.size()-1:
				var layer = 0 if i in [3,4,5,6] else 1
				for k in [0,1,3,0,3,2]:
					var v = (a if k<2 else b)[i+k%2]
					st.set_uv(Vector2(v.w,layer))
					st.add_vertex(Vector3(v.x,v.y,v.z))
		mesh_node(self,st.commit(),surf)
		forest(chunk)
		roadside(chunk)
	var sea = surface()
	sea.set_uv(Vector2(0,2))
	quad(sea,Vector3(-160,0,650),Vector3(1500,0,650),Vector3(1500,0,-2700),Vector3(-160,0,-2700))
	mesh_node(self,sea.commit(),surf)
	for side in [-1,1]:
		for j in 2:
			var st = surface()
			var old
			for s in range(-800,2500,14):
				var p = Vector3(side*(260+j*140+15*sin(s/87.0)),62+34*j+24*sin(s/71.0)+13*cos(s/31.0)+rng.randf_range(-5,5),-s)
				p.y *= smoothstep(-800,-558,s)*(1.-smoothstep(2200,2490,s))
				if old: quad(st,old,p,p*Vector3(1,0,1),old*Vector3(1,0,1))
				old = p
			mesh_node(self,finish_mesh(st),mat("273748"))
	var lights = []
	for j in 13:
		var station = rng.randf_range(-100,1780)
		for k in 24:
			var p = Vector3(224+rng.randf()*14,rng.randf_range(1,6),-station+rng.randf()*56)
			lights.append(Transform3D(Basis.IDENTITY,p))
	var window = BoxMesh.new()
	window.size = Vector3(.94,.65,.94)
	batch(window,mat("ffb162",3.2),lights)
	for s in [75,290,600,1030,1350]:
		var post = road.point(s,4.68)
		box(self,post+Vector3.UP,Vector3(.08,2,.08),"68675b")
		var signpost = box(self,post+Vector3.UP*1.85,Vector3(.66,.66,.05),"e8a024",.38)
		signpost.basis = road.frame(s).rotated(road.direction(s),PI/4)
		for z in [-1,1]:
			var slash = box(self,signpost.position+Vector3(0,z*.085,.05),Vector3(.09,.24,.08),"151619")
			slash.rotation.z = -z*.68

func section(s):
	var row = []
	var e = road.edge(s)
	for t in [-130,-32,-10,-5.2,-4.0,0,4.0,e,e+3,e+22,e+55]:
		var p = road.point(s,t)
		if t < -6: p.y += (-t-6)*(.67+.17*sin(s/28.0))
		if t > e: p.y -= (t-e)*(.66+.11*sin(s/20.0))
		if t > e+50: p.y = -5
		row.append(Vector4(p.x,p.y,p.z,t))
	return row

func pine():
	var st = surface()
	for i in 5:
		var a = Vector3(.19,0,0).rotated(Vector3.UP,i*TAU/5)
		var b = a.rotated(Vector3.UP,TAU/5)
		quad(st,a,b,b*.4+Vector3.UP*19,a*.4+Vector3.UP*19)
	for layer in 15:
		var y = layer*1.1+rng.randf_range(2.8,4.1)
		var r = (20-y)*.16+.23
		for j in 12:
			var a = Vector3.RIGHT.rotated(Vector3.UP,(j+.5*layer)*TAU/12)
			var b = a.rotated(Vector3.UP,TAU/12)
			var tip = (a+b)*r*rng.randf_range(.42,.65)+Vector3.UP*(y-rng.randf_range(.1,.9))
			var top = Vector3.UP*(y+min(3.6,r*1.6))
			var left = a*r*.71+Vector3.UP*y
			var right = b*r*.71+Vector3.UP*y
			var mid = (left+right)*.5-Vector3.UP*.18
			for pt in [top,left,tip,top,tip,right,top,left,left.lerp(mid,.4)-Vector3.UP*.67,top,right,right.lerp(mid,.4)-Vector3.UP*.51]:
				st.add_vertex(pt)
	return finish_mesh(st)

var fir
func forest(chunk):
	if not fir: fir = pine()
	var trees = []
	for i in 200:
		var s = chunk+rng.randf_range(0,100)
		var side = rng.randi_range(0,1)*2-1
		var d = rng.randf_range(0.2,45)
		if side == 1 and (road.turnout(s)>0 or sin(s/55.0) < -.38 or s<65): continue
		var t = side*((5.4 if side<0 else 5.9)+d)
		var p = road.point(s,t,-1)
		p.y += ((-t-6)*(.67+.17*sin(s/28.0)) if side<0 else -(t-5)*(.66+.11*sin(s/20.0)))
		var size = rng.randf_range(.61,1.75)
		trees.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(size,size*rng.randf_range(.8,1.3),size)),p))
	var bark = mat("17312c")
	bark.metallic_specular = 0
	bark.roughness = 1
	batch(fir,bark,trees)
	var needles = []
	for i in 1300:
		var s = chunk+rng.randf_range(0,100)
		var t = rng.randf_range(4.08,road.edge(s))
		needles.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI),road.point(s,t,.033)))
	var blade = BoxMesh.new()
	blade.size = Vector3(.012,.009,.122)
	batch(blade,mat("ad7041",.13),needles)

func batch(mesh,material,items):
	var node = MultiMeshInstance3D.new()
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = items.size()
	for i in items.size(): mm.set_instance_transform(i,items[i])
	node.multimesh = mm
	node.material_override = material
	node.visibility_range_end = 410
	add_child(node)

func roadside(chunk):
	var rail = surface()
	for s in range(chunk,chunk+100,4):
		var a = road.point(s,road.edge(s),.67)
		var b = road.point(s+4,road.edge(s+4),.67)
		quad(rail,a,b,b-Vector3.UP*.19,a-Vector3.UP*.19)
		box(self,a-Vector3.UP*.36,Vector3(.11,.8,.12),"494238")
		if s%12 == 0:
			box(self,a+Vector3.UP*.05,Vector3(.1,.08,.08),"fff2bf",1.4)
		if s%24 == 0:
			box(self,road.point(s,-4.64,.4),Vector3(.09,.8,.07),"dad7ce")
			box(self,road.point(s,-4.64,.77),Vector3(.1,.1,.08),"ffaa39",1.7)
	mesh_node(self,finish_mesh(rail),mat("828487"))
