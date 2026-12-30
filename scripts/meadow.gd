extends "res://scripts/coast.gd"

var stems = ShaderMaterial.new()
var density = -1
var trunks = StaticBody3D.new()
var bark = CylinderShape3D.new()

func build(track):
	build_environment(track)
	surf.set_shader_parameter("meadow",true)
	stems.shader = preload("res://shaders/meadow.gdshader")
	add_child(trunks)
	bark.radius = .28
	bark.height = 4.
	for i in 3: firs.append(pine(i))
	var tuft = blades()
	var land = road.terrain
	land.tracks.bind(surf)
	land.tracks.bind(stems)
	for j in range(0,land.ROWS-1,land.CHUNK_ROWS):
		for panel in land.PANELS.size()-1: mesh_node(self,land.mesh(j,panel),surf)
		var start = land.SOUTH+j*land.STEP
		grove(start)
		field(start,tuft)
	fork_woods(tuft)
	var details = preload("res://scripts/backroads.gd").new()
	add_child(details)
	details.build(self,tuft)
	var alpine = preload("res://scripts/alpine.gd").new()
	add_child(alpine)
	alpine.build(self)
	build_water()
	horizon()
	add_child(ferry)
	ferry.build(surf)
	# Sparse reflectors leave a way back without fencing off the meadow.
	var stud = BoxMesh.new()
	stud.size = Vector3(.097,.035,.11)
	var marks = []
	for s in range(-80,480,10):
		marks.append(Transform3D(road.frame(s),road.point(s,0,.017)))
	batch(stud,reflector("ffc247"),marks,135)

func canopy(s):
	return road.terrain.canopy(s)

func grove(start):
	var trees = [[],[],[]]
	for i in 174:
		var s = start+woods.randf()*50.
		var x = woods.randf_range(-148.,107.)
		var point = Vector3(x,0,-s)
		var t = road.offset(point)
		# A crescent of open ground tucked into the first bend. Leave
		# space along the top of the bank for a clear view of the water.
		if absf(t)<7.5 and s>-126 and s<524: continue
		var clearing = sin(.074*s)*6.+sin(.29*s)*2.
		if s>42.+clearing and s<315.+clearing and t>0.:
			if s>80. and s<238. or x<80.+clearing: continue
		if t<0. and t>-31.+clearing and s>112 and s<250: continue
		if x>90 and s>-98 and s<480: continue
		point.y = road.height(point)-.24
		var size = woods.randf_range(.67,1.5)
		var basis = Basis(Vector3.UP,woods.randf()*TAU).scaled(Vector3(size,size*woods.randf_range(.86,1.31),size))
		if t<0 and (road.terrain.cleared(point) or opening(point) or road.terrain.sample(point).grass<.99): continue
		trees[i%3].append(Transform3D(basis,point))
	for i in 3:
		var needles = mat(["132824","1b3830","172827"][i])
		needles.vertex_color_use_as_albedo = true
		needles.roughness = 1.
		stands.append(batch(firs[i],needles,trees[i],500))

# Match physical trunks to the visible count when the Forest slider changes.
func sync_trunks():
	var count = 0
	for stand in stands: count += stand.visible_instance_count
	if density==count: return
	density = count
	for child in trunks.get_children(): child.free()
	for stand in stands:
		for i in stand.visible_instance_count:
			var shape = CollisionShape3D.new()
			shape.shape = bark
			shape.position = stand.get_instance_transform(i).origin+Vector3.UP*2.
			trunks.add_child(shape)

func blades():
	var st = surface()
	for j in 12:
		var side = Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
		var root = side*rng.randf_range(.025,.39)
		var width = side.cross(Vector3.UP)*rng.randf_range(.013,.03)
		var tip = root+side*.09+Vector3.UP*rng.randf_range(.095,.32)
		var color = Color(.098,.166,.056).lerp(Color(.37,.308,.112),rng.randf())
		st.set_color(color.darkened(.52))
		st.set_uv(Vector2.ZERO)
		st.add_vertex(root-width)
		st.add_vertex(root+width)
		st.set_color(color)
		st.set_uv(Vector2.UP)
		st.add_vertex(tip)
		if j==1 or j==7:
			# A pair of pale oat heads above the shorter leaves.
			st.set_color(Color(.52,.384,.174))
			st.add_vertex(tip-width*.35)
			st.add_vertex(tip+width*.35)
			st.add_vertex(tip+Vector3.UP*.075+side*.032)
	return finish_mesh(st)

func field(start,tuft):
	# Small independent patches let distant grass drop out of the draw list.
	for column in range(-3,3):
		var items = []
		var count = 5700 if start>=0 and start<300 and column>=-1 else 1100
		for i in count:
			var p = Vector3((column+rng.randf())*42.,0.,-start-rng.randf()*50.)
			var soil = road.terrain.sample(p)
			if soil.grass<.48 or soil.height<3.: continue
			p.y = soil.height-.027
			var height = (.74+.24*sin(p.x*.23+p.z*.33)+.16*cos(p.z*.68))*rng.randf_range(.58,1.42)
			var basis = Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(1.,height,1.))
			items.append(Transform3D(basis,p))
		batch(tuft,stems,items,115)

# A wedge looking east across the meadow from the high bend.
func opening(p):
	return p.x>-112. and absf(-p.z-175.-.12*(p.x+92.))<14.+.22*(p.x+112.)

func fork_woods(tuft):
	var fork = road.terrain.fork
	var floor_art = preload("res://scripts/forest_floor.gd").new()
	floor_art.rng.seed = 74
	var fern = floor_art.sword_fern()
	var rock = floor_art.boulder(false)
	floor_art.free()
	var leaves = ShaderMaterial.new()
	leaves.shader = preload("res://shaders/woodland.gdshader")
	leaves.set_shader_parameter("wind",.034)
	var chip = SphereMesh.new()
	chip.radial_segments = 5
	chip.rings = 2
	var inland = RandomNumberGenerator.new()
	inland.seed = 1984
	# Scattered taller trees back the denser stands along the road.
	for row in range(-200,600,100):
		var trees = []
		for i in 272:
			var p = Vector3(inland.randf_range(-369.,-148.),0.,-row-inland.randf()*100.)
			if road.terrain.cleared(p) or opening(p) or road.terrain.sample(p).grass<.99: continue
			p.y = road.height(p)-.32
			var scale_factor = inland.randf_range(.77,1.58)
			trees.append(Transform3D(Basis(Vector3.UP,inland.randf()*TAU).scaled(Vector3.ONE*scale_factor),p))
		stands.append(batch(firs[0],mat("162f29"),trees,365))
	for start in range(0,ceili(fork.length),60):
		var trees = [[],[],[]]
		var ferns = []
		var stones = []
		var chips = []
		var tufts = []
		for i in 860:
			var d = inland.randf_range(start,minf(start+60.,fork.length))
			var side = -1. if inland.randf()<.5 else 1.
			var edge = fork.half_width(d,side)
			var offset = edge+inland.randf_range(.32,4.8)
			if i<107: offset = edge+inland.randf_range(1.35,23.)
			elif i<432: offset = edge*inland.randf_range(.51,1.15)
			var p = fork.point(d,side*offset)
			if road.offset(p)>-4.1 or road.terrain.cleared(p): continue
			p.y = road.height(p)
			var basis = Basis(Vector3.UP,inland.randf()*TAU)
			var size = inland.randf_range(.58,1.35)
			if i<107:
				var fill = inland.randf()
				if road.terrain.cleared(p) or opening(p) or road.offset(p)>-8. or (d>47. and fill>.16+fork.shade(d)): continue
				if road.terrain.sample(p).grass<.99: continue
				var arch = i%5==0 and offset<7.
				var shape = Vector3(1.87,1.43,1.87) if arch else Vector3.ONE*size
				if arch: basis = basis.rotated(-fork.frame(d).z,-side*.18)
				trees[2 if arch or offset<5. else i%3].append(Transform3D(basis.scaled_local(shape),p-Vector3.UP*.32))
			elif i<432:
				chips.append(Transform3D(basis.scaled(Vector3(.085,.026,.053)*size),p))
			elif i<478:
				stones.append(Transform3D(basis.scaled(Vector3(.57,.39,.46)*size),p-Vector3.UP*.105))
			elif i<618:
				ferns.append(Transform3D(basis.scaled(Vector3.ONE*size),p-Vector3.UP*.047))
			else:
				tufts.append(Transform3D(basis.scaled(Vector3.ONE*size),p-Vector3.UP*.03))
		for i in 3:
			stands.append(batch(firs[i],mat(["162f29","203a2d","132725"][i]),trees[i],295))
		batch(chip,mat("8f806e"),chips,48)
		batch(rock,leaves,stones,99)
		batch(fern,leaves,ferns,86)
		batch(tuft,stems,tufts,88)
