extends RefCounted

# Rain on the windshield. Drops land, the blades push them away, and the
# corners they don't reach stay covered. Sizes and places are in the same
# 1600 by 900 the dash is drawn in.
const PIVOTS = [Vector2(297,652),Vector2(1014,652)]
const REST = deg_to_rad(-4.)
const TOP = deg_to_rad(-97.)
const INNER = 110.
const OUTER = 574.
const MOST = 620
var beads = PackedVector3Array()
var luck = RandomNumberGenerator.new()
var due = 0.
var angle = REST

func _init(): luck.seed = 1996

func update(weather,speed,dt):
	var before = angle
	angle = lerpf(REST,TOP,weather.sweep)
	# More of it finds the glass the faster you go.
	due += weather.rain*(130.+9.*minf(speed,30.))*dt
	while due>=1.:
		due -= 1.
		var bead = Vector3(luck.randf()*1600.,luck.randf()*640.,luck.randf_range(.8,3.4)*(.7+.5*weather.rain))
		if beads.size()<MOST: beads.append(bead)
		else: beads[luck.randi()%MOST] = bead
	if before!=angle:
		var lo = minf(before,angle)-.02
		var hi = maxf(before,angle)+.02
		for i in range(beads.size()-1,-1,-1):
			for pivot in PIVOTS:
				var x = beads[i].x-pivot.x
				var y = beads[i].y-pivot.y
				var far = x*x+y*y
				if far<INNER*INNER or far>OUTER*OUTER: continue
				var a = atan2(y,x)
				if a<lo or a>hi: continue
				beads[i] = beads[-1]
				beads.resize(beads.size()-1)
				break
	elif weather.rain<=0. and not beads.is_empty() and luck.randf()<dt*9.:
		# They dry up, or blow off.
		beads.resize(beads.size()-1)

func moving(): return angle<REST-.002
