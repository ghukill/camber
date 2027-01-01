extends RefCounted

# A real road that can head any way. Stations are metres along it from the
# start of the stretch, and offsets are metres to the right of the centre.
# It answers the same questions as scripts/road.gd.

const RESURFACED = []
# One row of the table for every metre.
const ROW = 10
enum {EAST,HEIGHT,SOUTH,LEAN,ROOM_LEFT,ROOM_RIGHT,RAIL_LEFT,RAIL_RIGHT,SHADE,BEND}
var terrain
var pack
var table: PackedFloat32Array
var points = PackedVector2Array()
var rights = PackedVector2Array()
var length = 0.
var home = 0.
var lane = 1.72
# Where the last search ended. The next one is nearly always close by.
var hint = 0

func _init(stretch):
	pack = stretch
	table = pack.read(pack.head.line).to_float32_array()
	length = pack.head.length
	home = pack.head.open[0]+24.
	var count = table.size()/ROW
	for i in count: points.append(Vector2(table[i*ROW+EAST],table[i*ROW+SOUTH]))
	for i in count:
		var along = (points[mini(i+1,count-1)]-points[maxi(i-1,0)]).normalized()
		rights.append(Vector2(-along.y,along.x))

func read(s,what):
	s = clampf(s,0.,length)
	var i = mini(int(s),points.size()-2)
	return lerpf(table[i*ROW+what],table[i*ROW+ROW+what],s-i)

func flat(s):
	s = clampf(s,0.,length)
	var i = mini(int(s),points.size()-2)
	return points[i].lerp(points[i+1],s-i)

func right(s):
	s = clampf(s,0.,length)
	var i = mini(int(s),points.size()-2)
	return rights[i].lerp(rights[i+1],s-i).normalized()

# Station and offset of a place, as x and y.
func locate(p):
	var q = Vector2(p.x,p.z)
	var last = points.size()-1
	var i = hint
	var best = q.distance_squared_to(points[i])
	if best>900.:
		for j in range(0,last+1,16):
			var d = q.distance_squared_to(points[j])
			if d<best:
				best = d
				i = j
	for way in [1,-1]:
		while i+way>=0 and i+way<=last:
			var d = q.distance_squared_to(points[i+way])
			if d>=best: break
			best = d
			i += way
	hint = i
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

func station(p):
	return locate(p).x

func offset(p):
	return locate(p).y

# Oncoming cars start again ahead, far enough away to be out of sight.
func next_traffic(at,s,way=-1):
	if way>0:
		if at<terrain.END_PAVING and at<s+330.: return at
		var near = maxf(s-900.,terrain.START_PAVING)
		return near if near<s-300. else terrain.END_PAVING+400.
	if at>terrain.START_PAVING and at>s-330.: return at
	var far = minf(s+900.,terrain.END_PAVING)
	return far if far>s+300. else terrain.START_PAVING-400.

func center(s):
	var p = flat(s)
	return Vector3(p.x,read(s,HEIGHT),p.y)

func direction(s):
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
