extends "res://scripts/branch.gd"

# Highway stations at the two junctions. The first and last handles leave
# the highway square to its centre line, even when the stations change.
const START = 124.
const RETURN = 374.
# West/east X, elevation, northing (-Z), full running width in metres.
const KNOTS = [
	Vector4(9,35.6,127,5.8), Vector4(-25,38.7,117,5.4),
	Vector4(-68,41.3,93,5.2), Vector4(-92,44.5,42,4.9),
	Vector4(-127,49.,-24,5.3), Vector4(-187,53.6,-56,5.7),
	Vector4(-247,57.2,-28,5.), Vector4(-282,60.2,35,4.8),
	Vector4(-256,61.,84,5.1), Vector4(-188,62.8,133,5.3),
	Vector4(-123,68.1,149,5.1), Vector4(-92,68.7,178,6.4),
	Vector4(-118,65.6,210,5.2), Vector4(-191,58.4,222,4.7),
	Vector4(-255,52.3,264,4.6), Vector4(-304,53.8,324,5.),
	Vector4(-282,50.4,391,5.2), Vector4(-217,44.,439,5.6),
	Vector4(-151,39.3,440,5.1), Vector4(-117,36.2,405,4.8),
	Vector4(-96,33.7,365,5.), Vector4(-67,30.3,358,5.6)
]

const Heaves = preload("res://scripts/heaves.gd")
const OVERLOOK = 711.

func _init(road):
	super(road,START,RETURN,KNOTS)

func half_width(d,side=0.):
	# A car-width of extra gravel outside the high bend.
	var pullout = 2.45*(1.-smoothstep(6.,20.,absf(d-OVERLOOK))) if side>0. else 0.
	return super(d,side)+pullout

func shade(d):
	# Low branches on the climb, a long opening facing the inlet, then
	# a small clearing on the way back down.
	var sun = maxf(1.-smoothstep(22.,68.,absf(d-OVERLOOK)),1.-smoothstep(9.,39.,absf(d-995.)))
	return (.68+.1*sin(d*.071)-.56*sun)*smoothstep(4.,34.,minf(d,length-d))

func surface(d,lateral):
	var green = .35*smoothstep(.5,.96,sin(.043*d))*(1.-smoothstep(.04,.58,absf(lateral)))
	return Vector2(green,1.-green)

func bed(road,p,center,d,offset):
	var lateral = absf(offset)
	var grade = center.y+road.back_road_ripple(d)
	var rut = 1.-smoothstep(.06,.55,absf(lateral-.74))
	grade -= .018*lateral+.022*rut
	grade += .009*sin(p.x*1.8+p.z*2.7)
	# A handful of shallow washouts in one wheel track.
	var pit = absf(fposmod(d+13.*sin(d*.036),137.)-65.)
	grade -= .058*(1.-smoothstep(.15,1.2,pit))*rut*float(offset>0.)
	grade += Heaves.road(d,offset,41.,.21)*smoothstep(18.,34.,minf(d,length-d))
	return grade
