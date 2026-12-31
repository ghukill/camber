extends "res://scripts/body.gd"

# The black Camry LE sedan. Everything is painted but the rubbing strips. A
# bright line runs around the side windows and over the tail lamps, and the
# moonroof is a darker pane in the roof. Drawn from the 1988 brochure, with
# the one-piece bumpers, painted handles and new tail lamps of the 1989 car.
const BLACK = "17171b"
const STRIP = .055
# Black paint hides its own gaps, so they catch a little light instead.
const GAP = "34363d"
const ROOF = [[-.275,.8,.612,.01],[-.2,.815,.622,.02],[-.05,.823,.63,.026],[.1,.826,.634,.028],[.6,.824,.634,.028],[.85,.815,.63,.022],[.95,.8,.622,.012]]

func build(car,color,car_spec):
	driver = car
	edge = [[-2.06,.775],[-1.95,.81],[-1.7,.836],[-1.3,.848],[-.6,.852],[1.3,.85],[1.8,.838],[2.1,.818],[2.3,.79]]
	top = [[-2.06,.2],[-1.9,.225],[-1.5,.278],[-1.1,.33],[-.85,.362],[-.75,.374],[.3,.385],[1.35,.398],[1.55,.402],[2.1,.394],[2.3,.376]]
	arch = .345
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	axle_height = -.221
	glass_foot = [.385,.8]
	glass_head = [.8,.622]
	var gloss = paint(color,0.,-.2,.2)
	gloss.set_shader_parameter("shine",.2)
	var chrome = bright("c4c8cd",.22)
	var black = mat(BLACK)
	var dark = mat("0a0a0d")
	var gap = mat(GAP)
	var crest = func(z): return along(top,z)
	# The front and rear fenders swell a little around each wheel.
	var lip = func(z,y):
		var r = INF
		for axle in axles: r = minf(r,Vector2(z-axle,y-axle_height).length())
		return .02*(1.-smoothstep(arch+.015,arch+.085,r))
	var under = func(z): return opening(z,arch,.03 if z<-1.6 else (-.235 if z<1.3 else .055))
	var places = stations(-2.03,2.285,[arch,arch+.08])
	for side in [-1,1]:
		band(side,places,under,crest,lip,gloss,8)
		for run in [[-1.98,-1.565],[-1.035,-.785],[-.757,.268],[.292,1.035],[1.565,2.2]]:
			trace(side,[[run[0],STRIP],[run[1],STRIP]],.024,.034,black,.004)
			trace(side,[[run[0]+.004,STRIP+.012],[run[1]-.004,STRIP+.012]],.027,.004,chrome,.0045)
		trace(side,[[-.77,.374],[-.774,-.12],[-.745,-.232]],.004,.007,gap)
		trace(side,[[.28,.382],[.28,-.232]],.004,.007,gap)
		trace(side,[[1.255,.392],[1.25,.2],[1.17,.12],[1.03,.075],[.945,-.02],[.9,-.232]],.004,.007,gap)
		# One crease runs the length of the car, under the glass.
		trace(side,[[-1.98,.196],[-1.5,.247],[-1.,.285],[-.4,.305],[.6,.316],[2.26,.318]],.005,.006,gap,-.001)
		# A bright sill, with the black floor pan showing under it.
		trace(side,[[-.93,-.236],[.94,-.236]],.012,.01,chrome,.002)
		box(self,Vector3(side*.795,-.272,0.),Vector3(.05,.07,1.92),"0c0c0f")
		for z in [.125,1.055]:
			box(self,Vector3(side*(out(z,.243)+.001),.24,z),Vector3(.012,.052,.142),"08080a")
			mesh_node(self,box_mesh(Vector3(.026,.026,.128)),gloss,Vector3(side*(out(z,.25)+.009),.254,z))
		box(self,Vector3(side*(out(2.02,.125)+.002),.13,2.02),Vector3(.014,.034,.115),"a51d18",.25)
	# Fuel door on the driver’s side.
	trace(-1,[[1.64,.27],[1.79,.27],[1.79,.13],[1.64,.13],[1.64,.27]],.003,.005,gap)
	liner(arch,dark,.02)
	box(self,Vector3(0,-.04,.08),Vector3(1.2,.42,4.),"0b0b0f")
	box(self,Vector3(0,-.27,.02),Vector3(1.5,.03,1.75),"121216")
	build_hood(gloss,gap,dark)
	build_glass(gloss,chrome,black)
	build_roof(gloss,black)
	build_face(gloss,chrome,black,dark)
	build_back(gloss,chrome,black,gap)
	for side in [-1,1]:
		for axle in axles:
			box(self,Vector3(side*.755,-.315,axle+.36),Vector3(.19,.25,.012),"111114").rotation.x = -.1
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func box_mesh(size):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

# A skin over rows of points.
func skin(rows,material):
	var st = surface()
	for i in range(1,rows.size()):
		for j in range(1,rows[i].size()): quad(st,rows[i-1][j-1],rows[i-1][j],rows[i][j],rows[i][j-1])
	return mesh_node(self,finish_mesh(st),material)

func build_hood(gloss,gap,dark):
	# A low nose that rises to the glass, with a soft fold along each side.
	var rows = []
	for z in [-2.06,-2.03,-1.95,-1.8,-1.6,-1.35,-1.1,-.95,-.84]:
		var row = []
		var y = along(top,z)
		var reach = out(z,y)
		for f in [-1.,-.94,-.86,-.66,-.58,-.3,0.,.3,.58,.66,.86,.94,1.]:
			var crown = .05*(1.-f*f)*smoothstep(-2.09,-1.6,z)
			if absf(f)<.6: crown += .007*smoothstep(-2.05,-1.7,z)
			row.append(Vector3(f*reach,y+crown,z-.06*(1.-f*f)*smoothstep(-1.7,-2.05,z)))
		rows.append(row)
	skin(rows,gloss)
	var lines = surface()
	for i in range(1,rows.size()):
		for j in [1,11]: bar(lines,rows[i-1][j]+Vector3.UP*.001,rows[i][j]+Vector3.UP*.001,.006,.004)
	mesh_node(self,finish_mesh(lines),gap)
	sheet([[.73,.392,-.93],[.775,.384,-.8]],dark)

# A point on the leaning glass beside the seats.
func beside(side,p,lift):
	return Vector3(side*(remap(p[1],glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+lift),p[1],p[0])

func build_glass(gloss,chrome,black):
	var clear = pane_glass()
	for side in [-1,1]:
		pane(side,[[-.79,.374],[1.55,.4],[.965,.803],[-.255,.803]],0.,gloss)
		var frame = [[-.695,.39],[1.385,.398],[.93,.777],[-.165,.777]]
		pane(side,frame,.003,black)
		pane(side,[[-.5,.41],[.252,.41],[.24,.762],[-.142,.762],[-.47,.52]],.007,clear)
		pane(side,[[.318,.41],[1.045,.41],[.85,.762],[.306,.762]],.007,clear)
		pane(side,[[1.09,.412],[1.325,.412],[.915,.754],[.897,.745]],.007,clear)
		var trim = surface()
		for i in 4: bar(trim,beside(side,frame[i],.006),beside(side,frame[(i+1)%4],.006),.012,.012)
		mesh_node(self,finish_mesh(trim),chrome)
		var post = surface()
		bar(post,Vector3(side*.795,.38,-.795),Vector3(side*.618,.8,-.262),.045,.042)
		mesh_node(self,finish_mesh(post),gloss)
		# Painted mirrors on a black sail.
		mesh_node(self,box_mesh(Vector3(.19,.112,.085)),gloss,Vector3(side*.905,.452,-.54))
		box(self,Vector3(side*.905,.452,-.494),Vector3(.165,.09,.008),"939ba3")
		box(self,Vector3(side*.8,.42,-.55),Vector3(.07,.05,.06),BLACK)
	sheet([[.785,.386,-.8],[.612,.802,-.262]],black)
	sheet([[.74,.412,-.768],[.585,.78,-.292]],clear)
	for side in [-1,1]:
		rod(Vector3(side*.3-.05,.425,-.8),Vector3(side*.3+.42,.432,-.752),.015,BLACK)
	# The back glass, in a black border with a bright foot.
	sheet([[.615,.802,.945],[.8,.4,1.535]],gloss)
	sheet([[.58,.78,.98],[.722,.418,1.511]],black)
	sheet([[.555,.76,1.012],[.685,.437,1.486]],clear)
	mesh_node(self,box_mesh(Vector3(1.44,.012,.012)),chrome,Vector3(0,.417,1.52))
	for i in 9:
		var u = (i+1)/10.
		box(self,Vector3(0,lerpf(.44,.762,u)+.002,lerpf(1.484,1.012,u)+.002),Vector3(lerpf(1.3,1.06,u),.0025,.003),"5a4646")

# Height and half width of the roof at a point along the car.
func roof_at(x,z):
	for i in range(1,ROOF.size()):
		if z<=ROOF[i][0]:
			var u = inverse_lerp(ROOF[i-1][0],ROOF[i][0],z)
			var f = x/(lerpf(ROOF[i-1][2],ROOF[i][2],u)+.006)
			return lerpf(ROOF[i-1][1],ROOF[i][1],u)+lerpf(ROOF[i-1][3],ROOF[i][3],u)*(1.-f*f)-.024*pow(absf(f),14.)
	return ROOF[-1][1]

func build_roof(gloss,black):
	var rows = []
	for part in ROOF:
		var row = []
		for f in [-1.,-.985,-.93,-.7,-.35,0.,.35,.7,.93,.985,1.]:
			row.append(Vector3(f*(part[2]+.006),part[1]+part[3]*(1.-f*f)-.024*pow(absf(f),14.),part[0]))
		rows.append(row)
	skin(rows,gloss)
	# The moonroof. A rubber seal, then dark glass that follows the roof.
	var tint = StandardMaterial3D.new()
	tint.albedo_color = Color("27333f")
	tint.metallic = .55
	tint.roughness = .06
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	for part in [[.425,-.075,.375,.004,black],[.402,-.052,.352,.007,tint]]:
		rows = []
		for i in 9:
			var z = lerpf(part[1],part[2],i/8.)
			var row = []
			for j in 13:
				var x = lerpf(-part[0],part[0],j/12.)
				row.append(Vector3(x,roof_at(x,z)+part[3],z))
			rows.append(row)
		skin(rows,part[4])

func build_face(gloss,chrome,black,dark):
	sheet([[.765,.2,-2.03],[.78,.03,-2.04]],dark)
	var lens = bright("cfd6da",.2)
	for side in [-1,1]:
		# Wide lamps that lean back, then a clear corner that turns amber.
		var foot = [Vector3(.34*side,.078,-2.1),Vector3(.56*side,.078,-2.078),Vector3(out(-2.03,.078)*side+.004*side,.078,-2.034)]
		var head = [Vector3(.34*side,.19,-2.084),Vector3(.56*side,.19,-2.064),Vector3(out(-2.03,.19)*side+.004*side,.19,-2.031)]
		var st = surface()
		for i in 2: quad(st,foot[i],foot[i+1],head[i+1],head[i])
		mesh_node(self,finish_mesh(st),lens)
		var glow = box(self,Vector3(.51*side,.134,-2.083),Vector3(.24,.074,.014),"ffe2ae",4.)
		glow.rotation.y = -.16*side
		fronts.append(glow)
		corner(side,[-2.032,-1.845],[-2.032,-1.825],.078,.192,.005,lens)
		corner(side,[-1.972,-1.855],[-1.965,-1.838],.088,.182,.008,mat("f2791c",.35))
	# Fine bars between the lamps, under a painted edge.
	box(self,Vector3(0,.13,-2.098),Vector3(.67,.115,.03),"0b0b0e")
	for i in 6: box(self,Vector3(0,.086+.017*i,-2.116),Vector3(.655,.0045,.01),"4a4c53")
	mesh_node(self,box_mesh(Vector3(.665,.013,.016)),gloss,Vector3(0,.19,-2.112))
	lettering("TOYOTA",Vector3(0,.131,-2.127),.00115,"dfe2e4",PI)
	# The black strip carries on under the lamps and the grille.
	var line = [[0.,-2.132],[.35,-2.118],[.6,-2.075],[.76,-1.99],[.842,-1.86]]
	bumper(line,[[.072,.03],[.072,.0],[.038,.0],[.038,.03]],black)
	var path = [[0.,-2.23],[.35,-2.216],[.6,-2.17],[.765,-2.075],[.845,-1.92],[.866,-1.7],[.866,-1.638]]
	bumper(path,[[.04,.13],[.04,.016],[.026,0.],[-.06,-.004],[-.076,.01],[-.15,.014],[-.165,.05],[-.165,.15]],gloss)
	bumper(path,[[-.15,.05],[-.21,.055]],mat("08080a"))
	bumper(path,[[-.195,.16],[-.195,.05],[-.285,.066],[-.29,.16]],gloss)
	for side in [-1,1]:
		box(self,Vector3(.555*side,-.118,-2.176),Vector3(.165,.05,.02),"f2791c",.4).rotation.y = -.2*side
	plate(Vector3(0,-.07,-2.243),PI)

# Part of a lamp that carries on along the side, as its ends at the foot and
# at the head.
func corner(side,foot,head,y0,y1,lift,material):
	var rows = []
	for j in 4:
		var y = lerpf(y0,y1,j/3.)
		var row = []
		for i in 7:
			var z = lerpf(lerpf(foot[0],head[0],j/3.),lerpf(foot[1],head[1],j/3.),i/6.)
			row.append(Vector3(side*(out(z,y)+lift),y,z))
		rows.append(row)
	return skin(rows,material)

# How far back the tail reaches. It bows out in the middle.
func tail(x): return 2.285+.036*(1.-pow(x/.8,2.))

# Part of the tail between two edges and two heights.
func strip(x0,x1,y0,y1,lift,material):
	var rows = []
	for y in [y1,y0]:
		var row = []
		for i in 9:
			var x = lerpf(x0,x1,i/8.)
			row.append(Vector3(x,y,tail(x)+lift))
		rows.append(row)
	return skin(rows,material)

func build_back(gloss,chrome,black,gap):
	# A short deck that stays level, then falls away to the lamps.
	var rows = []
	for z in [1.5,1.56,1.7,1.9,2.1,2.2,2.262,2.285]:
		var row = []
		var y = along(top,z)
		var reach = out(z,y)
		for f in [-1.,-.97,-.88,-.5,0.,.5,.88,.97,1.]:
			var x = f*reach
			row.append(Vector3(x,y+.016*(1.-f*f)-(.012 if z>2.28 else 0.),minf(z,2.285)+(tail(x)-2.285)*smoothstep(1.9,2.285,z)))
		rows.append(row)
	skin(rows,gloss)
	var lines = surface()
	for i in range(2,rows.size()):
		for j in [2,6]: bar(lines,rows[i-1][j]+Vector3.UP*.001,rows[i][j]+Vector3.UP*.001,.006,.004)
	for side in [-1,1]: bar(lines,Vector3(side*.7,.375,tail(.7)+.001),Vector3(side*.7,.31,tail(.7)+.001),.006,.004)
	mesh_node(self,finish_mesh(lines),gap)
	strip(-.79,.79,.03,.385,0.,gloss)
	strip(-.8,.8,.102,.302,.004,black)
	strip(-.8,.8,.299,.312,.012,chrome)
	for side in [-1,1]:
		# Red over a band of amber, over red again. On the lid the band has the
		# clear lamp for backing up.
		tails.append(strip(side*.452,side*.79,.188,.292,.012,mat("fa2517",1.5)))
		strip(side*.225,side*.44,.188,.292,.012,mat("b81c17",.55))
		for part in [[.452,.79],[.225,.44]]:
			strip(side*part[0],side*part[1],.138,.184,.012,mat("ee7a1e",.45))
			strip(side*part[0],side*part[1],.112,.134,.012,mat("8e1614",.3))
			strip(side*part[0],side*part[1],.236,.2395,.0145,mat("5e1512"))
		backups.append(box(self,Vector3(side*.325,.161,tail(.325)+.014),Vector3(.12,.036,.012),"d9d3c6"))
		# The lamps carry on around the corner.
		for part in [[.188,.292,"c21d18",.5],[.138,.184,"ee7a1e",.4],[.112,.134,"8e1614",.3]]:
			corner(side,[2.185,2.294],[2.185,2.294],part[0],part[1],.006,mat(part[2],part[3]))
	plate(Vector3(0,.2,tail(0.)+.014),0.)
	lettering("All-Trac",Vector3(-.6,.345,tail(.6)+.012),.00125,"cfd2d6")
	lettering("LE",Vector3(-.42,.343,tail(.42)+.012),.00112,"cfd2d6")
	lettering("TOYOTA CAMRY",Vector3(.46,.343,tail(.46)+.012),.00112,"cfd2d6")
	# The third brake light sits at the foot of the back glass.
	third = box(self,Vector3(0,.447,1.492),Vector3(.2,.036,.04),"3a0f0d")
	# The power antenna, folded away.
	box(self,Vector3(-.7,.402,1.78),Vector3(.022,.012,.022),"8d9095")
	var path = [[0.,2.395],[.4,2.388],[.65,2.352],[.79,2.27],[.852,2.13],[.866,1.9],[.866,1.638]]
	bumper(path,[[.1,.16],[.1,.016],[.086,0.],[-.05,-.004],[-.066,.01],[-.15,.018],[-.2,.06],[-.205,.16]],gloss)

var third
func animate():
	super.animate()
	third.material_override = mat("fa2517",5.) if driver.braking else mat("3a0f0d")

func plate(at,turn):
	var card = Node3D.new()
	add_child(card)
	card.position = at
	card.rotation.y = turn
	box(card,Vector3.ZERO,Vector3(.305,.152,.008),"d8d6cb")
	box(card,Vector3(0,.058,.005),Vector3(.29,.022,.002),"3e6f86")
	lettering("TRC 089",Vector3(0,-.012,.008),.00154,"1a2841").reparent(card,false)

# Fourteen-inch wheels behind the full covers, with a ring of slots.
func build_wheel(wheel,side):
	lathe([[-.08,.18],[-.092,.255],[-.078,.29],[-.064,.302],
		[-.042,.302],[-.039,.294],[-.035,.294],[-.032,.302],
		[-.004,.302],[-.002,.294],[.002,.294],[.004,.302],
		[.032,.302],[.035,.294],[.039,.294],[.042,.302],
		[.064,.302],[.08,.29],[.092,.268],[.096,.252],[.094,.25],
		[.096,.248],[.097,.225],[.093,.208],[.084,.196]],side,tire_rubber(.3),wheel)
	lathe([[.07,.2],[.092,.198],[.097,.193],[.095,.187],[.09,.184]],side,bright("c2c5c9",.3),wheel)
	var cover = bright("bfc2c5",.42)
	cover.metallic = .4
	lathe([[.09,.186],[.098,.176],[.1,.15],[.106,.13],[.111,.08],[.112,.06],[.108,.052],[.108,0.]],side,cover,wheel)
	var holes = surface()
	holes.set_smooth_group(-1)
	for i in 24:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+.5)/24)
		var x = Vector3.RIGHT*side
		bar(holes,a*.156+x*.0992,a*.178+x*.0982,.006,.02)
	for i in 5:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/5)*.036
		var x = Vector3.RIGHT*side*.1092
		var last
		for j in 13:
			var p = x+a+Vector3.UP.rotated(Vector3.RIGHT,TAU*j/12)*.0115
			if last!=null: for q in [x+a,last,p]: holes.add_vertex(q)
			last = p
	mesh_node(wheel,finish_mesh(holes),mat("0d0d11"))
