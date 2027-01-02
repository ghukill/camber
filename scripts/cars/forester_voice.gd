extends "res://scripts/cars/voice.gd"

# How the Forester sounds. Two cylinders lie on each side, and the pipes from one
# side are longer than the other. So the beats arrive in uneven pairs, and it
# burbles.
func _init():
	ENGINE = Vector3(0,-.06,-1.45)
	PIPE = Vector3(.55,-.3,2.2)
	FIREWALL = 720.
	GLASS = 1080.
	LIVE = {
		"redline":6250.,
		"uneven":[1.,.62,1.06,.66], "late":[0.,.13,.01,.12],
		"pulse":4., "crack":.0009, "gust":1., "pops":.005,
		"pipe":[.0168,.5,660.], "straight":.56, "muffler":[[84.,2.1,1.05],[176.,2.4,.64]],
		"shut":720., "open":4100., "grit":[1.8,2.7], "exhaust":.37, "leak":.32,
		"airbox":[[138.,2.3,1.],[310.,2.8,.64]], "pull":.54,
		"block":[[126.,2.4,.72],[290.,3.,.7]], "body":.46,
		"tap":[1550.,.0018,.24], "lash":[1.,.7,.62,.9,.8,.66,.94,.6],
		"fan":0., "blades":0., "whine":.03,
		"level":[1.02,1.12,1.14],
		"starter":[130.,.066],
	}
	lope = .2
	bulk = 1.05
