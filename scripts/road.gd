extends RefCounted

# The highway through the middle of the world. Ground bakes it into the terrain.
var terrain
# Route stations in metres along -Z. Keep authored features here so the
# road mesh, tires, audio and distant traffic all sample the same road.
const RESURFACED = [Vector2(92,121), Vector2(245,251), Vector2(403,506)]
# The banking eases off here for a wide spot beside the lane.
const PULLOFF = 348.
const START = -210
const END = 610
const STEP = .5
# Where a drive starts, and the middle of a lane for other cars.
var home = 56.
var lane = 1.83
var profiles := PackedVector4Array()
var patches := PackedVector2Array()

func _init():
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

# The middle of a lane, and how much farther out the edge is than on two
# lanes. Real roads answer these differently as they widen.
func lane_at(_s,_slot=1): return lane
func extra(_s): return 0.

func x(s):
	return 36*sin(s/104.0) - 13*cos(s/53.0) + 5*sin(s/39.0)

static func back_road_ripple(s):
	return .14*sin(s*.117) + .035*sin(s*.43)

func y(s):
	var grade = 36 - 0.016*s + 3.1*cos(s/108.0) - 1.6*sin(s/62.0)
	grade += 2.25*exp(-pow((s-211.)/36.,2)) - 1.4*exp(-pow((s-272.)/31.,2))
	grade += 3.1*exp(-pow((s-833.)/45.,2)) - 1.7*exp(-pow((s-920.)/37.,2))
	# Preserve the long grades. The old 14.6 m ripple excited the Corolla's
	# suspension at highway speed, so the gravel loop has it instead.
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
	return 1.0 - smoothstep(22,55,absf(s-PULLOFF))

func station(p):
	return -p.z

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
	var seam = .004*repair.y+.002*repair.x-.004*rut*(1.-repair.x)
	var surface = seam*(1.-rough)
	var ditch = .23*clampf((-t-4.55)/.65,0.,1.)*(1.-smoothstep(5.2,6.7,-t))
	return row.y+bank+crown+surface-ditch+rough*(.011*sin(s*3.4)+.013*cos(t*4.5+s*2.4))

# Send oncoming cars round again when they reach the end. Way is which way
# along the road they drive.
func next_traffic(at,_s,way=-1):
	if way>0: return terrain.START_PAVING if at>terrain.END_PAVING else at
	return terrain.END_PAVING if at<terrain.START_PAVING else at

func height(p):
	return terrain.sample(p).height

func point(s,t=0.0,h=0.0):
	var row = profile(s)
	var p = Vector3(row.x+t*row.z,0.,-s)
	p.y = terrain.sample(p).height+h
	return p
