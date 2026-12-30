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
	for j in range(0,land.ROWS-1,land.CHUNK_ROWS):
		mesh_node(self,land.mesh(j),surf)
		var start = land.SOUTH+j*land.STEP
		grove(start)
		field(start,tuft)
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
