extends "res://scripts/cars/voice.gd"

# How the Impreza sounds. The Forester’s burble from a smaller engine that has to
# work for it.
func _init():
	ENGINE = Vector3(0,-.06,-1.4)
	PIPE = Vector3(.5,-.3,2.18)
	FIREWALL = 800.
	GLASS = 1180.
	LIVE = {
		"redline":6250.,
		"uneven":[1.,.68,1.05,.72], "late":[0.,.11,.01,.1],
		"pulse":4.4, "crack":.0008, "gust":1., "pops":.004,
		"pipe":[.0152,.5,760.], "straight":.58, "muffler":[[96.,2.1,1.],[196.,2.4,.66]],
		"shut":820., "open":4600., "grit":[1.7,2.6], "exhaust":.43, "leak":.36,
		"airbox":[[158.,2.3,1.],[346.,2.8,.68]], "pull":.56,
		"block":[[140.,2.4,.7],[318.,3.,.74]], "body":.46,
		"tap":[1700.,.0017,.28], "lash":[1.,.72,.6,.9,.82,.66,.96,.62],
		"fan":0., "blades":0., "whine":.022,
		"level":[1.02,1.12,1.12],
		"starter":[132.,.064],
	}
	lope = .16
