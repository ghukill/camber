extends RefCounted

# How the ’88 Corolla sounds. Another car brings its own copy of this file
# and names it in its specification.
# scripts/audio.gd keeps the road, trees and traffic, which every car shares.
const ENGINE = Vector3(0,.08,-1.48)
const PIPE = Vector3(-.51,-.29,2.16)
# Loops are drawn at this engine speed, then pitched to follow the crank.
const LOOP_RPM = 1200.
const LOOPS = ["motor","intake","valves","exhaust","fan","bearing"]
# These two are in the cabin with you. Nothing muffles them.
const VENTS = ["fan","bearing"]
# What reaches the driver’s seat, as low-pass cutoffs in Hz.
const FIREWALL = 760.
# A hard-worked engine comes through the firewall far more than an idling one.
const WORKING = 3000.
const GLASS = 1150.
# Small differences between the eight cam events in two turns of the crank.
const LASH = [1.,.71,.88,.64,.94,.76,.81,.58]

# One sample. Keep every frequency a whole number of cycles over two seconds.
func wave(kind,t,air):
	var a = TAU*t
	match kind:
		"motor":
			var phase = a*40+.046*sin(10*a)+.023*cos(3*a)
			return .35*sin(phase)+.22*sin(2*phase+.67)+.13*cos(phase*3)+.085*sin(phase*5)+.08*sin(1.5*phase)+air.low*.08
		"exhaust":
			# A softer second firing order, with uneven pulses at idle.
			var pulse = 40*a+.07*sin(10*a)+.03*sin(3*a)
			return (.34*sin(pulse+.45)+.27*sin(2*pulse-.5)+.09*cos(3*pulse)+.65*air.rumble)*(.84+.13*cos(10*a))
		"intake":
			return (.24*sin(120*a)+.17*sin(160*a+.6)+.13*cos(200*a)+.09*sin(280*a)+.51*air.low)*(.78+.2*cos(40*a))
		"valves":
			# Soft taps from the valve train over the hum of the block. This is
			# the part of the idle a small speaker can reproduce.
			var beat = t*80.
			var u = fmod(beat,1.)
			var tap = minf(1.,u*9.)*exp(-4.6*u)*LASH[int(beat)%8]
			return tap*(1.5*(air.mid-air.low)+.3*sin(320*a+.4))+.13*sin(160*a+.3)+.09*cos(240*a)+.04*sin(400*a+1.1)
		"fan":
			# A second low-pass stage softens the air coming through the vents.
			air.airflow += .095*(air.low-air.airflow)
			return air.airflow*.85+.022*sin(182*a)+.006*sin(364*a)
		"bearing":
			return .19*sin(397*a+.12*cos(a*2))+.047*sin(794*a)
	return 0.

# Cutoff at the firewall, from a muffled idle to a hard pull.
func firewall(rpm,gas):
	return lerpf(FIREWALL,WORKING,smoothstep(1300.,5200.,rpm)*(.45+.55*gas))

# Gain and pitch for each loop. Nose and tail fall off with distance from
# the engine and the exhaust. Fan runs from off at 0 to full at 1.
func mix(rpm,gas,fan,cabin,nose,tail):
	var turn = rpm/LOOP_RPM
	# The taps belong to the idle. Let the engine cover them as it climbs.
	var taps = 1.-.8*smoothstep(1.1,3.2,turn)
	return {
		"motor": [(.155+gas*.115) if cabin else (.39+gas*.08)*nose,turn],
		"intake": [(.04+gas*.26)*(1. if cabin else 1.48*nose),turn],
		"valves": [taps*(.32 if cabin else .66*nose),turn],
		"exhaust": [0. if cabin else (.31+.16*gas)*tail,turn],
		"fan": [fan*.23,.71+fan*.42],
		"bearing": [fan*(.012+.034*gas),.68+fan*.29+.02*turn+.035*gas],
	}
