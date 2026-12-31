extends RefCounted

# How the Camry sounds. The same four beats as the Corolla, but a bigger,
# smoother engine behind more sound deadening. It hums where the Corolla
# buzzes, until the second half of the tachometer.
# corolla_voice.gd explains each part.
const ENGINE = Vector3(0,.06,-1.6)
const PIPE = Vector3(.44,-.27,2.3)
const LOOP_RPM = 1200.
const LOOPS = ["motor","intake","valves","exhaust","fan","bearing"]
const VENTS = ["fan","bearing"]
const FIREWALL = 660.
const WORKING = 2650.
const GLASS = 980.
# Sixteen small valves work in pairs, quieter and more even than eight.
const LASH = [1.,.84,.93,.8,.96,.86,.9,.78]

# The live engine. corolla_voice.gd and scripts/engine.gd explain the parts.
const LIVE = {
	"redline":6400.,
	"uneven":[1.,.94,1.03,.96], "late":[0.,.01,-.006,.008],
	"pulse":4.1, "crack":.00075, "gust":1., "pops":.004,
	# A longer pipe with a second muffler ahead of the back axle.
	"pipe":[.0146,.46,740.], "straight":.52, "muffler":[[106.,2.1,.85],[214.,2.5,.6]],
	"shut":760., "open":4400., "grit":[1.4,2.3], "exhaust":.4, "leak":.34,
	# One long runner to each cylinder gives it a throatier pull.
	"airbox":[[168.,2.5,1.],[372.,3.,.6]], "pull":.58,
	"block":[[150.,2.5,.6],[352.,3.2,.65]], "body":.4,
	"tap":[1900.,.0015,.2], "lash":LASH,
	# An electric fan. Two more gears turning in the transaxle.
	"fan":0., "blades":0., "whine":.034,
	"level":[1.02,1.12,1.12],
	"starter":[112.,.066],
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
