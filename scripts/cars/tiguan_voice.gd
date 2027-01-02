extends "res://scripts/cars/voice.gd"

# How the Tiguan sounds. Mostly it doesn’t. A smooth hum a long way off, and a
# little rush of air when you lean on it.
func _init():
	ENGINE = Vector3(0,.05,-1.5)
	PIPE = Vector3(.6,-.33,2.36)
	FIREWALL = 520.
	WORKING = 1900.
	GLASS = 720.
	LIVE = {
		"redline":6250.,
		"uneven":[1.,.97,1.03,.98], "late":[0.,.005,-.004,.005],
		"pulse":4., "crack":.0011, "gust":.9, "pops":.01,
		"pipe":[.017,.4,540.], "straight":.46, "muffler":[[88.,2.,.95],[178.,2.3,.55]],
		"shut":560., "open":3300., "grit":[1.5,2.6], "exhaust":.4, "leak":.26,
		"airbox":[[146.,2.3,.9],[320.,2.8,.6]], "pull":.48,
		"block":[[136.,2.4,.6],[308.,3.,.62]], "body":.36,
		"tap":[2100.,.0012,.2], "lash":[1.,.9,.94,.88,.98,.9,.92,.87],
		"fan":0., "blades":0., "whine":.01,
		"level":[.86,1.,1.05],
		"starter":[150.,.045],
	}
	bulk = .8
	turbocharged(.07,1.15)
