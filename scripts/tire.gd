extends RefCounted

# Grip from slip, after the TMeasy handling model by Georg Rill. A tire
# climbs to a peak, then settles to a sliding value. Pavement peaks early
# and lets go. Loose ground builds slowly. A spinning tire bites at first,
# then polishes the hole it dug. Lift, roll onto fresh ground and it bites again.
enum {PEAK,SLIDE,SPIN,AT,SHAPE}
# Best grip, grip when locked or sideways, grip once it has spun a while,
# slip at the peak, and how sharply it builds (2 is the softest).
const DRY = [1.,.8,.82,.13,2.2]
const WET = [.8,.62,.64,.12,2.2]
const GRAVEL = [.66,.35,.51,.27,3.4]
const DIRT = [.69,.34,.53,.25,3.4]
const GRASS = [.63,.35,.47,.25,3.2]
const NEEDLES = [.6,.34,.45,.27,3.2]
const MUD = [.56,.3,.44,.36,3.]
# A Peninsula wagon wears winter tires.
const SNOW = [.6,.22,.43,.3,3.2]
const SLUSH = [.5,.2,.37,.32,3.]
# Load on a tire of the parked car. Grip per newton fades a little above it.
const LOAD = 2500.
const SIDEWAYS = 1.15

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
			var soil = [0.,0.,0.,0.,0.]
			for i in 5: soil[i] = (DIRT[i]*contact.dirt+NEEDLES[i]*contact.needles+MUD[i]*contact.mud)/loose
			toward(mix,soil,minf(loose,1.))
		var cover = contact.cover_fraction()
		if cover>0.:
			toward(mix,SNOW,cover)
			toward(mix,SLUSH,cover*contact.slush)
			# A packed track rolls easily and polishes up.
			for i in [PEAK,SLIDE,SPIN]: mix[i] *= 1.-.13*cover*contact.pressed
	return mix

# Force along and across the tread, in newtons. Speeds are at the contact
# patch, with along positive forward and tread the speed of the rubber.
# Dug runs from 0 on fresh ground to 1 in a polished hole.
static func force(on,load_n,along,across,tread,dug):
	if load_n<=0.: return Vector2.ZERO
	var peak = load_n*on[PEAK]*clampf(1.-.07*(load_n/LOAD-1.),.78,1.07)
	# The floor keeps the last walking pace steady, and a hard landing stable.
	var pace = maxf(maxf(absf(along),absf(tread)),maxf(2.8,peak*.00086))
	var slip = Vector2(tread-along,-across/SIDEWAYS)/(pace*on[AT])
	var amount = slip.length()
	if amount<.00001: return Vector2.ZERO
	var direction = slip/amount
	var pull
	if amount<1.:
		pull = peak*on[SHAPE]*amount/(1.+amount*(amount+on[SHAPE]-2.))
	else:
		# Only power along the tread bites. Sliding sideways never does.
		var driven = smoothstep(0.,.5,(absf(tread)-absf(along))/pace)*direction.x*direction.x
		var settled = lerpf(on[SLIDE],lerpf(on[PEAK],on[SPIN],dug),driven)/on[PEAK]
		pull = peak*lerpf(1.,settled,smoothstep(1.,minf(4.5,.95/on[AT]),amount))
	return direction*pull

# How the ground under one tire changes over dt. Spinning polishes it, and
# rolling forward finds fresh ground, even while the tire still spins.
static func wear(dug,along,tread,dt):
	var spin = smoothstep(.8,4.,absf(tread-along))
	return clampf(dug+dt*(3.2*spin-.11*absf(along)-(1.-spin)*(2.5+absf(along))),0.,1.)
