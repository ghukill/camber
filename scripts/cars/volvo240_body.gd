extends "res://scripts/cars/coach.gd"

# The ivory 240 wagon, drawn from the player’s own photos. A box with a long
# flat hood, black around every window, bare steel wheels, and two stickers on
# the tailgate.
const GAP = "4c483c"

func build(car,color,car_spec):
	driver = car
	edge = [[-2.2,.8],[-2.05,.822],[-1.32,.846],[-.6,.852],[1.32,.852],[1.9,.838],[2.4,.806]]
	top = [[-2.2,.285],[-2.,.315],[-1.3,.372],[-.62,.412],[.6,.418],[2.4,.418]]
	arch = .375
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	waist = .12
	tumble = .03
	tuck = .03
	glass_foot = [.41,.815]
	glass_head = [.86,.655]
	nose = {"profile":[[-.16,-2.16],[.06,-2.19],[.29,-2.165]],"plan":[[0.,0.],[.5,.012],[.72,.045],[.8,.075]]}
	tail = {"profile":[[-.2,2.33],[.05,2.375],[.42,2.345]],"plan":[[0.,0.],[.6,.01],[.8,.045]]}
	roof = [[-.27,.868,.645,.018],[-.16,.89,.655,.032],[.1,.9,.66,.04],[1.1,.9,.655,.042],[1.85,.885,.652,.036],[2.07,.862,.65,.026]]
	var gloss = paint(color,0.,-.1,.34)
	var black = mat(BLACK)
	var gap = mat(GAP)
	sides(-2.06,2.26,func(z): return opening(z,arch,-.16 if z<-1.6 else (-.15 if z<1.7 else -.12)),[.018,.07],gloss)
	liner(arch,mat("08080a"),.016)
	core(4.1,1.5,.42)
	for side in [-1,1]:
		# The black sill, one thin strip, and the seams of two doors.
		trace(side,[[-.94,-.2],[.94,-.2]],.03,.11,black,-.008)
		for run in [[-2.06,-.64],[-.62,.28],[.3,1.02],[1.06,2.22]]: trace(side,[[run[0],.318],[run[1],.322]],.018,.014,black,.001)
		trace(side,[[-.63,.4],[-.64,-.15]],.004,.007,gap)
		trace(side,[[.29,.41],[.29,-.15]],.004,.007,gap)
		trace(side,[[1.05,.41],[1.04,.14],[.97,-.0],[.93,-.12]],.004,.007,gap)
		# A black slatted vent high on the corner.
		trace(side,[[2.06,.372],[2.28,.372]],.008,.062,black,.001)
		for i in 9: trace(side,[[2.085+i*.021,.346],[2.085+i*.021,.398]],.012,.005,mat("2b2b2f"),.004)
		lettering("VOLVO",Vector3(side*(out(-.8,.16)+.006),.16,-.8),.0007,"2c2c30",side*PI/2)
		trace(side,[[.22,.16],[.222,.16]],.006,.014,bright("8d8f92",.4),.002)
	# The fuel door, and the rust on the driver's side that never got any worse.
	trace(1,[[1.73,.02],[1.73,.24],[1.9,.24],[1.9,.02],[1.73,.02]],.004,.006,gap)
	for spot in [[.16,.06,.012],[.2,-.02,.018],[-.5,-.12,.014],[.86,-.1,.02]]: trace(-1,[[spot[0],spot[1]],[spot[0]+spot[2],spot[1]]],.003,spot[2],mat("80492a"),.0005)
	pulls([[.19,.366],[.93,.366]],[.15,.034],mat("1b1b1f"))
	bonnet(.288,-.66,[.0,.05],[.55,.012],.14,gloss,gap)
	build_glass(gloss,black)
	build_roof(gloss,[.04,.04])
	build_face(gloss,black)
	build_back(gloss,black,gap)
	flaps([-.9,1.78],Vector2(.2,.16),"111114","VOLVO")
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func build_glass(gloss,black):
	var clear = pane_glass()
	var steel = bright()
	for side in [-1,1]:
		pane(side,[[-.63,.405],[2.302,.412],[2.072,.862],[-.25,.868]],0.,gloss)
		pane(side,[[-.55,.418],[2.14,.418],[1.99,.836],[-.215,.84]],.004,black)
		for shape in [[[-.475,.445],[.25,.445],[.25,.815],[-.205,.815]],[[.335,.445],[1.0,.445],[.97,.815],[.335,.815]],[[1.09,.445],[2.09,.445],[1.965,.815],[1.06,.815]]]: pane(side,shape,.009,clear)
		# Rain gutter.
		bead(side,[[-.6,.44],[-.245,.85],[2.03,.846]],.016,.012,.006,steel)
	var glass = {"foot":[.79,.408,-.63],"head":[.645,.868,-.25],"bow":[.15,.05],"crown":[.03,.018]}
	glazing(glass,1.,0.,1.,0.,gloss)
	glazing(glass,.975,.03,.985,.004,black)
	glazing(glass,.94,.075,.95,.008,clear)
	wipers(glass,[[-.5,.05,-.02,.1],[.1,.05,.58,.1]])
	# The tailgate glass, with its frame of bright metal.
	var hatch = {"foot":[.81,.415,2.3],"head":[.655,.862,2.07],"bow":[.045,.04],"crown":[0.,.024]}
	glazing(hatch,1.,0.,1.,0.,gloss)
	glazing(hatch,.84,.09,.9,.005,steel)
	glazing(hatch,.82,.11,.88,.009,clear)
	heater(hatch,.76,9)
	rod(lay(hatch,.2,-.02,.02),lay(hatch,-.34,.25,.02),.014,BLACK)
	block(lay(hatch,.2,-.03,.016),Vector3(.05,.04,.04),black)
	mirrors(Vector3(.93,.475,-.5),Vector3(.17,.11,.1),mat("17171b"),[-.47,.455])

func build_face(gloss,black):
	cap(front,-.14,.288,-2.06,gloss)
	patch(front,[-.775,.775],[-.765,.765],.01,.265,.006,black)
	# Big square lamps with amber corners, and a grille between them.
	for side in [-1,1]:
		patch(front,[side*.335,side*.655],[side*.335,side*.655],.035,.243,.02,bright("b9c0c6",.18))
		fronts.append(patch(front,[side*.375,side*.615],[side*.375,side*.615],.06,.22,.025,mat("ffe2ae",4.)))
		patch(front,[side*.672,side*.775],[side*.672,side*.765],.035,.243,.016,mat("ef8a24",.35))
		corner(side,[-2.13,-2.05],[-2.12,-2.06],.035,.243,.008,mat("ef8a24",.3))
	var bars = surface()
	for i in 17:
		var x = lerpf(-.31,.31,i/16.)
		bar(bars,Vector3(x,.03,front(x,.03)-.014),Vector3(x,.245,front(x,.245)-.014),.008,.01)
	mesh_node(self,finish_mesh(bars),mat("3b3c42"))
	var trim = surface()
	for run in [[Vector2(-.325,.025),Vector2(.325,.025)],[Vector2(-.325,.25),Vector2(.325,.25)],[Vector2(-.325,.025),Vector2(-.325,.25)],[Vector2(.325,.025),Vector2(.325,.25)],[Vector2(-.3,.235),Vector2(.3,.04)]]:
		bar(trim,Vector3(run[0].x,run[0].y,front(run[0].x,run[0].y)-.022),Vector3(run[1].x,run[1].y,front(run[1].x,run[1].y)-.022),.012,.014)
	mesh_node(self,finish_mesh(trim),bright())
	block(Vector3(0.,.1375,front(0.,.13)-.026),Vector3(.06,.06,.012),mat("20304e"))
	# Bumpers like railway sleepers.
	var path = [[0.,-2.325],[.55,-2.32],[.76,-2.29],[.85,-2.22],[.875,-2.12],[.878,-1.86]]
	rail(path,black)
	patch(front,[-.7,.7],[-.74,.74],-.28,-.15,-.05,black)
	plate(Vector3(0.,-.085,-2.335),PI,"IVORY 82")

# A deep bumper with a groove along it and a bright line on top.
func rail(path,black):
	bumper(path,[[.01,.14],[.012,.012],[0.,0.],[-.07,0.],[-.074,.008],[-.086,.008],[-.09,0.],[-.155,.004],[-.165,.02],[-.165,.14]],black)
	bumper(path,[[.0125,.06],[.0135,.012]],mat("2b2c31"))

func build_back(gloss,black,gap):
	cap(back,-.14,.418,2.26,gloss)
	var red = mat("a81d1a",.5)
	# Tall lamps on the corners: red, clear, amber, then red again.
	for side in [-1,1]:
		patch(back,[side*.655,side*.795],[side*.64,side*.775],.005,.365,.012,mat("2a0f0f"))
		for part in [[.015,.075,0],[.083,.175,1],[.183,.24,2],[.248,.355,0]]:
			var lens = patch(back,[side*.665,side*.79],[side*.655,side*.782],part[0],part[1],.02,red)
			var turned = corner(side,[2.27,back(.8,part[0])],[2.27,back(.8,part[1])],part[0],part[1],.008,red)
			if part[2]==0:
				tails.append(lens)
				tails.append(turned)
			elif part[2]==1: for it in [lens,turned]: it.material_override = mat("ef7d1c",.35)
			else:
				turned.material_override = mat("d9d3c6")
				backups.append(lens)
		# The gate's own edge.
		patch(back,[side*.632,side*.637],[side*.622,side*.627],-.17,.42,.003,gap)
	patch(back,[-.3,.3],[-.28,.28],.0,.25,.003,mat("cfc8b0"))
	plate(Vector3(0.,.14,back(0.,.14)+.018),0.,"IVORY 82")
	bar_handle()
	lettering("VOLVO",Vector3(-.49,.155,back(.5,.155)+.01),.00125,"34353a")
	lettering("DL",Vector3(.52,.06,back(.52,.06)+.01),.00125,"34353a")
	oval(Vector3(.44,.25,back(.44,.25)+.006))
	box(self,Vector3(.44,.145,back(.44,.145)+.005),Vector3(.3,.05,.004),"111114")
	lettering("Maple Leaf 4 Life",Vector3(.44,.143,back(.44,.143)+.009),.00066,"f1f0ea")
	var path = [[0.,2.455],[.55,2.45],[.76,2.42],[.85,2.35],[.872,2.25],[.875,1.86]]
	rail(path,black)

func bar_handle():
	var steel = bright("a9acb0",.3)
	mesh_node(self,box_mesh(Vector3(.34,.03,.03)),steel,Vector3(0.,.025,back(0.,.025)+.02))

# A white oval with a black ring, and UP for the Upper Peninsula.
func oval(at):
	for part in [[.082,"1a1a1d",0.],[.077,"f3f2ec",.0015],[.07,"1a1a1d",.003],[.067,"f3f2ec",.0045]]:
		var disc = CylinderMesh.new()
		disc.top_radius = part[0]
		disc.bottom_radius = part[0]
		disc.height = .002
		var it = mesh_node(self,disc,mat(part[1]),at+Vector3(0.,0.,part[2]))
		it.rotation.x = PI/2
		it.scale.z = .68
	lettering("UP",at+Vector3(0.,-.002,.008),.0018,"1a1a1d")

# Bare steel, painted silver once, with a ring of bright metal left at the rim.
func build_wheel(wheel,side):
	rubber(wheel,side,.318,.092,.178)
	var steel = bright("55524d",.6)
	steel.metallic = .2
	lathe([[.07,.184],[.095,.182],[.098,.174],[.085,.168]],side,bright("9a9a98",.35),wheel)
	lathe([[.085,.168],[.05,.162],[.044,.15],[.06,.132],[.062,.108],[.05,.098],[.046,.09]],side,steel,wheel)
	lathe([[.046,.09],[.062,.084],[.064,.074],[.05,.07],[.048,.045],[.075,.041],[.082,.03],[.084,0.]],side,bright("7b7873",.5),wheel)
	holes(wheel,side,12,.146,.05,.014,.032)
	nuts(wheel,side,5,.058,.052,.017,"8d8a84")
