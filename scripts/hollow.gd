extends "res://scripts/spur.gd"

const Heaves = preload("res://scripts/heaves.gd")
const START = 317.
const KNOTS = [
	Vector4(-185,53.6,-34,4.5),Vector4(-173,52.4,-10,4.1),
	Vector4(-180,52.,14,4.6),Vector4(-195,52.75,37,10.),
	Vector4(-199,53.,62,13.),Vector4(-192,54.35,83,13.)
]
func _init(parent):
	super(parent,START,1.,KNOTS)

func shade(d):
	return .61*(1.-smoothstep(12.,58.,d))+.78*smoothstep(96.,121.,d)

func mixture(d,offset):
	var grass = smoothstep(64.,82.,d+.7*offset+1.6*sin(offset*1.8))
	var duff = smoothstep(105.,118.,d+2.*sin(offset*.74))
	var gravel = 1.-smoothstep(6.,16.,d)
	return Vector4(grass-duff,gravel,1.-grass-gravel,duff)

func bed(_road,p,center,d,offset):
	var rut = (1.-smoothstep(.1,.65,absf(absf(offset)-.76)))*smoothstep(29.,40.,d)*(1.-smoothstep(67.,81.,d))
	return center.y-.029*absf(offset)-rut*(.055+.032*sin(.63*d))+.018*sin(p.x*.85+p.z*.45)+Heaves.road(d+500.,offset,23.,.15)*smoothstep(18.,30.,d)

func bake(land,road):
	super(land,road)
	# A clearing, a pair of tall firs on the far side and a damp low spot
	# where water collects in the passenger-side rut.
	for row in range(int((-12.-land.SOUTH)/land.STEP),int((100.-land.SOUTH)/land.STEP)):
		for i in range(land.column(row,-232.),land.column(row,-141.)):
			var p = land.vertices[i]
			var soil = i*4
			var wet = 1.-smoothstep(1.2,4.,Vector2(p.x+173.7,(p.z+6.)*.48).length())
			var mud = wet*land.extra[soil]
			land.extra[soil] -= mud
			land.extra[soil+2] = mud
			var patch = Vector2(p.x+192.,p.z+82.).length()+sin(p.x*.5)+cos(p.z*.6)
			var needles = 1.-smoothstep(12.,21.,patch)
			var layer = land.layers[i]
			land.extra[soil+1] += needles*layer.g
			layer.g *= 1.-needles
			layer.r = maxf(layer.r,needles*.74)
			land.layers[i] = layer

func clearing(p):
	if p.x > -144. or p.x < -232. or p.z>52. or p.z< -101.: return false
	var center = point(curve.get_closest_offset(p))
	var radius = 6.+13.*smoothstep(7.,35.,-p.z)-10.*smoothstep(54.,71.,-p.z)
	return Vector2(center.x-p.x,center.z-p.z).length()<radius
