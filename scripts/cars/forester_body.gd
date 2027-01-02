extends "res://scripts/cars/coach.gd"

# The silver Forester, drawn from the player’s own photos. A tall wagon with
# big clear headlights, fog lamps deep in the bumper, black bars on the roof,
# and a moonroof.
const GAP = "4b4e53"

func build(car,color,car_spec):
	driver = car
	edge = [[-2.,.775],[-1.85,.815],[-1.6,.84],[-1.2625,.853],[-.6,.858],[1.2625,.86],[1.7,.852],[2.,.825],[2.15,.79]]
	top = [[-2.,.3],[-1.85,.335],[-1.55,.39],[-1.2,.435],[-.86,.468],[.6,.478],[1.6,.486],[2.15,.49]]
	arch = .378
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	waist = .14
	tumble = .036
	tuck = .035
	glass_foot = [.47,.818]
	glass_head = [.965,.655]
	nose = {"profile":[[-.1,-2.1],[.1,-2.1],[.2,-2.075],[.31,-2.]],"plan":[[0.,0.],[.3,.012],[.5,.05],[.68,.14],[.8,.26],[.86,.36]]}
	tail = {"profile":[[-.1,2.13],[.15,2.14],[.49,2.09]],"plan":[[0.,0.],[.45,.02],[.68,.08],[.82,.17],[.87,.24]]}
	roof = [[-.27,.955,.64,.024],[-.16,.975,.655,.034],[.1,.985,.664,.042],[1.1,.982,.655,.045],[1.6,.965,.645,.04],[1.83,.938,.635,.03]]
	var gloss = paint(color,.45,-.1,.28)
	var black = mat(BLACK)
	var gap = mat(GAP)
	sides(-1.74,1.88,func(z): return opening(z,arch,.06 if z<-1.6 else (-.27 if z<1.3 else .06)),[.03,.09],gloss)
	liner(arch,mat("08080a"),.03)
	core(3.8,1.5,.42)
	for side in [-1,1]:
		# Painted door strips and the seams.
		for run in [[-.72,.3],[.33,.9]]:
			trace(side,[[run[0],-.02],[run[1],-.02]],.02,.05,gloss,.003)
			for y in [-.046,.006]: trace(side,[[run[0],y],[run[1],y]],.012,.004,gap,.007)
		trace(side,[[-.78,.46],[-.79,-.24]],.004,.007,gap)
		trace(side,[[.315,.47],[.315,-.24]],.004,.007,gap)
		trace(side,[[1.12,.475],[1.1,.25],[.98,.1],[.9,-.05],[.86,-.24]],.004,.007,gap)
		trace(side,[[-.84,-.27],[.84,-.27]],.02,.03,black,-.02)
		trace(side,[[-1.72,.1],[-1.64,.09]],.006,.02,mat("ef8a24",.3),.002)
	trace(1,[[1.5,.24],[1.5,.38],[1.64,.38],[1.64,.24],[1.5,.24]],.004,.005,gap)
	pulls([[.14,.345],[.94,.352]],[.2,.034],mat("16161a"))
	bonnet(.305,-.9,[.005,.06],[.5,.02],.16,gloss,gap)
	build_glass(gloss,black)
	build_roof(gloss,[.07,.07])
	moonroof(.4,-.02,.78)
	rails(.585,-.12,1.62,.045,black,[.14,1.14],"17171a")
	build_face(gloss,black,gap)
	build_back(gloss,black,gap)
	# The flaps are painted too.
	flaps([-.84,1.7],Vector2(.19,.2),"8f9398")
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func build_glass(gloss,black):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-.89,.466],[1.99,.486],[1.84,.94],[-.24,.958]],0.,gloss)
		pane(side,[[-.8,.48],[1.205,.488],[1.13,.93],[-.225,.935]],.004,black)
		pane(side,[[1.235,.5],[1.8,.505],[1.69,.9],[1.165,.908]],.004,black)
		for shape in [[[-.68,.51],[.29,.513],[.29,.905],[-.2,.908]],[[.36,.513],[1.05,.516],[.98,.902],[.36,.905]],[[1.265,.52],[1.76,.524],[1.665,.885],[1.2,.89]]]: pane(side,shape,.008,clear)
	var glass = {"foot":[.79,.47,-.88],"head":[.64,.955,-.25],"bow":[.17,.07],"crown":[.045,.024]}
	glazing(glass,1.,0.,1.,0.,gloss)
	glazing(glass,.975,.03,.985,.004,black)
	glazing(glass,.94,.085,.95,.008,clear)
	wipers(glass,[[-.52,.05,.0,.1],[.06,.05,.56,.12]])
	# A dark glass tailgate, with a wiper of its own.
	var hatch = {"foot":[.812,.486,1.985],"head":[.645,.938,1.83],"bow":[.11,.07],"crown":[.0,.03]}
	glazing(hatch,1.,0.,1.,0.,gloss)
	glazing(hatch,.87,.02,.95,.005,black)
	glazing(hatch,.84,.16,.91,.009,clear)
	heater(hatch,.78,8)
	rod(lay(hatch,0.,.06,.025),lay(hatch,-.5,.14,.022),.014,BLACK)
	block(lay(hatch,0.,.05,.02),Vector3(.06,.04,.04),black)
	brake_light(lay(hatch,0.,.985,.012),Vector3(.3,.02,.03))
	mirrors(Vector3(.96,.55,-.62),Vector3(.18,.13,.11),mat("3a3c40"),[-.7,.52])

func build_face(gloss,black,gap):
	cap(front,-.05,.305,-1.74,gloss)
	# A black grille with two gray bars, a bright frame and the blue oval.
	patch(front,[-.345,.345],[-.315,.315],.118,.298,.014,bright("d2d5d8",.2))
	patch(front,[-.328,.328],[-.3,.3],.13,.286,.02,mat("070709"))
	for y in [.182,.234]: patch(front,[-.318,.318],[-.318,.318],y-.01,y+.01,.034,bright("7f8388",.4))
	badge(Vector3(0.,.208,front(0.,.208)-.05),PI)
	for side in [-1,1]:
		# Big lamps that sweep round the corner, clear on both sides.
		patch(front,[side*.47,side*.79],[side*.44,side*.77],.125,.3,.006,black)
		patch(front,[side*.485,side*.785],[side*.455,side*.765],.137,.29,.012,bright("8d959b",.14))
		corner(side,[front(.79,.14),-1.64],[front(.77,.29),-1.76],.137,.29,.006,bright("8d959b",.14))
		fronts.append(patch(front,[side*.5,side*.62],[side*.49,side*.61],.152,.27,.02,mat("ffe2ae",4.)))
		patch(front,[side*.66,side*.785],[side*.67,side*.77],.145,.2,.018,mat("ef8a24",.35))
		corner(side,[front(.79,.15),-1.68],[front(.77,.2),-1.7],.145,.2,.01,mat("ef8a24",.35))
	shell([[0.,-2.185],[.35,-2.175],[.58,-2.12],[.72,-2.02],[.82,-1.87],[.86,-1.7],[.864,-1.625]],[[.118,.11],[.12,.02],[.105,.004],[.08,0.],[-.1,0.],[-.2,.01],[-.265,.035],[-.28,.06],[-.28,.2]],gloss)
	var chin = [[0.,-2.185],[.35,-2.175],[.58,-2.12]]
	block(Vector3(0.,-.225,-2.155),Vector3(.72,.035,.05),mat("0b0b0d"))
	for side in [-1,1]:
		# Fog lamps at the bottom of deep round wells.
		var at = Vector3(side*.655,-.11,-2.066)
		for part in [[.088,.0,"55595e",0.],[.078,.004,"1b1c1f",0.],[.05,.01,"c9ced2",0.],[.04,.014,"ffe9c0",1.6]]: disc(at,part[0],part[1],mat(part[2],part[3]),side*-.52)
	# An empty bracket where a front plate would go.
	block(Vector3(0.,-.045,-2.19),Vector3(.3,.03,.008),bright("c6c8ca",.4))
	for side in [-1,1]: block(Vector3(side*.09,-.045,-2.195),Vector3(.012,.012,.006),mat("2a2b2e"))

# A painted bumper that fills the whole corner.
func shell(path,rows,material): return bumper(path,rows,material)

# A round face looking forward, turned a little toward the corner.
func disc(at,radius,lift,material,turn=0.):
	var face = CylinderMesh.new()
	face.top_radius = radius
	face.bottom_radius = radius
	face.height = .004
	var facing = Basis(Vector3.UP,turn)
	var it = mesh_node(self,face,material,at+facing*Vector3(0.,0.,-lift))
	it.basis = facing*Basis(Vector3.RIGHT,PI/2)
	return it

# Six stars on a blue oval.
func badge(at,turn):
	var facing = Basis(Vector3.UP,turn)
	for part in [[.075,.045,0.,bright("d5d8db",.2)],[.068,.038,.004,mat("1c3f8c")]]:
		var oval = CylinderMesh.new()
		oval.top_radius = part[0]
		oval.bottom_radius = part[0]
		oval.height = .004
		var it = mesh_node(self,oval,part[3],at+facing*Vector3(0.,0.,part[2]))
		it.basis = facing*Basis(Vector3.RIGHT,PI/2)*Basis.from_scale(Vector3(1.,1.,part[1]/part[0]))
	for star in [[-.03,.008,.014],[.012,.014,.006],[.03,.01,.006],[.022,-.008,.006],[.042,-.006,.006],[.006,-.016,.006]]:
		for turned in [0.,PI/2]:
			var ray = mesh_node(self,box_mesh(Vector3(star[2]*2.,star[2]*.34,.002)),mat("eef1f4",.2),at+facing*Vector3(star[0],star[1],.008))
			ray.basis = facing*Basis(Vector3.BACK,turned)

func build_back(gloss,black,gap):
	cap(back,-.02,.488,1.88,gloss)
	# The gate, and dark trim under the glass.
	patch(back,[-.6,.6],[-.6,.6],.405,.478,.008,mat("1e2023"))
	lettering("SUBARU",Vector3(.2,.44,back(.2,.44)+.014),.0011,"c9ccd0")
	lettering("FORESTER",Vector3(-.43,.335,back(.43,.335)+.008),.00085,"6b6e73")
	lettering("XS",Vector3(-.5,.29,back(.5,.29)+.008),.0009,"6b6e73")
	badge(Vector3(0.,.345,back(0.,.345)+.006),0.)
	plate(Vector3(0.,.2,back(0.,.2)+.01),0.,"SILVER 05")
	var red = mat("a81d1a",.5)
	for side in [-1,1]:
		patch(back,[side*.605,side*.61],[side*.585,side*.59],.11,.49,.003,gap)
		# Tall lamps on the corners: red, clear, then red again.
		patch(back,[side*.615,side*.8],[side*.65,side*.775],.125,.475,.006,mat("2a0f0f"))
		for part in [[.135,.215,0],[.222,.268,1],[.275,.465,0]]:
			var inner = [lerpf(.625,.66,(part[0]-.135)/.33),lerpf(.625,.66,(part[1]-.135)/.33)]
			var lens = patch(back,[side*inner[0],side*.8],[side*inner[1],side*.78],part[0],part[1],.014,red)
			var turned = corner(side,[1.86,back(.805,part[0])],[1.9,back(.79,part[1])],part[0],part[1],.006,red)
			if part[2]:
				backups.append(lens)
				turned.material_override = mat("d9d3c6")
			else: tails.append_array([lens,turned])
	shell([[0.,2.262],[.45,2.25],[.68,2.18],[.81,2.05],[.86,1.86],[.864,1.63]],[[.118,.14],[.12,.02],[.1,.003],[.07,0.],[-.08,0.],[-.18,.012],[-.25,.05],[-.25,.2]],gloss)
	patch(back,[-.5,.5],[-.46,.46],-.245,-.17,.085,mat("2a2c30"))

func build_wheel(wheel,side):
	rubber(wheel,side,.332,.105,.205)
	var silver = bright("b4b7bb",.34)
	lathe([[.09,.212],[.104,.21],[.106,.2],[.09,.19],[.02,.186]],side,silver,wheel)
	lathe([[.02,.186],[.01,.04]],side,mat("101013"),wheel)
	spokes(wheel,side,8,[[.045,.018,.09],[.12,.024,.092],[.196,.031,.094]],silver,.05)
	lathe([[.07,.06],[.1,.055],[.103,.036]],side,silver,wheel)
	lathe([[.103,.036],[.106,.034],[.106,0.]],side,mat("2b3f6e"),wheel)
	nuts(wheel,side,5,.05,.098,.014,"55585d")
