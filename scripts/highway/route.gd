extends RefCounted

# A real road that can head any way, for any distance. Stations are metres
# along it from the start, and offsets are metres to the right of the centre.
# It answers the same questions as scripts/road.gd.
#
# Big coordinates lose precision, so the scene's zero follows the car along
# the road. Everything handed out here is measured from that zero. Only this
# file, the ground and the scenery know where it is.

const RESURFACED = []
# One row of the table for every metre, and where the numbers in it are.
const ROW = 17
enum {EAST,HEIGHT,SOUTH,LEAN,ROOM_LEFT,ROOM_RIGHT,RAIL_LEFT,RAIL_RIGHT,SHADE,BEND,RIGHT_X,RIGHT_Z,MEDIAN,EXTRA,BRIDGE,FIELD,LIMIT}
const LANE = 1.72
const LANE_WIDTH = 3.5
# The ground repeats its grain every thousand metres, so a move of any whole
# number of them can't be seen.
const MOVE = 1000.
var terrain
var pack
var table: PackedFloat32Array
# Every block of rows is measured from a spot of its own nearby.
var anchors: PackedInt32Array
var last = 0
var length = 0.
var home = 0.
# Where the scene's zero is, in metres east and south of the road's own.
var east = 0.
var south = 0.
# Where the last search ended. The next one is nearly always close by.
var hint = 0

func _init(stretch):
	pack = stretch
	table = pack.whole(pack.head.line).to_float32_array()
	anchors = pack.whole(pack.head.anchors).to_int32_array()
	length = pack.head.length
	last = int(length)
	home = pack.head.open[0]+24.

func read(s,what):
	s = clampf(s,0.,length)
	var i = mini(int(s),last-1)
	return lerpf(table[i*ROW+what],table[i*ROW+ROW+what],s-i)

# Where a station is, from any zero you like.
func at(s,x0,z0):
	s = clampf(s,0.,length)
	var i = mini(int(s),last-1)
	var u = s-i
	var a = i*ROW
	var p = (i>>10)*2
	var q = ((i+1)>>10)*2
	return Vector2((table[a]+anchors[p])*(1.-u)+(table[a+ROW]+anchors[q])*u-x0,(table[a+SOUTH]+anchors[p+1])*(1.-u)+(table[a+ROW+SOUTH]+anchors[q+1])*u-z0)

func flat(s): return at(s,east,south)

func right(s):
	s = clampf(s,0.,length)
	var i = mini(int(s),last-1)
	var u = s-i
	var a = i*ROW+RIGHT_X
	return Vector2(lerpf(table[a],table[a+ROW],u),lerpf(table[a+1],table[a+ROW+1],u)).normalized()

# Squared distance from one row of the table.
func gap(i,x,z):
	var a = i*ROW
	var p = (i>>10)*2
	var dx = table[a]+anchors[p]-x
	var dz = table[a+SOUTH]+anchors[p+1]-z
	return dx*dx+dz*dz

# Station and offset of a place, as x and y.
func locate(p):
	var x = p.x+east
	var z = p.z+south
	var i = mini(hint,last)
	var best = gap(i,x,z)
	if best>900.:
		# Look up and down the road a way. Search all of it after a jump.
		var far = 640 if best<250000. else last
		for j in range(maxi(0,i-far)&~15,mini(last,i+far)+1,16):
			var d = gap(j,x,z)
			if d<best:
				best = d
				i = j
	for way in [1,-1]:
		while i+way>=0 and i+way<=last:
			var d = gap(i+way,x,z)
			if d>=best: break
			best = d
			i += way
	hint = i
	var q = Vector2(p.x,p.z)
	var s = float(i)
	var t = 0.
	for pass_ in 2:
		var side = right(s)
		var delta = q-flat(s)
		t = delta.dot(side)
		s += delta.dot(Vector2(side.y,-side.x))/maxf(.2,1.-read(s,BEND)*t)
	# Past either end the road would carry straight on.
	if i==0 or i==last: return Vector2(s,t)
	return Vector2(clampf(s,0.,length),t)

func station(p): return locate(p).x
func offset(p): return locate(p).y

# How much farther out everything beside the road is than on two lanes.
func extra(s): return read(s,EXTRA)

# The middle of a lane. 0 is the one by the centre, 1 the right-hand one.
# Where there is one lane each way they are the same.
func lane_at(s,slot=1): return LANE+read(s,EXTRA if slot else MEDIAN)

# Oncoming cars start again ahead, far enough away to be out of sight.
func next_traffic(where,s,way=-1):
	if way>0:
		if where<terrain.END_PAVING and where<s+330. and where>s-1100.: return where
		var near = maxf(s-900.,terrain.START_PAVING)
		return near if near<s-300. else terrain.END_PAVING+400.
	if where>terrain.START_PAVING and where>s-330. and where<s+1100.: return where
	var far = minf(s+900.,terrain.END_PAVING)
	return far if far>s+300. else terrain.START_PAVING-400.

func center(s):
	var p = flat(s)
	return Vector3(p.x,read(s,HEIGHT),p.y)

func direction(s):
	s = clampf(s,1.,length-1.)
	return (center(s+.5)-center(s-.5)).normalized()

func frame(s):
	var tangent = direction(s)
	return Basis.looking_at(tangent).rotated(tangent,-atan(read(s,LEAN)))

func height(p):
	return terrain.sample(p).height

func point(s,t=0.,h=0.):
	var side = right(s)
	var p = center(s)
	p += Vector3(side.x,0.,side.y)*t
	p.y = terrain.sample(p).height+h
	return p

# How far the scene's zero should move to bring this place near it.
func astray(p):
	return Vector3(roundf(p.x/MOVE),0.,roundf(p.z/MOVE))*MOVE
