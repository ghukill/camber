extends "res://scripts/cars/voice.gd"

# How the 940 sounds. The same iron four as the 240, smoother and further away,
# until the turbo breathes in.
func _init():
	ENGINE = Vector3(0,.05,-1.5)
	PIPE = Vector3(-.5,-.28,2.5)
	FIREWALL = 690.
	GLASS = 980.
	LIVE = {
		"redline":5750.,
		"uneven":[1.,.95,1.04,.97], "late":[0.,.008,-.006,.008],
		"pulse":3.7, "crack":.001, "gust":1.15, "pops":.007,
		# The turbo sits in the pipe and takes the edge off every pulse.
		"pipe":[.0176,.44,560.], "straight":.5, "muffler":[[86.,2.,1.],[172.,2.3,.6]],
		"shut":620., "open":3600., "grit":[1.6,3.], "exhaust":.35, "leak":.3,
		"airbox":[[126.,2.2,1.05],[276.,2.7,.66]], "pull":.6,
		"block":[[122.,2.4,.66],[296.,3.,.72]], "body":.43,
		"tap":[1450.,.0019,.2], "lash":[1.,.74,.9,.7,.94,.78,.84,.7],
		"fan":.12, "blades":1.9, "whine":.016,
		"level":[1.02,1.12,1.14],
		"starter":[120.,.07],
	}
	turbocharged(.13,.8)
