extends "res://scripts/art.gd"

# Group trees by hillside to keep distant slopes out of the draw list.
func build(coast):
	var land = coast.road.terrain
	var route = land.climb
	var rng = RandomNumberGenerator.new()
	rng.seed = 1977
	var branches = ShaderMaterial.new()
	branches.shader = preload("res://shaders/alpine.gdshader")
	for row in range(-200,600,100):
		for column in range(-850,-370,96):
			var trees = [[],[],[]]
			for i in 207:
				var p = Vector3(column+96.*rng.randf(),0,-row-100.*rng.randf())
				if p.x> -369.: continue
				var soil = land.sample(p)
				p.y = soil.height-.39
				if soil.grass<.995 or route.clearing(p): continue
				# Thin the stand at the water and leave a few views downslope.
				var spacing = sin(.038*p.x+.036*p.z)+.58*cos(.099*p.z)
				if spacing>.69 and rng.randf()<.81: continue
				var size = rng.randf_range(.6,1.38)*(1.-.28*smoothstep(124.,165.,p.y))
				var scale_tree = Vector3(size,size*rng.randf_range(.93,1.38),size)
				trees[i%3].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(scale_tree),p))
			for j in 3: coast.stands.append(coast.batch(coast.firs[j],branches,trees[j],339))
	# Occasional red-tipped stakes show where the shoulder falls away.
	var stakes = []
	var tips = []
	var bases = []
	for d in range(37,int(route.length)-28,9):
		if d<380 and (d/9)%3==0: continue
		var side = -1. if (d/9)%2 else 1.
		var p = route.point(d,side*(route.half_width(d,side)+.58))
		p.y = land.sample(p).height
		var basis = Basis(Vector3.UP,route.frame(d).get_euler().y)
		bases.append(Transform3D(basis,p+Vector3.UP*.28))
		stakes.append(Transform3D(basis,p+Vector3.UP*.71))
		tips.append(Transform3D(basis,p+Vector3.UP*.99))
	var pole = BoxMesh.new()
	pole.size = Vector3(.11,.89,.11)
	coast.batch(pole,mat("5d4d41"),bases,168)
	var top = BoxMesh.new()
	top.size = Vector3(.113,.44,.113)
	coast.batch(top,mat("b8b5a6"),stakes,168)
	var cap = BoxMesh.new()
	cap.size = Vector3(.118,.19,.118)
	coast.batch(cap,coast.reflector("e86535"),tips,138)
	# Small broken clusters around the turn and across the water.
	var grove = []
	var rocks = []
	for i in 370:
		var angle = rng.randf_range(.44,TAU-.45)
		var spread = rng.randf_range(1.02,1.37)
		var xy = route.LAKE+Vector2(cos(angle),sin(angle))*route.RADII*spread
		var p = Vector3(xy.x,0.,xy.y)
		p.y = land.sample(p).height
		if p.y<=route.WATER or route.clearing(p): continue
		var size = rng.randf_range(.33,1.02)
		var basis = Basis(Vector3.UP,i*2.4).scaled(Vector3.ONE*size)
		if i%3==0: rocks.append(Transform3D(basis,p))
		else: grove.append(Transform3D(basis,p-Vector3.UP*.24))
	coast.stands.append(coast.batch(coast.firs[1],branches,grove,306))
	var art = preload("res://scripts/forest_floor.gd").new()
	art.rng.seed = 83
	var rock = art.boulder(false)
	art.free()
	coast.batch(rock,mat("838992"),rocks,204)
	var water = surface()
	water.set_color(Color.BLACK)
	water.set_uv(Vector2(0.,3.))
	var c = Vector3(route.LAKE.x,route.WATER,route.LAKE.y)
	var x = Vector3.RIGHT*55.
	var z = Vector3.BACK*68.
	quad(water,c-x-z,c+x-z,c+x+z,c-x+z)
	mesh_node(self,water.commit(),coast.surf)
