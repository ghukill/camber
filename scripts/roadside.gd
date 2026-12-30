extends "res://scripts/art.gd"

# Two occupied parcels on the whole route. Every object stays outside
# the travel lanes and the pull-offs.
func build(road,coast):
	var kiosk = Node3D.new()
	add_child(kiosk)
	kiosk.position = road.point(1245,11.6)
	kiosk.rotation.y = -1.25
	var siding = "365248"
	var trim = "c6b99f"
	var roof = "4c3331"
	mat(roof).metallic_specular = .06
	mat(roof).roughness = .88
	box(kiosk,Vector3(0,1.24,0),Vector3(4.4,3.14,3.26),siding)
	for i in 14:
		box(kiosk,Vector3(-2.06+i*.32,1.44,1.65),Vector3(.042,2.74,.062),"526657")
	for sign_x in [-1,1]:
		box(kiosk,Vector3(sign_x*2.17,1.42,1.66),Vector3(.15,2.85,.16),trim)
		box(kiosk,Vector3(sign_x*2.23,1.66,0),Vector3(.09,1.32,1.64),trim)
		box(kiosk,Vector3(sign_x*2.29,1.66,0),Vector3(.06,1.14,1.48),"101d25")
		box(kiosk,Vector3(sign_x*2.32,1.04,0),Vector3(.38,.095,1.94),trim)
		var slope = box(kiosk,Vector3(0,3.21,sign_x*.98),Vector3(5.14,.22,2.35),roof)
		slope.rotation.x = sign_x*.39
		var end = surface()
		for p in [Vector3(sign_x*2.2,2.77,-1.64),Vector3(sign_x*2.2,3.61,0),Vector3(sign_x*2.2,2.77,1.64)]:
			end.add_vertex(p)
		mesh_node(kiosk,finish_mesh(end),mat(siding))
	box(kiosk,Vector3(-.43,1.69,1.7),Vector3(2.51,1.6,.16),trim)
	for i in 11:
		box(kiosk,Vector3(-.43,1.05+i*.129,1.81),Vector3(2.32,.115,.11),"6f736b")
	box(kiosk,Vector3(-.43,.96,1.9),Vector3(2.98,.11,.62),trim)
	box(kiosk,Vector3(1.44,1.64,1.75),Vector3(.84,1.41,.09),"121b1f")
	for j in 5:
		box(kiosk,Vector3(1.43,2.14-.145*j,1.81),Vector3(.58-j*.036,.028,.015),trim)
	box(kiosk,Vector3(0,2.86,2.26),Vector3(4.32,.74,.17),"542820")
	letter(kiosk,"E S P R E S S O",Vector3(0,2.89,2.36),.0086,"ffc87c")
	box(kiosk,Vector3(-.36,1.71,1.9),Vector3(1.02,.36,.035),"152221").rotation.z = -.08
	letter(kiosk,"CLOSED",Vector3(-.36,1.71,1.94),.0046,"e1ceae").rotation.z = -.08
	for x in [-1.68,1.68]:
		box(kiosk,Vector3(x,2.45,2.3),Vector3(.19,.085,.16),"ffc685",2.8)
	var lamp = OmniLight3D.new()
	kiosk.add_child(lamp)
	lamp.position = Vector3(0,2.26,2.16)
	lamp.light_color = Color("ffa651")
	lamp.light_energy = .95
	lamp.omni_range = 3.4
	for i in 3:
		var s = 1230.9-i*.69
		var base = road.point(s,road.edge(s)-.35)
		var h = [1.19,1.32,1.1][i]
		var mount = road.frame(s).rotated(Vector3.BACK,.06*(i-1))
		box(self,base+mount.y*h*.46,Vector3(.11,h,.11),"796550").basis = mount
		var p = base+mount.y*h
		box(self,p,Vector3(.56,.266,.29),["806441","a1a4a0","466065"][i]).basis = mount
		box(self,p-mount.x*.284,Vector3(.03,.23,.26),"323636").basis = mount
		box(self,p+mount.z*.156,Vector3(.245,.053,.035),"a92e19").basis = mount
	var tangles = []
	for start in [701,1251]:
		var prev
		for i in 10:
			var s = start+i*1.64
			var p = road.point(s,6.55+.09*sin(i*2.),-.34)
			var post = box(self,p+Vector3.UP*.46,Vector3(.12,1.24,.13),"6a5944")
			post.rotation.z = .16*cos(i*.67)
			if prev and i!=6:
				for h in [.51,.86]:
					var bar = box(self,(p+prev)*.5+Vector3.UP*h,Vector3(.07,.12,p.distance_to(prev)+.08),"524636")
					bar.basis = Basis.looking_at(p-prev)
			prev = p
			for j in 6:
				var scale_factor = .91+.66*sin(.37*i+j*.28)
				var root = p+Vector3(-.32+.44*sin(j*7.),.12,-.31*j)
				tangles.append(Transform3D(Basis(Vector3.UP,i*1.7+j).scaled(Vector3.ONE*scale_factor),root))
	coast.batch(coast.frond,mat("37432a"),tangles,130)

func letter(parent,words,p,scale_factor,ink):
	var text = Label3D.new()
	text.text = words
	text.modulate = Color(ink)
	text.pixel_size = scale_factor
	text.font_size = 54
	text.position = p
	parent.add_child(text)
	return text
