extends "res://scripts/coast.gd"

# A real stretch of road, loaded around the car. Worker threads read and
# build the pieces. The main thread hangs up a few each frame, nearest first.

const AHEAD = 1000.
# Keep a piece a little longer than it takes to ask for it, so turning
# around at the edge doesn't load and drop the same ones.
const KEEP = 1160.
const WORKERS = 4
# Time to spend hanging up finished pieces, in microseconds a frame.
const BUDGET = 1500
const CLOSE_TREES = 90.
const MIDDLE_TREES = 480.
const SHARED = ["car","aim","other","other_aim","high_beam","headlights","backing","lamp_power","hour","brightness","warmth","wetness"]
var land
var pack
var stems = ShaderMaterial.new()
var leaves = ShaderMaterial.new()
var water = ShaderMaterial.new()
# Ground materials by how many metres there are between samples.
var grounds = {}
var layers = {}
var squares = {}
var pieces = {}
var jobs = {}
var done = []
var gate = Mutex.new()
var loaded: Image
var loaded_map: ImageTexture
var corner: Vector2i
var needles = []
var plants = {}
# What the last few seconds of loading cost, for the checks.
var hung = 0
var slowest = 0
var waiting = 0
var jumps = 0

func build(track):
	mist_spots = range(300,int(track.length)-200,310)
	build_environment(track)
	land = road.terrain
	pack = road.pack
	env.volumetric_fog_length = 90.
	sight = 16000.
	ferry.free()
	ferry = null
	surf.shader = preload("res://shaders/highway.gdshader")
	surf.set_shader_parameter("level",land.level)
	stems.shader = preload("res://shaders/meadow.gdshader")
	leaves.shader = preload("res://shaders/woodland.gdshader")
	leaves.set_shader_parameter("wind",.034)
	for i in 3: firs.append(pine(i))
	firs.append(plain_fir(3))
	firs.append(plain_fir(1))
	for tint in ["132824","1b3830","172827"]:
		var coat = mat(tint)
		coat.vertex_color_use_as_albedo = true
		coat.roughness = 1.
		needles.append(coat)
	var art = preload("res://scripts/forest_floor.gd").new()
	art.rng.seed = 74
	plants = {"fern":art.sword_fern(),"stone":art.boulder(false)}
	art.free()
	build_grounds()
	build_hills()
	build_lake()
	closures()

func build_grounds():
	var counts = {}
	for tile in pack.head.tiles: counts[int(tile.res)] = counts.get(int(tile.res),0)+1
	for res in counts:
		# Only what fits around the car is ever loaded at once.
		var most = mini(counts[res],{1:72,4:130,16:330}[res])
		var size = int(land.cell/res)+3
		var ground = ShaderMaterial.new()
		ground.shader = preload("res://shaders/land.gdshader")
		ground.set_shader_parameter("grain",surf.get_shader_parameter("grain"))
		ground.set_shader_parameter("level",land.level)
		ground.set_shader_parameter("res",float(res))
		ground.set_shader_parameter("samples",float(size))
		var sheets = []
		for format in [Image.FORMAT_RF,Image.FORMAT_RG8]:
			var blank = Image.create(size,size,false,format)
			var stack: Array[Image] = []
			stack.resize(most)
			stack.fill(blank)
			var sheet = Texture2DArray.new()
			sheet.create_from_images(stack)
			sheets.append(sheet)
		ground.set_shader_parameter("heights",sheets[0])
		ground.set_shader_parameter("notes",sheets[1])
		grounds[res] = ground
		layers[res] = {"sheets":sheets,"free":range(most)}
	for step in [1,2,4,8,16,32]: squares[step] = square(step)

# A flat tile with a rim that hangs down over any gap to its neighbours.
func square(step):
	var n = land.cell/step
	var vertices = PackedVector3Array()
	var indices = PackedInt32Array()
	for j in n+1:
		for i in n+1: vertices.append(Vector3(i*step,0.,j*step))
	for j in n:
		for i in n:
			var a = j*(n+1)+i
			indices.append_array(PackedInt32Array([a,a+1,a+n+2,a,a+n+2,a+n+1]))
	var rim = []
	for i in n: rim.append(i)
	for j in n: rim.append(n+j*(n+1))
	for i in n: rim.append((n+1)*(n+1)-1-i)
	for j in n: rim.append((n-j)*(n+1))
	var first = vertices.size()
	for i in rim: vertices.append(vertices[i]-Vector3(0.,1.,0.))
	for i in rim.size():
		var k = (i+1)%rim.size()
		indices.append_array(PackedInt32Array([rim[i],first+i,rim[k],rim[k],first+i,first+k]))
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh

func build_hills():
	var sheet = land.sheet
	var w = int(sheet.w)
	var h = int(sheet.h)
	var res = float(sheet.res)
	corner = Vector2i(1<<20,1<<20)
	var far = -corner
	for at in land.at_cell:
		corner = corner.min(at)
		far = far.max(at)
	loaded = Image.create(far.x-corner.x+1,far.y-corner.y+1,false,Image.FORMAT_R8)
	loaded_map = ImageTexture.create_from_image(loaded)
	ridges.shader = preload("res://shaders/hills.gdshader")
	ridges.set_shader_parameter("level",land.level)
	ridges.set_shader_parameter("loaded",loaded_map)
	ridges.set_shader_parameter("loaded_grid",Vector4(corner.x*land.cell,corner.y*land.cell,loaded.get_width()*land.cell,loaded.get_height()*land.cell))
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	for j in h:
		for i in w:
			vertices.append(Vector3(sheet.x+i*res,land.hills[j*w+i],sheet.z+j*res))
			var dx = land.hills[j*w+mini(i+1,w-1)]-land.hills[j*w+maxi(i-1,0)]
			var dz = land.hills[mini(j+1,h-1)*w+i]-land.hills[maxi(j-1,0)*w+i]
			normals.append(Vector3(-dx,2.*res,-dz).normalized())
	# Strips, so most of the mountains behind you aren't drawn.
	for top in range(0,h-1,61):
		for left in range(0,w-1,64):
			var data = []
			data.resize(Mesh.ARRAY_MAX)
			var wide = mini(64,w-1-left)+1
			var deep = mini(61,h-1-top)+1
			var v = PackedVector3Array()
			var n = PackedVector3Array()
			var indices = PackedInt32Array()
			for j in deep:
				v.append_array(vertices.slice((top+j)*w+left,(top+j)*w+left+wide))
				n.append_array(normals.slice((top+j)*w+left,(top+j)*w+left+wide))
			for j in deep-1:
				for i in wide-1:
					var a = j*wide+i
					indices.append_array(PackedInt32Array([a,a+1,a+wide+1,a,a+wide+1,a+wide]))
			data[Mesh.ARRAY_VERTEX] = v
			data[Mesh.ARRAY_NORMAL] = n
			data[Mesh.ARRAY_INDEX] = indices
			var mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh_node(self,mesh,ridges)

func build_lake():
	var sheet = land.sheet
	var w = int(sheet.w)
	var res = float(sheet.res)
	var st = surface()
	# Join wet cells into rows. The ground covers the water past the shore.
	for j in int(sheet.h):
		var from = -1
		for i in w+1:
			var wet = i<w and land.wet[j*w+i]>0
			if wet and from<0: from = i
			if not wet and from>=0:
				var a = Vector3(sheet.x+(from-.5)*res,land.level,sheet.z+(j-.5)*res)
				var b = Vector3((i-from)*res,0.,0.)
				var c = Vector3(0.,0.,res)
				quad(st,a,a+b,a+b+c,a+c)
				from = -1
	water.shader = preload("res://shaders/lake.gdshader")
	water.set_shader_parameter("grain",surf.get_shader_parameter("grain"))
	var image = Image.create_from_data(w,int(sheet.h),false,Image.FORMAT_RF,land.hills.to_byte_array())
	water.set_shader_parameter("hills",ImageTexture.create_from_image(image))
	water.set_shader_parameter("hills_grid",Vector4(sheet.x-.5*res,sheet.z-.5*res,1./(w*res),1./(sheet.h*res)))
	mesh_node(self,st.commit(),water)

# A fir for the middle distance and beyond, twenty metres tall like the others.
func plain_fir(tiers):
	var st = surface()
	var sides = 6 if tiers>1 else 4
	if tiers>1:
		st.set_color(Color(2.9,.57,.32))
		for i in 3:
			var a = Vector3(.3,0.,0.).rotated(Vector3.UP,i*TAU/3)
			var b = a.rotated(Vector3.UP,TAU/3)
			quad(st,a,b,b*.6+Vector3.UP*6.,a*.6+Vector3.UP*6.)
	for tier in tiers:
		var bottom = lerpf(3.2,13.,float(tier)/tiers)
		var top = 20. if tier==tiers-1 else bottom+8.5
		var radius = (20.-bottom)*.19+.25
		for i in sides:
			var a = Vector3(radius,0.,0.).rotated(Vector3.UP,(i+.37*tier)*TAU/sides)
			var b = a.rotated(Vector3.UP,TAU/sides)
			# Lighter at the tips.
			st.set_color(Color(.72,.72,.72))
			st.add_vertex(Vector3.UP*top)
			st.set_color(Color(1.25,1.25,1.25))
			st.add_vertex(a*(1.+.2*sin(i*2.6+tier))+Vector3.UP*bottom)
			st.add_vertex(b*(1.+.2*sin((i+1)%sides*2.6+tier))+Vector3.UP*bottom)
	return finish_mesh(st)

func canopy(s):
	return land.canopy(s)

# Called after the mood changes.
func sync_trunks():
	for material in [ridges,water]:
		material.set_shader_parameter("fog_tint",Vector3(env.fog_light_color.srgb_to_linear().r,env.fog_light_color.srgb_to_linear().g,env.fog_light_color.srgb_to_linear().b)*env.fog_light_energy)
		material.set_shader_parameter("fog_density",env.fog_density)
	for what in ["hour","brightness","warmth"]: water.set_shader_parameter(what,surf.get_shader_parameter(what))

func share():
	for what in SHARED:
		var value = surf.get_shader_parameter(what)
		if value!=null:
			for ground in grounds.values(): ground.set_shader_parameter(what,value)

func away(tile,p):
	var half = land.cell*.5
	return Vector2(maxf(0.,absf(p.x-tile.x-half)-half),maxf(0.,absf(p.z-tile.z-half)-half)).length()

# Everything within reach that isn't here yet, nearest first.
func wanted(p):
	var list = []
	var s = road.station(p)
	for k in pack.head.sections.size():
		var gap = maxf(0.,absf(s-(k+.5)*land.span)-.5*land.span)
		if gap<AHEAD and not pieces.has(Vector2i(0,k)) and not jobs.has(Vector2i(0,k)): list.append([gap*.5,Vector2i(0,k)])
	for i in pack.head.tiles.size():
		var key = Vector2i(1,i)
		if pieces.has(key) or jobs.has(key): continue
		var gap = away(pack.head.tiles[i],p)
		if gap<AHEAD: list.append([gap,key])
	list.sort_custom(func(a,b): return a[0]<b[0])
	return list

func order(key):
	jobs[key] = WorkerThreadPool.add_task(make.bind(key),false,"Road piece")

func make(key):
	var piece = lay(key.y) if key.x==0 else raise(key.y)
	gate.lock()
	done.append([key,piece])
	gate.unlock()

# Load all of it before the first frame, or after a jump along the road.
func fill(p):
	var list = wanted(p)
	for item in list: order(item[1])
	for key in jobs.keys(): WorkerThreadPool.wait_for_task_completion(jobs[key])
	while not done.is_empty(): hang(done.pop_front())
	jobs.clear()
	loaded_map.update(loaded)
	dress(p)

var beat = 0
func follow(p):
	share()
	beat += 1
	# Look for work a few times a second.
	if beat%12==0 and jobs.size()<WORKERS*2:
		drop(p)
		var list = wanted(p)
		waiting = list.size()
		# Driven or thrown past what's loaded. Don't show a hole.
		if not list.is_empty() and list[0][0]<40.:
			jumps += 1
			fill(p)
			return
		for item in list.slice(0,WORKERS*3-jobs.size()): order(item[1])
	if beat%20==0: dress(p)
	var start = Time.get_ticks_usec()
	var changed = false
	while Time.get_ticks_usec()-start<BUDGET:
		gate.lock()
		var item = null if done.is_empty() else done.pop_front()
		gate.unlock()
		if item==null: break
		WorkerThreadPool.wait_for_task_completion(jobs[item[0]])
		jobs.erase(item[0])
		hang(item)
		changed = true
	if changed:
		loaded_map.update(loaded)
		slowest = maxi(slowest,Time.get_ticks_usec()-start)

func drop(p):
	var s = road.station(p)
	for key in pieces.keys():
		var gap = absf(s-(key.y+.5)*land.span)-.5*land.span if key.x==0 else away(pack.head.tiles[key.y],p)
		if gap<KEEP: continue
		var piece = pieces[key]
		for stand in piece.stands: stands.erase(stand)
		if key.x==0: land.strips.erase(key.y)
		else:
			var tile = pack.head.tiles[key.y]
			land.tiles.erase(key.y)
			layers[int(tile.res)].free.append(piece.layer)
			mark(tile,0.)
		piece.node.queue_free()
		pieces.erase(key)

func mark(tile,value):
	loaded.set_pixel(int(tile.x/land.cell)-corner.x,int(tile.z/land.cell)-corner.y,Color(value,0.,0.))

func _exit_tree():
	for key in jobs: WorkerThreadPool.wait_for_task_completion(jobs[key])
	jobs.clear()
	# The road and its ground hold on to each other.
	land.road = null

# From here to hang() runs on worker threads. Nothing there touches the scene
# or asks the road where something is, since that remembers the last answer.

func grow(rng_,place,size,lean=0.):
	var basis = Basis(Vector3.UP,rng_.randf()*TAU).scaled(size)
	if lean: basis = Basis(Vector3.RIGHT,lean)*basis
	return [basis.x.x,basis.y.x,basis.z.x,place.x,basis.x.y,basis.y.y,basis.z.y,place.y,basis.x.z,basis.y.z,basis.z.z,place.z]

func lay(k):
	var heights = pack.read(pack.head.sections[k]).to_float32_array()
	var across = land.ACROSS
	var rows = heights.size()/across
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var uv = PackedVector2Array()
	var uv2 = PackedVector2Array()
	var indices = PackedInt32Array()
	var start = k*land.span
	for j in rows:
		var s = start+j*land.STEP
		var middle = road.flat(s)
		var side = road.right(s)
		var shade = Vector2(road.read(s,road.SHADE),0.)
		var next = mini(j+1,rows-1)*across
		var prev = maxi(j-1,0)*across
		var long = (next-prev)/across*land.STEP
		for i in across:
			var t = i*land.STEP-land.REACH
			vertices.append(Vector3(middle.x+side.x*t,heights[j*across+i],middle.y+side.y*t))
			uv.append(Vector2(t,s))
			uv2.append(shade)
			var over = (heights[j*across+mini(i+1,across-1)]-heights[j*across+maxi(i-1,0)])
			var climb = (heights[next+i]-heights[prev+i])/long
			normals.append(Vector3(-side.x*over-side.y*climb,1.,-side.y*over+side.x*climb).normalized())
	for j in rows-1:
		for i in across-1:
			var a = j*across+i
			indices.append_array(PackedInt32Array([a,a+across,a+across+1,a,a+across+1,a+1]))
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = uv2
	data[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var luck = RandomNumberGenerator.new()
	luck.seed = 1976+k
	var spot = func(s,t):
		var middle = road.flat(s)
		var side = road.right(s)
		var j = clampi(roundi((s-start)/land.STEP),0,rows-1)
		var i = clampi(roundi((t+land.REACH)/land.STEP),0,across-1)
		return Vector3(middle.x+side.x*t,heights[j*across+i],middle.y+side.y*t)
	var ferns = PackedFloat32Array()
	var stones = PackedFloat32Array()
	for i in 520:
		var s = start+luck.randf()*land.span
		var hand = -1. if luck.randf()<.5 else 1.
		var p = spot.call(s,hand*luck.randf_range(5.1,7.9))
		if p.y<land.level+.5: continue
		if i<430: ferns.append_array(grow(luck,p-Vector3.UP*.04,Vector3.ONE*luck.randf_range(.5,1.3)))
		else: stones.append_array(grow(luck,p-Vector3.UP*.1,Vector3(.5,.36,.42)*luck.randf_range(.4,1.5)))
	var rail = rails(start,spot)
	return {"heights":heights,"mesh":mesh,"ferns":ferns,"stones":stones,"rail":rail[0],"posts":rail[1],"marks":rail[2]}

# Steel beam on wood posts, standing wherever the bank drops off.
func rails(start,spot):
	var beam = [PackedVector3Array(),PackedVector3Array()]
	var posts = PackedFloat32Array()
	var marks = PackedFloat32Array()
	# The beam's folds, out from the face and up.
	var folds = [Vector2(0.,.44),Vector2(-.075,.5),Vector2(-.075,.56),Vector2(0.,.61),Vector2(-.075,.66),Vector2(-.075,.72),Vector2(0.,.78)]
	for hand in [-1.,1.]:
		var what = road.RAIL_RIGHT if hand>0. else road.RAIL_LEFT
		var old = null
		for j in range(0,land.span+1,2):
			var s = float(start+j)
			if road.read(s,what)<.5:
				old = null
				continue
			var base = spot.call(s,hand*land.RAIL)
			var flat_side = road.right(s)
			var out = Vector3(flat_side.x,0.,flat_side.y)*hand
			# Turn the ends down into the ground.
			var rise = minf(road.read(s-4.,what),road.read(s+4.,what))
			var ring = []
			for fold in folds: ring.append(base+out*fold.x+Vector3.UP*(fold.y*lerpf(.25,1.,rise)))
			if old:
				for i in folds.size()-1:
					var face = (ring[i+1]-ring[i]).cross(old[i]-ring[i]).normalized()
					if face.dot(out)>0.: face = -face
					for p in [old[i],old[i+1],ring[i+1],old[i],ring[i+1],ring[i]]:
						beam[0].append(p)
						beam[1].append(face)
			old = ring
			if j<land.span:
				var turn = Basis(out.cross(Vector3.UP),Vector3.UP,out)
				var at = base+out*.11+Vector3.UP*.28
				posts.append_array([turn.x.x,0.,turn.z.x,at.x,0.,1.,0.,at.y,turn.x.z,0.,turn.z.z,at.z])
				if j%16==0:
					at = base-out*.082+Vector3.UP*.61
					marks.append_array([turn.x.x,0.,turn.z.x,at.x,0.,1.,0.,at.y,turn.x.z,0.,turn.z.z,at.z])
	return [beam,posts,marks]

func raise(i):
	var tile = pack.head.tiles[i]
	var raw = pack.read(tile.data)
	var size = int(land.cell/tile.res)+3
	var area = size*size
	var heights = raw.slice(0,area*4)
	var notes = raw.slice(area*4,area*6)
	var trees = raw.slice(area*6).to_float32_array()
	var luck = RandomNumberGenerator.new()
	luck.seed = i+7
	var near = int(tile.res)==1
	var groves = [PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for k in range(0,trees.size(),4):
		var tall = trees[k+3]
		var wide = pow(tall/20.,.72)*luck.randf_range(.82,1.2)
		# Slim poles in the thick of it, and a slight lean to the lot.
		groves[(k/4)%3 if near else 0].append_array(grow(luck,Vector3(tile.x+trees[k],trees[k+1]-.3,tile.z+trees[k+2]),Vector3(wide,tall/20.,wide)))
	var ferns = PackedFloat32Array()
	var floats = heights.to_float32_array()
	if near:
		for k in 900:
			var x = luck.randf()*land.cell
			var z = luck.randf()*land.cell
			var at = int(z+1.5)*size+int(x+1.5)
			var apart = notes[at*2]
			var h = floats[at]
			if apart<62 or apart>230 or h<land.level+.6: continue
			if absf(floats[at+1]-floats[at-1])>2.6 or absf(floats[at+size]-floats[at-size])>2.6: continue
			ferns.append_array(grow(luck,Vector3(tile.x+x,h-.05,tile.z+z),Vector3.ONE*luck.randf_range(.6,1.6)))
	return {"heights":floats,"images":[Image.create_from_data(size,size,false,Image.FORMAT_RF,heights),Image.create_from_data(size,size,false,Image.FORMAT_RG8,notes)],"groves":groves,"ferns":ferns}

func plant(parent,mesh,material,buffer,end_distance):
	if buffer.is_empty(): return null
	var mm = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = buffer.size()/12
	mm.buffer = buffer
	var node = MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = material
	node.visibility_range_end = end_distance
	parent.add_child(node)
	return mm

func hang(item):
	var key = item[0]
	var piece = item[1]
	var node = Node3D.new()
	hung += 1
	var kept = {"node":node,"stands":[]}
	if key.x==0:
		land.strips[key.y] = piece.heights
		mesh_node(node,piece.mesh,surf)
		plant(node,plants.fern,leaves,piece.ferns,95.)
		plant(node,plants.stone,leaves,piece.stones,120.)
		if not piece.rail[0].is_empty():
			var data = []
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX] = piece.rail[0]
			data[Mesh.ARRAY_NORMAL] = piece.rail[1]
			var mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh_node(node,mesh,mat("878d8f")).visibility_range_end = 620.
			plant(node,post,mat("43382c"),piece.posts,260.)
			plant(node,stud,reflector("ffc247"),piece.marks,320.)
	else:
		var tile = pack.head.tiles[key.y]
		var res = int(tile.res)
		land.tiles[key.y] = piece.heights
		var layer = layers[res].free.pop_back()
		for i in 2: layers[res].sheets[i].update_layer(piece.images[i],layer)
		var ground = MeshInstance3D.new()
		ground.mesh = squares[res]
		ground.material_override = grounds[res]
		ground.position = Vector3(tile.x,0.,tile.z)
		ground.custom_aabb = AABB(Vector3(0.,tile.low-14.,0.),Vector3(land.cell,tile.high-tile.low+16.,land.cell))
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ground)
		ground.set_instance_shader_parameter("layer",layer)
		kept.layer = layer
		kept.ground = ground
		kept.trees = []
		for i in 3:
			var stand = plant(node,firs[3],needles[i],piece.groves[i],0.)
			if not stand: continue
			stand.visible_instance_count = roundi(stand.instance_count*forest)
			stands.append(stand)
			kept.stands.append(stand)
			kept.trees.append([stand,firs[i]])
		plant(node,plants.fern,leaves,piece.ferns,80.)
		mark(tile,1.)
		simplify(kept,tile,away(tile,focus))
	pieces[key] = kept
	add_child(node)

var post = box_mesh(Vector3(.17,.92,.2))
var stud = box_mesh(Vector3(.1,.07,.012))
func box_mesh(size):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

# Coarser ground and simpler trees with distance.
var focus = Vector3.ZERO
func simplify(piece,tile,gap):
	var res = int(tile.res)
	var step = res
	if res==1: step = 1 if gap<70. else (2 if gap<190. else (4 if gap<420. else 8))
	elif res==4 and gap>520.: step = 8
	if piece.ground.mesh!=squares[step]: piece.ground.mesh = squares[step]
	for stand in piece.trees:
		var shape = stand[1] if gap<CLOSE_TREES and res==1 else (firs[3] if gap<MIDDLE_TREES else firs[4])
		if stand[0].mesh!=shape: stand[0].mesh = shape

func dress(p):
	focus = p
	for key in pieces:
		if key.x==1: simplify(pieces[key],pack.head.tiles[key.y],away(pack.head.tiles[key.y],p))

# Both ends of what's built so far. Barricades across the lanes, with lamps.
func closures():
	for end in [land.START_PAVING-7.,land.END_PAVING+7.]:
		var hold = Node3D.new()
		hold.transform = Transform3D(road.frame(end),road.center(end))
		add_child(hold)
		for x in [-2.05,2.05]:
			for side in [-1.45,1.45]:
				box(hold,Vector3(x+side,.78,0.),Vector3(.07,1.5,.07),"c9c4b6")
				box(hold,Vector3(x+side,.05,0.),Vector3(.09,.08,1.1),"c9c4b6")
			for row in 3:
				for i in 8:
					box(hold,Vector3(x-1.32+i*.377,.55+row*.42,.045),Vector3(.377,.2,.03),"d8d4c8" if i%2 else "c2501c")
			for side in [-1.35,1.35]: box(hold,Vector3(x+side,1.62,0.),Vector3(.16,.16,.1),"ffa12e",3.6)
		box(hold,Vector3(0.,1.75,.02),Vector3(1.5,.62,.03),"d9d6cc")
		var words = Label3D.new()
		words.text = "ROAD\nCLOSED"
		words.pixel_size = .0048
		words.font_size = 52
		words.modulate = Color("141210")
		words.outline_size = 0
		words.shaded = true
		hold.add_child(words)
		words.position = Vector3(0.,1.75,.04)
		var back = words.duplicate()
		hold.add_child(back)
		back.position.z = -.01
		back.rotation.y = PI
