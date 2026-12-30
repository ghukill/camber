extends "res://scripts/art.gd"

var coast
var road
var rng = RandomNumberGenerator.new()
var fern_material = ShaderMaterial.new()
var solid = ShaderMaterial.new()
var fern
var salal
var stone
var strata
var wood
var geology = ShaderMaterial.new()
var bank_noise = FastNoiseLite.new()

func plant(scene):
	coast = scene
	road = scene.road
	rng.seed = 1967
	bank_noise.seed = 205
	bank_noise.frequency = .035
	fern_material.shader = preload("res://shaders/woodland.gdshader")
	fern_material.set_shader_parameter("wind",.036)
	solid.shader = fern_material.shader
	geology.shader = preload("res://shaders/rock.gdshader")
	geology.set_shader_parameter("noise_map",coast.surf.get_shader_parameter("grain"))
	fern = sword_fern()
	stone = boulder(false)
	strata = boulder(true)
	wood = log_mesh()
	salal = salal_bush()
	for start in range(-100,1700,50):
		populate(start)

func vertex(st,p,color,flex=0.):
	st.set_color(color)
	st.set_uv(Vector2(0.,flex))
	st.add_vertex(p)

func sword_fern():
	var st = surface()
	for i in 10:
		var d = Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var across = d.cross(Vector3.UP)
		var length = rng.randf_range(.38,.91)
		var height = rng.randf_range(.42,.75)
		var prev = Vector3.ZERO
		for j in range(1,10):
			var u = j/9.
			var stem = d*length*u+Vector3.UP*(height*sin(2.1*u)-.23*length*u*u)
			var leaf = Color(.034,.095,.024).lerp(Color(.15,.245,.056),u*rng.randf_range(.38,1.))
			for side in [-1,1]:
				var wing = across*side
				var tip = stem + wing*.112*sin(PI*u)+d*.064-Vector3.UP*.026
				vertex(st,prev-wing*.007,leaf,u-.11)
				vertex(st,tip,leaf,u)
				vertex(st,stem+wing*.007,leaf,u)
			prev = stem
	return finish_mesh(st)

func salal_bush():
	var st = surface()
	for twig in 6:
		var axis = Vector3.RIGHT.rotated(Vector3.UP,twig*2.4)
		var side = axis.cross(Vector3.UP)
		var stem = axis*(.32+.11*sin(twig*4.))+Vector3.UP*(.56+.19*cos(twig*5.))
		for p in [-side*.026,side*.026,stem]:
			vertex(st,p,Color(.082,.043,.018),p.y)
		for i in 6:
			var u = .28+.14*i
			var base = stem*u
			var d = (axis*.79+side*(1 if i%2 else -1)).normalized()
			var wing = d.cross(Vector3.UP)*.072
			var tip = base+d*.228+Vector3.UP*.069
			var mid = base.lerp(tip,.58)+Vector3.UP*.038
			var leaf = Color(.024,.062,.025).lerp(Color(.115,.157,.032),u*.82)
			for p in [base,mid+wing,tip,tip,mid-wing,base]:
				vertex(st,p,leaf,u*1.25)
	return finish_mesh(st)

func boulder(layered):
	var st = surface()
	var prev = []
	var sides = 11
	for level in 5:
		var ring = []
		for i in sides:
			var d = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/sides)
			var radius = [.64,1.,.83,.55,.0][level]*rng.randf_range(.77,1.24)
			var h = [-.72,-.16,.25,.56,.64][level]
			if level!=4: h += rng.randf_range(-.12,.12)
			ring.append(d*radius+Vector3.UP*h+Vector3.RIGHT*h*.24)
		if level:
			for i in sides:
				var rock = Color(.095,.091,.084) if layered else Color(.055,.069,.072)
				if level==1: rock *= .55
				var moss = Color(.081,.119,.027)*rng.randf_range(.55,1.23)
				var color = moss if level==4 or (level==3 and rng.randf()<.44) else rock*rng.randf_range(.78,1.12)
				for p in [prev[i-1],prev[i],ring[i],prev[i-1],ring[i],ring[i-1]]:
					vertex(st,p,color)
		prev = ring
	return finish_mesh(st)

func log_mesh():
	var st = surface()
	for j in 11:
		var a = Vector3.UP.rotated(Vector3.BACK,TAU*j/11)
		var b = Vector3.UP.rotated(Vector3.BACK,TAU*(j+1)/11)
		var bark = Color(.071,.042,.024)*rng.randf_range(.64,1.25)
		if a.y>.56: bark = Color(.075,.106,.021)
		for p in [a,b,b+Vector3.FORWARD,a,b+Vector3.FORWARD,a+Vector3.FORWARD]: vertex(st,p,bark)
		for p in [Vector3.ZERO,a,b,Vector3.FORWARD,a+Vector3.FORWARD,b+Vector3.FORWARD]: vertex(st,p,Color(.215,.123,.051))
	return finish_mesh(st)

# Interpolate the actual triangles along the uphill bank, including cuts
# where the slope changes. t is measured to the left of the center line.
func bank(s,t):
	var start = floor(s/road.STEP)*road.STEP
	var u = (s-start)/road.STEP
	var a = coast.section(start)
	var b = coast.section(start+road.STEP)
	var i = 1 if t>10. else 2
	var v = inverse_lerp(a[i].w,a[i+1].w,-t)
	var p = a[i].lerp(b[i+1],minf(u,v))
	p += (b[i]-a[i])*maxf(u-v,0.)+(a[i+1]-a[i])*maxf(v-u,0.)
	return Vector3(p.x,p.y,p.z)

func populate(start):
	var ferns = []
	var bushes = []
	var rocks = []
	var ledges = []
	var logs = []
	for j in 12:
		var s = start+rng.randf_range(.1,49.9)
		var t = rng.randf_range(5.72,9.6)
		var patch = bank_noise.get_noise_1d(s)
		var yaw = Basis(Vector3.UP,rng.randf_range(-PI,PI))
		var r = rng.randf_range(.38,1.19)
		rocks.append(Transform3D(yaw.scaled(Vector3(r,r*.85,r*1.16)),bank(s,t)))
		if patch > -.26:
			for i in rng.randi_range(4,10):
				var spot = s+rng.randf_range(-2.,2.)
				var offset = rng.randf_range(5.26,6.35) if i<3 else maxf(5.21,t+rng.randf_range(-1.25,1.25))
				var scale_factor = rng.randf_range(.56,1.41)
				ferns.append(Transform3D(Basis(Vector3.UP,i*2.4).scaled(Vector3.ONE*scale_factor),bank(spot,offset)-Vector3.UP*.076))
		for i in 3:
			var spot = s+i*.56
			var offset = maxf(5.42,t-1.15+.19*i)
			var size = .93+.55*absf(sin(spot*.73))
			bushes.append(Transform3D(Basis(Vector3.UP,spot).scaled(Vector3.ONE*size),bank(spot,offset)-Vector3.UP*.17))
		if j%5==0:
			var a = bank(s,t)+Vector3.UP*.14
			var b = bank(s+rng.randf_range(2.,5.2),t+rng.randf_range(-.4,.7))+Vector3.UP*.16
			var radius = rng.randf_range(.15,.29)
			var frame = Basis.looking_at(b-a).scaled_local(Vector3(radius,radius,a.distance_to(b)))
			logs.append(Transform3D(frame,a))
	# Leave long stretches of earth between successive rock cuts.
	for j in 20:
		var s = start+j*2.5
		if abs(s-146)>32 and abs(s-522)>37 and abs(s-903)>28 and abs(s-1388)>38: continue
		var relief = bank_noise.get_noise_1d(s*2.4)
		if relief<-.28: continue
		var shelves = clampi(roundi(3.1+relief*4.),1,5)
		var angle = .16*sin(s*.071)+rng.randf_range(-.12,.12)
		for level in shelves:
			var t = 8.3+level*.73+rng.randf_range(-.4,.8)
			var p = bank(s+rng.randf_range(-.6,.6),t)+Vector3.UP*(level*.20-.34)
			var axes = road.frame(s).rotated(road.direction(s),angle)
			axes = axes.rotated(axes.x,rng.randf_range(-.24,.24))
			axes = axes.rotated(axes.y,rng.randf_range(-.41,.41))
			axes = axes.scaled_local(Vector3(rng.randf_range(1.25,1.93),rng.randf_range(.88,1.64),rng.randf_range(1.4,3.5)))
			ledges.append(Transform3D(axes,p))
	if not ferns.is_empty(): coast.batch(fern,fern_material,ferns,98)
	if not ledges.is_empty(): coast.batch(strata,geology,ledges,220)
	coast.batch(salal,fern_material,bushes,105)
	coast.batch(stone,geology,rocks,135)
	coast.batch(wood,solid,logs,112)
