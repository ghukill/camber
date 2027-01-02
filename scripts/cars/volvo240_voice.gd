extends "res://scripts/cars/voice.gd"

# How the 240 sounds. A slow, heavy iron four with a deep, even note and a tappet
# or two. It drones, and after a while you miss it.
func _init():
	ENGINE = Vector3(0,.05,-1.5)
	PIPE = Vector3(-.5,-.27,2.43)
	FIREWALL = 760.
	LIVE = {
		"redline":5550.,
		"uneven":[1.,.92,1.05,.95], "late":[0.,.012,-.008,.01],
		"pulse":4., "crack":.0009, "gust":1., "pops":.006,
		"pipe":[.0172,.52,640.], "straight":.56, "muffler":[[82.,2.1,1.],[168.,2.4,.66]],
		"shut":700., "open":3700., "grit":[1.75,2.7], "exhaust":.43, "leak":.38,
		"airbox":[[132.,2.3,1.],[298.,2.8,.62]], "pull":.54,
		"block":[[118.,2.4,.72],[284.,3.,.8]], "body":.46,
		"tap":[1400.,.002,.3], "lash":[1.,.66,.9,.62,.96,.72,.82,.6],
		# A belt-driven fan, always turning.
		"fan":.15, "blades":1.9, "whine":.018,
		"level":[1.02,1.12,1.12],
		"starter":[120.,.075],
	}
