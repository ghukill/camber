extends RefCounted

# How the Beretta sounds. A pushrod four with an iron block, busy and a bit
# coarse. The converter lets it moan at one note while the car catches up,
# then the revs fall away smoothly as each gear slides in.
# corolla_voice.gd explains each part.
const ENGINE = Vector3(0,.06,-1.6)
const PIPE = Vector3(-.45,-.3,2.44)
const LOOP_RPM = 1200.
const LOOPS = ["motor","intake","valves","exhaust","fan","bearing"]
const VENTS = ["fan","bearing"]
const FIREWALL = 720.
const WORKING = 2900.
const GLASS = 1040.
# Eight valves on long pushrods tick more than the Toyotas.
const LASH = [1.,.72,.9,.66,.96,.78,.84,.6]

# The live engine. corolla_voice.gd and scripts/engine.gd explain the parts.
const LIVE = {
	"redline":5650.,
	"uneven":[1.,.9,1.06,.93], "late":[0.,.016,-.01,.013],
	"pulse":4.5, "crack":.00085, "gust":1.1, "pops":.005,
	# One big muffler lies across the back.
	"pipe":[.0158,.5,700.], "straight":.56, "muffler":[[94.,2.,.95],[188.,2.4,.66]],
	"shut":800., "open":4200., "grit":[1.7,2.6], "exhaust":.42, "leak":.36,
	"airbox":[[152.,2.4,1.],[338.,2.8,.66]], "pull":.56,
	"block":[[132.,2.4,.7],[306.,3.,.75]], "body":.46,
	"tap":[1750.,.0017,.25], "lash":LASH,
	# An electric fan, and planetary gears that hum more than they whine.
	"fan":0., "blades":0., "whine":.022,
	"level":[1.02,1.12,1.12],
	"starter":[124.,.068],
}

func wave(kind,t,air):
	var a = TAU*t
	match kind:
		"motor":
			var phase = a*40+.03*sin(10*a)+.015*cos(3*a)
			return .38*sin(phase)+.24*sin(2*phase+.55)+.11*cos(phase*3)+.06*sin(phase*4+.9)+.05*sin(1.5*phase)+air.low*.07
		"exhaust":
			var pulse = 40*a+.05*sin(10*a)+.02*sin(3*a)
			return (.39*sin(pulse+.4)+.24*sin(2*pulse-.5)+.06*cos(3*pulse)+.6*air.rumble)*(.88+.09*cos(10*a))
		"intake":
			return (.28*sin(80*a+.3)+.22*sin(160*a+.6)+.1*cos(240*a)+.05*sin(320*a)+.5*air.low)*(.8+.18*cos(40*a))
		"valves":
			var beat = t*80.
			var u = fmod(beat,1.)
			var tap = minf(1.,u*11.)*exp(-5.4*u)*LASH[int(beat)%8]
			return tap*(1.2*(air.mid-air.low)+.22*sin(400*a+.4))+.11*sin(160*a+.3)+.09*cos(240*a)+.03*sin(480*a+1.1)
		"fan":
			air.airflow += .085*(air.low-air.airflow)
			return air.airflow*.9+.016*sin(166*a)+.005*sin(332*a)
		"bearing":
			return .18*sin(367*a+.12*cos(a*2))+.04*sin(734*a)
	return 0.

func firewall(rpm,gas):
	return lerpf(FIREWALL,WORKING,smoothstep(1400.,5000.,rpm)*(.4+.6*gas))

func mix(rpm,gas,fan,cabin,nose,tail):
	var turn = rpm/LOOP_RPM
	var taps = 1.-.84*smoothstep(1.,2.8,turn)
	return {
		"motor": [(.14+gas*.1) if cabin else (.35+gas*.08)*nose,turn],
		"intake": [(.03+gas*.23)*(1. if cabin else 1.5*nose),turn],
		"valves": [taps*(.27 if cabin else .58*nose),turn],
		"exhaust": [0. if cabin else (.28+.15*gas)*tail,turn],
		"fan": [fan*.23,.7+fan*.4],
		"bearing": [fan*(.011+.025*gas),.67+fan*.28+.02*turn],
	}
