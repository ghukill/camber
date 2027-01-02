extends "res://scripts/cars/coach.gd"

# The red 940 Turbo, drawn from the player’s own photos and built as it was
# driven. The driver’s mirror is strapped on with cord, the back bumper sags
# on the right, and the hood has gone chalky.
const GAP = "470d14"

func build(car,color,car_spec):
	driver = car
	edge = [[-2.2,.81],[-2.05,.838],[-1.385,.864],[-.6,.872],[1.385,.872],[2.,.858],[2.5,.815]]
	top = [[-2.2,.24],[-2.05,.268],[-1.385,.335],[-.72,.405],[.6,.418],[1.6,.436],[2.,.462],[2.5,.468]]
	arch = .372
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	waist = .12
	tumble = .036
	tuck = .03
	glass_foot = [.41,.832]
	glass_head = [.842,.645]
	nose = {"profile":[[-.16,-2.19],[.05,-2.215],[.25,-2.15]],"plan":[[0.,0.],[.5,.018],[.72,.06],[.81,.1]]}
	tail = {"profile":[[-.1,2.44],[.1,2.5],[.38,2.495],[.47,2.455]],"plan":[[0.,0.],[.6,.016],[.81,.06]]}
	roof = [[-.15,.842,.622,.018],[-.05,.858,.638,.03],[.2,.866,.648,.038],[.75,.862,.645,.038],[1.02,.846,.63,.03],[1.15,.82,.61,.02]]
	var gloss = paint(color,.04,-.1,.3)
	var black = mat(BLACK)
	var gap = mat(GAP)
	sides(-2.02,2.35,func(z): return opening(z,arch,-.12 if z<-1.6 else (-.2 if z<1.8 else -.05)),[.02,.06],gloss)
	liner(arch,mat("08080a"),.018)
	core(4.1,1.52,.42)
	for side in [-1,1]:
		trace(side,[[-.95,-.215],[.96,-.215]],.03,.05,black,-.01)
		# A rub strip on the doors, and the seams around them.
		for run in [[-.86,-.66],[-.64,.3],[.32,1.0]]: trace(side,[[run[0],-.03],[run[1],-.03]],.022,.05,black,.002)
		trace(side,[[-.65,.4],[-.65,-.18]],.004,.007,gap)
		trace(side,[[.31,.415],[.31,-.18]],.004,.007,gap)
		trace(side,[[1.17,.42],[1.14,.2],[1.05,.03],[.99,-.12]],.004,.007,gap)
		box(self,Vector3(side*(out(-.77,.07)+.003),.07,-.77),Vector3(.006,.032,.13),"17171a")
		lettering("VOLVO",Vector3(side*(out(-.77,.07)+.008),.07,-.77),.0008,"d4d6d9",side*PI/2)
	# The fuel door sits on the right.
	trace(1,[[1.78,.14],[1.78,.3],[1.92,.3],[1.92,.14],[1.78,.14]],.004,.006,gap)
	pulls([[.17,.318],[.97,.325]],[.18,.03],mat("17171b"))
	bonnet(.24,-.72,[.005,.052],[.34,.014],.15,gloss,gap)
	chalk()
	build_glass(gloss,black)
	build_roof(gloss,[.05,.05])
	deck(1.66,.472,.02,.008,gloss,gap)
	build_face(gloss,black)
	build_back(gloss,black,gap)
	flaps([-.95],Vector2(.18,.15))
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

# Pale blooms where the sun ate the clear coat.
func chalk():
	var bloom = StandardMaterial3D.new()
	bloom.albedo_color = Color(.86,.62,.62,.16)
	bloom.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bloom.roughness = .9
	bloom.cull_mode = BaseMaterial3D.CULL_DISABLED
	for spot in [[-.3,-1.66,.3,.2],[-.22,-1.72,.17,.12],[.32,-1.5,.24,.3],[.4,-1.44,.12,.16],[-.05,-1.2,.26,.15]]:
		var st = surface()
		var at = func(x,z):
			var t = inverse_lerp(front(0.,.24),-.72,z)
			return Vector3(x,along(top,z)+lerpf(.005,.052,smoothstep(0.,1.,t))*(1.-pow(x/out(z,.3),2.))+(.014 if absf(x)<.3 else 0.)+.004,z)
		for i in 18:
			var ends = []
			for j in 2:
				var a = TAU*(i+j)/18.
				var r = 1.+.22*sin(a*3.+spot[0]*9.)+.1*sin(a*5.)
				ends.append(at.call(spot[0]+cos(a)*spot[2]*r*.5,spot[1]+sin(a)*spot[3]*r*.5))
			st.add_vertex(at.call(spot[0],spot[1]))
			st.add_vertex(ends[0])
			st.add_vertex(ends[1])
		mesh_node(self,finish_mesh(st),bloom)

func build_glass(gloss,black):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-.73,.405],[1.7,.445],[1.13,.822],[-.13,.842]],0.,gloss)
		pane(side,[[-.63,.42],[1.38,.438],[1.06,.803],[-.115,.815]],.004,black)
		for shape in [[[-.55,.448],[.27,.452],[.27,.788],[-.1,.79]],[[.35,.452],[.96,.456],[.9,.786],[.35,.788]],[[1.01,.457],[1.29,.46],[1.04,.782],[.95,.785]]]: pane(side,shape,.008,clear)
		# The painted frame between the doors.
		pane(side,[[.285,.45],[.335,.45],[.335,.79],[.285,.79]],.007,gloss)
	var glass = {"foot":[.795,.408,-.72],"head":[.625,.842,-.13],"bow":[.16,.05],"crown":[.04,.018]}
	glazing(glass,1.,0.,1.,0.,gloss)
	glazing(glass,.975,.03,.985,.004,black)
	glazing(glass,.94,.085,.95,.008,clear)
	wipers(glass,[[-.52,.05,-.02,.12],[.06,.05,.56,.12]])
	var back_window = {"foot":[.755,.438,1.7],"head":[.605,.822,1.13],"bow":[.09,.06],"crown":[.02,.02]}
	glazing(back_window,1.,0.,1.,0.,gloss)
	glazing(back_window,.93,.03,.95,.005,black)
	glazing(back_window,.9,.065,.92,.009,clear)
	heater(back_window,.84,10)
	brake_light(lay(back_window,0.,.1,.014),Vector3(.2,.03,.03))
	# The far mirror is fine. The near one is held on with cord.
	var caps = mirrors(Vector3(.96,.475,-.5),Vector3(.18,.115,.1),mat("1b1b1f"),[-.53,.455])
	caps[0].rotation = Vector3(.1,.12,.16)
	caps[0].material_override = mat("4b4440")
	for i in 3:
		var st = surface()
		var old
		for j in 25:
			var way = Vector2.from_angle(TAU*j/24.)
			way *= 1./pow(pow(absf(way.x),4.)+pow(absf(way.y),4.),.25)
			var at = Vector3(-.045+.045*i+.012*way.y,way.y*.062,way.x*.06+.008*i)
			if j: bar(st,old,at,.006,.006)
			old = at
		mesh_node(caps[0],finish_mesh(st),mat("e0562c"))
	rod(Vector3(-.9,.52,-.47),Vector3(-.79,.44,-.5),.006,"e0562c")

func build_face(gloss,black):
	cap(front,-.12,.242,-2.02,gloss)
	# Two panes to each lamp, and a corner half clear and half amber.
	for side in [-1,1]:
		patch(front,[side*.205,side*.79],[side*.205,side*.78],.035,.222,.006,black)
		for run in [[.225,.43],[.44,.655]]: patch(front,[side*run[0],side*run[1]],[side*run[0],side*run[1]],.045,.212,.014,bright("c3c9cd",.16))
		fronts.append(patch(front,[side*.46,side*.635],[side*.46,side*.635],.066,.192,.02,mat("ffe2ae",4.)))
		patch(front,[side*.667,side*.785],[side*.667,side*.775],.045,.212,.014,bright("cfd3d4",.2))
		corner(side,[front(.8,.05),-2.02],[front(.8,.21),-2.03],.045,.212,.006,mat("f0901f",.5))
	patch(front,[-.2,.2],[-.2,.2],-.0,.24,.022,bright("2f3034",.5))
	patch(front,[-.182,.182],[-.182,.182],.016,.224,.026,mat("070709"))
	var bars = surface()
	for i in 9:
		var x = lerpf(-.16,.16,i/8.)
		bar(bars,Vector3(x,.016,front(x,.016)-.032),Vector3(x,.224,front(x,.224)-.032),.012,.01)
	for i in 5:
		var y = .046+.037*i
		bar(bars,Vector3(-.182,y,front(0.,y)-.032),Vector3(.182,y,front(0.,y)-.032),.012,.01)
	mesh_node(self,finish_mesh(bars),mat("3e3f45"))
	var slash = surface()
	bar(slash,Vector3(-.17,.215,front(0.,.215)-.042),Vector3(.17,.025,front(0.,.025)-.042),.01,.016)
	mesh_node(self,finish_mesh(slash),bright("85878c",.3))
	block(Vector3(0.,.12,front(0.,.12)-.048),Vector3(.05,.05,.01),mat("1d2d4c"))
	rail([[0.,-2.3],[.5,-2.288],[.72,-2.25],[.84,-2.17],[.888,-2.05],[.895,-1.9],[.895,-1.77]],.005)
	patch(front,[-.72,.72],[-.78,.78],-.3,-.2,-.06,mat("1a1a1d"))
	plate(Vector3(0.,-.1,-2.312),PI,"TURBO 93")

# Big black bumpers that run round to the wheels, with two ribs along them.
func rail(path,y):
	var skin_of = mat("19191d")
	return [bumper(path,[[y,.16],[y+.004,.03],[y-.006,.01],[y-.05,0.],[y-.054,.01],[y-.064,.01],[y-.068,0.],[y-.118,0.],[y-.122,.01],[y-.132,.01],[y-.136,.002],[y-.2,.012],[y-.235,.04],[y-.235,.16]],skin_of),
		bumper(path,[[y+.005,.07],[y+.005,.032]],mat("2e2f35"))]

func build_back(gloss,black,gap):
	cap(back,-.06,.47,2.35,gloss)
	var red = mat("a81d1a",.5)
	for side in [-1,1]:
		# The lid's own edge, slanting out toward the bottom.
		patch(back,[side*.655,side*.66],[side*.745,side*.75],.0,.47,.003,gap)
		patch(back,[side*.385,side*.66],[side*.385,side*.735],.058,.33,.008,mat("1b0a0b"))
		for part in [[.066,.146,0],[.152,.226,1],[.232,.32,0]]:
			var near = lerpf(.66,.735,(part[0]-.058)/.272)
			var far = lerpf(.66,.735,(part[1]-.058)/.272)
			var lens = patch(back,[side*.395,side*(near-.012)],[side*.395,side*(far-.012)],part[0],part[1],.016,red)
			if part[2]: backups.append(lens)
			else: tails.append(lens)
		# The corner piece is red, amber and red, and runs along the side.
		for part in [[.066,.15,0],[.156,.226,1],[.232,.32,0]]:
			var near = lerpf(.668,.743,(part[0]-.058)/.272)
			var far = lerpf(.668,.743,(part[1]-.058)/.272)
			var color = mat("ef7d1c",.35) if part[2] else red
			var lens = patch(back,[side*near,side*.805],[side*far,side*.8],part[0],part[1],.014,color)
			var turned = corner(side,[2.33,back(.81,part[0])],[2.345,back(.81,part[1])],part[0],part[1],.006,color)
			if not part[2]: tails.append_array([lens,turned])
	lettering("VOLVO",Vector3(-.56,.398,back(.56,.398)+.01),.00135,"d6d8db")
	lettering("940 TURBO",Vector3(.5,.392,back(.5,.392)+.01),.00125,"d0d2d6")
	lakes(Vector3(-.262,.185,back(.262,.185)+.005))
	plate(Vector3(.02,.19,back(0.,.19)+.008),0.,"TURBO 93","1f5fa8","e6e6e2","2c62b4")
	var key = CylinderMesh.new()
	key.top_radius = .014
	key.bottom_radius = .014
	key.height = .008
	mesh_node(self,key,bright("c4c6c9",.3),Vector3(.32,.2,back(.32,.2)+.005)).rotation.x = PI/2
	# It lets go a little on the right.
	patch(back,[-.78,.78],[-.79,.79],-.2,-.04,-.05,black)
	for part in rail([[0.,2.57],[.5,2.56],[.72,2.525],[.84,2.445],[.888,2.32],[.895,2.1],[.895,1.77]],.01):
		part.rotation = Vector3(0.,-.012,-.026)
		part.position = Vector3(0.,-.018,.0)

# The Great Lakes, cut from white vinyl.
func lakes(at):
	var white = mat("f1f0ea",.15)
	for lake in [
			[[-.5,.1],[-.38,.2],[-.24,.28],[-.12,.3],[-.02,.18],[.05,.16],[.0,.1],[-.12,.12],[-.2,.18],[-.26,.1],[-.36,.13]],
			[[-.13,.03],[-.04,.07],[-.05,-.05],[-.08,-.16],[-.1,-.28],[-.17,-.28],[-.19,-.16],[-.17,-.05]],
			[[-.02,.08],[.1,.1],[.24,.08],[.3,.0],[.24,-.03],[.2,-.13],[.14,-.1],[.14,-.01],[.05,.03]],
			[[.14,-.27],[.25,-.25],[.36,-.17],[.28,-.15],[.18,-.2]],
			[[.33,-.09],[.45,-.08],[.52,-.03],[.43,-.02],[.34,-.05]]]:
		var flat = PackedVector2Array()
		for p in lake: flat.append(Vector2(p[0],p[1])*.17)
		var st = surface()
		for i in Geometry2D.triangulate_polygon(flat): st.add_vertex(at+Vector3(flat[i].x,flat[i].y,0.))
		mesh_node(self,finish_mesh(st),white)

func build_wheel(wheel,side):
	rubber(wheel,side,.312,.098,.19)
	var silver = bright("bdbfc2",.34)
	lathe([[.085,.196],[.1,.194],[.102,.186],[.086,.174],[.03,.17]],side,silver,wheel)
	lathe([[.03,.17],[.02,.05]],side,mat("121215"),wheel)
	spokes(wheel,side,10,[[.05,.016,.092],[.11,.015,.09],[.178,.024,.084]],silver,.05)
	lathe([[.07,.068],[.1,.062],[.104,.05]],side,silver,wheel)
	lathe([[.104,.05],[.107,.046],[.107,0.]],side,mat("4a4d52"),wheel)
