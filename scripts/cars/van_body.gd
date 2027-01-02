extends "res://scripts/cars/coach.gd"

# The panel van, drawn from the player’s old slides. Charcoal that goes blue under
# a gray sky, no glass behind the doors, silver bumpers and rally wheels, and
# the spare on a bracket on the back door.
const GAP = "151b21"
const TIE = [[-.5,-.5],[-.18,-.5],[-.21,-1.],[.23,-1.],[.2,-.5],[.52,-.5],[.44,.5],[.18,.5],[.21,1.],[-.23,1.],[-.2,.5],[-.54,.5]]

func build(car,color,car_spec):
	driver = car
	edge = [[-2.2,.9],[-2.05,.95],[-1.6,.985],[-.6,1.],[1.8,1.],[2.35,.985],[2.62,.955]]
	top = [[-2.2,.66],[-2.05,.72],[-1.5,.885],[-1.04,1.35],[2.62,1.35]]
	arch = .43
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	axle_height = -.24
	waist = .1
	tumble = .006
	tuck = .03
	glass_foot = [.84,.959]
	glass_head = [1.32,.898]
	nose = {"profile":[[-.1,-2.24],[.2,-2.255],[.6,-2.22],[.68,-2.15]],"plan":[[0.,0.],[.6,.012],[.84,.06],[.94,.15],[1.,.24]]}
	tail = {"profile":[[-.2,2.58],[.1,2.6],[.6,2.585],[1.,2.52],[1.35,2.42]],"plan":[[0.,0.],[.6,.006],[.84,.04],[.94,.1],[1.02,.18]]}
	roof = [[-1.02,1.345,.882,.03],[-.9,1.358,.886,.045],[-.5,1.366,.888,.055],[1.5,1.366,.888,.055],[2.2,1.358,.88,.045],[2.34,1.34,.868,.03]]
	var gloss = paint(color,.22,-.1,.2)
	gloss.set_shader_parameter("shine",.5)
	var black = mat(BLACK)
	var gap = mat(GAP)
	var chrome = bright("c6c9cd",.22)
	sides(-2.06,2.34,func(z): return opening(z,arch,-.1 if z<-1.7 else (-.24 if z<1.9 else -.18)),[.03,.08],gloss)
	liner(arch,mat("08080a"),.03)
	core(4.3,1.7,.5)
	block(Vector3(0.,.6,.4),Vector3(1.55,1.1,3.3),mat("0c0c0f"))
	for side in [-1,1]:
		# Two soft creases run the length of it.
		for y in [.6,-.02]: trace(side,[[-2.02 if y>.1 else -1.1,y],[2.28 if y>.1 else 1.1,y]],.01,.012,gap,-.003)
		trace(side,[[-1.46,.86],[-1.5,.5],[-1.44,.18],[-1.18,-.04],[-1.15,-.23]],.004,.008,gap)
		trace(side,[[-.42,1.33],[-.42,-.23]],.004,.008,gap)
		trace(side,[[-1.46,.84],[-1.02,1.31],[-.42,1.325]],.004,.008,gap)
		# Rain gutter along the roof.
		trace(side,[[-1.02,1.345],[2.3,1.345]],.03,.016,gloss,.008)
		for y in [.66,.05]: trace(side,[[-1.5,y],[-1.47,y]],.02,.07,black,.004)
		trace(side,[[-2.0,.43],[-1.87,.43]],.01,.06,mat("ee8a22",.4),.006)
		trace(side,[[-2.01,.43],[-1.86,.43]],.006,.075,chrome,.002)
		trace(side,[[2.2,.47],[2.32,.47]],.01,.055,mat("a81d1a",.3),.005)
		lettering("Chevy Van",Vector3(side*(out(-1.68,.43)+.012),.425,-1.68),.00085,"c9ccd0",side*PI/2)
		box(self,Vector3(side*(out(-1.52,.43)+.006),.43,-1.52),Vector3(.008,.05,.05),"c9ccd0")
		lettering("10",Vector3(side*(out(-1.52,.43)+.012),.43,-1.52),.0006,"1b2127",side*PI/2)
	# The cargo door on the right, and the round gas cap behind the driver.
	trace(1,[[.02,1.31],[.02,-.22]],.004,.008,gap)
	trace(1,[[1.12,1.31],[1.12,-.1]],.004,.008,gap)
	var ring = []
	for i in 25: ring.append([2.1+.085*cos(TAU*i/24.),.5+.085*sin(TAU*i/24.)])
	trace(-1,ring,.004,.006,gap)
	for side in [-1,1]:
		var x = out(-.53,.63)
		block(Vector3(side*(x+.014),.655,-.53),Vector3(.03,.026,.15),chrome)
		block(Vector3(side*(x+.004),.62,-.51),Vector3(.014,.04,.05),chrome)
	block(Vector3(out(1.02,.63)+.014,.655,1.02),Vector3(.03,.026,.15),chrome)
	bonnet(.672,-1.5,[.01,.05],[.62,.014],.24,gloss,gap)
	build_glass(gloss,black,chrome)
	build_roof(gloss,[.13,.06])
	build_face(gloss,black,chrome)
	build_back(gloss,black,chrome,gap)
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func build_glass(gloss,black,chrome):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-1.4,.855],[-.5,.865],[-.5,1.285],[-1.0,1.295]],.006,black)
		pane(side,[[-1.34,.88],[-1.1,.882],[-.99,1.265]],.01,clear)
		pane(side,[[-1.05,.882],[-.535,.888],[-.535,1.262],[-.945,1.268]],.01,clear)
		# The vent window’s bright post.
		bead(side,[[-1.075,.88],[-.965,1.27]],.012,.014,.012,chrome)
	var glass = {"foot":[.94,.882,-1.49],"head":[.882,1.348,-1.03],"bow":[.24,.14],"crown":[.05,.035]}
	glazing(glass,1.,0.,1.,0.,gloss)
	glazing(glass,.965,.05,.965,.005,chrome)
	glazing(glass,.95,.07,.95,.009,clear)
	wipers(glass,[[-.5,.03,-.06,.16],[.08,.03,.52,.16]])
	mirrors(Vector3(1.11,1.0,-1.26),Vector3(.12,.2,.07),chrome,[-1.2,.9])

# The bow tie, at a place and size, facing forward or back.
func tie(at,size,facing,material):
	var flat = PackedVector2Array()
	for p in TIE: flat.append(Vector2(p[0]*size,p[1]*size*.19))
	var st = surface()
	for i in Geometry2D.triangulate_polygon(flat): st.add_vertex(at+Vector3(flat[i].x*facing,flat[i].y,0.))
	return mesh_node(self,finish_mesh(st),material)

func build_face(gloss,black,chrome):
	cap(front,-.1,.672,-2.06,gloss)
	# One wide bright frame with the lamps at each end of it.
	patch(front,[-.87,.87],[-.87,.87],.17,.6,.012,chrome)
	patch(front,[-.475,.475],[-.475,.475],.215,.555,.02,mat("070709"))
	var bars = surface()
	for i in 6:
		var y = .25+.054*i
		bar(bars,Vector3(-.47,y,front(0.,y)-.026),Vector3(.47,y,front(0.,y)-.026),.01,.008)
	for i in 19:
		var x = lerpf(-.45,.45,i/18.)
		bar(bars,Vector3(x,.22,front(x,.22)-.024),Vector3(x,.55,front(x,.55)-.024),.008,.006)
	mesh_node(self,finish_mesh(bars),mat("3c3e43"))
	tie(Vector3(0.,.39,front(0.,.39)-.045),.17,1.,bright("c9a44a",.3))
	for side in [-1,1]:
		patch(front,[side*.5,side*.845],[side*.5,side*.845],.215,.555,.02,mat("55595f"))
		var at = Vector3(side*.67,.395,front(.67,.395)-.03)
		for part in [[.128,.0,chrome],[.11,.006,bright("dfe4e7",.1)]]: lamp(at,part[0],part[1],part[2])
		fronts.append(lamp(at,.085,.012,mat("ffe2ae",4.)))
	# Silver bumpers, plain as a plank.
	plank([[0.,-2.37],[.6,-2.36],[.84,-2.31],[.97,-2.2],[1.005,-2.08]],chrome)
	patch(front,[-.8,.8],[-.85,.85],-.26,-.1,-.05,black)
	plate(Vector3(0.,-.0,-2.386),PI,"VAN 79")

func lamp(at,radius,lift,material):
	var face = CylinderMesh.new()
	face.top_radius = radius
	face.bottom_radius = radius
	face.height = .01
	var it = mesh_node(self,face,material,at-Vector3(0.,0.,lift))
	it.rotation.x = PI/2
	return it

func plank(path,chrome): bumper(path,[[.085,.1],[.09,.02],[.075,.004],[.05,0.],[-.03,0.],[-.06,.008],[-.085,.03],[-.085,.1]],chrome)

func build_back(gloss,black,chrome,gap):
	cap(back,-.18,1.35,2.34,gloss)
	var clear = pane_glass()
	patch(back,[-.004,.004],[-.004,.004],-.14,1.32,.003,gap)
	for side in [-1,1]:
		for x in [.8,.806]: patch(back,[side*x,side*(x+.004)],[side*(x-.02),side*(x-.016)],-.14,1.32,.002,gap)
		patch(back,[side*.06,side*.74],[side*.06,side*.72],.79,1.28,.005,black)
		patch(back,[side*.085,side*.715],[side*.085,side*.695],.815,1.255,.009,clear)
		for y in [.68,.02]: block(Vector3(side*.83,y,back(.83,y)+.01),Vector3(.05,.08,.03),gloss)
		# Upright lamps, red over clear, in a bright frame.
		patch(back,[side*.83,side*.965],[side*.83,side*.955],.2,.5,.008,chrome)
		tails.append(patch(back,[side*.842,side*.953],[side*.842,side*.945],.3,.485,.014,mat("a81d1a",.5)))
		backups.append(patch(back,[side*.842,side*.955],[side*.842,side*.953],.215,.288,.014,mat("d9d3c6")))
	block(Vector3(.07,.62,back(.07,.62)+.02),Vector3(.05,.03,.03),chrome)
	box(self,Vector3(-.4,.15,back(.4,.15)+.004),Vector3(.44,.06,.006),"0c0e10")
	lettering("CHEVROLET",Vector3(-.4,.15,back(.4,.15)+.01),.0012,"d4d7da")
	plank([[0.,2.72],[.6,2.71],[.86,2.67],[.975,2.58],[1.005,2.42]],chrome)
	# The bracket swings with the door, and carries the spare.
	var steel = "b7babd"
	var hub = Vector3(-.4,.56,2.73)
	rod(Vector3(-.78,.72,2.61),Vector3(-.36,.72,2.64),.035,steel)
	rod(Vector3(-.78,.06,2.63),Vector3(-.38,.44,2.64),.035,steel)
	rod(Vector3(-.4,.74,2.64),Vector3(-.4,.38,2.64),.045,steel)
	rod(Vector3(-.4,.56,2.62),hub,.07,steel)
	var spare = Node3D.new()
	add_child(spare)
	spare.position = hub+Vector3(0.,0.,.07)
	spare.rotation.y = -PI/2
	var mine = driver
	# A plain tire. The turning ones flatten where they meet the road.
	driver = null
	build_wheel(spare,1.)
	driver = mine
	plate(Vector3(.4,.25,back(.4,.25)+.012),0.,"VAN 79")

# Rally wheels: silver, five slots, a bright ring and a bow tie on the cap.
func build_wheel(wheel,side):
	rubber(wheel,side,.35,.108,.2)
	var silver = bright("a7abb0",.4)
	var ring = bright("dcdfe2",.12)
	lathe([[.09,.208],[.108,.206],[.112,.196],[.1,.18],[.085,.172]],side,ring,wheel)
	lathe([[.085,.172],[.062,.166],[.055,.15],[.07,.13],[.074,.11],[.066,.092]],side,silver,wheel)
	holes(wheel,side,5,.137,.066,.026,.088)
	lathe([[.066,.092],[.088,.086],[.108,.07],[.118,.055],[.12,.0]],side,ring,wheel)
	box(wheel,Vector3(side*.122,0.,0.),Vector3(.004,.018,.062),"2a2c30")
	box(wheel,Vector3(side*.122,0.,0.),Vector3(.004,.034,.026),"2a2c30")
