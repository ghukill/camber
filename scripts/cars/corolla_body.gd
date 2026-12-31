extends "res://scripts/body.gd"

# The white Corolla wagon from the driveway. Black bumpers, black strips along
# the doors, and no roof rack. The mesh wheels and mudflaps are a treat.
const BLACK = "17171b"

func build(car,color,car_spec):
	driver = car
	edge = [[-2.02,.735],[-1.9,.79],[-1.7,.817],[-1.35,.829],[-.6,.832],[1.4,.832],[1.8,.822],[2.08,.79]]
	top = [[-2.02,.2],[-1.8,.243],[-1.45,.29],[-1.1,.323],[-.8,.343],[.3,.347],[1.3,.352],[2.08,.358]]
	arch = .347
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	axle_height = -.222
	glass_foot = [.35,.787]
	glass_head = [.80,.64]
	var white = paint(color,0.,-.1)
	var black = mat(BLACK)
	var dark = mat("0b0b0f")
	var steel = bright("b9bcc0",.3)
	var crest = func(z): return along(top,z)
	# The skin, with a soft lip rolled around each wheel.
	var lip = func(z,y):
		var r = INF
		for axle in axles: r = minf(r,Vector2(z-axle,y-axle_height).length())
		return .013*(1.-smoothstep(arch+.012,arch+.06,r))
	var under = func(z): return opening(z,arch,.02 if z<-1.5 else (-.285 if z<1. else -.225))
	var places = stations(-1.985,2.075,[arch,arch+.06])
	for side in [-1,1]:
		band(side,places,under,crest,lip,white,7)
		# Rubbing strips sit in line with the bumpers.
		for run in [[-.835,-.775],[-.75,.285],[.305,.825],[1.575,1.95]]:
			trace(side,[[run[0],-.022],[run[1],-.022]],.022,.044,black,.004)
		var gap = mat("3a3b3d")
		trace(side,[[-.762,.34],[-.762,-.2],[-.735,-.262]],.004,.007,gap)
		trace(side,[[.295,.342],[.295,-.262]],.004,.007,gap)
		trace(side,[[1.185,.345],[1.165,.12],[1.08,.075],[.98,.075],[.89,-.0],[.82,-.13],[.8,-.262]],.004,.007,gap)
		trace(side,[[-.735,-.262],[.8,-.262]],.004,.008,gap)
		# A shoulder crease from the headlight to the tail light.
		trace(side,[[-1.76,.205],[-1.4,.252],[-.8,.283],[2.06,.296]],.005,.006,mat("c9c9c6"),-.001)
		for z in [.155,1.0]:
			box(self,Vector3(side*(out(z,.235)+.004),.235,z),Vector3(.02,.052,.158),"0c0c0f")
			box(self,Vector3(side*(out(z,.245)+.017),.247,z+.012),Vector3(.02,.017,.104),BLACK)
		box(self,Vector3(side*(out(1.955,.1)+.002),.1,1.955),Vector3(.014,.034,.115),"a51d18",.25)
	liner(arch,dark,.014)
	# Fuel door on the driver’s side.
	trace(-1,[[1.415,.26],[1.56,.26],[1.56,.125],[1.415,.125],[1.415,.26]],.003,.005,mat("9b9c9b"))
	box(self,Vector3(0,-.04,.02),Vector3(1.2,.43,3.7),"0b0b0f")
	box(self,Vector3(0,-.275,.02),Vector3(1.5,.03,1.6),"121216")
	build_hood(white,dark)
	build_glass(white,black)
	build_face(black,dark,steel)
	build_back(white,black)
	for side in [-1,1]:
		# Mudflaps hang just behind each tire, kicked back a little.
		for axle in axles:
			box(self,Vector3(side*.745,-.31,axle+.352),Vector3(.205,.25,.012),"111114").rotation.x = -.1
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func build_hood(white,dark):
	var rows = []
	for z in [-1.985,-1.93,-1.8,-1.6,-1.35,-1.1,-.9,-.7]:
		var row = []
		var y = along(top,z)
		var reach = out(z,y)
		for f in [-1.,-.93,-.86,-.6,-.3,0.,.3,.6,.86,.93,1.]:
			var crown = .034*(1.-f*f)*smoothstep(-2.02,-1.7,z)
			row.append(Vector3(f*reach,y+crown,z-.055*(1.-f*f)*smoothstep(-1.7,-2.,z)))
		rows.append(row)
	var st = surface()
	for i in range(1,rows.size()):
		for j in range(1,rows[i].size()): quad(st,rows[i-1][j-1],rows[i-1][j],rows[i][j],rows[i][j-1])
	mesh_node(self,finish_mesh(st),white)
	var lines = surface()
	for side in [-1,1]:
		for i in range(2,rows.size()):
			var j = 5+side*4
			bar(lines,rows[i-1][j]+Vector3.UP*.001,rows[i][j]+Vector3.UP*.001,.006,.004)
	mesh_node(self,finish_mesh(lines),mat("3a3b3d"))
	# The dark cowl at the foot of the windshield.
	sheet([[.70,.372,-.86],[.735,.374,-.76]],dark)

func build_glass(white,black):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-.80,.345],[2.0,.35],[1.68,.8],[-.1,.8]],0.,black)
		pane(side,[[-.60,.372],[.262,.372],[.232,.765],[-.045,.765]],.005,clear)
		pane(side,[[.352,.372],[.80,.372],[.765,.765],[.322,.765]],.005,clear)
		pane(side,[[.835,.372],[1.145,.372],[1.03,.765],[.8,.765]],.005,clear)
		pane(side,[[1.262,.372],[1.868,.372],[1.625,.765],[1.142,.765]],.005,clear)
		# Vent slats behind the last window.
		for i in 7:
			var u = (i+.6)/7.
			var z = lerpf(1.905,1.665,u)
			var y = lerpf(.385,.755,u)
			var x = side*(remap(y,glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+.007)
			box(self,Vector3(x,y,z),Vector3(.006,.008,.062),"33343a")
		pane(side,[[1.985,.345],[2.06,.345],[1.735,.81],[1.665,.81]],.007,white)
		# The windshield pillar, and a narrow gutter over the doors.
		var post = surface()
		bar(post,Vector3(side*.785,.35,-.812),Vector3(side*.636,.803,-.112),.045,.042)
		mesh_node(self,finish_mesh(post),white)
		rod(Vector3(side*.646,.806,-.1),Vector3(side*.648,.806,1.69),.014,BLACK)
		box(self,Vector3(side*.875,.405,-.52),Vector3(.2,.115,.075),BLACK)
		box(self,Vector3(side*.878,.407,-.478),Vector3(.168,.088,.012),"9ba3ab")
		box(self,Vector3(side*.79,.37,-.52),Vector3(.06,.04,.05),BLACK)
	sheet([[.772,.352,-.815],[.632,.805,-.115]],black)
	sheet([[.725,.38,-.782],[.602,.782,-.161]],clear)
	# The roof has a gentle crown and drops a little toward the back.
	var roof = []
	for part in [[-.125,.806,.625,.012],[-.06,.83,.636,.02],[.25,.846,.646,.026],[1.0,.846,.65,.026],[1.55,.832,.65,.022],[1.7,.815,.645,.016],[1.735,.8,.638,.01]]:
		var row = []
		for f in [-1.,-.985,-.93,-.7,-.35,0.,.35,.7,.93,.985,1.]:
			var side_drop = .03*pow(absf(f),14.)
			row.append(Vector3(f*(part[2]+.008),part[1]+part[3]*(1.-f*f)-side_drop,part[0]))
		roof.append(row)
	var st = surface()
	for i in range(1,roof.size()):
		for j in range(1,roof[i].size()): quad(st,roof[i-1][j-1],roof[i-1][j],roof[i][j],roof[i][j-1])
	mesh_node(self,finish_mesh(st),white)
	for side in [-1,1]:
		rod(Vector3(side*.31-.02,.394,-.8),Vector3(side*.31+.4,.403,-.745),.016,BLACK)
	# The tailgate glass, with the badge band along its foot.
	sheet([[.655,.805,1.722],[.785,.33,2.052]],white)
	sheet([[.612,.775,1.752],[.725,.345,2.051]],black)
	sheet([[.582,.75,1.776],[.682,.425,2.002]],clear)

func build_face(black,dark,steel):
	# Headlights run back around the corners. Clear in front, amber outside.
	sheet([[.72,.205,-1.985],[.735,.02,-2.0]],dark)
	var lens = bright("cfd6da",.2)
	for side in [-1,1]:
		var st = surface()
		var foot = [Vector3(.335*side,.052,-2.044),Vector3(.55*side,.052,-2.026),Vector3(.7*side,.052,-1.985)]
		var head = [Vector3(.335*side,.188,-2.03),Vector3(.55*side,.186,-2.01),Vector3(.7*side,.183,-1.963)]
		for i in 2: quad(st,foot[i],foot[i+1],head[i+1],head[i])
		mesh_node(self,finish_mesh(st),lens)
		var glow = box(self,Vector3(.5*side,.121,-2.03),Vector3(.21,.088,.014),"ffe2ae",4.)
		glow.rotation.y = -.085*side
		fronts.append(glow)
		st = surface()
		var corner = [Vector3(.706*side,.052,-1.984),Vector3(.778*side,.052,-1.93),Vector3(.823*side,.052,-1.79)]
		var above = [Vector3(.706*side,.183,-1.961),Vector3(.772*side,.19,-1.9),Vector3(.816*side,.2,-1.74)]
		for i in 2: quad(st,corner[i],corner[i+1],above[i+1],above[i])
		mesh_node(self,finish_mesh(st),lens)
		st = surface()
		quad(st,Vector3(.784*side,.078,-1.93),Vector3(.828*side,.078,-1.8),Vector3(.824*side,.158,-1.79),Vector3(.781*side,.158,-1.905))
		mesh_node(self,finish_mesh(st),mat("f2791c",.35))
	box(self,Vector3(0,.122,-2.035),Vector3(.655,.14,.03),"0d0d10")
	for i in 4: box(self,Vector3(0,.076+.03*i,-2.054),Vector3(.64,.007,.012),"2c2d33")
	lettering("TOYOTA",Vector3(0,.124,-2.066),.0011,"d5d8da",PI)
	# One deep black bumper wraps back to the wheels.
	var path = [[0.,-2.115],[.35,-2.105],[.62,-2.06],[.765,-1.98],[.832,-1.83],[.85,-1.62],[.846,-1.558]]
	bumper(path,[[.048,.11],[.048,.012],[.03,0.],[-.045,-.004],[-.052,.01],[-.066,.01],[-.073,-.002],[-.17,.004],[-.25,.06],[-.255,.16]],black)
	for side in [-1,1]:
		box(self,Vector3(.52*side,-.115,-2.077),Vector3(.13,.042,.02),"b65218",.2).rotation.y = -.13*side
	plate(Vector3(0,-.082,-2.125),PI)

func build_back(white,black):
	# The tailgate below the glass, then a full-width black bumper.
	sheet([[.785,.345,2.05],[.79,.2,2.085],[.785,.03,2.09]],white)
	var seam = mat("3a3b3d")
	var st = surface()
	for side in [-1,1]:
		bar(st,Vector3(side*.625,.335,2.056),Vector3(side*.625,.045,2.093),.007,.004)
		# Tall corner lamps, amber over clear over red. The clear one is for backing up.
		for part in [[.233,.32,"f28a1e",.4],[.172,.229,"d9d3c6",0.],[.07,.168,"d5201a",1.5]]:
			var lamp = box(self,Vector3(side*.715,(part[0]+part[1])*.5,2.083),Vector3(.15,part[1]-part[0],.045),part[2],part[3])
			if part[3]==1.5: tails.append(lamp)
			var wrapped = box(self,Vector3(side*.795,(part[0]+part[1])*.5,2.05),Vector3(.022,part[1]-part[0],.085),part[2],minf(part[3],.4))
			if part[3]==0.: backups.append_array([lamp,wrapped])
	mesh_node(self,finish_mesh(st),seam)
	box(self,Vector3(0,.245,2.09),Vector3(.62,.042,.028),"d6d7d6")
	box(self,Vector3(0,.226,2.098),Vector3(.6,.008,.02),"3a3b3d")
	plate(Vector3(0,.135,2.105),0.)
	var path = [[0.,2.262],[.45,2.253],[.7,2.2],[.81,2.1],[.846,1.975],[.846,1.93]]
	bumper(path,[[.04,.15],[.042,.012],[.022,0.],[-.045,-.004],[-.052,.01],[-.066,.01],[-.073,-.002],[-.16,.01],[-.225,.06],[-.23,.16]],black)
	lettering("TOYOTA",Vector3(-.5,.383,2.052),.00105,"dfdcd4").rotation.x = -.6
	lettering("COROLLA",Vector3(.48,.383,2.052),.00105,"dfdcd4").rotation.x = -.6
	# Heating wires and a parked wiper on the slope of the glass.
	var hatch = Node3D.new()
	add_child(hatch)
	hatch.position = Vector3(0,.425,2.008)
	hatch.rotation.x = -.607
	for i in 8: box(hatch,Vector3(0,.04+i*.042,.0),Vector3(1.29-i*.018,.0025,.003),"6e5550")
	box(hatch,Vector3(.05,-.035,.022),Vector3(.07,.04,.04),BLACK)
	box(hatch,Vector3(.2,.0,.032),Vector3(.33,.016,.014),BLACK).rotation.z = .2
	box(hatch,Vector3(.3,.045,.02),Vector3(.44,.012,.016),BLACK).rotation.z = .1

func plate(at,turn):
	var card = Node3D.new()
	add_child(card)
	card.position = at
	card.rotation.y = turn
	box(card,Vector3.ZERO,Vector3(.305,.152,.008),"d8d6cb")
	box(card,Vector3(0,.058,.005),Vector3(.29,.022,.002),"3e6f86")
	var text = lettering("CBR 088",Vector3(0,-.012,.008),.00154,"1a2841")
	text.reparent(card,false)

# Fifteen-inch mesh wheels with a polished lip.
func build_wheel(wheel,side):
	lathe([[-.088,.17],[-.1,.246],[-.084,.282],[-.07,.292],
		[-.045,.292],[-.042,.284],[-.038,.284],[-.036,.292],
		[-.004,.292],[-.002,.284],[.002,.284],[.004,.292],
		[.036,.292],[.038,.284],[.042,.284],[.045,.292],
		[.07,.292],[.087,.282],[.1,.262],[.104,.25],[.102,.248],
		[.104,.246],[.105,.222],[.1,.208],[.09,.203]],side,tire_rubber(.29),wheel)
	lathe([[.088,.205],[.106,.204],[.106,.198],[.098,.194],[.05,.188]],side,bright("dfe2e5",.16),wheel)
	lathe([[.03,.19],[.03,0.]],side,mat("0c0c10"),wheel,24)
	var st = surface()
	st.set_smooth_group(-1)
	# Two layers of spokes lean opposite ways and cross near the rim.
	for i in 16:
		for lean in [-1,1]:
			var a = TAU*(i+.25*lean)/16
			var b = a+lean*.42
			var foot = Vector3(side*.1,cos(a)*.052,sin(a)*.052)
			var tip = Vector3(side*.076,cos(b)*.193,sin(b)*.193)
			bar(st,foot,tip,.011,.0085)
	mesh_node(wheel,finish_mesh(st),bright("cfd2d6",.28))
	lathe([[.096,.06],[.108,.05],[.112,.032],[.112,0.]],side,bright("bfc3c8",.25),wheel,24)
	lathe([[.1135,.021],[.1145,0.]],side,mat("1a1a20"),wheel,18)
