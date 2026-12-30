extends RefCounted

const MILE = 1609.344
enum Ride { HIGHWAY, BACK_ROAD }
var ride: Ride
var terrain
# Route stations in metres along -Z. Keep authored features here so the
# road mesh, tires, audio and distant traffic all sample the same road.
const RESURFACED = [Vector2(92,121), Vector2(245,251), Vector2(403,506),
	Vector2(761,780),Vector2(966,1003),Vector2(1211,1216),Vector2(1456,1498)]
const PULLOFFS = [348.,1090.]
const CULVERTS = [186,562,945,1324]
const DRIVEWAYS = [Vector2(688,696),Vector2(1232,1240)]
const START = -210
const END = 1910
const STEP = .5
var distances := PackedFloat32Array([0.0])
var finish := 0.0
var profiles := PackedVector4Array()
var patches := PackedVector2Array()

func _init(profile_type: Ride = Ride.HIGHWAY):
	ride = profile_type
	for i in range((END-START)*2+1):
		var s = START+i*STEP
		# Positive curvature is a right turn. Lower the inside lane.
		var slope = (x(s+1)-x(s-1))*.5
		var curvature = (x(s+1)-2*x(s)+x(s-1))/pow(1+slope*slope,1.5)
		var bank = clampf(-curvature*5.6,-.057,.057)*(1.-turnout(s))
		profiles.append(Vector4(x(s),y(s),sqrt(1.+slope*slope),bank))
		var patch = Vector2.ZERO
		for repair in RESURFACED:
			if s>=repair.x and s<=repair.y: patch.x = 1.
			var d = minf(absf(s-repair.x),absf(s-repair.y))
			patch.y = maxf(patch.y,1.-smoothstep(0.,1.,d))
		patches.append(patch)
	for i in 1610:
		var d = center(i).distance_to(center(i + 1))
		distances.push_back(distances[i] + d)
		if distances[-1] >= MILE:
			finish = i + (MILE - distances[i]) / d
			break

func distance(s):
	var i = clampi(floori(s), 0, distances.size()-2)
	return lerpf(distances[i], distances[i+1], s-i)

func x(s):
	return 36*sin(s/104.0) - 13*cos(s/53.0) + 5*sin(s/39.0)

static func back_road_ripple(s):
	return .14*sin(s*.117) + .035*sin(s*.43)

func y(s):
	var grade = 36 - 0.016*s + 3.1*cos(s/108.0) - 1.6*sin(s/62.0)
	grade += 2.25*exp(-pow((s-211.)/36.,2)) - 1.4*exp(-pow((s-272.)/31.,2))
	grade += 3.1*exp(-pow((s-833.)/45.,2)) - 1.7*exp(-pow((s-920.)/37.,2))
	# Preserve the long grades. The old 14.6 m ripple excited the Corolla's
	# suspension at highway speed, so reserve it for a rougher road.
	if ride == Ride.BACK_ROAD:
		return grade + back_road_ripple(s)
	return grade + .032*sin(s*.117) + .003*sin(s*.43)*(.65+.35*cos(s*.028))

func center(s):
	return Vector3(x(s),y(s),-s)

func direction(s):
	return (center(s+0.25)-center(s-0.25)).normalized()

func profile(s):
	var sample = clampf((s-START)/STEP,0.,profiles.size()-1.)
	var i = mini(int(sample),profiles.size()-2)
	return profiles[i].lerp(profiles[i+1],sample-i)

func repair_at(s):
	var sample = clampf((s-START)/STEP,0.,patches.size()-1.)
	var i = mini(int(sample),patches.size()-2)
	return patches[i].lerp(patches[i+1],sample-i)

func frame(s):
	var tangent = direction(s)
	return Basis.looking_at(tangent).rotated(tangent,-atan(profile(s).w))

func turnout(s):
	var d = minf(absf(s-PULLOFFS[0]),absf(s-PULLOFFS[1]))
	return 1.0 - smoothstep(22,55,d)

func edge(s):
	return 5.45+.28*sin(s*.048)+.15*sin(s*.079)+7.5*turnout(s)

func driveway(s):
	for opening in DRIVEWAYS:
		if s>=opening.x and s<opening.y: return true
	return false

func offset(p):
	var row = profile(-p.z)
	return (p.x-row.x)/row.z

func gravel(t):
	return smoothstep(4.05,4.46,abs(t))

func elevation(s,t,row,repair):
	var a = absf(t)
	var rough = gravel(t)
	var bank = row.w*clampf(t,-5.,5.)
	var crown = -.017*minf(a,5.)*(1.-.77*smoothstep(.008,.053,absf(row.w)))
	var rut = 1.-smoothstep(.02,.53,absf(absf(a-1.87)-.71))
	var seam = .014*repair.y+.008*repair.x-.009*rut*(1.-repair.x)
	if ride == Ride.HIGHWAY:
		seam = .004*repair.y+.002*repair.x-.004*rut*(1.-repair.x)
	var surface = seam*(1.-rough)
	var ditch = .23*clampf((-t-4.55)/.65,0.,1.)*(1.-smoothstep(5.2,6.7,-t))
	return row.y+bank+crown+surface-ditch+rough*(.011*sin(s*3.4)+.013*cos(t*4.5+s*2.4))

func height(p):
	if terrain: return terrain.sample(p).height
	var s = -p.z
	var row = profile(s)
	return elevation(s,(p.x-row.x)/row.z,row,repair_at(s))

func point(s,t=0.0,h=0.0):
	var row = profile(s)
	if terrain:
		var p = Vector3(row.x+t*row.z,0.,-s)
		p.y = terrain.sample(p).height+h
		return p
	return Vector3(row.x+t*row.z,elevation(s,t,row,repair_at(s))+h,-s)
