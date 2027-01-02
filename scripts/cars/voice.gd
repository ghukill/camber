extends RefCounted

# What the later cars share in how they sound. Each one sets its numbers in
# _init. corolla_voice.gd explains each part, and scripts/engine.gd uses LIVE.
var ENGINE = Vector3(0,.05,-1.4)
var PIPE = Vector3(.5,-.28,2.3)
var LOOPS = ["motor","intake","valves","exhaust","fan","bearing"]
var VENTS = ["fan","bearing"]
var FIREWALL = 740.
var WORKING = 2700.
var GLASS = 1050.
var LIVE = {}
const LOOP_RPM = 1200.
# For the older loops: pulses a second at 1,200 rpm, how much slower roll of
# the crank is in them, and the level in the cabin and outside.
var beat = 40.
var lope = .06
var bulk = 1.
# The turbo, if there is one. Blow is set while you drive. Hiss is how loudly
# it spins and sigh is the air let go when you lift.
var blow = 0.
var held = 0.
var sigh = 0.
var hiss = 0.
var pitch = 1.

func turbocharged(level,at):
	LOOPS = LOOPS+["whistle","sigh"]
	VENTS = VENTS+["whistle","sigh"]
	hiss = level
	pitch = at

func wave(kind,t,air):
	var a = TAU*t
	match kind:
		"motor":
			var phase = a*beat+lope*sin(10*a)+lope*.6*sin(20*a+.8)
			return .36*sin(phase)+.24*sin(2*phase+.55)+.12*cos(phase*3)+.07*sin(phase*4+.9)+lope*1.4*sin(20*a)+air.low*.07
		"exhaust":
			var pulse = beat*a+lope*sin(10*a)+lope*.6*sin(20*a)
			return (.4*sin(pulse+.4)+.23*sin(2*pulse-.5)+lope*1.5*sin(20*a+.3)+.05*cos(3*pulse)+.6*air.rumble)*(.88+.09*cos(10*a))
		"intake":
			return (.28*sin(2*beat*a+.3)+.22*sin(4*beat*a+.6)+.1*cos(6*beat*a)+.52*air.low)*(.78+.18*cos(beat*a))
		"valves":
			var knocks = t*2.*beat
			var u = fmod(knocks,1.)
			var tap = minf(1.,u*10.)*exp(-5.*u)*LIVE.lash[int(knocks)%LIVE.lash.size()]
			return tap*(1.2*(air.mid-air.low)+.22*sin(400*a+.4))+.1*sin(160*a+.3)+.08*cos(240*a)+.04*sin(480*a+1.1)
		"fan":
			air.airflow += .08*(air.low-air.airflow)
			return air.airflow*.92+.016*sin(154*a)+.006*sin(308*a)
		"bearing": return .18*sin(347*a+.13*cos(a*2))+.04*sin(694*a)
		"whistle": return .3*sin(2400*a+.4*sin(3*a))+.07*sin(4800*a+.3)+.24*(air.n-air.mid)
		"sigh": return .7*(air.mid-air.low)+.3*(air.n-air.mid)
	return 0.

func firewall(rpm,gas):
	return lerpf(FIREWALL,WORKING,smoothstep(1100.,LIVE.redline*.85,rpm)*(.4+.6*gas))

func mix(rpm,gas,fan,cabin,nose,_tail):
	var turn = rpm/LOOP_RPM
	var taps = 1.-.84*smoothstep(.9,2.6,turn)
	var levels = {
		"motor": [((.13+gas*.09) if cabin else (.32+gas*.08)*nose)*bulk,turn],
		"intake": [(.025+gas*.2)*(1. if cabin else 1.5*nose),turn],
		"valves": [taps*(.28 if cabin else .6*nose),turn],
		"exhaust": [0. if cabin else (.27+.15*gas)*_tail*bulk,turn],
		"fan": [fan*.24,.69+fan*.4],
		"bearing": [fan*(.011+.02*gas),.67+fan*.28+.02*turn],
	}
	if hiss>0.:
		# It falls away in a breath when you lift.
		sigh = maxf(sigh*.94,clampf((held-blow)*9.,0.,1.)*held)
		held = lerpf(held,blow,.12)
		var near = .55 if cabin else nose
		levels.whistle = [hiss*near*blow*blow,pitch*(.5+.75*blow+.12*turn/4.)]
		levels.sigh = [hiss*near*1.4*sigh,pitch*(.6+.5*held)]
	return levels
