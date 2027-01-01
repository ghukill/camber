extends RefCounted

# The ground along a real road. A strip that follows the road holds the
# pavement and its edges. Square tiles of surveyed ground cover the rest, and
# a coarse sheet of hills lies under it all out to the horizon.

const Contact = preload("res://scripts/ground.gd").Contact
# The strip's samples, every half metre across and along.
const REACH = 8.
const ACROSS = 33
const STEP = .5
# Where the rail's face stands, and half the width of a car.
const RAIL = 4.75
const BODY = .86
var START_PAVING: float
var END_PAVING: float
var road
var pack
var cell: int
var span: int
var level: float
# Loaded pieces. Heights only, for the tires and the cameras.
var strips = {}
var tiles = {}
var at_cell = {}
var hills: PackedFloat32Array
var wet: PackedByteArray
var sheet
# Tire prints stay in the sandbox for now.
var tracks = Prints.new()

class Prints:
	var last = [null,null,null,null]
	func read(_p): return 0.
	func roll(_i,_p,_load): pass
	func flush(): pass

func _init(track):
	road = track
	pack = road.pack
	var head = pack.head
	START_PAVING = head.open[0]
	END_PAVING = head.open[1]
	cell = int(head.cell)
	span = int(head.section)
	level = head.level
	sheet = head.hills
	var raw = pack.read(sheet.data)
	var size = int(sheet.w)*int(sheet.h)
	hills = raw.slice(0,size*4).to_float32_array()
	wet = raw.slice(size*4)
	for i in head.tiles.size():
		var tile = head.tiles[i]
		at_cell[Vector2i(roundi(tile.x/cell),roundi(tile.z/cell))] = i

func nearest(_p,_offset):
	return null

func canopy(s):
	return road.read(s,road.SHADE)

func strip(k):
	if not strips.has(k): strips[k] = pack.read(pack.head.sections[k]).to_float32_array()
	return strips[k]

# Height of the strip and its slopes, across then along.
func on_strip(s,t):
	var k = clampi(int(s/span),0,pack.head.sections.size()-1)
	var heights = strip(k)
	var row = clampf((s-k*span)/STEP,0.,span/STEP)
	var column = clampf((t+REACH)/STEP,0.,ACROSS-1.)
	var j = mini(int(row),int(span/STEP)-1)
	var i = mini(int(column),ACROSS-2)
	var v = row-j
	var u = column-i
	var a = heights[j*ACROSS+i]
	var b = heights[j*ACROSS+i+1]
	var c = heights[(j+1)*ACROSS+i]
	var d = heights[(j+1)*ACROSS+i+1]
	return Vector3(lerpf(lerpf(a,b,u),lerpf(c,d,u),v),lerpf(b-a,d-c,v)/STEP,lerpf(c-a,d-b,u)/STEP)

# Height of open ground and its slopes, east then south.
func on_land(p):
	var at = Vector2i(floori(p.x/cell),floori(p.z/cell))
	var i = at_cell.get(at,-1)
	if tiles.has(i):
		var tile = pack.head.tiles[i]
		return bilinear(tiles[i],cell/int(tile.res)+3,tile.res,p.x-tile.x+tile.res,p.z-tile.z+tile.res)
	return bilinear(hills,int(sheet.w),sheet.res,p.x-sheet.x,p.z-sheet.z)

func bilinear(heights,width,res,x,z):
	x = clampf(x/res,0.,width-1.001)
	z = clampf(z/res,0.,float(heights.size())/width-1.001)
	var i = int(x)
	var j = int(z)
	var a = heights[j*width+i]
	var b = heights[j*width+i+1]
	var c = heights[(j+1)*width+i]
	var d = heights[(j+1)*width+i+1]
	return Vector3(lerpf(lerpf(a,b,x-i),lerpf(c,d,x-i),z-j),lerpf(b-a,d-c,z-j)/res,lerpf(c-a,d-b,x-i)/res)

func sample(p):
	var contact = Contact.new()
	var at = road.locate(p)
	var a = absf(at.y)
	var open = smoothstep(7.,7.9,a) if at.x>0. and at.x<road.length else 1.
	var normal = Vector3.ZERO
	if open<1.:
		var near = on_strip(at.x,at.y)
		var side = road.right(at.x)
		var climb = near.z/maxf(.2,1.-road.read(at.x,road.BEND)*at.y)
		normal = Vector3(-side.x*near.y-side.y*climb,1.,-side.y*near.y+side.x*climb)*(1.-open)
		contact.height = near.x*(1.-open)
	if open>0.:
		var far = on_land(p)
		normal += Vector3(-far.y,1.,-far.z)*open
		contact.height += far.x*open
	contact.normal = normal.normalized()
	contact.cover = road.read(at.x,road.SHADE)
	contact.grass = smoothstep(4.9,5.9,a)
	contact.gravel = smoothstep(3.74,4.05,a)*(1.-contact.grass)
	return contact

# Guardrails and hillsides push back. The closed ends of the road do too.
func edge_force(p,velocity):
	var at = road.locate(p)
	var side = road.right(at.x)
	var out = Vector3(side.x,0.,side.y)*(1. if at.y>0. else -1.)
	var along = Vector3(side.y,0.,-side.x)
	var right = at.y>0.
	var rail = road.read(at.x,road.RAIL_RIGHT if right else road.RAIL_LEFT)>.5
	var limit = (RAIL if rail else road.read(at.x,road.ROOM_RIGHT if right else road.ROOM_LEFT))-BODY
	var depth = absf(at.y)-limit
	var force = Vector3.ZERO
	if depth>0.:
		var give = 52000. if rail else 9000.
		force -= out*minf(depth*give+maxf(0.,velocity.dot(out))*(5200. if rail else 2600.),60000.)
		# Scraping along takes some speed off.
		force -= along*clampf(velocity.dot(along),-1.,1.)*minf(depth*6000.,1400.)
	for end in [START_PAVING-at.x,at.x-END_PAVING]:
		if end>0.:
			var way = -along if at.x<START_PAVING else along
			force -= way*(end*5200.+1500.*maxf(0.,velocity.dot(way)))
	return force
