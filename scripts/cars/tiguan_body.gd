extends "res://scripts/cars/coach.gd"

# The gray Tiguan, drawn from the player’s two photos. The R-Line nose with
# chrome Cs at its corners, thin bright lamps, silver roof rails, a lot of
# glass overhead, and big two-tone wheels.
const GAP = "16181c"

func build(car,color,car_spec):
	driver = car
	edge = [[-2.05,.78],[-1.9,.84],[-1.7,.885],[-1.395,.91],[-.6,.915],[1.395,.918],[1.8,.905],[2.05,.87],[2.2,.83]]
	top = [[-2.05,.42],[-1.9,.448],[-1.5,.5],[-1.1,.535],[-.92,.548],[.6,.56],[1.6,.58],[2.2,.59]]
	arch = .4
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	axle_height = -.23
	waist = .16
	tumble = .042
	tuck = .035
	glass_foot = [.55,.845]
	glass_head = [1.035,.665]
	nose = {"profile":[[-.28,-2.2],[-.18,-2.27],[.08,-2.31],[.2,-2.3],[.3,-2.26],[.42,-2.14]],"plan":[[0.,0.],[.35,.025],[.55,.08],[.72,.18],[.84,.32],[.94,.48]]}
	tail = {"profile":[[-.28,2.3],[-.05,2.41],[.1,2.4],[.3,2.34],[.58,2.25]],"plan":[[0.,0.],[.45,.02],[.68,.09],[.82,.2],[.94,.34]]}
	roof = [[-.36,1.03,.645,.026],[-.24,1.048,.66,.036],[.1,1.06,.67,.042],[1.1,1.055,.66,.045],[1.66,1.03,.645,.04],[1.94,.998,.625,.03]]
	var gloss = paint(color,.5,-.12,.22)
	gloss.set_shader_parameter("shine",.55)
	var black = mat(BLACK)
	var gap = mat(GAP)
	sides(-1.84,1.94,func(z): return opening(z,arch,-.2 if z<-1.7 else (-.27 if z<1.5 else -.22)),[.026,.07],gloss)
	liner(arch,mat("08080a"),.026)
	core(4.1,1.55,.42)
	for side in [-1,1]:
		# One sharp crease, a bright line low on the doors, dark sills.
		trace(side,[[-1.2,.39],[1.9,.415]],.006,.01,mat("2c3036"),.0)
		trace(side,[[-.92,-.16],[.94,-.15]],.02,.022,bright("d2d5d8",.2),.004)
		trace(side,[[-.95,-.245],[.95,-.245]],.03,.06,black,-.012)
		trace(side,[[-.86,.53],[-.88,.2],[-.84,-.24]],.004,.007,gap)
		trace(side,[[.3,.55],[.3,-.24]],.004,.007,gap)
		trace(side,[[1.16,.56],[1.14,.3],[1.02,.1],[.94,-.24]],.004,.007,gap)
		trace(side,[[-1.84,.19],[-1.8,.19]],.008,.09,mat("ee7f22",.4),.003)
	trace(1,[[1.52,.28],[1.52,.45],[1.69,.45],[1.69,.28],[1.52,.28]],.004,.005,gap)
	pulls([[.13,.43],[.97,.438]],[.2,.03],gloss)
	bonnet(.418,-.95,[.01,.05],[.5,.02],.18,gloss,gap)
	build_glass(gloss,black)
	build_roof(gloss,[.07,.06])
	moonroof(.5,-.14,1.3)
	rails(.6,-.2,1.72,.045,bright("c6cacd",.25),[],BLACK)
	build_face(gloss,black)
	build_back(gloss,black,gap)
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func build_glass(gloss,black):
	var clear = pane_glass()
	var dark = bright("10151b",.1)
	for side in [-1,1]:
		pane(side,[[-.95,.545],[2.08,.584],[1.91,1.0],[-.33,1.032]],0.,gloss)
		pane(side,[[-.84,.56],[1.86,.59],[1.6,.99],[-.31,1.012]],.004,black)
		for shape in [[[-.72,.585],[.27,.598],[.27,.985],[-.27,.99]]]: pane(side,shape,.008,clear)
		for shape in [[[.34,.6],[1.08,.61],[1.,.978],[.34,.984]],[[1.15,.612],[1.76,.62],[1.55,.965],[1.07,.976]]]: pane(side,shape,.008,dark)
	var glass = {"foot":[.845,.548,-.95],"head":[.648,1.03,-.34],"bow":[.19,.07],"crown":[.05,.026]}
	glazing(glass,1.,0.,1.,0.,gloss)
	glazing(glass,.975,.03,.985,.004,black)
	glazing(glass,.94,.085,.95,.008,clear)
	wipers(glass,[[-.52,.04,.0,.08],[.06,.04,.56,.1]])
	var hatch = {"foot":[.84,.585,2.075],"head":[.632,.998,1.92],"bow":[.17,.07],"crown":[.0,.03]}
	glazing(hatch,1.,0.,1.,0.,gloss)
	glazing(hatch,.86,.06,.93,.006,black)
	glazing(hatch,.82,.14,.9,.01,dark)
	# A spoiler over the glass, with the third lamp in it.
	block(Vector3(0.,1.004,2.035),Vector3(1.14,.022,.13),gloss).rotation.x = .12
	brake_light(Vector3(0.,.985,2.095),Vector3(.34,.014,.02))
	rod(lay(hatch,0.,.09,.025),lay(hatch,-.5,.15,.024),.014,BLACK)
	mirrors(Vector3(1.005,.64,-.66),Vector3(.19,.13,.12),gloss,[-.72,.6])
	for side in [-1,1]: block(Vector3(side*1.,.585,-.66),Vector3(.17,.03,.1),black)

func build_face(gloss,black):
	cap(front,-.26,.418,-1.84,gloss)
	var chrome = bright("d5d8db",.16)
	patch(front,[-.79,.79],[-.77,.77],.215,.368,.006,mat("08080a"),24)
	for y in [.245,.29,.335]: patch(front,[-.5,.5],[-.5,.5],y-.006,y+.006,.02,chrome,20)
	for side in [-1,1]:
		# Thin lamps with two bright squares and a light line under them.
		patch(front,[side*.5,side*.84],[side*.5,side*.82],.222,.362,.012,bright("3b4148",.12))
		corner(side,[front(.84,.24),-1.86],[front(.82,.36),-1.74],.235,.362,.006,bright("3b4148",.12))
		for x in [.56,.68]: fronts.append(patch(front,[side*x,side*(x+.085)],[side*x,side*(x+.085)],.262,.325,.022,mat("ffffff",4.)))
		patch(front,[side*.51,side*.84],[side*.51,side*.84],.228,.24,.024,mat("f4f8ff",3.))
		corner(side,[front(.84,.24),-1.9],[front(.84,.24),-1.9],.236,.25,.01,mat("f4f8ff",3.))
	round_badge(Vector3(0.,.285,front(0.,.285)-.035),PI,.078)
	# Wide black mouth, with a bright C at each corner and a blade below.
	patch(front,[-.72,.72],[-.78,.78],-.14,.135,.006,mat("0a0a0c"),24)
	for y in [-.075,-.015,.045]: patch(front,[-.6,.6],[-.6,.6],y-.005,y+.005,.014,mat("3a3d42"),20)
	for side in [-1,1]:
		var c = surface()
		var run = [[.5,.118],[.66,.118],[.77,.1],[.8,.05],[.76,-.1],[.7,-.145],[.52,-.155]]
		for i in range(1,run.size()):
			var ends = [run[i-1],run[i]].map(func(p): return Vector3(side*p[0],p[1],front(p[0],p[1])-.012))
			bar(c,ends[0],ends[1],.02,.016)
		mesh_node(self,finish_mesh(c),chrome)
	patch(front,[-.62,.62],[-.66,.66],-.225,-.165,.02,bright("9fa4aa",.3),24)
	plate(Vector3(0.,.03,front(0.,.03)-.02),PI,"GRAY 22")

# A ring with a V over a W.
func round_badge(at,turn,size):
	var facing = Basis(Vector3.UP,turn)
	for part in [[1.,0.,bright("e0e3e6",.15)],[.9,.003,mat("15181c")]]:
		var coin = CylinderMesh.new()
		coin.top_radius = size*part[0]
		coin.bottom_radius = size*part[0]
		coin.height = .006
		var it = mesh_node(self,coin,part[2],at+facing*Vector3(0.,0.,part[1]))
		it.basis = facing*Basis(Vector3.RIGHT,PI/2)
	var st = surface()
	for run in [[[-.3,.8],[0.,.14],[.3,.8]],[[-.74,.42],[-.36,-.72],[0.,.02],[.36,-.72],[.74,.42]]]:
		for i in range(1,run.size()):
			var ends = [run[i-1],run[i]].map(func(p): return at+facing*Vector3(p[0]*size,p[1]*size,.009))
			bar(st,ends[0],ends[1],size*.13,size*.13)
	mesh_node(self,finish_mesh(st),bright("e0e3e6",.15))

func build_back(gloss,black,gap):
	cap(back,-.26,.585,1.94,gloss)
	var red = mat("a81d1a",.5)
	var chrome = bright("d5d8db",.16)
	for side in [-1,1]:
		patch(back,[side*.4,side*.85],[side*.43,side*.84],.33,.485,.006,mat("2a0c0e"),20)
		corner(side,[1.9,back(.86,.34)],[1.96,back(.85,.48)],.335,.485,.005,mat("2a0c0e"))
		for part in [[.345,.385],[.432,.472]]:
			tails.append(patch(back,[side*.415,side*.84],[side*.43,side*.83],part[0],part[1],.014,red,20))
			tails.append(corner(side,[1.94,back(.855,part[0])],[1.96,back(.85,part[1])],part[0],part[1],.008,red))
		backups.append(patch(back,[side*.43,side*.6],[side*.43,side*.6],.392,.426,.013,mat("d9d3c6")))
		patch(back,[side*.62,side*.626],[side*.63,side*.636],.2,.58,.003,gap)
		patch(back,[side*.5,side*.76],[side*.5,side*.78],-.2,-.13,.014,chrome)
		patch(back,[side*.52,side*.74],[side*.52,side*.76],-.188,-.142,.018,mat("0a0a0c"))
		patch(back,[side*.66,side*.84],[side*.66,side*.84],.0,.03,.006,mat("a81d1a",.25))
	round_badge(Vector3(0.,.45,back(0.,.45)+.01),0.,.062)
	lettering("T I G U A N",Vector3(0.,.33,back(0.,.33)+.012),.0009,"d5d8db")
	lettering("4MOTION",Vector3(.5,.235,back(.5,.235)+.012),.0006,"c9ccd0")
	patch(back,[-.3,.3],[-.28,.28],.07,.27,.004,mat("2c3036"))
	plate(Vector3(0.,.17,back(0.,.17)+.022),0.,"GRAY 22")
	patch(back,[-.77,.77],[-.79,.79],-.26,-.08,.007,mat("1c1e22"),24)
	patch(back,[-.48,.48],[-.48,.48],-.19,-.15,.014,bright("9fa4aa",.3),20)

func build_wheel(wheel,side):
	rubber(wheel,side,.355,.122,.262)
	var rim_black = bright("17191c",.3)
	var face = bright("c3c7cb",.2)
	lathe([[.1,.268],[.12,.266],[.122,.258],[.1,.25],[.02,.246]],side,face,wheel)
	lathe([[.02,.246],[.01,.04]],side,mat("0b0b0d"),wheel)
	# Five broad black spokes, each with two machined edges.
	spokes(wheel,side,5,[[.05,.034,.1],[.15,.05,.1],[.255,.078,.098]],rim_black,.05)
	for lean in [-1,1]:
		for i in 5:
			var turn = TAU*i/5.
			var st = surface()
			var ends = []
			for p in [[.055,.018],[.15,.034],[.255,.062]]:
				ends.append(Vector3(side*.104,cos(turn)*p[0]-sin(turn)*p[1]*lean,sin(turn)*p[0]+cos(turn)*p[1]*lean))
			for j in range(1,3): bar(st,ends[j-1],ends[j],.006,.02)
			mesh_node(wheel,finish_mesh(st),face)
	lathe([[.08,.062],[.108,.056],[.112,.036],[.112,0.]],side,rim_black,wheel)
	lathe([[.113,.03],[.115,.026],[.113,.022]],side,face,wheel)
