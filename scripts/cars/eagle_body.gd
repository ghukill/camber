extends "res://scripts/body.gd"

# The Eagle in Jamaican Beige over Copper Brown, with chrome between the two.
# The outlines are measured from a side view of a car just like the old one.
const BLACK = "17171b"
const FLARE = .492
const LINE = -.004

func build(car,colors,car_spec):
	driver = car
	edge = [[-2.13,.835],[-1.98,.868],[-1.7,.886],[-1.388,.892],[-.6,.894],[1.4,.894],[1.9,.884],[2.15,.862],[2.29,.83]]
	top = [[-2.13,.25],[-2.07,.292],[-1.95,.328],[-1.77,.366],[-1.44,.402],[-1.05,.43],[-.74,.438],[-.6,.425],[2.12,.425],[2.22,.408],[2.29,.375]]
	arch = .4
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	axle_height = -.243
	waist = .12
	tumble = .05
	tuck = .03
	glass_foot = [.42,.812]
	glass_head = [.80,.645]
	var cream = paint(colors[0],0.,-.14)
	var copper = paint(colors[1],.42,-.08)
	var chrome = bright()
	var black = mat(BLACK)
	var dark = mat("0b0b0f")
	var gap = mat("55493a")
	var crest = func(z): return along(top,z)
	var lip = func(z): return opening(z,FLARE,LINE)
	var under = func(z): return opening(z,arch,-.237 if absf(z)<1.2 else (-.2 if absf(z)<1.95 else -.165))
	var plain = func(_z,_y): return 0.
	# The flares and sills are one long plastic molding that stands off the
	# doors and swells over each tire.
	var swell = func(z,y):
		var r = INF
		for axle in axles: r = minf(r,Vector2(z-axle,y-axle_height).length())
		var foot = .016*smoothstep(-.115,-.135,y)*float(absf(z)<1.1)
		return maxf(.006+foot,.006+.03*(1.-smoothstep(arch+.02,FLARE,r)))
	var places = stations(-2.1,2.275,[arch,FLARE])
	for side in [-1,1]:
		band(side,places,lip,crest,plain,cream,8)
		band(side,places,under,lip,swell,copper,8)
		# Bright arcs over the wheels, and a black and bright strip between.
		for axle in axles:
			var arc = []
			for i in 33:
				var a = lerpf(.02,.98,i/32.)*(PI-2.*asin((LINE-axle_height)/FLARE))+asin((LINE-axle_height)/FLARE)
				arc.append([axle-cos(a)*(FLARE+.004),axle_height+sin(a)*(FLARE+.004)])
			trace(side,arc,.02,.017,chrome,.008)
		for run in [[-.925,-.842],[-.814,.275],[.301,.925],[1.86,2.24],[-2.07,-1.855]]:
			trace(side,[[run[0],LINE-.003],[run[1],LINE-.003]],.016,.036,black,.008)
			trace(side,[[run[0]+.004,LINE-.003],[run[1]-.004,LINE-.003]],.022,.011,chrome,.0085)
		# Door gaps. The front edge leans away from the windshield pillar.
		trace(side,[[-.72,.42],[-.8,.36],[-.828,.3],[-.828,.1],[-.8,-.2]],.004,.007,gap,.0005)
		trace(side,[[.288,.42],[.288,-.115]],.004,.007,gap,.0005)
		trace(side,[[1.03,.42],[1.1,.355],[1.097,.24],[1.06,.17],[.98,.08],[.935,LINE]],.004,.007,gap,.0005)
		trace(side,[[-.8,-.118],[.93,-.118]],.004,.006,mat("50260f"),.008)
		# Twin pinstripes run back from the front corner, and one more line
		# crosses the doors between the wheels.
		var line_mat = mat("6e4a30")
		var stripe = [[-2.045,.1],[-2.03,.2],[-1.99,.25],[-1.9,.274],[-1.7,.294],[-1.3,.322],[-.8,.343],[-.2,.354],[.6,.358],[2.13,.352]]
		trace(side,stripe,.003,.005,line_mat)
		trace(side,stripe.map(func(p): return [p[0]+(.012 if p[0]<-1.95 else 0.),p[1]-.012]),.003,.003,line_mat)
		for run in [[-.955,-.842],[-.814,.275],[.301,1.0]]: trace(side,[[run[0],.116],[run[1],.116]],.004,.007,line_mat,.001)
		for z in [.157,.943]:
			mesh_node(self,box_mesh(Vector3(.014,.062,.134)),chrome,Vector3(side*(out(z,.274)+.001),.274,z))
			box(self,Vector3(side*(out(z,.274)+.006),.274,z+.036),Vector3(.01,.044,.044),"121215")
			mesh_node(self,box_mesh(Vector3(.022,.042,.076)),chrome,Vector3(side*(out(z,.274)+.006),.274,z-.02))
		box(self,Vector3(side*(out(-1.938,.155)+.001),.155,-1.938),Vector3(.016,.04,.175),"f0621a",.4).rotation.y = -.11*side
		# Chrome letters on the fender, and the reason for all this at the back.
		lettering("Eagle",Vector3(side*(out(-.94,.21)+.006),.21,-.94),.0014,"5b6fa0",side*PI/2)
		box(self,Vector3(side*(out(-.93,.172)+.002),.172,-.93),Vector3(.008,.02,.068),"4a4f5c")
		lettering("4 WHEEL DRIVE",Vector3(side*(out(2.0,.203)+.006),.203,1.99),.00062,"f1efe8",side*PI/2)
	liner(arch,dark,.036)
	box(self,Vector3(0,.0,.05),Vector3(1.25,.45,4.1),"0b0b0f")
	box(self,Vector3(0,-.25,0),Vector3(1.55,.03,1.8),"121216")
	build_hood(cream,chrome)
	build_glass(cream,chrome,black)
	build_rack(chrome)
	build_face(cream,copper,chrome,black,dark)
	build_back(cream,copper,chrome,black)
	for side in [-1,1]:
		for axle in axles:
			box(self,Vector3(side*.785,-.33,axle+.43),Vector3(.23,.31,.013),"111114").rotation.x = -.16 if axle<0. else -.04
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func box_mesh(size):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

func build_hood(cream,chrome):
	# A long flat hood with two raised lines and a bright strip down the middle.
	var rows = []
	var shape = [-1.,-.95,-.88,-.74,-.66,-.6,-.35,-.12,0.,.12,.35,.6,.66,.74,.88,.95,1.]
	for z in [-2.108,-2.09,-2.06,-2.0,-1.9,-1.77,-1.6,-1.35,-1.1,-.9,-.68]:
		var row = []
		var y = along(top,z)
		var reach = out(z,y)
		var full = smoothstep(-2.11,-1.95,z)
		for f in shape:
			var crown = .03*(1.-f*f)*full
			if absf(f)<.63: crown += .009*full
			row.append(Vector3(f*reach,y+crown,z))
		rows.append(row)
	var st = surface()
	for i in range(1,rows.size()):
		for j in range(1,shape.size()): quad(st,rows[i-1][j-1],rows[i-1][j],rows[i][j],rows[i][j-1])
	mesh_node(self,finish_mesh(st),cream)
	var lines = surface()
	var center = surface()
	for i in range(1,rows.size()-1):
		for j in [2,14]: bar(lines,rows[i-1][j],rows[i][j],.007,.004)
		bar(center,rows[i-1][8]+Vector3.UP*.002,rows[i][8]+Vector3.UP*.002,.013,.007)
	mesh_node(self,finish_mesh(lines),mat("55493a"))
	mesh_node(self,finish_mesh(center),chrome)
	# Hood ornament on its little stalk.
	rod(Vector3(0,.345,-1.975),Vector3(0,.39,-1.94),.009,"c9ccd0")
	mesh_node(self,box_mesh(Vector3(.046,.048,.008)),chrome,Vector3(0,.41,-1.935))
	box(self,Vector3(-.009,.41,-1.94),Vector3(.014,.03,.004),"b3282a")
	box(self,Vector3(.009,.41,-1.94),Vector3(.014,.03,.004),"2a4a8c")
	# Air slots at the foot of the windshield.
	for i in 24:
		var x = (i-11.5)*.045
		if absf(x)>.06: box(self,Vector3(x,.4785-.04*x*x,-.8),Vector3(.026,.004,.062),"4d4335")

func framed(side,points,clear,chrome):
	pane(side,points,.004,clear)
	var st = surface()
	for i in points.size():
		var ends = []
		for p in [points[i],points[(i+1)%points.size()]]:
			ends.append(Vector3(side*(remap(p[1],glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+.006),p[1],p[0]))
		bar(st,ends[0],ends[1],.013,.013)
	mesh_node(self,finish_mesh(st),chrome)

func build_glass(cream,chrome,black):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-.735,.41],[2.2,.41],[1.57,.805],[-.24,.805]],0.,cream)
		framed(side,[[-.53,.437],[.206,.437],[.223,.775],[-.125,.775]],clear,chrome)
		framed(side,[[.34,.437],[.96,.437],[.985,.455],[.812,.765],[.79,.775],[.337,.775]],clear,chrome)
		framed(side,[[1.135,.497],[1.86,.497],[1.88,.515],[1.54,.7],[1.375,.762],[1.29,.773],[.905,.775],[1.075,.53]],clear,chrome)
		# A second fine stripe follows the shape of the last window.
		var halo = surface()
		var shape = [[1.12,.462],[1.9,.462],[1.935,.49],[1.92,.52],[1.56,.728],[1.385,.79],[.86,.795]]
		for i in range(1,shape.size()):
			var ends = []
			for p in [shape[i-1],shape[i]]: ends.append(Vector3(side*(remap(p[1],glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+.002),p[1],p[0]))
			bar(halo,ends[0],ends[1],.004,.005)
		mesh_node(self,finish_mesh(halo),mat("6e4a30"))
		box(self,Vector3(side*.808,.455,.27),Vector3(.008,.04,.03),"2a2c33")
		var post = surface()
		bar(post,Vector3(side*.8,.415,-.735),Vector3(side*.641,.8,-.248),.046,.044)
		mesh_node(self,finish_mesh(post),cream)
		# Chrome mirrors on short arms.
		mesh_node(self,box_mesh(Vector3(.165,.11,.06)),chrome,Vector3(side*.93,.492,-.38))
		box(self,Vector3(side*.93,.492,-.347),Vector3(.145,.09,.008),"8d959c")
		rod(Vector3(side*.9,.44,-.38),Vector3(side*.835,.395,-.38),.022,"c9ccd0")
	sheet([[.772,.43,-.735],[.626,.806,-.24]],black)
	sheet([[.735,.45,-.716],[.603,.788,-.27]],clear)
	var trim = surface()
	var corners = [Vector3(-.746,.44,-.733),Vector3(.746,.44,-.733),Vector3(.615,.797,-.263),Vector3(-.615,.797,-.263)]
	for i in 4: bar(trim,corners[i]+Vector3(0,.006,-.006),corners[(i+1)%4]+Vector3(0,.006,-.006),.017,.017)
	corners = [Vector3(-.67,.462,2.162),Vector3(.67,.462,2.162),Vector3(.575,.778,1.625),Vector3(-.575,.778,1.625)]
	for i in 4: bar(trim,corners[i]+Vector3(0,.007,.005),corners[(i+1)%4]+Vector3(0,.007,.005),.015,.015)
	for side in [-1,1]: bar(trim,Vector3(side*.655,.806,-.24),Vector3(side*.657,.806,1.5),.014,.014)
	mesh_node(self,finish_mesh(trim),chrome)
	var roof = []
	for part in [[-.255,.804,.625,.01],[-.18,.822,.64,.02],[.25,.834,.65,.024],[1.0,.836,.652,.024],[1.4,.829,.65,.02],[1.53,.812,.645,.014],[1.575,.798,.638,.008]]:
		var row = []
		for f in [-1.,-.985,-.93,-.7,-.35,0.,.35,.7,.93,.985,1.]:
			row.append(Vector3(f*(part[2]+.006),part[1]+part[3]*(1.-f*f)-.024*pow(absf(f),14.),part[0]))
		roof.append(row)
	var st = surface()
	for i in range(1,roof.size()):
		for j in range(1,roof[i].size()): quad(st,roof[i-1][j-1],roof[i-1][j],roof[i][j],roof[i][j-1])
	mesh_node(self,finish_mesh(st),cream)
	# Wipers folded low across the glass, and the long radio antenna.
	rod(Vector3(-.06,.467,-.722),Vector3(-.58,.487,-.68),.014,BLACK)
	rod(Vector3(.6,.467,-.722),Vector3(.08,.492,-.676),.014,BLACK)
	rod(Vector3(.80,.41,-.93),Vector3(.795,1.06,-.90),.004,"a9acb0")

# Low chrome rails on slanted feet, with a bar across each end.
func build_rack(chrome):
	var st = surface()
	for side in [-1,1]:
		var x = side*.555
		var path = [Vector3(x,.845,-.115),Vector3(x,.887,.0),Vector3(x,.895,.1),Vector3(x,.893,1.32),Vector3(x,.885,1.4),Vector3(x,.842,1.5)]
		for i in range(1,path.size()): bar(st,path[i-1],path[i],.032,.02)
		bar(st,Vector3(x,.84,.696),Vector3(x,.89,.696),.03,.03)
		for z in [-.115,1.5]: bar(st,Vector3(x,.838,z-.03),Vector3(x,.838,z+.03),.05,.012)
	for z in [.02,1.38]: bar(st,Vector3(-.555,.888,z),Vector3(.555,.888,z),.03,.018)
	# Skid strips under the load.
	for x in [-.33,-.11,.11,.33]: bar(st,Vector3(x,.863-.05*x*x,.12),Vector3(x,.863-.05*x*x,1.3),.018,.008)
	mesh_node(self,finish_mesh(st),chrome)

func build_face(cream,copper,chrome,black,dark):
	# Everything sits in one bright frame, from fender to fender.
	sheet([[.835,.262,-2.095],[.838,.02,-2.112]],cream)
	sheet([[.8,.243,-2.1],[.805,.04,-2.118]],dark)
	var frame = surface()
	var corners = [Vector3(-.812,.248,-2.11),Vector3(.812,.248,-2.11),Vector3(.818,.036,-2.126),Vector3(-.818,.036,-2.126)]
	for i in 4: bar(frame,corners[i],corners[(i+1)%4],.02,.016)
	mesh_node(self,finish_mesh(frame),chrome)
	mesh_node(self,box_mesh(Vector3(.8,.046,.05)),chrome,Vector3(0,.257,-2.112))
	lettering("Eagle",Vector3(-.3,.257,-2.139),.00095,"23252a",PI)
	# Eight openings across and three down.
	var cells = surface()
	cells.set_smooth_group(-1)
	for i in 9:
		var x = -.372+.093*i
		bar(cells,Vector3(x,.231,-2.128),Vector3(x,.042,-2.142),.013,.03)
	for i in 4: bar(cells,Vector3(-.378,.231-.063*i,-2.128-.0047*i),Vector3(.378,.231-.063*i,-2.128-.0047*i),.03,.013)
	mesh_node(self,finish_mesh(cells),bright("8b9096",.4))
	for side in [-1,1]:
		for x in [.475,.672]:
			box(self,Vector3(x*side,.171,-2.116),Vector3(.178,.114,.02),"26272c")
			mesh_node(self,box_mesh(Vector3(.156,.094,.02)),bright("d5dade",.18),Vector3(x*side,.171,-2.124))
			fronts.append(box(self,Vector3(x*side,.169,-2.132),Vector3(.128,.07,.012),"ffe2ae",4.))
		box(self,Vector3(.592*side,.079,-2.126),Vector3(.378,.044,.022),"f0621a",.55)
	# A chrome bumper between copper corners, with black guards.
	var path = [[0.,-2.247],[.4,-2.242],[.665,-2.22]]
	bumper(path,[[.028,.1],[.028,.01],[.016,0.],[-.012,0.],[-.018,.012]],chrome)
	bumper(path,[[-.018,.012],[-.018,-.004],[-.042,-.004],[-.042,.012]],black)
	bumper(path,[[-.042,.012],[-.046,.0],[-.142,.006],[-.152,.02],[-.152,.12]],bright("d4d3cf",.3))
	for side in [-1,1]:
		var corner = [[.66*side,-2.222],[.79*side,-2.19],[.878*side,-2.11],[.903*side,-2.02],[.906*side,-1.86]]
		shell(corner,side,[[.034,.12],[.03,.012],[.014,0.],[-.145,.008],[-.165,.05],[-.165,.14]],copper)
		shell(corner,side,[[.011,.004],[.011,-.007],[-.025,-.007],[-.025,.004]],black)
		shell(corner,side,[[-.001,.004],[-.001,-.01],[-.013,-.01],[-.013,.004]],chrome)
		box(self,Vector3(.5*side,-.055,-2.258),Vector3(.082,.185,.05),BLACK)
	bumper([[0.,-2.19],[.5,-2.18],[.72,-2.12]],[[-.15,0.],[-.215,.05],[-.22,.14]],copper)
	plate(Vector3(0,-.07,-2.26),PI)

# One corner of a wrapped part, following a path of its own.
func shell(path,side,rows,material):
	var st = surface()
	var old
	var facing = signf(path[0][1])
	for row in rows:
		var ring = []
		for i in path.size():
			var a = path[maxi(i-1,0)]
			var b = path[mini(i+1,path.size()-1)]
			var run = Vector2(b[0]-a[0],b[1]-a[1]).normalized()*side
			var p = Vector2(path[i][0],path[i][1])-Vector2(-run.y,run.x)*facing*row[1]
			ring.append(Vector3(p.x,row[0],p.y))
		if old:
			for i in range(1,ring.size()): quad(st,old[i-1],old[i],ring[i],ring[i-1])
		old = ring
	return mesh_node(self,finish_mesh(st),material)

func build_back(cream,copper,chrome,black):
	sheet([[.65,.8,1.57],[.818,.425,2.215],[.838,.372,2.275]],cream)
	sheet([[.838,.372,2.275],[.842,.2,2.287],[.842,.03,2.288]],cream)
	sheet([[.595,.785,1.612],[.688,.455,2.172]],black)
	sheet([[.565,.772,1.64],[.66,.472,2.148]],pane_glass())
	# Lamps run right across and around the corners, with the plate between.
	box(self,Vector3(0,.216,2.29),Vector3(1.64,.18,.016),"1b1b20")
	var trim = surface()
	for y in [.309,.123]: bar(trim,Vector3(-.835,y,2.298),Vector3(.835,y,2.298),.014,.012)
	for side in [-1,1]:
		for part in [[.24,.38,"d8d4ca",0.],[.385,.52,"b5201b",.3],[.525,.655,"ee8a22",.35],[.66,.822,"d5201a",1.5]]:
			var lamp = box(self,Vector3(side*(part[0]+part[1])*.5,.216,2.297),Vector3(part[1]-part[0],.162,.022),part[2],part[3])
			if part[3]==1.5: tails.append(lamp)
			if part[3]==0.: backups.append(lamp)
		for i in 2: bar(trim,Vector3(side*.24,.19+.054*i,2.31),Vector3(side*.822,.19+.054*i,2.31),.004,.004)
		# The red wraps onto the fender behind a slanted frame.
		var corner = [[2.165,.128],[2.282,.128],[2.282,.302],[2.2,.302]]
		var st = surface()
		quad(st,face(side,corner[0],.004),face(side,corner[1],.004),face(side,corner[2],.004),face(side,corner[3],.004))
		mesh_node(self,finish_mesh(st),mat("a51a18",.5))
		for i in 4: bar(trim,face(side,corner[i],.007),face(side,corner[(i+1)%4],.007),.012,.013)
		for i in 2: bar(trim,face(side,[2.18+.01*i,.19+.054*i],.006),face(side,[2.282,.19+.054*i],.006),.004,.004)
	mesh_node(self,finish_mesh(trim),chrome)
	plate(Vector3(0,.216,2.303),0.)
	var path = [[0.,2.362],[.45,2.357],[.67,2.338]]
	bumper(path,[[.056,.1],[.056,.01],[.044,0.],[.018,0.],[.012,.012]],chrome)
	bumper(path,[[.012,.012],[.012,-.004],[-.012,-.004],[-.012,.012]],black)
	bumper(path,[[-.012,.012],[-.016,.0],[-.1,.006],[-.11,.02],[-.11,.12]],bright("d4d3cf",.3))
	for side in [-1,1]:
		var corner = [[.665*side,2.34],[.79*side,2.315],[.875*side,2.24],[.9*side,2.15],[.905*side,1.87]]
		shell(corner,side,[[.062,.12],[.058,.012],[.044,0.],[-.1,.008],[-.12,.05],[-.12,.14]],copper)
		shell(corner,side,[[.03,.004],[.03,-.007],[-.006,-.007],[-.006,.004]],black)
		shell(corner,side,[[.018,.004],[.018,-.01],[.006,-.01],[.006,.004]],chrome)
		mesh_node(self,box_mesh(Vector3(.07,.03,.075)),chrome,Vector3(side*.42,.812,1.56))
	lettering("Eagle",Vector3(.6,.345,2.283),.0011,"4a463e")
	var hatch = Node3D.new()
	add_child(hatch)
	hatch.position = Vector3(0,.468,2.162)
	hatch.rotation.x = -1.037
	for i in 8: box(hatch,Vector3(0,.07+i*.055,.0),Vector3(1.27-i*.02,.0025,.003),"6e5550")
	box(hatch,Vector3(-.03,-.01,.02),Vector3(.06,.035,.035),BLACK)
	box(hatch,Vector3(.15,.04,.03),Vector3(.36,.014,.014),BLACK).rotation.z = .24
	box(hatch,Vector3(.27,.09,.02),Vector3(.44,.012,.014),BLACK).rotation.z = .06

# A point on the side of the car.
func face(side,p,lift):
	return Vector3(side*(out(p[0],p[1])+lift),p[1],p[0])

func plate(at,turn):
	var card = Node3D.new()
	add_child(card)
	card.position = at
	card.rotation.y = turn
	box(card,Vector3.ZERO,Vector3(.305,.13,.008),"d8d6cb")
	box(card,Vector3(0,.05,.005),Vector3(.29,.018,.002),"3e6f86")
	lettering("EGL 083",Vector3(0,-.01,.008),.00142,"1a2841").reparent(card,false)

# All-terrain tires on the fifteen-inch alloys with a ring of round holes.
func build_wheel(wheel,side):
	var rubber = tire_rubber(.333)
	lathe([[-.09,.196],[-.106,.27],[-.1,.312],[-.088,.333],
		[-.05,.335],[-.047,.324],[-.041,.324],[-.038,.335],
		[-.004,.335],[-.002,.324],[.002,.324],[.004,.335],
		[.038,.335],[.041,.324],[.047,.324],[.05,.335],
		[.088,.333],[.1,.312],[.108,.29],[.111,.274],[.108,.272],
		[.11,.268],[.111,.236],[.107,.222],[.1,.212]],side,rubber,wheel)
	var lugs = surface()
	lugs.set_smooth_group(-1)
	for i in 44:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/44)
		for edge_side in [-1,1]:
			bar(lugs,a*.337+Vector3.RIGHT*edge_side*.06,a*.316+Vector3.RIGHT*edge_side*.104,.024,.012)
	mesh_node(wheel,finish_mesh(lugs),rubber)
	# Ten spokes in brushed silver, dark windows between them, a polished lip.
	lathe([[.098,.214],[.114,.212],[.115,.2],[.106,.19],[.09,.182]],side,bright("dadde0",.16),wheel)
	lathe([[.05,.184],[.05,0.]],side,mat("0d0d11"),wheel,24)
	var silver = bright("b4b8bc",.34)
	lathe([[.088,.184],[.092,.172],[.088,.166]],side,silver,wheel)
	lathe([[.09,.092],[.097,.086],[.096,.07]],side,silver,wheel)
	var spokes = surface()
	spokes.set_smooth_group(-1)
	for i in 10:
		var turn = TAU*(i+.5)/10
		var away = Vector3(0,cos(turn),sin(turn))
		var around = Vector3(0,-sin(turn),cos(turn))
		var x = Vector3.RIGHT*side
		# Each one spreads toward the rim, so the windows have round shoulders.
		for part in [[.084,.015,.165,.013],[.155,.012,.176,.03],[.095,.012,.082,.024]]:
			var a = x*.092+away*part[0]
			var b = x*.09+away*part[2]
			for end in [[.0,1.],[-.014,.8]]:
				quad(spokes,a+around*part[1]*end[1]+x*end[0],a-around*part[1]*end[1]+x*end[0],b-around*part[3]*end[1]+x*end[0],b+around*part[3]*end[1]+x*end[0])
			for edge_side in [-1,1]:
				var u = a+around*part[1]*edge_side
				var v = b+around*part[3]*edge_side
				quad(spokes,u,v,v-x*.03,u-x*.03)
	mesh_node(wheel,finish_mesh(spokes),silver)
	# The black center, five nuts and the AMC cap.
	lathe([[.092,.078],[.098,.074],[.098,.04],[.114,.034],[.116,.028],[.116,0.]],side,mat("1a1a1f"),wheel,30)
	for i in 5:
		var turn = TAU*i/5
		box(wheel,Vector3(side*.102,cos(turn)*.057,sin(turn)*.057),Vector3(.016,.015,.015),"a9adb1").rotation.x = turn
	lathe([[.1175,.028],[.1175,.022]],side,mat("c9ccd0"),wheel,24)
	for lean in [-1,1]:
		box(wheel,Vector3(side*.1175,0,lean*.007),Vector3(.002,.022,.007),"c9ccd0").rotation.x = .5
