extends "res://scripts/art.gd"

var solids = StaticBody3D.new()
var land
var rng = RandomNumberGenerator.new()

func at(path,d,t,h=0.):
	var p = path.point(d,t)
	p.y = land.sample(p).height+h
	return p

func block(p,size,basis=Basis.IDENTITY):
	var collision = CollisionShape3D.new()
	collision.shape = BoxShape3D.new()
	collision.shape.size = size
	collision.transform = Transform3D(basis,p)
	solids.add_child(collision)

func barrier(path,start,end,side,offset,rail):
	var last
	for d in range(start,end+1,3):
		var p = at(path,d,offset*side)
		box(self,p+Vector3.UP*.42,Vector3(.15,.98,.15),"55483e")
		if last:
			var basis = Basis.looking_at(p-last)
			var middle = (p+last)*.5
			var span = p.distance_to(last)+.07
			for height in [.4,.74]:
				var beam = box(self,middle+Vector3.UP*height,Vector3(.085,.12,span),"655445")
				beam.basis = basis
			if rail:
				for height in [.6,.71]:
					var beam = box(self,middle+Vector3.UP*height-basis.x*.12*side,Vector3(.07,.14,span),"838483")
					beam.basis = basis
			block(middle+Vector3.UP*.43,Vector3(.24,.88,span),basis)
		last = p

func shed(p):
	# A faded board-and-batten pump house at the edge of the pasture.
	block(p+Vector3.UP*1.13,Vector3(4.2,3.1,3.6))
	box(self,p+Vector3.UP*1.1,Vector3(4.2,3.1,3.6),"3c332d")
	for side in [-1,1]:
		for j in 21:
			var x = j*.2-2.
			var h = 2.64+.37*(2.1-absf(x))
			box(self,p+Vector3(x,(h-.49)*.5,1.81*side),Vector3(.19,h+.49,.045),["654635","76503b","604538"][j%3])
		var roof = box(self,p+Vector3(side*1.18,3.02,0),Vector3(2.62,.105,4.19),"394047")
		roof.rotation.z = -.36*side
		for j in 14:
			box(self,p+Vector3(side*2.11,1.1,j*.26-1.68),Vector3(.04,3.1,.24),"614535" if j%3 else "724e39")
	box(self,p+Vector3(-2.16,1.05,0),Vector3(.08,2.2,1.45),"49372e")
	box(self,p+Vector3(-2.21,1.69,0),Vector3(.035,.52,.78),"d5985a",.52)
	box(self,p+Vector3(-2.23,1.69,0),Vector3(.04,.54,.037),"382e2a")
	box(self,p+Vector3(-2.23,1.69,0),Vector3(.04,.038,.8),"382e2a")

func build(coast,tuft):
	add_child(solids)
	land = coast.road.terrain
	var path = land.hollow
	rng.seed = 1985
	var grass = []
	var floor_litter = []
	for i in 6300:
		var d = rng.randf_range(66.,123.)
		var p = at(path,d,rng.randf_range(-15.,15.),-.033)
		if land.sample(p).grass<.5: continue
		var size = rng.randf_range(.66,1.96)
		grass.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(.95,size,.95)),p))
	coast.batch(tuft,coast.stems,grass,112)
	for i in 4200:
		var p = at(path,rng.randf_range(105.,path.length),rng.randf_range(-9.,9.),.014)
		if land.sample(p).needles<.48: continue
		floor_litter.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI),p))
	var blade = PlaneMesh.new()
	blade.size = Vector2(.011,.108)
	coast.batch(blade,mat("995732"),floor_litter,66)
	var pillars = []
	for i in 22:
		var p = at(path,119.+rng.randf()*27.,(-1 if i%2 else 1)*rng.randf_range(6.,16.),-.29)
		if i<2: p = at(path,119.,3.45 if i else -3.45,-.27)
		var scale_factor = 1.64 if i<2 else rng.randf_range(.92,1.53)
		pillars.append(Transform3D(Basis(Vector3.UP,i*2.4).scaled(Vector3.ONE*scale_factor),p))
	coast.stands.append(coast.batch(coast.firs[0],mat("17302c"),pillars,310))
	shed(at(path,95.,13.))
	barrier(path,81,105,1,8.,false)
	barrier(land.fork,678,690,1,4.7,true)
	var art = preload("res://scripts/forest_floor.gd").new()
	art.rng.seed = 212
	var fern = art.sword_fern()
	var fern_mat = ShaderMaterial.new()
	fern_mat.shader = preload("res://shaders/woodland.gdshader")
	fern_mat.set_shader_parameter("wind",.028)
	var bank = []
	for i in 240:
		var p = path.point(path.length)+Vector3(rng.randf_range(-14.,14.),0.,rng.randf_range(-15.,-4.))
		p.y = land.sample(p).height-.06
		bank.append(Transform3D(Basis(Vector3.UP,i*.63).scaled(Vector3.ONE*rng.randf_range(.61,1.72)),p))
	coast.batch(fern,fern_mat,bank,94)
	var rock = art.boulder(false)
	art.free()
	var finish = mat("c1c8b5")
	finish.vertex_color_use_as_albedo = true
	for spec in [[43.,-4.2],[82.,-7.],[88.,-9.],[134.,5.3]]:
		var p = at(path,spec[0],spec[1])
		mesh_node(self,rock,finish,p).scale = Vector3(1.45,1.32,1.28)
		block(p+Vector3.UP*.24,Vector3(1.8,1.,1.6))
