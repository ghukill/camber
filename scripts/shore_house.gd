extends "res://scripts/art.gd"

# A single clearing. Keep the windows smaller than the pools of headlight
# on the road so the house appears only briefly between the trees.
func build(road):
	var home = Node3D.new()
	add_child(home)
	home.position = road.point(700,15,.03)
	home.rotation.y = -1.46
	var trim = "a79a81"
	var cedar = "553936"
	var roof = "24222a"
	mat(roof).metallic_specular = .035
	mat(roof).roughness = .91
	box(home,Vector3(0,1.24,0),Vector3(10,4.25,6),cedar)
	for i in 14:
		box(home,Vector3(0,.23*i+.21,3.015),Vector3(10,.028,.03),"2a1c1d")
	for side in [-1,1]:
		var slab = box(home,Vector3(0,4.,side*1.74),Vector3(11,.21,4.02),roof)
		slab.rotation.x = side*.44
		var face = surface()
		for corner in [Vector3(side*5,3.3,3.0),Vector3(side*5,4.78,0),Vector3(side*5,3.3,-3.0)]:
			face.add_vertex(corner)
		mesh_node(home,finish_mesh(face),mat(cedar))
		box(home,Vector3(4.96*side,1.62,3.05),Vector3(.11,3.24,.13),trim)
		for x in [-.7,.7]:
			box(home,Vector3(side*5.02,1.86,x),Vector3(.04,1.01,1.26),"f89442",.37 if side==1 else .10)
	box(home,Vector3(-3.4,4.7,-.35),Vector3(.67,2.3,.81),"3f302e")
	box(home,Vector3(-3.4,5.9,-.35),Vector3(.8,.13,.95),roof)
	for x in [-3.14,2.94]:
		box(home,Vector3(x,1.79,3.06),Vector3(2.51,1.54,.1),trim)
		for i in 3:
			for j in 2:
				box(home,Vector3(x+.78*(i-1),1.46+.67*j,3.119),Vector3(.73,.61,.023),"ffac58",.72 if x<0 else .27)
	box(home,Vector3(-.23,1.36,3.08),Vector3(1.23,2.42,.11),"233433")
	box(home,Vector3(-.23,1.94,3.15),Vector3(.68,.73,.04),"ffbc75",.8)
	box(home,Vector3(-.23,.1,3.78),Vector3(4.55,.32,1.56),"503c30")
	box(home,Vector3(.81,2.44,3.24),Vector3(.17,.32,.21),"ffb565",4.)
	var porch = OmniLight3D.new()
	home.add_child(porch)
	porch.position = Vector3(.81,2.45,3.68)
	porch.light_color = Color("ff9e49")
	porch.light_energy = 2.6
	porch.omni_range = 4.
	# A half-drawn curtain and a darker end window.
	for x in [-4.1,-2.24,2.1,3.85]:
		box(home,Vector3(x,1.79,3.138),Vector3(.41,1.32,.012),"9f583c",.3)
	var mail = road.point(689,4.92)
	box(self,mail+Vector3.UP*.52,Vector3(.13,1.12,.14),"86765e")
	box(self,mail+Vector3.UP*1.16,Vector3(.56,.29,.28),"89918b")
	box(self,mail+Vector3(-.29,1.16,0),Vector3(.04,.29,.3),"34343c")
	box(self,mail+Vector3(-.08,1.29,.16),Vector3(.045,.32,.03),"b23320")
	box(self,mail+Vector3(-.02,1.44,.16),Vector3(.15,.09,.03),"b23320")
	var lines = surface()
	var previous
	for s in [620,658,696,734,772]:
		var base = road.point(s,6.45,-1.6)
		var top = base+Vector3.UP*10.
		box(self,base+Vector3.UP*5.,Vector3(.23,10.,.23),"342a25")
		box(self,top-Vector3.UP*.35,Vector3(2.1,.13,.17),"453629")
		for side in [-1,1]:
			var pin = Vector3(side*.87,-.18,0)
			box(self,top+pin,Vector3(.105,.25,.105),"3d4651")
			if previous:
				var start = previous+pin
				for i in range(1,15):
					var u = i/14.
					var end = previous.lerp(top,u)+pin-Vector3.UP*(3.3*u*(1.-u))
					quad(lines,start,end,end+Vector3.UP*.037,start+Vector3.UP*.037)
					start = end
		previous = top
	mesh_node(self,lines.commit(),mat("12141c"))
