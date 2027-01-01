extends "res://scripts/coast.gd"

# A real road, loaded around the car. Worker threads read and build the
# pieces. The main thread hangs up a few each frame, nearest first. Every
# piece is built around a spot of its own, so the whole lot can slide when
# the scene's zero moves.

const AHEAD = 1000.
# Keep a piece a little longer than it takes to ask for it, so turning
# around at the edge doesn't load and drop the same ones.
const KEEP = 1160.
const WORKERS = 4
# Time to spend hanging up finished pieces, in microseconds a frame.
const BUDGET = 1500
const CLOSE_TREES = 90.
const MIDDLE_TREES = 480.
# The far hills come in squares of this many samples, out to this far.
const BLOCK = 64
const FAR = 14000.
# Kinds of piece: a length of road, a square of ground, a square of hills.
enum {STRIP,TILE,HILL}
const SHARED = ["car","aim","other","other_aim","high_beam","headlights","backing","lamp_power","hour","brightness","warmth","wetness","rain","soak"]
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
# Things that stay up for good, with where they stand.
var fixtures = []
# What to put up beside the road in each strip.
var signs = {}
# Height the haze lies at. It follows the land.
var lowland = INF
var needles = []
var plants = {}
# What the last few seconds of loading cost, for the checks.
var hung = 0
var slowest = 0
var waiting = 0
var jumps = 0

func build(track):
	mist_spots = []
	build_environment(track)
	land = road.terrain
	pack = road.pack
	env.volumetric_fog_length = 90.
	sight = 16000.
	ferry.free()
	ferry = null
	surf.shader = preload("res://shaders/highway.gdshader")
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
	plants = {"fern":art.sword_fern(),"stone":art.boulder(false),"tuft":tuft(art)}
	art.free()
	build_grounds()
	build_hills()
	plan_signs()
	closures()

# A clump of field grass.
func tuft(art):
	var st = surface()
	for i in 9:
		var d = Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var across = d.cross(Vector3.UP)*.011
		var root = d*.05*(i%3)
		var tall = art.rng.randf_range(.28,.62)
		var tip = root+d*tall*art.rng.randf_range(.2,.6)+Vector3.UP*tall
		var green = Color(.06,.1,.03).lerp(Color(.24,.23,.08),art.rng.randf())
		art.vertex(st,root-across,green*.6)
		art.vertex(st,tip,green*1.3,1.)
		art.vertex(st,root+across,green*.6)
	return finish_mesh(st)

func build_grounds():
	for res in [1,4,16]:
		# Only what fits around the car is ever loaded at once.
		var most = int(pack.head.most[str(res)])+4
		var size = int(land.cell/res)+3
		var ground = ShaderMaterial.new()
		ground.shader = preload("res://shaders/land.gdshader")
		ground.set_shader_parameter("grain",surf.get_shader_parameter("grain"))
		ground.set_shader_parameter("res",float(res))
		ground.set_shader_parameter("samples",float(size))
		var sheets = []
		for format in [Image.FORMAT_RF,Image.FORMAT_RGBA8]:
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
	corner = Vector2i(1<<20,1<<20)
	var far = -corner
	for at in land.at_cell:
		corner = corner.min(at)
		far = far.max(at)
	loaded = Image.create(far.x-corner.x+1,far.y-corner.y+1,false,Image.FORMAT_R8)
	loaded_map = ImageTexture.create_from_image(loaded)
	ridges.shader = preload("res://shaders/hills.gdshader")
	ridges.set_shader_parameter("loaded",loaded_map)
	ridges.set_shader_parameter("woods",ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_R8,pack.whole(sheet.trees))))
	water.shader = preload("res://shaders/lake.gdshader")
	water.set_shader_parameter("grain",surf.get_shader_parameter("grain"))
	water.set_shader_parameter("hills",ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RF,land.hills.to_byte_array())))
	line_up()

# Tell the shaders that look things up on a map where the map is now.
func line_up():
	var sheet = land.sheet
	var res = float(sheet.res)
	var grid = Vector4(sheet.x-road.east-.5*res,sheet.z-road.south-.5*res,1./(sheet.w*res),1./(sheet.h*res))
	for material in [ridges,water]: material.set_shader_parameter("hills_grid",grid)
	ridges.set_shader_parameter("loaded_grid",Vector4(corner.x*land.cell-road.east,corner.y*land.cell-road.south,loaded.get_width()*land.cell,loaded.get_height()*land.cell))

# The scene's zero has moved. Slide everything back under the car.
func rebase():
	for piece in pieces.values(): piece.node.position = Vector3(piece.east-road.east,0.,piece.south-road.south)
	for thing in fixtures: thing[0].position = Vector3(thing[1]-road.east,thing[0].position.y,thing[2]-road.south)
	line_up()

func blocks_wide(): return ceili((land.sheet.w-1.)/BLOCK)
func blocks_deep(): return ceili((land.sheet.h-1.)/BLOCK)

# One square of the far hills, and the water in it. Runs on a worker.
func far_land(b):
	var sheet = land.sheet
	var w = int(sheet.w)
	var h = int(sheet.h)
	var res = float(sheet.res)
	var left = b%blocks_wide()*BLOCK
	var top = b/blocks_wide()*BLOCK
	var wide = mini(BLOCK,w-1-left)+1
	var deep = mini(BLOCK,h-1-top)+1
	var v = PackedVector3Array()
	var n = PackedVector3Array()
	var indices = PackedInt32Array()
	for j in deep:
		var row = (top+j)*w+left
		var north = -w if top+j>0 else 0
		var south = w if top+j<h-1 else 0
		for i in wide:
			var k = row+i
			v.append(Vector3(i*res,land.hills[k],j*res))
			var dx = land.hills[k+(1 if left+i<w-1 else 0)]-land.hills[k-(1 if left+i>0 else 0)]
			n.append(Vector3(-dx,2.*res,-(land.hills[k+south]-land.hills[k+north])).normalized())
	for j in deep-1:
		for i in wide-1:
			var a = j*wide+i
			indices.append_array(PackedInt32Array([a,a+1,a+wide+1,a,a+wide+1,a+wide]))
	# Water, joined into rows where it lies flat. The ground covers what runs
	# past the shore.
	var pond = PackedVector3Array()
	for j in deep-1:
		var i = 0
		while i<wide-1:
			var here = land.levels[(top+j)*w+left+i]
			if here< -900.:
				i += 1
				continue
			var from = i
			while i<wide-1 and land.levels[(top+j)*w+left+i]==here: i += 1
			var corners = []
			for spot in [[from,j],[i,j],[i,j+1],[from,j+1]]:
				corners.append(Vector3((spot[0]-.5)*res,surface_at(left+spot[0],top+spot[1],w,h,here),(spot[1]-.5)*res))
			for k in [0,1,2,0,2,3]: pond.append(corners[k])
	return {"vertices":v,"normals":n,"indices":indices,"water":pond,"east":sheet.x+left*res,"south":sheet.z+top*res}

# Height of the water where four squares meet, so a river slopes smoothly.
func surface_at(i,j,w,h,here):
	var total = 0.
	var count = 0
	for y in [j-1,j]:
		for x in [i-1,i]:
			if x<0 or y<0 or x>=w or y>=h: continue
			var level = land.levels[y*w+x]
			# Not the pond up the hill.
			if level> -900. and absf(level-here)<4.:
				total += level
				count += 1
	return total/count if count else here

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

# Called after the mood or the weather changes.
func air_changed():
	for material in [ridges,water]:
		material.set_shader_parameter("fog_tint",Vector3(env.fog_light_color.srgb_to_linear().r,env.fog_light_color.srgb_to_linear().g,env.fog_light_color.srgb_to_linear().b)*env.fog_light_energy)
		material.set_shader_parameter("fog_density",env.fog_density)
	for what in ["hour","brightness","warmth","overcast"]: water.set_shader_parameter(what,surf.get_shader_parameter(what))
	# The free camera stops the clock, and the sky can still change.
	share()

func share():
	for what in SHARED:
		var value = surf.get_shader_parameter(what)
		if value!=null:
			for ground in grounds.values(): ground.set_shader_parameter(what,value)

# Metres from a place to the nearest edge of a square.
func outside(x,z,size,p):
	var half = size*.5
	return Vector2(maxf(0.,absf(p.x+road.east-x-half)-half),maxf(0.,absf(p.z+road.south-z-half)-half)).length()

func away(i,p): return outside(land.tiles_table[i*land.TILE],land.tiles_table[i*land.TILE+land.Z],land.cell,p)

func far_away(b,p):
	var size = BLOCK*land.sheet.res
	return outside(land.sheet.x+b%blocks_wide()*size,land.sheet.z+b/blocks_wide()*size,size,p)

# Everything within reach that isn't here yet, nearest first.
func wanted(p):
	var list = []
	var s = road.station(p)
	for k in range(maxi(0,floori((s-AHEAD)/land.span)),mini(land.strips_table.size()/land.STRIP,ceili((s+AHEAD)/land.span))):
		var key = Vector2i(STRIP,k)
		if not pieces.has(key) and not jobs.has(key): list.append([maxf(0.,absf(s-(k+.5)*land.span)-.5*land.span)*.5,key])
	var middle = Vector2i(floori((p.x+road.east)/land.cell),floori((p.z+road.south)/land.cell))
	var reach = ceili(AHEAD/land.cell)
	for z in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var i = land.at_cell.get(middle+Vector2i(x,z),-1)
			if i<0: continue
			var key = Vector2i(TILE,i)
			if pieces.has(key) or jobs.has(key): continue
			var gap = away(i,p)
			if gap<AHEAD: list.append([gap,key])
	for b in blocks_wide()*blocks_deep():
		var key = Vector2i(HILL,b)
		if pieces.has(key) or jobs.has(key): continue
		var gap = far_away(b,p)
		if gap<FAR: list.append([100.+gap*.06,key])
	list.sort_custom(func(a,b): return a[0]<b[0])
	return list

func order(key):
	jobs[key] = WorkerThreadPool.add_task(make.bind(key),false,"Road piece")

func make(key):
	var piece = lay(key.y) if key.x==STRIP else (raise(key.y) if key.x==TILE else far_land(key.y))
	gate.lock()
	done.append([key,piece])
	gate.unlock()

# Load all of it before the first frame, or after a jump along the road.
func fill(p):
	finish_jobs()
	drop(p)
	var list = wanted(p)
	for item in list: order(item[1])
	finish_jobs()
	loaded_map.update(loaded)
	dress(p)

func finish_jobs():
	for key in jobs: WorkerThreadPool.wait_for_task_completion(jobs[key])
	while not done.is_empty(): hang(done.pop_front())
	jobs.clear()

var beat = 0
func follow(p):
	share()
	# The haze lies in the low ground, a little under the road.
	var floor_ = p.y-16.
	lowland = floor_ if absf(lowland-floor_)>400. else lerpf(lowland,floor_,.002)
	ridges.set_shader_parameter("level",lowland)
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
		var gap = 0.
		match key.x:
			STRIP: gap = absf(s-(key.y+.5)*land.span)-.5*land.span
			TILE: gap = away(key.y,p)
			HILL: gap = far_away(key.y,p)-FAR-400.+KEEP
		if gap<KEEP: continue
		var piece = pieces[key]
		for stand in piece.stands: stands.erase(stand)
		if key.x==STRIP: land.strips.erase(key.y)
		elif key.x==TILE:
			land.tiles.erase(key.y)
			layers[land.tiles_table[key.y*land.TILE+land.RES]].free.append(piece.layer)
			mark(key.y,0.)
		piece.node.queue_free()
		pieces.erase(key)

func mark(i,value):
	loaded.set_pixel(land.tiles_table[i*land.TILE]/land.cell-corner.x,land.tiles_table[i*land.TILE+land.Z]/land.cell-corner.y,Color(value,0.,0.))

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
	var got = land.unpack(k)
	var heights = got[0]
	var across = got[1]
	var paths = got[2]
	var under = got[3]
	var rows = heights.size()/across
	var start = k*land.span
	var origin = road.at(start,0.,0.).floor()
	var vertices = PackedVector3Array()
	var normals = PackedVector3Array()
	var uv = PackedVector2Array()
	var uv2 = PackedVector2Array()
	var shape = PackedFloat32Array()
	var indices = PackedInt32Array()
	# The shader repeats every thousand metres too.
	var lap = floorf(start/1000.)*1000.
	for j in rows:
		var s = start+j*land.STEP
		var middle = road.at(s,origin.x,origin.y)
		var side = road.right(s)
		var verge = Vector2(road.read(s,road.SHADE),road.read(s,road.FIELD))
		var wide = road.read(s,road.EXTRA)
		var half = road.read(s,road.MEDIAN)
		var deck = road.read(s,road.BRIDGE)>.5
		var next = mini(j+1,rows-1)*across
		var prev = maxi(j-1,0)*across
		var long = (next-prev)/across*land.STEP
		for i in across:
			var t = (i-(across-1)*.5)*land.STEP
			var out = absf(t)-wide
			var y = heights[j*across+i]
			var drop_ = 0.
			if deck and out>4.9:
				# The edge of a bridge. Down its side, then back underneath.
				var hand = signf(t)
				var fold = clampf((out-4.9)/land.STEP,0.,6.)
				t = hand*(wide+4.9)*(1. if fold<=1.01 else maxf(0.,1.-(fold-1.)*.25))
				y = heights[j*across+clampi(roundi(t/land.STEP+(across-1)*.5),0,across-1)]-(.0 if fold<.01 else (1.15 if fold<=1.01 else 1.3))
				drop_ = 1.
			elif out>land.REACH:
				# Past the end of the strip where the road is narrower.
				t = signf(t)*(wide+land.REACH)
				y = heights[j*across+clampi(roundi(t/land.STEP+(across-1)*.5),0,across-1)]
			vertices.append(Vector3(middle.x+side.x*t,y,middle.y+side.y*t))
			uv.append(Vector2(t,s-lap))
			uv2.append(verge)
			shape.append_array([half,(wide-half)/road.LANE_WIDTH,drop_ if deck else 0.,paths[j*across+i]/255.])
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
	data[Mesh.ARRAY_CUSTOM0] = shape
	data[Mesh.ARRAY_INDEX] = indices
	var mesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var luck = RandomNumberGenerator.new()
	luck.seed = 1976+k
	var column = func(s,t):
		var j = clampi(roundi((s-start)/land.STEP),0,rows-1)
		return j*across+clampi(roundi(t/land.STEP+(across-1)*.5),0,across-1)
	var spot = func(s,t):
		var middle = road.at(s,origin.x,origin.y)
		var side = road.right(s)
		return Vector3(middle.x+side.x*t,heights[column.call(s,t)],middle.y+side.y*t)
	var ferns = PackedFloat32Array()
	var stones = PackedFloat32Array()
	var tufts = PackedFloat32Array()
	for i in 620:
		var s = start+luck.randf()*land.span
		var hand = -1. if luck.randf()<.5 else 1.
		var t = hand*(road.read(s,road.EXTRA)+luck.randf_range(5.1,7.9))
		var size = luck.randf()
		if road.read(s,road.BRIDGE)>.1 or paths[column.call(s,t)]>40: continue
		var p = spot.call(s,t)
		if wet_near(p,origin): continue
		var grassy = luck.randf()<road.read(s,road.FIELD)
		if i>=540: stones.append_array(grow(luck,p-Vector3.UP*.1,Vector3(.5,.36,.42)*lerpf(.4,1.5,size)))
		elif grassy: tufts.append_array(grow(luck,p-Vector3.UP*.03,Vector3.ONE*lerpf(.6,1.5,size)))
		elif i<430: ferns.append_array(grow(luck,p-Vector3.UP*.04,Vector3.ONE*lerpf(.5,1.3,size)))
	var rail = rails(start,spot)
	return {"data":got,"mesh":mesh,"ferns":ferns,"stones":stones,"tufts":tufts,"rail":rail[0],"posts":rail[1],"marks":rail[2],"piers":piers(start,origin,under),"east":origin.x,"south":origin.y}

func wet_near(p,origin):
	var sheet = land.sheet
	var i = roundi((p.x+origin.x-sheet.x)/sheet.res)
	var j = roundi((p.z+origin.y-sheet.z)/sheet.res)
	return p.y<land.levels[j*int(sheet.w)+i]+.5

# What holds up a bridge, wherever it's well off the ground.
func piers(start,origin,under):
	var out = PackedFloat32Array()
	for i in under.size():
		var s = float(start+i*16)
		if i%2 or road.read(s,road.BRIDGE)<.5: continue
		var top = road.read(s,road.HEIGHT)-1.2
		var tall = top-under[i]+1.5
		if tall<4.: continue
		var middle = road.at(s,origin.x,origin.y)
		var side = road.right(s)
		for hand in [-1.,1.]:
			var p = Vector2(middle.x,middle.y)+side*hand*(road.read(s,road.EXTRA)*.7+2.4)
			out.append_array([side.x,0.,-side.y,p.x,0.,tall,0.,top-tall*.5,side.y,0.,side.x,p.y])
	return out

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
			var base = spot.call(s,hand*(land.RAIL+road.read(s,road.EXTRA)))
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
	var a = i*land.TILE
	var res = land.tiles_table[a+land.RES]
	var raw = pack.piece(land.tiles_table,a+land.PLACE)
	var size = land.cell/res+3
	var area = size*size
	var heights = raw.slice(0,area*4)
	var notes = raw.slice(area*4,area*8)
	var floats = heights.to_float32_array()
	var shore = land.tiles_table[a+land.SHORE]*.01
	var luck = RandomNumberGenerator.new()
	luck.seed = i+7
	var near = res==1
	var groves = [PackedFloat32Array(),PackedFloat32Array(),PackedFloat32Array()]
	for k in range(0,land.tiles_table[a+land.TREES]):
		var b = area*8+k*3
		var x = raw[b]+luck.randf()
		var z = raw[b+1]+luck.randf()
		var tall = raw[b+2]*.25
		var wide = pow(tall/20.,.72)*luck.randf_range(.82,1.2)
		var h = floats[int(z/res+1.)*size+int(x/res+1.)] if near else land.bilinear(floats,size,res,x+res,z+res).x
		# Slim poles in the thick of it, and a slight lean to the lot.
		groves[k%3 if near else 0].append_array(grow(luck,Vector3(x,h-.3,z),Vector3(wide,tall/20.,wide)))
	var ferns = PackedFloat32Array()
	var tufts = PackedFloat32Array()
	if near:
		for k in 1000:
			var x = luck.randf()*land.cell
			var z = luck.randf()*land.cell
			var at = int(z+1.5)*size+int(x+1.5)
			var apart = notes[at*4]
			var h = floats[at]
			if apart<62 or apart>230 or h<shore+.6 or notes[at*4+3]>30: continue
			if absf(floats[at+1]-floats[at-1])>1.5 or absf(floats[at+size]-floats[at-size])>1.5: continue
			var open = luck.randf()*255.<notes[at*4+2]
			(tufts if open else ferns).append_array(grow(luck,Vector3(x,h-.05,z),Vector3.ONE*luck.randf_range(.6,1.6)))
	return {"heights":floats,"images":[Image.create_from_data(size,size,false,Image.FORMAT_RF,heights),Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,notes)],"groves":groves,"ferns":ferns,"tufts":tufts,"east":land.tiles_table[a],"south":land.tiles_table[a+land.Z]}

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
	var kept = {"node":node,"stands":[],"east":float(piece.east),"south":float(piece.south)}
	node.position = Vector3(kept.east-road.east,0.,kept.south-road.south)
	if key.x==STRIP:
		land.strips[key.y] = piece.data
		var pavement = mesh_node(node,piece.mesh,surf)
		pavement.set_instance_shader_parameter("level",land.water(road.center((key.y+.5)*land.span)))
		plant(node,plants.fern,leaves,piece.ferns,95.)
		plant(node,plants.stone,leaves,piece.stones,120.)
		plant(node,plants.tuft,leaves,piece.tufts,95.)
		plant(node,pier,mat("6d6e6c"),piece.piers,900.)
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
		for what in signs.get(key.y,[]): put_up(node,what,kept)
		if key.y%5 in [0,2]: drift(node,key.y,kept)
	elif key.x==TILE:
		var a = key.y*land.TILE
		var res = land.tiles_table[a+land.RES]
		var low = land.tiles_table[a+land.LOW]
		var high = land.tiles_table[a+land.HIGH]
		land.tiles[key.y] = piece.heights
		var layer = layers[res].free.pop_back()
		for i in 2: layers[res].sheets[i].update_layer(piece.images[i],layer)
		var ground = MeshInstance3D.new()
		ground.mesh = squares[res]
		ground.material_override = grounds[res]
		ground.custom_aabb = AABB(Vector3(0.,low-14.,0.),Vector3(land.cell,high-low+16.,land.cell))
		ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(ground)
		ground.set_instance_shader_parameter("layer",layer)
		ground.set_instance_shader_parameter("level",land.tiles_table[a+land.SHORE]*.01)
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
		plant(node,plants.tuft,leaves,piece.tufts,90.)
		mark(key.y,1.)
		simplify(kept,res,away(key.y,focus))
	else:
		var data = []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = piece.vertices
		data[Mesh.ARRAY_NORMAL] = piece.normals
		data[Mesh.ARRAY_INDEX] = piece.indices
		var mesh = ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		mesh_node(node,mesh,ridges)
		if not piece.water.is_empty():
			data = []
			data.resize(Mesh.ARRAY_MAX)
			data[Mesh.ARRAY_VERTEX] = piece.water
			mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh_node(node,mesh,water)
	pieces[key] = kept
	add_child(node)

# A bank of mist lying across the road.
func drift(node,k,kept):
	var luck = RandomNumberGenerator.new()
	luck.seed = k
	var s = (k+luck.randf())*land.span
	var volume = FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	volume.size = Vector3(40,luck.randf_range(4.2,9.8),luck.randf_range(61,103))
	var p = road.at(s,kept.east,kept.south)+road.right(s)*luck.randf_range(-7,7)
	volume.transform = Transform3D(road.frame(s),Vector3(p.x,road.read(s,road.HEIGHT)+.48,p.y))
	volume.material = mist
	node.add_child(volume)

# Green signs for the towns, and white ones where the speed limit changes.
func plan_signs():
	var towns = []
	for town in pack.head.towns: towns.append([int(pack.head.towns[town]),town])
	towns.sort()
	for i in towns.size():
		var s = towns[i][0]
		for way in [-1,1]:
			sign_at(s-way*220,way,"town",towns[i][1])
			var ahead = []
			for next in towns:
				var far = (next[0]-s)*way
				if far>1500.: ahead.append([far,next[1]])
			ahead.sort()
			if ahead: sign_at(s+way*700,way,"miles","\n".join(ahead.slice(0,2).map(func(a): return "%s   %d"%[a[1],maxi(1,roundi((a[0]-700.)/1609.344))])))
	var limit = road.read(0.,road.LIMIT)
	for s in range(16,int(road.length),16):
		var now = road.read(s,road.LIMIT)
		if absf(now-limit)<2.5 or absf(now-road.read(s+4,road.LIMIT))>.1: continue
		sign_at(s,1,"limit",str(roundi(now)))
		sign_at(s,-1,"limit",str(roundi(limit)))
		limit = now

func sign_at(s,way,kind,text):
	if s<land.START_PAVING or s>land.END_PAVING or road.read(s,road.BRIDGE)>0.: return
	var k = int(s/land.span)
	if not signs.has(k): signs[k] = []
	signs[k].append([s,way,kind,text])

func put_up(parent,what,kept):
	var s = what[0]
	var way = what[1]
	var t = way*(road.extra(s)+5.5)
	var p = road.at(s,kept.east,kept.south)+road.right(s)*t
	var facing = road.direction(s)*way
	var stand = Node3D.new()
	parent.add_child(stand)
	stand.transform = Transform3D(Basis.looking_at(Vector3(facing.x,0.,facing.z).normalized()),Vector3(p.x,road.read(s,road.HEIGHT)-.1,p.y))
	var white = what[2]=="limit"
	var lines = what[3].split("\n")
	var wide = .62 if white else .5+.135*maxi(lines[0].length(),lines[-1].length())
	var tall = .78 if white else .22+.3*lines.size()
	var y = 2.05+tall*.5
	stand.position += stand.basis.x*(0. if white else wide*.5-.3)
	for x in ([0.] if white else [-wide*.36,wide*.36]): box(stand,Vector3(x,(y+tall*.4)*.5,-.05),Vector3(.09,y+tall*.4,.09),"51493d")
	var plate = BoxMesh.new()
	plate.size = Vector3(wide,tall,.025)
	mesh_node(stand,plate,reflector("d6d3c8" if white else "12583a"),Vector3(0.,y,0.))
	var words = Label3D.new()
	words.text = ("SPEED\nLIMIT\n" if white else "")+what[3]
	words.font_size = 46
	words.pixel_size = .0042 if white else .0048
	words.line_spacing = -12.
	words.outline_size = 0
	words.shaded = true
	words.modulate = Color("171512") if white else Color("cfd6cc")
	words.position = Vector3(0.,y,.018)
	words.visibility_range_end = 160.
	stand.add_child(words)

var pier = box_mesh(Vector3(1.1,1.,1.1))
var post = box_mesh(Vector3(.17,.92,.2))
var stud = box_mesh(Vector3(.1,.07,.012))
func box_mesh(size):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

# Coarser ground and simpler trees with distance.
var focus = Vector3.ZERO
func simplify(piece,res,gap):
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
		if key.x==TILE: simplify(pieces[key],land.tiles_table[key.y*land.TILE+land.RES],away(key.y,p))

# Both ends of what's built so far. Barricades across the lanes, with lamps.
func closures():
	for end in [land.START_PAVING-7.,land.END_PAVING+7.]:
		var hold = Node3D.new()
		var spot = road.at(end,0.,0.)
		hold.transform = Transform3D(road.frame(end),Vector3(spot.x-road.east,road.read(end,road.HEIGHT),spot.y-road.south))
		fixtures.append([hold,spot.x,spot.y])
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
