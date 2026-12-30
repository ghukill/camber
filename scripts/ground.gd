extends RefCounted

# Rows run west to east in world space. Extra columns follow the road so
# its crown and the narrow shoulder survive without a half-metre grid over
# the whole valley. The two outer edges stay fixed as the road bends.
const SOUTH = -200
const NORTH = 600
const Mountain = preload("res://scripts/climb.gd")
const WEST = -850.
const DIVIDE = -376.
const HIGH = 404
const EAST = 158.
const START_PAVING = -88.
const END_PAVING = 480.
const STEP = .5
const ROWS = (NORTH-SOUTH)*2+1
const OUTER = 70
const INLAND = 360
const WIDTH = HIGH+INLAND+OUTER+33
const CHUNK_ROWS = 100
var fork
var hollow
var climb
var routes = []
var tracks = preload("res://scripts/tracks.gd").new()
# Custom vertex channel. Keep secondary surfaces separate from lane markings.
var extra = PackedFloat32Array()
var vertices := PackedVector3Array()
var layers := PackedColorArray()
var offsets := PackedVector2Array()
var repairs := PackedVector2Array()

func _init(road):
	var size = WIDTH*ROWS
	extra.resize(size*4)
	vertices.resize(size)
	layers.resize(size)
	offsets.resize(size)
	repairs.resize(size)
	for j in ROWS:
		var s = SOUTH+j*STEP
		var row = road.profile(s)
		var patch = road.repair_at(s)
		var end = maxf(START_PAVING-s,s-END_PAVING)
		var cover = canopy(s)
		# The grade follows the highway through the bend and feathers out
		# into two gravel aprons. No stripe continues into the meadow.
		var apron = smoothstep(-1.,3.,end)
		var wild = smoothstep(11.,23.,end)
		var grade = 39.15-.033*s+1.6*exp(-pow((s-205.)/38.,2))
		var ridge = 24.*exp(-pow((s-176.)/70.,2))
		for k in WIDTH:
			var t = (k-HIGH-INLAND)*.5-8.
			var x = row.x+t*row.z
			if k<HIGH:
				x = lerpf(WEST,DIVIDE,float(k)/HIGH)
			elif k<HIGH+INLAND:
				x = lerpf(DIVIDE,row.x-8.*row.z,float(k-HIGH)/INLAND)
			elif k>=WIDTH-OUTER:
				x = lerpf(row.x+8.*row.z,EAST,float(k-WIDTH+OUTER+1)/OUTER)
			t = (x-row.x)/row.z
			var a = absf(t)
			var grass = maxf(wild,smoothstep(4.85,5.65,a+.11*sin(s*.46)))
			var gravel = maxf(apron,smoothstep(4.,4.45,a))*(1.-grass)
			# Rolling ground independent of the road. A line of hills to the
			# west, a saddle overlooking the inlet, and wooded slopes at the ends.
			var land = grade-.032*x+.62*sin(x*.081+s*.043)+.39*cos(x*.052-s*.104)
			land += .045*sin(x*.39+s*.18)+.024*cos(x*.62-s*.32)
			land += 13.*smoothstep(14.,238.,-x)
			if x<0.: land += ridge*exp(-pow((x+132.)/84.,2))*smoothstep(0.,55.,-x)
			land += 20.*smoothstep(120.,200.,absf(s-200.)-200.)
			if x< -308.: land = Mountain.landscape(x,s,land)
			land = lerpf(land,-3.,smoothstep(89.,158.,x))
			var blend = maxf(smoothstep(6.,36.,a),smoothstep(6.,45.,end))
			var y = land
			if blend<1.:
				var paved = road.elevation(s,clampf(t,-4.5,4.5),row,patch)
				# A shallow, rounded lip and a little fall away from the road.
				paved -= .052*smoothstep(4.2,5.5,a)+.032*maxf(0.,a-5.)
				y = lerpf(paved,land,blend)
			var i = j*WIDTH+k
			vertices[i] = Vector3(x,y,-s)
			layers[i] = Color(cover*(1.-smoothstep(6.,36.,a)),grass,gravel,1.)
			offsets[i] = Vector2(t,0.)
			repairs[i] = patch*(1.-grass-gravel)

	fork = preload("res://scripts/fork.gd").new(road)
	fork.bake(self,road)
	hollow = preload("res://scripts/hollow.gd").new(fork)
	hollow.bake(self,road)
	climb = Mountain.new(fork)
	climb.bake(self,road)
	routes = [fork,hollow,climb]

func set_soil(i,dirt,needles):
	extra[i*4] = dirt
	extra[i*4+1] = needles

func nearest(p,offset):
	if offset>=-5.: return null
	var best = absf(offset)
	var result = null
	for route in routes:
		var d = route.curve.get_closest_offset(p)
		var distance = route.point(d).distance_to(p)
		if distance<best:
			best = distance
			result = [route,clampf(d,8.,route.length-5.)]
	return result

func cleared(p):
	return hollow.clearing(p) or climb.clearing(p)


# First vertex at or to the left of x in a nonuniform row.
func column(row,x):
	var left = row*WIDTH
	var right = left+WIDTH-1
	while right-left>1:
		var mid = (left+right)>>1
		if x<vertices[mid].x: right = mid
		else: left = mid
	return left

func canopy(s):
	return .85*(1.-smoothstep(52.,92.,s)+smoothstep(302.,352.,s))

# Values are shared boundary columns. Preserve the lane and meadow at
# full resolution, even at viewing distance.
const PANELS = [0,HIGH>>1,HIGH,HIGH+180,HIGH+INLAND,WIDTH-1]
var terrain_mesh = preload("res://scripts/terrain_mesh.gd").new()

func mesh(first,panel):
	return terrain_mesh.strip(self,first,PANELS[panel],PANELS[panel+1])

class Contact:
	var height: float
	var normal: Vector3
	var cover: float
	var grass: float
	var gravel: float
	var patch: float
	var dirt: float
	var needles: float
	var mud: float
	var pressed: float
	var snow: float
	var slush: float
	func cover_fraction():
		return smoothstep(.002,.06,snow)

	func loose():
		return dirt+needles+mud
	func sink():
		return (.012*needles+.048*mud)*(1.-.62*pressed)+snow*(.34+.26*pressed)
	func grip(base):
		var bare = base*(1.-loose())+.65*dirt+.48*needles+.32*mud
		return lerpf(bare,.445-.073*pressed-.062*slush,cover_fraction())
	func drag():
		return 87.*dirt+105.*needles+265.*mud+snow*540.*(1.-.62*pressed)+36.*slush

	func surface_name():
		if snow>.006: return "Slush" if slush>.42 else "Snow"
		var asphalt = 1.-grass-gravel-loose()
		var best = maxf(asphalt,maxf(grass,gravel))
		if maxf(dirt,maxf(needles,mud))>best:
			if mud>=maxf(needles,dirt): return "Mud"
			return "Needles" if needles>dirt else "Dirt"
		if grass>maxf(asphalt,gravel): return "Grass"
		if gravel>asphalt: return "Gravel"
		return "Asphalt"

func channel(a,b,c,u,v,w,k):
	return extra[a*4+k]*u+extra[b*4+k]*v+extra[c*4+k]*w

func sample(p):
	var row = clampf((-p.z-SOUTH)/STEP,0.,ROWS-1.)
	var j = mini(int(row),ROWS-2)
	var u = row-j
	var left = j*WIDTH
	var right = left+WIDTH-1
	var x = clampf(p.x,WEST,EAST)
	while right-left>1:
		var mid = (left+right)>>1
		if x<lerpf(vertices[mid].x,vertices[mid+WIDTH].x,u): right = mid
		else: left = mid
	var a = vertices[left]
	var d = vertices[right+WIDTH]
	var dx = x-lerpf(a.x,d.x,u)
	var third = left+WIDTH if dx<0. else right
	var b = vertices[third]
	var w = dx/(b.x-d.x if dx<0. else b.x-a.x)
	var v = u-w if dx<0. else u
	var contact = Contact.new()
	contact.height = a.y+(d.y-a.y)*v+(b.y-a.y)*w
	var normal = (d-a).cross(b-a).normalized()
	contact.normal = -normal if normal.y<0 else normal
	var layer = layers[left]*(1.-v-w)+layers[right+WIDTH]*v+layers[third]*w
	contact.cover = layer.r
	contact.grass = clampf(layer.g,0.,1.)
	contact.gravel = clampf(layer.b,0.,1.)
	contact.patch = repairs[left].x*(1.-v-w)+repairs[right+WIDTH].x*v+repairs[third].x*w
	contact.dirt = channel(left,right+WIDTH,third,1.-v-w,v,w,0)
	contact.needles = channel(left,right+WIDTH,third,1.-v-w,v,w,1)
	contact.mud = channel(left,right+WIDTH,third,1.-v-w,v,w,2)
	contact.snow = channel(left,right+WIDTH,third,1.-v-w,v,w,3)
	contact.slush = smoothstep(.001,.006,contact.snow)*(1.-smoothstep(.026,.069,contact.snow))
	return contact

# Deep shoreline soil and the steep perimeter progressively oppose outward
# travel. Leave reverse available and keep the car where the driver stopped.
func edge_force(p,velocity):
	var force = Vector3.ZERO
	for axis in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
		var limit = 111. if axis.x else (535. if axis.z<0 else 135.)
		if axis.x<0.: limit = 803.
		var depth = p.dot(axis)-limit
		if depth>0.:
			force -= axis*depth*(490.+200.*maxf(0.,velocity.dot(axis)))
	return force+climb.bank_force(p,velocity)
