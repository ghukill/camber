extends RefCounted

# A road joining two points on the west side of the highway. Subclasses
# supply the terrain profile and mixture of ground materials by distance.
const REACH = 14.
const STEP = 2.
var curve = Curve3D.new()
var length: float
var widths = Curve.new()

func _init(road,entry,exit,knots):
	var nodes = [road.center(entry)]
	for knot in knots: nodes.append(Vector3(knot.x,knot.y,-knot.z))
	nodes.append(road.center(exit))
	curve.bake_interval = .5
	for i in nodes.size():
		var handle: Vector3
		if i==0: handle = -road.frame(entry).x*13.
		elif i==nodes.size()-1: handle = road.frame(exit).x*14.
		else: handle = (nodes[i+1]-nodes[i-1])/6.
		curve.add_point(nodes[i],-handle,handle)
	length = curve.get_baked_length()
	widths.max_value = 10.
	widths.add_point(Vector2(0.,6.4))
	for i in knots.size():
		widths.add_point(Vector2(curve.get_closest_offset(nodes[i+1])/length,knots[i].w))
	widths.add_point(Vector2(1.,6.4))

func point(d,side=0.):
	var p = curve.sample_baked(clampf(d,0.,length))
	if side: p += frame(d).x*side
	return p

func frame(d):
	return Basis.looking_at(point(d+1.)-point(d-1.))

func half_width(d,_side=0.):
	var end = minf(d,length-d)
	return .5*widths.sample(d/length)+3.8*(1.-smoothstep(3.,15.,end))

func shade(_d):
	return 0.

# Grass and gravel fractions. At the junction the remaining weight is asphalt.
func surface(_d,_offset):
	return Vector2(0.,1.)

func bed(_road,_p,center,_d,_offset):
	return center.y

# Visit only cells within reach of each piece of curve. Resolve the
# nearest segment before cutting any banks, so adjacent pieces can't
# overwrite one another on the inside of a bend.
func bake(land,road):
	var nearest = PackedFloat32Array()
	nearest.resize(land.vertices.size())
	nearest.fill(REACH*REACH)
	var stations = PackedFloat32Array()
	stations.resize(nearest.size())
	var touched = PackedInt32Array()
	for k in ceili(length/STEP):
		var start = k*STEP
		var stop = minf(start+STEP,length)
		var a = point(start)
		var b = point(stop)
		var delta = Vector2(b.x-a.x,b.z-a.z)
		var inverse = 1./delta.length_squared()
		var first = maxi(0,ceili((-maxf(a.z,b.z)-REACH-land.SOUTH)/land.STEP))
		var last = mini(land.ROWS-1,floori((-minf(a.z,b.z)+REACH-land.SOUTH)/land.STEP))
		for row in range(first,last+1):
			var left = land.column(row,minf(a.x,b.x)-REACH)
			var right = land.column(row,maxf(a.x,b.x)+REACH)
			for i in range(left,right+1):
				var p = land.vertices[i]
				var v = Vector2(p.x-a.x,p.z-a.z)
				var u = clampf(v.dot(delta)*inverse,0.,1.)
				var squared = (v-delta*u).length_squared()
				if squared>=nearest[i]: continue
				if nearest[i]==REACH*REACH: touched.append(i)
				nearest[i] = squared
				stations[i] = lerpf(start,stop,u)
	for i in touched:
		var d = stations[i]
		var p = land.vertices[i]
		var t = -land.offsets[i].x
		if t<2.5: continue
		var center = point(d)
		var lateral = sqrt(nearest[i])
		var offset = lateral*signf((p-center).dot(frame(d).x))
		var width = half_width(d,offset)
		var edge = lateral-width-.12*sin(d*.83)-.16*cos(d*.43)
		var influence = 1.-smoothstep(-.18,.62,edge)
		var layer = land.layers[i]
		# Alpha interrupts the west edge paint and locates the wheel tracks
		# in the shader. Signed lateral distance interpolates across the crown.
		layer.a = 1.-influence
		land.offsets[i].y = .01*offset
		if t>4.:
			var blend = 1.-smoothstep(.3,REACH-width-.4,edge)
			var grade = bed(road,p,center,d,offset)
			# Carry the lane height across the drainage lip at each mouth.
			if t<13.:
				var s = -p.z
				var join = road.elevation(s,-4.,road.profile(s),road.repair_at(s))
				grade = lerpf(join,grade,smoothstep(4.,13.,t))
			p.y = lerpf(p.y,grade,blend)
			land.vertices[i] = p
			var material = surface(d,offset)
			layer.g = lerpf(layer.g,material.x,influence)
			layer.b = lerpf(layer.b,material.y,influence*smoothstep(4.,4.5,t))
			layer.r = lerpf(layer.r,shade(d),blend*smoothstep(4.,15.,t))
		land.layers[i] = layer

# Recovery and the roadside camera share the nearest road. Prefer the
# highway anywhere on the pavement, including the intersection itself.
func nearby(p,highway_offset):
	if highway_offset>=-5.: return -1.
	var d = curve.get_closest_offset(p)
	if point(d).distance_to(p)>absf(highway_offset): return -1.
	return clampf(d,8.,length-8.)
