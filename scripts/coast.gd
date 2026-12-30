extends "res://scripts/art.gd"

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
	for s in [116,203,267,538,580,867,982,1214,1370,1416]:
		if road.terrain and s>road.terrain.NORTH: continue
		var volume = FogVolume.new()
		volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		volume.size = Vector3(40,rng.randf_range(4.2,9.8),rng.randf_range(61,103))
		volume.transform = Transform3D(road.frame(s),road.point(s,rng.randf_range(-7,7),.48))
		volume.material = mist
		add_child(volume)

func build(track):
	build_environment(track)
	for chunk in range(-200,1900,100):
		var st = surface()
		var a = section(chunk)
		var cover_a = canopy(chunk)
		var repair_a = road.repair_at(chunk)
		for step in range(1,201):
			var s = chunk+step*road.STEP
			var b = section(s)
			var cover_b = canopy(s)
			var repair_b = road.repair_at(s)
			for i in a.size()-1:
				var layer = 1 if i<3 or i>=a.size()-4 else 0
				for k in [0,1,3,0,3,2]:
					var v = (a if k<2 else b)[i+k%2]
					st.set_color(Color(cover_a if k<2 else cover_b,0,0))
					st.set_uv2(repair_a if k<2 else repair_b)
					st.set_uv(Vector2(v.w,layer))
					st.add_vertex(Vector3(v.x,v.y,v.z))
			a = b
			cover_a = cover_b
			repair_a = repair_b
		st.index()
		mesh_node(self,st.commit(),surf)
		forest(chunk)
		roadside(chunk)
		understory(chunk)
	build_water()
	var floor_plants = preload("res://scripts/forest_floor.gd").new()
	add_child(floor_plants)
	floor_plants.plant(self)
	horizon()
	add_child(ferry)
	ferry.build(surf)
	var parcels = preload("res://scripts/roadside.gd").new()
	add_child(parcels)
	parcels.build(road,self)
	var house = preload("res://scripts/shore_house.gd").new()
	add_child(house)
	house.build(road)
	var grove = []
	for spot in [[686,19,.86],[690,23,1.03],[693,22,.68],[703,23,1.01],[707,15,.79],[710,10,.85]]:
		var p = road.point(spot[0],spot[1],-1.)
		grove.append(Transform3D(Basis(Vector3.UP,spot[0]).scaled(Vector3.ONE*spot[2]),p))
	batch(firs[1],mat("1b3830"),grove,410)
	for s in road.CULVERTS: culvert(s)
	for s in [75,290,600,1030,1350]:
		var post = road.point(s,4.84)
		var facing = Basis.looking_at(road.direction(s)*Vector3(1,0,1))
		box(self,post+Vector3.UP,Vector3(.08,2,.08),"68675b")
		var center = post+Vector3.UP*1.85
		var rim = box(self,center,Vector3(.91,.91,.05),"101315")
		rim.basis = facing*Basis(Vector3.BACK,PI/4)
		var plate = box(self,center+facing.z*.03,Vector3(.85,.85,.025),"fda723")
		plate.basis = rim.basis
		plate.material_override = reflector("ffae1c")
		plate.material_override.set_shader_parameter("gain",.54)
		var turn = signf((road.direction(s+55)-road.direction(s)).dot(facing.x))
		var arrow = surface()
		var path = [Vector2(-.086,-.345),Vector2(-.086,-.13),Vector2(.08,.06),Vector2(.08,.19)]
		for i in range(1,path.size()):
			var a = Vector3(path[i-1].x*turn,path[i-1].y,0)
			var b = Vector3(path[i].x*turn,path[i].y,0)
			var across = Vector3.RIGHT*.069
			var extend = Vector3.UP*.018
			quad(arrow,a-across-extend,a+across-extend,b+across+extend,b-across+extend)
		for p in [Vector3(-.08,.16,0),Vector3(.24,.16,0),Vector3(.08,.38,0)]:
			p.x *= turn
			arrow.add_vertex(p)
		var ink = mat("08090c")
		ink.metallic_specular = 0
		mesh_node(self,finish_mesh(arrow),ink,center+facing.z*.049).basis = facing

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

func culvert(s):
	# Corrugated lip set into the bank, with a short concrete apron.
	var outlet = road.point(s,-5.84,.16)
	var frame = road.frame(s)
	var concrete = box(self,outlet,Vector3(.3,.85,1.48),"686960")
	concrete.basis = frame
	for i in 4:
		var ring = CylinderMesh.new()
		ring.height = .06
		ring.top_radius = .31 if i<3 else .255
		ring.bottom_radius = ring.top_radius
		var lip = mesh_node(self,ring,mat("797668" if i<3 else "060804"),outlet+frame.x*(.14+i*.048))
		lip.basis = frame*Basis(Vector3.BACK,PI/2)
		if i==3: lip.material_override.metallic_specular = 0.
	box(self,outlet+frame.x*.37-Vector3.UP*.34,Vector3(.65,.09,1.12),"545448").basis = frame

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
				if side<0 and road.terrain: x += 720
				var h = [25,61,113][j]+relief*[18,37,54][j]
				if side<0 and road.terrain: h += 152.+j*21.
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

func canopy(s):
	var cover = 0.
	for zone in [[67,284],[433,633],[758,1015],[1159,1281],[1331,1495]]:
		cover = maxf(cover,smoothstep(zone[0]-20,zone[0]+23,s)*(1.-smoothstep(zone[1]-25,zone[1]+22,s)))
	return cover*(.88+.12*cos(s*.46))

func section(s):
	var row = []
	var e = road.edge(s)
	var row_data = road.profile(s)
	var patch = road.repair_at(s)
	for t in [-130,-32,-10,-5.2,-4.55,-4.,-3.16,-2.58,-1.87,-1.16,-.58,0,.58,1.16,1.87,2.58,3.16,4.,4.55,e,e+3,e+22,e+55]:
		var p = Vector3(row_data.x+t*row_data.z,road.elevation(s,t,row_data,patch),-s)
		if t < -6: p.y += (-t-6)*(.67+.17*sin(s/28.0))
		if t > e:
			var bank = smoothstep(13.,26.,abs(s-700.))*smoothstep(12.,24.,abs(s-1245.))
			p.y -= (t-e)*(.66+.11*sin(s/20.0))*bank
		if t > e+50: p.y = -5
		row.append(Vector4(p.x,p.y,p.z,t))
	return row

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
func forest(chunk):
	if firs.is_empty():
		for species in 3: firs.append(pine(species))
	var trees = [[],[],[]]
	for i in 272:
		var s = chunk+woods.randf_range(0,100)
		var side = woods.randi_range(0,1)*2-1
		var d = woods.randf_range(1.65,37)
		if side == 1 and (abs(s-1245)<13. or road.turnout(s)>0 or woods.randf() > canopy(s)*1.45): continue
		var t = side*((5.6 if side<0 else 5.9)+d)
		var p = road.point(s,t,-1.5)
		p.y += ((-t-6)*(.67+.17*sin(s/28.0)) if side<0 else -(t-5)*(.66+.11*sin(s/20.0)))
		if p.y < -3: continue
		var size = woods.randf_range(.64,1.6)
		if side>0 and d<6.: size = minf(size,.9)
		if side<0 and d<5.: size = minf(size,1.14)
		var trunk = Basis(Vector3.UP,woods.randf()*TAU).scaled(Vector3(size,size*woods.randf_range(.9,1.42),size))
		trunk = trunk.rotated(Vector3.BACK,woods.randf_range(-.075,.075))
		trees[2 if d<6. else i%3].append(Transform3D(trunk,p))
	for i in 3:
		var leaves = mat(["132824","1b3830","172827"][i])
		leaves.vertex_color_use_as_albedo = true
		leaves.metallic_specular = 0
		leaves.roughness = 1
		stands.append(batch(firs[i],leaves,trees[i]))
	# Tall firs lean over a few bends. Their lowest branches are well above
	# the windshield and the trunks sit beyond the shoulder.
	if chunk in [100,500,800,1300]:
		var arches = []
		for i in 5:
			var s = chunk+34+i*6.
			var side = -1 if i%2==0 else 1
			var p = road.point(s,side*6.66,-1.2)
			var trunk = road.frame(s).rotated(road.direction(s),-side*.22)
			arches.append(Transform3D(trunk.scaled_local(Vector3(1.84,1.45,1.84)),p))
		stands.append(batch(firs[2],mat("172827"),arches,335))
	var needles = []
	for i in 1300:
		var s = chunk+rng.randf_range(0,100)
		var t = rng.randf_range(4.08,road.edge(s))
		if i%3==0:
			t = (3.92+.15*sin(s*.72)+.14*sin(s*.29)+.22*rng.randf())*(-1 if i%2 else 1)
		needles.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI),road.point(s,t,.033)))
	var blade = PlaneMesh.new()
	blade.size = Vector2(.012,.122)
	batch(blade,mat("ad7041",.13),needles,55)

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

var frond
func understory(chunk):
	if not frond:
		var st = surface()
		for j in 16:
			var d = Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var wing = d.cross(Vector3.UP)*.042
			var tip = d*woods.randf_range(.22,.67)+Vector3.UP*woods.randf_range(.16,.47)
			var center = tip*.56+Vector3.UP*.088
			quad(st,Vector3.ZERO,center+wing,tip,center-wing)
		frond = finish_mesh(st)
	var shrubs = [[],[]]
	for i in 430:
		var s = chunk+woods.randf()*100
		var side = 1 if i%3==0 else -1
		var t = road.edge(s)-woods.randf_range(-.3,.39) if side>0 else -woods.randf_range(4.95,7.8)
		if side==1 and road.driveway(s): continue
		var p = road.point(s,t,-.12)
		if t < -5.2: p.y += (-t-5.2)*.55
		var scale_factor = woods.randf_range(.34,1.55)*(.72+.38*cos(s*.56))
		var orientation = Basis(Vector3.UP,s*24).scaled(Vector3.ONE*scale_factor)
		shrubs[i%2].append(Transform3D(orientation,p))
	for i in 2:
		var leaves = mat(["42562e","534c2f"][i])
		leaves.metallic_specular = .08
		batch(frond,leaves,shrubs[i],88)
	var markers = []
	for s in range(chunk,chunk+100,10):
		markers.append(Transform3D(road.frame(s),road.point(s,0,.017)))
	var stud = BoxMesh.new()
	stud.size = Vector3(.097,.035,.11)
	batch(stud,reflector("ffc247"),markers,130)

func roadside(chunk):
	var rail = surface()
	var posts = [[],[],[],[],[]]
	var folds = [Vector2(.01,0),Vector2(-.06,-.05),Vector2(.01,-.137),Vector2(-.06,-.215),Vector2(.01,-.27)]
	for s in range(chunk,chunk+100,4):
		if s%24 == 0:
			posts[2].append(Transform3D(Basis.IDENTITY,road.point(s,-4.64,.4)))
			posts[3].append(Transform3D(Basis.IDENTITY,road.point(s,-4.64,.77)))
		if road.driveway(s): continue
		var a = road.point(s,road.edge(s),.75)
		var b = road.point(s+4,road.edge(s+4),.75)
		var frame = Basis.looking_at(b-a)
		var end = b-frame.z*.12
		# Each galvanized section laps the next one at the post.
		for j in range(1,folds.size()):
			var top = frame.x*folds[j-1].x+frame.y*folds[j-1].y
			var bottom = frame.x*folds[j].x+frame.y*folds[j].y
			quad(rail,a+top,end+top-frame.x*.014,end+bottom-frame.x*.014,a+bottom)
		posts[0].append(Transform3D(frame,a+frame.x*.07-Vector3.UP*.41))
		for h in [.05,.215]:
			posts[4].append(Transform3D(frame,a-frame.x*.078-frame.y*h-frame.z*.052))
		if s%12 == 0: posts[1].append(Transform3D(frame,a+Vector3.UP*.035))
	var zinc = mat("797e80")
	zinc.roughness = .73
	mesh_node(self,finish_mesh(rail),zinc)
	var sizes = [Vector3(.11,.88,.12),Vector3(.1,.08,.08),Vector3(.09,.8,.07),Vector3(.1,.1,.08),Vector3(.038,.036,.036)]
	var finishes = [mat("494238"),reflector("fff2bf"),mat("dad7ce"),reflector("ffaa39"),mat("b7b3ab")]
	for i in sizes.size():
		var post = BoxMesh.new()
		post.size = sizes[i]
		batch(post,finishes[i],posts[i],75 if i==4 else 235)
