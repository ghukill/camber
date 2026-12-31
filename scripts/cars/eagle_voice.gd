extends RefCounted

# How the Eagle sounds. A big, slow, long-stroke six. It murmurs at idle,
# then moans through the carburetor when you lean on it. Three pulses for
# each turn of the crank, evenly spaced, so it never lopes like a four.
# corolla_voice.gd explains each part.
const ENGINE = Vector3(0,.05,-1.42)
const PIPE = Vector3(-.5,-.2,2.2)
const LOOP_RPM = 1200.
const LOOPS = ["motor","intake","valves","exhaust","fan","bearing"]
const VENTS = ["fan","bearing"]
# More sound deadening than the Corolla, and more engine to deaden.
const FIREWALL = 740.
const WORKING = 2600.
const GLASS = 1050.
# Twelve hydraulic lifters. Two of them could do with an oil change.
const LASH = [.72,.6,.66,1.,.58,.7,.63,.74,.59,.9,.64,.69]

# The live engine. corolla_voice.gd and scripts/engine.gd explain the parts.
const LIVE = {
	"redline":4800.,
	"uneven":[1.,.93,1.05,.88,1.03,.95], "late":[0.,.014,-.008,.02,-.01,.012],
	"pulse":3.7, "crack":.0009, "gust":.9, "pops":.012,
	# A long pipe of bigger bore. The body is here, not in a sub-bass tone
	# that no speaker would play at 650 rpm.
	"pipe":[.0163,.5,620.], "straight":.55, "muffler":[[88.,2.,.95],[176.,2.4,.6]],
	"shut":650., "open":3400., "grit":[1.8,3.], "exhaust":.42, "leak":.4,
	"airbox":[[118.,2.2,1.05],[268.,2.8,.6]], "pull":.6,
	"block":[[124.,2.4,.6],[300.,3.,1.]], "body":.44,
	"tap":[1150.,.0023,.34], "lash":LASH,
	# A big steel fan bolted to the front of the engine.
	"fan":.24, "blades":2.33, "whine":.014,
	# Levels from the seat, at the hood and at the tailpipe.
	"level":[1.,1.1,1.1],
	"starter":[118.,.075],
}

func wave(kind,t,air):
	var a = TAU*t
	match kind:
		"motor":
			# Firing order at 60 Hz, with the slow roll of the crank under it.
			var phase = a*60+.05*sin(10*a)+.03*sin(20*a+.8)
			return .34*sin(phase)+.24*sin(2*phase+.5)+.15*cos(3*phase)+.1*sin(4*phase+1.1)+.05*sin(6*phase)+.12*sin(30*a+.4)+.07*sin(20*a)+air.low*.07
		"exhaust":
			var pulse = 60*a+.06*sin(10*a)+.04*sin(20*a)
			return (.4*sin(pulse+.3)+.22*sin(2*pulse-.6)+.1*sin(.5*pulse)+.05*cos(3*pulse)+.6*air.rumble)*(.88+.08*cos(10*a)+.04*cos(20*a+.5))
		"intake":
			# Air drawn hard through two barrels under a big round lid.
			return (.27*sin(60*a+.2)+.24*sin(120*a+.9)+.14*sin(180*a)+.08*cos(240*a)+.56*air.low)*(.76+.2*cos(60*a)+.05*cos(10*a))
		"valves":
			var beat = t*120.
			var u = fmod(beat,1.)
			var tap = minf(1.,u*7.)*exp(-4.2*u)*LASH[int(beat)%12]
			return tap*(1.25*(air.mid-air.low)+.2*sin(420*a+.4))+.09*sin(240*a+.3)+.1*cos(360*a)+.06*sin(480*a+1.1)
		"fan":
			air.airflow += .08*(air.low-air.airflow)
			return air.airflow*.92+.018*sin(148*a)+.006*sin(296*a)
		"bearing":
			return .19*sin(331*a+.14*cos(a*2))+.04*sin(662*a)
	return 0.

func firewall(rpm,gas):
	return lerpf(FIREWALL,WORKING,smoothstep(1000.,3900.,rpm)*(.4+.6*gas))

func mix(rpm,gas,fan,cabin,nose,tail):
	var turn = rpm/LOOP_RPM
	var taps = 1.-.85*smoothstep(.8,2.2,turn)
	# The six turns so slowly that it needs a little more level at the bottom.
	var low = 1.+.35*(1.-smoothstep(.5,1.6,turn))
	return {
		"motor": [((.112+gas*.075) if cabin else (.29+gas*.07)*nose)*low,turn],
		"intake": [(.02+gas*.17)*(1. if cabin else 1.6*nose),turn],
		"valves": [taps*(.38 if cabin else .78*nose),turn],
		"exhaust": [0. if cabin else (.25+.15*gas)*tail*low,turn],
		"fan": [fan*.25,.68+fan*.4],
		"bearing": [fan*(.012+.02*gas),.66+fan*.27+.03*turn],
	}
