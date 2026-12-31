extends RefCounted

# Grip from slip, after the TMeasy handling model by Georg Rill. A tire
# climbs to a peak, then settles to a sliding value. Pavement peaks early
# and lets go. Loose ground builds slowly, and a tire that is driven hard
# digs in and keeps pulling, while one that is locked skates on top.
enum {PEAK,SLIDE,SPIN,AT,SHAPE}
# Best grip, grip when locked or sideways, grip when spinning under power,
# slip at the peak, and how sharply it builds (2 is the softest).
const DRY = [1.,.8,.82,.13,2.2]
const WET = [.8,.62,.64,.12,2.2]
const GRAVEL = [.66,.35,.74,.27,3.4]
const DIRT = [.72,.35,.8,.25,3.4]
const GRASS = [.58,.36,.66,.25,3.2]
const NEEDLES = [.54,.34,.6,.27,3.2]
const MUD = [.44,.32,.54,.38,3.]
# A Peninsula wagon wears winter tires.
const SNOW = [.5,.23,.56,.3,3.2]
const SLUSH = [.42,.21,.48,.32,3.]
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
static func force(on,load_n,along,across,tread):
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
		# Only power along the tread digs. Sliding sideways never does.
		var digging = smoothstep(0.,.5,(absf(tread)-absf(along))/pace)*direction.x*direction.x
		var settled = lerpf(on[SLIDE],on[SPIN],digging)/on[PEAK]
		pull = peak*lerpf(1.,settled,smoothstep(1.,minf(4.5,.95/on[AT]),amount))
	return direction*pull
