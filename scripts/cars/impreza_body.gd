extends "res://scripts/cars/coach.gd"

# The 1994 Impreza hatchback. There are no photos of the player’s, so this is
# the ordinary one: small, round, blue with a touch of green, and plastic
# covers on the wheels.
const GAP = "0c2436"

func build(car,color,car_spec):
	driver = car
	edge = [[-1.97,.76],[-1.8,.805],[-1.26,.836],[-.6,.84],[1.26,.84],[1.75,.826],[2.,.795],[2.1,.77]]
	top = [[-1.97,.19],[-1.8,.225],[-1.5,.285],[-1.2,.33],[-.8,.382],[.6,.408],[1.5,.43],[2.1,.445]]
	arch = .342
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	waist = .1
	tumble = .05
	tuck = .03
	glass_foot = [.385,.79]
	glass_head = [.84,.61]
	nose = {"profile":[[-.1,-2.07],[.06,-2.065],[.13,-2.04],[.2,-1.975]],"plan":[[0.,0.],[.3,.018],[.5,.06],[.66,.13],[.79,.25],[.85,.34]]}
	tail = {"profile":[[-.1,2.12],[.12,2.13],[.43,2.06]],"plan":[[0.,0.],[.4,.018],[.62,.07],[.8,.17],[.86,.25]]}
	roof = [[-.15,.838,.59,.02],[-.04,.856,.606,.032],[.2,.866,.617,.04],[.9,.862,.61,.042],[1.36,.84,.604,.036],[1.58,.812,.592,.024]]
	var gloss = paint(color,.35,-.1,.28)
	var black = mat(BLACK)
	var gap = mat(GAP)
	sides(-1.7,1.86,func(z): return opening(z,arch,.02 if z<-1.55 else (-.25 if z<1.3 else .04)),[.022,.07],gloss)
	liner(arch,mat("08080a"),.022)
	core(3.7,1.46,.36)
	for side in [-1,1]:
		for run in [[-.74,.26],[.29,.84]]: trace(side,[[run[0],-.0],[run[1],-.0]],.02,.036,black,.001)
		trace(side,[[-.76,.38],[-.77,-.22]],.004,.007,gap)
		trace(side,[[.275,.4],[.275,-.22]],.004,.007,gap)
		trace(side,[[1.06,.42],[1.04,.22],[.95,.06],[.88,-.22]],.004,.007,gap)
		trace(side,[[-.86,-.24],[.86,-.24]],.02,.03,black,-.018)
		trace(side,[[-1.62,.08],[-1.56,.078]],.006,.022,mat("ef8a24",.3),.002)
	trace(1,[[1.5,.2],[1.5,.33],[1.63,.33],[1.63,.2],[1.5,.2]],.004,.005,gap)
	pulls([[.1,.3],[.87,.312]],[.17,.03],mat("16161a"))
	bonnet(.195,-.8,[.004,.06],[.42,.01],.17,gloss,gap)
	build_glass(gloss,black)
	build_roof(gloss,[.06,.08])
	build_face(gloss,black)
	build_back(gloss,black,gap)
	flaps([1.64],Vector2(.17,.13))
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func build_glass(gloss,black):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-.81,.382],[1.95,.438],[1.59,.812],[-.13,.84]],0.,gloss)
		pane(side,[[-.72,.395],[1.8,.442],[1.51,.79],[-.115,.818]],.004,black)
		for shape in [[[-.61,.424],[.25,.438],[.25,.795],[-.1,.796]],[[.32,.44],[1.0,.452],[.93,.786],[.32,.794]],[[1.08,.456],[1.67,.468],[1.445,.766],[1.01,.784]]]: pane(side,shape,.008,clear)
	var glass = {"foot":[.765,.384,-.8],"head":[.592,.838,-.13],"bow":[.17,.06],"crown":[.05,.02]}
	glazing(glass,1.,0.,1.,0.,gloss)
	glazing(glass,.975,.03,.985,.004,black)
	glazing(glass,.94,.08,.95,.008,clear)
	wipers(glass,[[-.52,.05,.0,.1],[.06,.05,.56,.12]])
	var hatch = {"foot":[.775,.44,1.945],"head":[.6,.812,1.58],"bow":[.11,.08],"crown":[.01,.024]}
	glazing(hatch,1.,0.,1.,0.,gloss)
	glazing(hatch,.88,.03,.95,.005,black)
	glazing(hatch,.85,.08,.92,.009,clear)
	heater(hatch,.8,9)
	rod(lay(hatch,0.,.02,.025),lay(hatch,-.52,.12,.022),.013,BLACK)
	block(lay(hatch,0.,.01,.02),Vector3(.055,.035,.04),black)
	brake_light(lay(hatch,0.,.94,.012),Vector3(.24,.02,.03))
	mirrors(Vector3(.915,.45,-.55),Vector3(.165,.105,.1),mat("18181b"),[-.62,.43])

func build_face(gloss,black):
	cap(front,-.05,.195,-1.7,gloss)
	# Slim lamps with the corners wrapped round, and a thin grille between.
	patch(front,[-.29,.29],[-.27,.27],.075,.165,.008,mat("0a0a0c"))
	for y in [.103,.133]: patch(front,[-.28,.28],[-.275,.275],y-.004,y+.004,.014,mat("4a4d53"))
	for part in [[.06,.032,.02,bright("d5d8db",.2)],[.053,.026,.024,mat("1c3f8c")]]:
		var oval = CylinderMesh.new()
		oval.top_radius = part[0]
		oval.bottom_radius = part[0]
		oval.height = .004
		var it = mesh_node(self,oval,part[3],Vector3(0.,.12,front(0.,.12)-part[2]))
		it.basis = Basis(Vector3.RIGHT,PI/2)*Basis.from_scale(Vector3(1.,1.,part[1]/part[0]))
	for side in [-1,1]:
		patch(front,[side*.325,side*.665],[side*.32,side*.655],.062,.175,.006,black)
		patch(front,[side*.335,side*.655],[side*.33,side*.645],.07,.167,.012,bright("b6bec3",.14))
		fronts.append(patch(front,[side*.37,side*.56],[side*.37,side*.55],.082,.156,.02,mat("ffe2ae",4.)))
		patch(front,[side*.675,side*.79],[side*.665,side*.775],.066,.172,.012,mat("ef8a24",.35))
		corner(side,[front(.79,.07),-1.66],[front(.775,.17),-1.72],.07,.168,.007,mat("ef8a24",.35))
	bumper([[0.,-2.125],[.35,-2.112],[.58,-2.05],[.72,-1.94],[.81,-1.79],[.845,-1.66],[.847,-1.61]],[[.055,.1],[.057,.02],[.045,.004],[.03,0.],[-.1,0.],[-.19,.012],[-.245,.04],[-.25,.18]],gloss)
	bumper([[0.,-2.128],[.35,-2.115],[.58,-2.053],[.72,-1.943],[.81,-1.793],[.848,-1.66],[.85,-1.61]],[[.0,.004],[-.002,0.],[-.026,0.],[-.028,.004]],black)
	block(Vector3(0.,-.15,-2.1),Vector3(.7,.06,.05),mat("0a0a0c"))
	plate(Vector3(0.,-.065,-2.142),PI,"BLUE 94")

func build_back(gloss,black,gap):
	cap(back,-.02,.442,1.86,gloss)
	var red = mat("a81d1a",.5)
	for side in [-1,1]:
		patch(back,[side*.58,side*.584],[side*.575,side*.579],.06,.44,.003,gap)
		# Lamps stacked red, amber and clear.
		patch(back,[side*.592,side*.8],[side*.588,side*.77],.115,.4,.006,mat("2a0f0f"))
		for part in [[.123,.175,1],[.182,.235,2],[.242,.392,0]]:
			var color = mat("ef7d1c",.35) if part[2]==2 else red
			var lens = patch(back,[side*.6,side*.8],[side*.597,side*.775],part[0],part[1],.014,color)
			var turned = corner(side,[1.9,back(.805,part[0])],[1.9,back(.785,part[1])],part[0],part[1],.007,color)
			if part[2]==1:
				backups.append(lens)
				turned.material_override = mat("d9d3c6")
			elif part[2]==0: tails.append_array([lens,turned])
	patch(back,[-.56,.56],[-.56,.56],.115,.3,.006,mat("143f5f"))
	plate(Vector3(0.,.205,back(0.,.205)+.022),0.,"BLUE 94")
	lettering("SUBARU",Vector3(-.39,.36,back(.39,.36)+.008),.00095,"c9ccd0")
	lettering("IMPREZA",Vector3(.38,.36,back(.38,.36)+.008),.0008,"c9ccd0")
	bumper([[0.,2.225],[.42,2.212],[.65,2.14],[.79,2.],[.846,1.82],[.849,1.61]],[[.085,.12],[.087,.02],[.072,.004],[.05,0.],[-.1,0.],[-.18,.012],[-.225,.04],[-.23,.18]],gloss)
	bumper([[0.,2.228],[.42,2.215],[.65,2.143],[.79,2.003],[.849,1.82],[.852,1.61]],[[.02,.004],[.018,0.],[-.01,0.],[-.012,.004]],black)

# A plain steel wheel behind a seven-spoke plastic cover.
func build_wheel(wheel,side):
	rubber(wheel,side,.298,.088,.178)
	var cover = bright("a9adb2",.42)
	cover.metallic = .4
	lathe([[.08,.186],[.096,.182],[.1,.17],[.094,.158]],side,cover,wheel)
	lathe([[.06,.16],[.055,.03]],side,mat("17181b"),wheel)
	spokes(wheel,side,7,[[.03,.02,.098],[.1,.029,.1],[.165,.045,.095]],cover,.03)
	lathe([[.085,.062],[.104,.055],[.107,.03],[.107,0.]],side,cover,wheel)
