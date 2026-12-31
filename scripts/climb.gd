extends "res://scripts/spur.gd"

# The snow line is compressed into a ridge within sight of the first mile.
const Heaves = preload("res://scripts/heaves.gd")
const START = 468.
const LAKE = Vector2(-730.,-82.)
const RADII = Vector2(46.,58.)
const WATER = 152.3
const KNOTS = [
	Vector4(-315,62.7,33,5.5),Vector4(-352,66.6,52,5.5),
	Vector4(-382,74.,122,5.3),Vector4(-420,79.,174,5.2),
	Vector4(-434,86.,249,5.4),Vector4(-432,91.,313,5.6),
	Vector4(-467,94.4,344,6.6),Vector4(-505,97.4,317,5.8),
	Vector4(-509,104.,244,5.5),Vector4(-492,110.,166,5.6),
	Vector4(-483,116.,85,5.4),Vector4(-501,121.,17,5.2),
	Vector4(-538,125.,-21,6.5),Vector4(-580,128.,-10,5.6),
	Vector4(-601,132.,45,5.2),Vector4(-592,138.,128,5.),
	Vector4(-606,143.,205,5.4),Vector4(-643,147.,258,5.2),
	Vector4(-693,150.,261,5.2),Vector4(-720,151.,232,5.7),
	Vector4(-710,153.,189,5.3),Vector4(-669,154.,140,5.8),
	Vector4(-661,154.3,89,6.)
]
var snow_line: float

func _init(parent):
	super(parent,START,-1.,KNOTS)
	reach = 24.
	snow_line = curve.get_closest_offset(curve.get_point_position(11))

static func shoreline(x,z):
	var v = Vector2(x,z)-LAKE
	return (v/RADII).length()+.026*sin(.19*x+.08*z)+.019*sin(.23*z-.064*x)

static func landscape(x,s,base):
	var rise = 60.+.258*(-x-320.)+.04*(190.-s)
	rise += 2.6*sin(s*.047+x*.036)+1.75*cos(.085*x-.025*s)
	rise += 29.*smoothstep(763.,845.,-x)+37.*smoothstep(110.,190.,absf(s-192.)-190.)
	var land = lerpf(base,rise,smoothstep(308.,382.,-x))
	if x< -606. and s> -52. and s<224.:
		var r = shoreline(x,-s)
		var basin = WATER-2.8+4.6*smoothstep(.84,1.14,r)
		land = lerpf(basin,land,smoothstep(1.18,1.89,r))
	return land

func half_width(d,side=0.):
	var width = super(d,side)
	for stop in [243.,snow_line+82.,length-283.]:
		if side>0.: width += 3.*(1.-smoothstep(6.,20.,absf(d-stop)))
	return lerpf(width,11.6,smoothstep(length-26.,length-6.,d))

func shade(d):
	return (.38+.22*cos(d*.052)+.1*sin(d*.16))*smoothstep(0.,28.,d)*(1.-smoothstep(length-182.,length-44.,d))

func mixture(d,offset):
	# Worn chip seal peters out above the second switchback.
	var gravel = maxf(1.-smoothstep(10.,32.,d),smoothstep(snow_line+54.,snow_line+88.,d))
	return Vector4(0.,gravel,0.,0.)

func bed(_road,p,center,d,offset):
	var rough = mixture(d,offset).y
	var roll = (.028+.041*rough)*sin(.122*d)+(.006+.01*rough)*cos(.54*d)
	roll += Heaves.road(d+900.,offset,57.,.08+.09*rough)*smoothstep(24.,40.,d)
	return center.y+(roll-.016*absf(offset))*(1.-smoothstep(length-31.,length-7.,d))

func stamp(land,road,i,p,center,d,offset,width,edge):
	super(land,road,i,p,center,d,offset,width,edge)
	if d>mouth:
		land.offsets[i].y = .01*offset
		land.layers[i].a = smoothstep(-.24,.67,edge)
		# A low broken windrow outlines the road. Keep the pullouts open.
		var berm = 1.-smoothstep(.12,1.26,absf(edge-1.04))
		land.vertices[i].y += berm*smoothstep(97.,135.,p.y)*(.21+.065*sin(d*.31))

func bake(land,road):
	super(land,road)
	for row in land.ROWS:
		for i in range(row*land.WIDTH,land.column(row,-351.)):
			var p = land.vertices[i]
			if p.y<75.: continue
			# Sheltered soil holds the first patches. Exposed lanes thaw
			# until higher up, where the snow bridges both tracks.
			var layer = land.layers[i]
			var pocket = .46*sin(p.x*.18+p.z*.11)+.32*cos(p.z*.27-p.x*.14)+.22*sin(p.x*.39)
			var line = 118.-15.*layer.g-10.*layer.r-11.*pocket
			var depth = .128*smoothstep(line-8.,line+20.,p.y)
			depth *= 1.+.14*pocket+.54*layer.g
			if p.x< -645. and absf(p.z-LAKE.y)<85.:
				depth *= smoothstep(.96,1.06,shoreline(p.x,p.z))
			land.extra[i*4+3] = depth
			land.vertices[i].y += depth

func clearing(p):
	if p.x> -272.: return false
	if p.x< -635. and shoreline(p.x,p.z)<1.09: return true
	if p.x> -337. and absf(-p.z-36.)>25.: return false
	var d = curve.get_closest_offset(p)
	var v = p-point(d)
	return Vector2(v.x,v.z).length()<half_width(d,v.dot(frame(d).x))+1.55

func bank_force(p,velocity):
	if p.x> -665. or absf(p.z-LAKE.y)>80.: return Vector3.ZERO
	var depth = 1.087-shoreline(p.x,p.z)
	if depth<=0.: return Vector3.ZERO
	var v = Vector2(p.x,p.z)-LAKE
	var outward = Vector3(v.x,0.,v.y*.63).normalized()
	return outward*minf(1.,depth*10.)*(12500.+4000.*maxf(0.,-velocity.dot(outward)))
