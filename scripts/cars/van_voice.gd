extends "res://scripts/cars/voice.gd"

# How the van sounds. Eight big cylinders a few inches from your knee, under a
# carpeted cover. Two fire in a row on one side, twice every cycle, and that is the
# lope everybody knows.
func _init():
	ENGINE = Vector3(0,.1,-1.35)
	PIPE = Vector3(.72,-.36,2.5)
	# There is no firewall to speak of.
	FIREWALL = 1050.
	WORKING = 3400.
	GLASS = 1200.
	LIVE = {
		"redline":4650.,
		"uneven":[1.,.72,1.04,.98,.7,1.02,.74,.94], "late":[0.,.03,-.01,.0,.035,-.01,.03,.0],
		"pulse":3., "crack":.001, "gust":.85, "pops":.016,
		"pipe":[.0188,.5,560.], "straight":.55, "muffler":[[72.,2.,1.05],[146.,2.3,.7]],
		"shut":560., "open":3200., "grit":[1.9,3.1], "exhaust":.52, "leak":.5,
		# A four-barrel under a lid like a dustbin’s.
		"airbox":[[104.,2.1,1.1],[236.,2.7,.66]], "pull":.68,
		"block":[[104.,2.4,.72],[246.,3.,.95]], "body":.5,
		"tap":[1100.,.0024,.26], "lash":[.8,.62,.7,1.,.6,.72,.66,.9,.62,.74,.6,.84,.66,.7,.58,.76],
		"fan":.3, "blades":2.2, "whine":.014,
		"level":[1.,1.12,1.12],
		"starter":[112.,.085],
	}
	beat = 80.
	lope = .14
	bulk = .95
