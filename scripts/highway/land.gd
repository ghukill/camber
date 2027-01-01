extends RefCounted

# The ground along a real road. A strip that follows the road holds the
# pavement and its edges. Square tiles of surveyed ground cover the rest, and
# a coarse sheet of hills lies under it all out to the horizon.
#
# Distances from the edge, called out, are counted as if the road had only
# two lanes. Wider roads just begin counting farther from the centre.

const Contact = preload("res://scripts/ground.gd").Contact
# The strip's samples are half a metre apart, and it reaches this far out.
const REACH = 8.
const STEP = .5
# Where the rail's face stands, and half the width of a car.
const RAIL = 4.75
const BODY = .86
# Columns of the two tables of pieces. The last four say where each one is.
const TILE = 11
enum {X,Z,RES,TREES,LOW,HIGH,SHORE,PLACE}
const STRIP = 5
var START_PAVING: float
var END_PAVING: float
var road
var pack
var cell: int
var span: int
var tiles_table: PackedInt32Array
var strips_table: PackedInt32Array
# Loaded pieces. Heights only, for the tires and the cameras.
var strips = {}
var tiles = {}
var at_cell = {}
var hills: PackedFloat32Array
# Height of the water in each square of the hills, or -1000.
var levels: PackedFloat32Array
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
	sheet = head.hills
	hills = pack.whole(sheet.data).to_float32_array()
	levels = pack.whole(sheet.level).to_float32_array()
	strips_table = pack.whole(head.sections).to_int32_array()
	tiles_table = pack.whole(head.tiles).to_int32_array()
	for i in tiles_table.size()/TILE:
		at_cell[Vector2i(roundi(float(tiles_table[i*TILE])/cell),roundi(float(tiles_table[i*TILE+Z])/cell))] = i

func nearest(_p,_offset):
	return null

func canopy(s):
	return road.read(s,road.SHADE)

# Heights, how many across, and where a side road joins.
func unpack(k):
	var across = strips_table[k*STRIP+4]
	var raw = pack.piece(strips_table,k*STRIP)
	var area = across*(int(span/STEP)+1)
	return [raw.slice(0,area*4).to_float32_array(),across,raw.slice(area*4,area*5),raw.slice(area*5).to_float32_array()]

func strip(k):
	if not strips.has(k): strips[k] = unpack(k)
	return strips[k]

# Height of the strip and its slopes, across then along.
func on_strip(s,t):
	var k = clampi(int(s/span),0,strips_table.size()/STRIP-1)
	var piece = strip(k)
	var heights = piece[0]
	var across = piece[1]
	var row = clampf((s-k*span)/STEP,0.,span/STEP)
	var column = clampf(t/STEP+(across-1)*.5,0.,across-1.)
	var j = mini(int(row),int(span/STEP)-1)
	var i = mini(int(column),across-2)
	var v = row-j
	var u = column-i
	var a = heights[j*across+i]
	var b = heights[j*across+i+1]
	var c = heights[(j+1)*across+i]
	var d = heights[(j+1)*across+i+1]
	return Vector3(lerpf(lerpf(a,b,u),lerpf(c,d,u),v),lerpf(b-a,d-c,v)/STEP,lerpf(c-a,d-b,u)/STEP)

# Height of open ground and its slopes, east then south.
func on_land(p):
	var x = p.x+road.east
	var z = p.z+road.south
	var i = at_cell.get(Vector2i(floori(x/cell),floori(z/cell)),-1)
	if tiles.has(i):
		var res = tiles_table[i*TILE+RES]
		return bilinear(tiles[i],cell/res+3,res,x-tiles_table[i*TILE]+res,z-tiles_table[i*TILE+Z]+res)
	return bilinear(hills,int(sheet.w),sheet.res,x-sheet.x,z-sheet.z)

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

# The height of the water near a place, or -1000.
func water(p):
	var i = roundi((p.x+road.east-sheet.x)/sheet.res)
	var j = roundi((p.z+road.south-sheet.z)/sheet.res)
	if i<0 or j<0 or i>=int(sheet.w) or j>=int(sheet.h): return -1000.
	return levels[j*int(sheet.w)+i]

func sample(p):
	var contact = Contact.new()
	var at = road.locate(p)
	var a = absf(at.y)
	var out = a-road.extra(at.x)
	var open = smoothstep(7.,7.9,out) if at.x>0. and at.x<road.length else 1.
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
	contact.grass = smoothstep(4.9,5.9,out)
	# The grass between the two sides of a divided road.
	var middle = road.read(at.x,road.MEDIAN)
	if middle>1.6: contact.grass = maxf(contact.grass,smoothstep(.45,1.1,middle-a))
	contact.gravel = smoothstep(3.74,4.05,out)*(1.-contact.grass)
	if out>3.7 and open<1. and road.read(at.x,road.BRIDGE)>.5:
		contact.grass = 0.
		contact.gravel = 0.
	return contact

# Guardrails and hillsides push back. The closed ends of the road do too.
func edge_force(p,velocity):
	var at = road.locate(p)
	var side = road.right(at.x)
	var out = Vector3(side.x,0.,side.y)*(1. if at.y>0. else -1.)
	var along = Vector3(side.y,0.,-side.x)
	var right = at.y>0.
	var rail = road.read(at.x,road.RAIL_RIGHT if right else road.RAIL_LEFT)>.5
	var limit = (RAIL if rail else road.read(at.x,road.ROOM_RIGHT if right else road.ROOM_LEFT))-BODY+road.extra(at.x)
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
