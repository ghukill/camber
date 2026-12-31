extends RefCounted

# Grip from slip, after the TMeasy handling model by Georg Rill. A tire
# climbs to a peak, then settles to a sliding value. Pavement peaks early
# and lets go. Loose ground builds slowly. A spinning tire bites at first,
# then polishes the hole it dug. Lift, roll onto fresh ground and it bites again.
enum {PEAK,SLIDE,SPIN,AT,SHAPE,HOLD,BUMP}
# Best grip, grip when locked or sideways, grip once it has spun a while,
# slip at the peak, and how sharply it builds (2 is the softest). Then the
# grip of a locked tire at a crawl, with the weight of the car pressing it
# into the ground, and the height in metres of bumps too small for the mesh.
const DRY = [1.12,.864,.886,.13,2.2,1.142,0.]
const WET = [.896,.67,.691,.12,2.2,.941,0.]
const GRAVEL = [.726,.35,.562,.27,3.4,.874,.006]
const DIRT = [.759,.34,.583,.25,3.4,.915,.009]
const GRASS = [.693,.35,.54,.25,3.2,.894,.014]
const NEEDLES = [.71,.34,.508,.27,3.2,.853,.01]
const MUD = [.66,.3,.492,.36,3.,.811,.009]
# A Peninsula wagon wears winter tires.
const SNOW = [.71,.22,.487,.3,3.2,.728,.006]
const SLUSH = [.58,.2,.417,.32,3.,.624,.006]
# Load on a tire of the parked car. Grip per newton fades a little above it.
const LOAD = 2500.
const SIDEWAYS = 1.15
# Ground speed in m/s where a sliding tire has lost half its low-speed bite.
const SKIM = 6.
# The same for a wheel held back by the foot brake. It plows straight ahead
# and piles the ground up in front of it, so it bites from higher speeds.
# The parking brake gets none of this. Its tires skate, and the tail comes out.
const PLOW = 14.
# How much more it can hold than a rolling tire, at a crawl.
const GRAB = .32

static func toward(a,b,weight):
	for i in a.size(): a[i] = lerpf(a[i],b[i],weight)

# What one tire is standing on. Layers match the ones the terrain blends.
static func surface(contact,gravel,grass,wetness):
	var mix = DRY.duplicate()
	toward(mix,WET,wetness)
	toward(mix,GRAVEL,gravel)
	toward(mix,GRASS,grass)
	if contact:
		var loose = contact.loose()
		if loose>.001:
			var soil = DIRT.duplicate()
			for i in soil.size(): soil[i] = (DIRT[i]*contact.dirt+NEEDLES[i]*contact.needles+MUD[i]*contact.mud)/loose
			toward(mix,soil,minf(loose,1.))
		var cover = contact.cover_fraction()
		if cover>0.:
			toward(mix,SNOW,cover)
			toward(mix,SLUSH,cover*contact.slush)
			# A packed track rolls easily and polishes up.
			for i in [PEAK,SLIDE,SPIN]: mix[i] *= 1.-.13*cover*contact.pressed
	return mix

# How firmly the car sits on the ground, from 1 at rest toward 0 at speed.
# Slow tires press in and key to it. Fast ones skim over the top.
static func settled(speed):
	return 1./(1.+speed*speed/(SKIM*SKIM))

# Grip of a locked tire at this speed, and the most it can reach first.
static func skid(on,speed):
	return lerpf(on[SLIDE],on[HOLD],settled(speed))

static func best(on,speed):
	return lerpf(on[PEAK],maxf(on[PEAK],on[HOLD]*1.04),settled(speed))

# Clumps, stones and washboard under one wheel. Fixed in the world, so the
# front and rear tires meet the same bump.
static func bump(on,p):
	if on[BUMP]<=0.: return 0.
	var lumps = sin(p.x*4.1+1.9*sin(p.z*.83))*sin(p.z*3.7+1.6*sin(p.x*1.07))
	return on[BUMP]*(lumps+.6*sin(p.x*1.63-p.z*1.21)*cos(p.z*1.93+p.x*.47))

# Force along and across the tread, in newtons. Speeds are at the contact
# patch, with along positive forward and tread the speed of the rubber.
# Dug runs from 0 on fresh ground to 1 in a polished hole. Pedal is the foot
# brake, from 0 to 1.
static func force(on,load_n,along,across,tread,dug,rated=LOAD,pedal=0.):
	if load_n<=0.: return Vector2.ZERO
	var weight = load_n*clampf(1.-.07*(load_n/rated-1.),.78,1.07)
	# The floor keeps the last walking pace steady, and a hard landing stable.
	var pace = maxf(maxf(absf(along),absf(tread)),maxf(2.8,weight*on[PEAK]*.00086))
	var slip = Vector2(tread-along,-across/SIDEWAYS)/(pace*on[AT])
	var amount = slip.length()
	if amount<.00001: return Vector2.ZERO
	var direction = slip/amount
	var speed = Vector2(along,across).length()
	# Power along the tread tears at the surface, so it gets less of the bite
	# that weight gives a rolling, braking or sideways tire.
	var driven = smoothstep(0.,.16,(absf(tread)-absf(along))/pace)*direction.x*direction.x
	var sit = settled(speed)
	var firm = lerpf(on[PEAK],maxf(on[PEAK],on[HOLD]*1.04),sit)
	var fresh = lerpf(on[PEAK],firm,.1)
	var peak = weight*lerpf(firm,fresh,driven)
	var plow = 0.
	var dig = 0.
	if pedal>0.:
		plow = pedal*smoothstep(0.,.16,(absf(along)-absf(tread))/pace)*direction.x*direction.x
		dig = 1./(1.+pow(speed/PLOW,4))
		peak = lerpf(peak,(1.+GRAB*dig)*weight*lerpf(on[PEAK],maxf(on[PEAK],on[HOLD]*1.04),dig),plow)
	if amount<1.:
		return direction*peak*on[SHAPE]*amount/(1.+amount*(amount+on[SHAPE]-2.))
	var after = weight*lerpf(lerpf(on[SLIDE],on[HOLD],sit),lerpf(fresh,on[SPIN],dug),driven)
	if plow>0.: after = lerpf(after,(1.+GRAB*dig)*weight*lerpf(on[SLIDE],on[HOLD],dig),plow)
	return direction*lerpf(peak,after,smoothstep(1.,minf(4.5,.95/on[AT]),amount))

# How the ground under one tire changes over dt. Spinning polishes it, and
# rolling forward finds fresh ground, even while the tire still spins.
static func wear(dug,along,tread,dt):
	var spin = smoothstep(.8,4.,absf(tread-along))
	return clampf(dug+dt*(3.8*spin-.11*absf(along)-(1.-spin)*(2.5+absf(along))),0.,1.)
