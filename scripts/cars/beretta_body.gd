extends "res://scripts/body.gd"

# The raspberry Beretta, drawn from the player’s own photos. A long wedge
# with no handles on its doors. They stand upright in the black pillar behind
# the glass. Smoked lamps run the full width of the tail with one red line
# through them. Hubcaps off, black steel wheels showing.
const BLACK = "141417"
const GREY = "3d3f44"
const GAP = "3a1022"
# Position along the car, height and half width at the edge, and crown.
const ROOF = [[-.19,.762,.566,.012],[-.1,.782,.585,.022],[.06,.793,.597,.028],[.3,.796,.603,.03],[.58,.786,.6,.03],[.78,.768,.592,.027],[.93,.744,.58,.018]]
var sleepy
var awake

func build(car,color,car_spec):
	driver = car
	edge = [[-2.02,.755],[-1.9,.79],[-1.7,.822],[-1.313,.84],[-.6,.846],[.6,.849],[1.313,.85],[1.8,.838],[2.15,.812],[2.43,.77]]
	top = [[-2.02,.165],[-1.85,.205],[-1.6,.255],[-1.25,.312],[-.95,.358],[-.78,.378],[.3,.398],[1.2,.425],[1.7,.438],[2.2,.428],[2.43,.408]]
	arch = .362
	axles = [car_spec.hubs[0].z,car_spec.hubs[2].z]
	waist = .1
	tumble = .062
	tuck = .026
	glass_foot = [.39,.79]
	glass_head = [.775,.592]
	var gloss = paint(color,.38,-.22,.3)
	gloss.set_shader_parameter("shine",.6)
	var black = mat(BLACK)
	var dark = mat("0a0a0d")
	var grey = mat(GREY)
	var gap = mat(GAP)
	var crest = func(z): return along(top,z)
	# The fenders stand out in a round lip over each wheel.
	var lip = func(z,y):
		var r = INF
		for axle in axles: r = minf(r,Vector2(z-axle,y-axle_height).length())
		return .03*(1.-smoothstep(arch+.02,arch+.12,r))
	var under = func(z): return opening(z,arch,.0 if z<-1.6 else (-.265 if z<1.3 else .03))
	var places = stations(-2.0,2.42,[arch,arch+.05,arch+.12])
	for side in [-1,1]:
		band(side,places,under,crest,lip,gloss,10)
		# A painted rubbing strip between two fine lines.
		for run in [[-.84,-.79],[-.77,.518],[.54,.86]]:
			trace(side,[[run[0],.02],[run[1],.02]],.018,.036,gloss,.003)
			for y in [.004,.036]: trace(side,[[run[0],y],[run[1],y]],.022,.004,gap,.0035)
		# The long door, and the seams around the fenders.
		trace(side,[[-.78,.375],[-.785,-.1],[-.76,-.262]],.004,.007,gap)
		trace(side,[[.53,.4],[.53,-.262]],.004,.007,gap)
		trace(side,[[-.9,-.285],[.9,-.285]],.03,.055,grey,-.012)
		trace(side,[[-.9,-.262],[.9,-.262]],.02,.006,gap,.0)
	# Round fuel door, on the right.
	var ring = []
	for i in 25: ring.append([1.72+.083*cos(TAU*i/24.),.19+.083*sin(TAU*i/24.)])
	trace(1,ring,.004,.005,gap)
	box(self,Vector3(out(1.655,.18)+.001,.18,1.655),Vector3(.006,.022,.02),GAP)
	liner(arch,dark,.03)
	box(self,Vector3(0,-.04,.1),Vector3(1.2,.4,4.2),"0b0b0f")
	box(self,Vector3(0,-.28,.02),Vector3(1.5,.03,1.75),"121216")
	build_hood(gloss,gap,dark)
	build_glass(gloss,black)
	build_roof(gloss)
	build_face(gloss,gap,grey,dark)
	build_back(gloss,gap,grey)
	# The long muffler lies across the back, with a short pipe on the left.
	var can = CylinderMesh.new()
	can.top_radius = .085
	can.bottom_radius = .085
	can.height = .36
	var muffler = mesh_node(self,can,bright("8b8172",.6),Vector3(-.42,-.26,2.22))
	muffler.rotation.z = PI/2
	muffler.scale.z = 1.25
	mount_wheels(car_spec)
	exhaust(car_spec.tailpipe)

func skin(rows,material):
	var st = surface()
	for i in range(1,rows.size()):
		for j in range(1,rows[i].size()): quad(st,rows[i-1][j-1],rows[i-1][j],rows[i][j],rows[i][j-1])
	return mesh_node(self,finish_mesh(st),material)

func sparkle(sideways,amount=1.):
	var glass = ShaderMaterial.new()
	glass.shader = preload("res://shaders/sparkle.gdshader")
	glass.set_shader_parameter("sideways",sideways)
	glass.set_shader_parameter("amount",amount)
	return glass

# How far forward the nose reaches. It bows back toward the corners.
func nose(x): return -2.195+.19*pow(absf(x)/.76,2.4)

func build_hood(gloss,gap,dark):
	var rows = []
	var across = [-1.,-.97,-.9,-.78,-.62,-.58,-.3,0.,.3,.58,.62,.78,.9,.97,1.]
	for i in 15:
		var t = i/14.
		var z = lerpf(-1.99,-.79,t)
		var y = along(top,z)
		var reach = out(z,y)
		var row = []
		for f in across:
			var x = f*reach
			var bow = 1.-f*f
			# A low center panel raised between two creases.
			var crown = lerpf(-.012,.062,smoothstep(0.,.55,t))*bow
			if absf(f)<.6: crown += .008*smoothstep(.05,.3,t)
			var front = nose(x)-nose(reach)
			row.append(Vector3(x,y+crown,z+front*pow(1.-t,1.4)-.17*bow*pow(t,2.)))
		rows.append(row)
	skin(rows,gloss)
	var lines = surface()
	for i in range(1,rows.size()):
		for j in [2,12]: bar(lines,rows[i-1][j]+Vector3.UP*.001,rows[i][j]+Vector3.UP*.001,.006,.004)
	mesh_node(self,finish_mesh(lines),gap)
	# The black cowl under the wipers.
	var cowl = []
	for t in [0.,1.]:
		var row = []
		for i in 9:
			var f = i/4.-1.
			row.append(Vector3(f*.755,.382+.052*(1.-f*f)+.004+.012*t,lerpf(-.83,-.76,t)-.165*(1.-f*f)))
		cowl.append(row)
	skin(cowl,dark)
	# The mast stands on the right fender, as it always did.
	rod(Vector3(.7,.37,-.92),Vector3(.7,.42,-.915),.016,BLACK)
	rod(Vector3(.7,.42,-.915),Vector3(.69,1.13,-.83),.004,"1b1b1f")

# A point on the curved windshield, from 0 at the cowl to 1 at the roof.
func windshield(f,t,lift=0.):
	var bow = 1.-f*f
	return Vector3(f*lerpf(.757,.566,t),lerpf(.386+.052*bow,.762+.012*bow,t)+lift,lerpf(-.79-.165*bow,-.19-.05*bow,t)-lift+.012*sin(PI*t)*-1.)

# The same for the big back window, from the roof down to the deck.
func backlight(f,t,lift=0.):
	var bow = 1.-f*f
	return Vector3(f*lerpf(.578,.752,t),lerpf(.744+.018*bow,.44+.014*bow,t)+lift+.03*sin(PI*t),lerpf(.93,1.69+.07*bow,t)+lift*.6)

func curved(shape,wide,t0,t1,lift,material):
	var rows = []
	for i in 9:
		var row = []
		for j in 17: row.append(shape.call(lerpf(-wide,wide,j/16.),lerpf(t0,t1,i/8.),lift))
		rows.append(row)
	return skin(rows,material)

func beside(side,p,lift):
	return Vector3(side*(remap(p[1],glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+lift),p[1],p[0])

func build_glass(gloss,black):
	var clear = pane_glass()
	var flecks = sparkle(1.)
	for side in [-1,1]:
		# The painted roof pillars, then one black frame around both windows.
		pane(side,[[-.79,.375],[.3,.392],[1.72,.436],[1.62,.49],[1.32,.608],[.93,.744],[-.19,.762]],0.,gloss)
		pane(side,[[-.72,.388],[1.235,.422],[1.235,.445],[1.13,.53],[.98,.632],[.74,.744],[-.145,.752]],.004,black)
		pane(side,[[-.62,.408],[.5,.416],[.47,.728],[-.135,.734],[-.3,.642]],.008,clear)
		pane(side,[[.62,.428],[1.19,.438],[1.095,.53],[.95,.625],[.735,.724],[.59,.727]],.008,flecks)
		# Smoked rain guards along the top of each door.
		var guard = surface()
		for run in [[[-.62,.418],[-.3,.655]],[[-.3,.655],[-.13,.742]],[[-.13,.742],[.485,.737]]]:
			bar(guard,beside(side,run[0],.014),beside(side,run[1],.014),.018,.05)
		mesh_node(self,finish_mesh(guard),bright("1a1c22",.16))
		# The handle stands upright in the pillar, with the lock under it.
		var post = beside(side,[.535,.5],.014)
		box(self,post,Vector3(.016,.13,.036),"060608").rotation.z = side*.47
		box(self,beside(side,[.535,.505],.024),Vector3(.012,.085,.016),"2b2d33").rotation.z = side*.47
		# Black mirrors on a black sail.
		var shell = SphereMesh.new()
		shell.radius = .5
		shell.height = 1.
		mesh_node(self,shell,bright("111114",.35),Vector3(side*.9,.45,-.56)).scale = Vector3(.22,.125,.13)
		box(self,Vector3(side*.9,.45,-.515),Vector3(.165,.088,.008),"939ba3")
		box(self,Vector3(side*.8,.415,-.56),Vector3(.1,.04,.06),BLACK)
		box(self,beside(side,[-.655,.418],.006),Vector3(.012,.06,.12),BLACK)
	curved(windshield,1.,0.,1.,.0,black)
	# The sun band runs along the top with the flecks inside it.
	var front = sparkle(0.)
	front.set_shader_parameter("band",Vector2(.655,.735))
	front.set_shader_parameter("band_color",1.)
	curved(windshield,.95,.05,.965,.006,front)
	for side in [-1,1]:
		var foot = windshield(side*.25-.1,.03,.02)
		rod(foot,windshield(side*.25+.42,.1,.022),.014,BLACK)
		box(self,foot,Vector3(.04,.03,.04),BLACK)
	curved(backlight,1.,0.,1.,0.,gloss)
	curved(backlight,.965,.035,.985,.005,black)
	curved(backlight,.93,.075,.95,.01,sparkle(0.))

func build_roof(gloss):
	var rows = []
	for part in ROOF:
		var row = []
		for f in [-1.,-.985,-.93,-.7,-.35,0.,.35,.7,.93,.985,1.]:
			row.append(Vector3(f*(part[2]+.006),part[1]+part[3]*(1.-f*f)-.02*pow(absf(f),14.),part[0]-.05*(1.-f*f)*smoothstep(0.,-.19,part[0])))
		rows.append(row)
	skin(rows,gloss)

# Part of the nose between two edges. Each height has its own setback.
func face(x0,x1,y0,y1,back0,back1,lift,material):
	var rows = []
	for j in 3:
		var row = []
		for i in 11:
			var x = lerpf(x0,x1,i/10.)
			row.append(Vector3(x,lerpf(y0,y1,j/2.),nose(x)+lerpf(back0,back1,j/2.)-lift))
		rows.append(row)
	return skin(rows,material)

func build_face(gloss,gap,grey,dark):
	face(-.77,.77,-.05,.16,.02,.012,0.,dark)
	var lens = bright("c3ccd2",.16)
	for side in [-1,1]:
		# Long flush lamps, a little taller toward the grille.
		face(side*.355,side*.735,.052,.152,.0,.02,.01,lens)
		var glow = face(side*.43,side*.655,.07,.136,.0,.014,.016,mat("ffe2ae",4.))
		fronts.append(glow)
		for x in [.35,.742]: face(side*(x-.006),side*(x+.006),.045,.158,0.,.02,.012,mat(BLACK))
		# The painted corner outside each lamp.
		var rows = []
		for y in [.04,.1,.165]:
			var row = []
			for i in 6:
				var z = lerpf(nose(.75),-1.97,i/5.)
				row.append(Vector3(side*lerpf(.748,out(-1.97,y)+.001,i/5.),y,z))
			rows.append(row)
		skin(rows,gloss)
	# A black egg-crate grille with a bow tie in the middle.
	face(-.338,.338,.05,.146,.0,.02,.006,mat("08080a"))
	for i in 5:
		var y = .056+.021*i
		face(-.335,.335,y-.0025,y+.0025,lerpf(0.,.02,i/4.),lerpf(0.,.02,i/4.),.016,mat("5b5e66"))
	var slats = surface()
	for i in 19:
		var x = lerpf(-.33,.33,i/18.)
		bar(slats,Vector3(x,.053,nose(x)-.011),Vector3(x,.144,nose(x)+.009),.004,.006)
	mesh_node(self,finish_mesh(slats),mat("3a3c43"))
	var tie = [Vector2(-.052,-.013),Vector2(-.019,-.013),Vector2(-.022,-.025),Vector2(.024,-.025),Vector2(.021,-.013),Vector2(.054,-.013),Vector2(.046,.013),Vector2(.019,.013),Vector2(.022,.025),Vector2(-.024,.025),Vector2(-.021,.013),Vector2(-.056,.013)]
	for part in [[1.,-2.222,bright("d5d8dc",.2)],[.74,-2.225,mat("15161a")]]:
		var st = surface()
		var flat = PackedVector2Array(tie)
		for i in Geometry2D.triangulate_polygon(flat): st.add_vertex(Vector3(flat[i].x*part[0],.099+flat[i].y*part[0],part[1]))
		mesh_node(self,finish_mesh(st),part[2])
	# One deep painted bumper with two fine grooves, and a grey chin.
	var path = [[0.,-2.29],[.3,-2.272],[.52,-2.225],[.68,-2.135],[.785,-1.99],[.838,-1.82],[.856,-1.72],[.858,-1.66]]
	bumper(path,[[.05,.13],[.052,.02],[.044,.004],[.03,0.],[-.1,.002],[-.2,.02],[-.2,.1]],gloss)
	for y in [.026,.006]: bumper(path,[[y+.002,-.0015],[y-.002,-.0015]],gap)
	bumper(path,[[-.196,.04],[-.2,.022],[-.27,.05],[-.3,.085],[-.3,.2]],grey)
	for side in [-1,1]:
		# The long amber marker sits between the grooves.
		strip_on(path,side,.62,.92,.023,.009,mat("f0861e",.45))
		for x in [.31,.44]:
			var at = Vector3(side*x,-.095,bumper_at(path,x)-.001)
			box(self,at,Vector3(.11,.042,.012),"0a0a0c").rotation.y = -side*(.16 if x<.4 else .24)
	plate(Vector3(0,-.095,-2.302),PI)

# Where a bumper’s plan is at one distance from the middle.
func bumper_at(path,x):
	for i in range(1,path.size()):
		if x<=path[i][0]: return remap(x,path[i-1][0],path[i][0],path[i-1][1],path[i][1])
	return path[-1][1]

# A strip laid along one end of a bumper, as shares of its length.
func strip_on(path,side,from,to,y1,y0,material):
	var curve = Curve2D.new()
	for p in path: curve.add_point(Vector2(p[0],p[1]))
	var length = curve.get_baked_length()
	var rows = [[],[]]
	for i in 9:
		var at = lerpf(from,to,i/8.)*length
		var p = curve.sample_baked(at)
		var run = (curve.sample_baked(at+.01)-curve.sample_baked(at-.01)).normalized()
		var away = Vector2(-run.y,run.x)
		if away.x<0.: away = -away
		p += away*.0035
		rows[0].append(Vector3(side*p.x,y1,p.y))
		rows[1].append(Vector3(side*p.x,y0,p.y))
	return skin(rows,material)

# The tail leans in toward the top and bows out in the middle.
func tail(x,y): return 2.43+.045*(1.-pow(x/.8,2.))-.11*(y-.06)

func strip(x0,x1,y0,y1,lift,material):
	var rows = []
	for j in 4:
		var y = lerpf(y1,y0,j/3.)
		var row = []
		for i in 9:
			var x = lerpf(x0,x1,i/8.)
			row.append(Vector3(x,y,tail(x,y)+lift))
		rows.append(row)
	return skin(rows,material)

# Smoked lens that carries on along the side, slanting forward at the top.
func corner(side,y0,y1,lift,material):
	var rows = []
	for j in 4:
		var y = lerpf(y0,y1,j/3.)
		var row = []
		for i in 6:
			var z = lerpf(tail(.775,y)+.004,lerpf(2.31,2.35,(y-.07)/.27),i/5.)
			row.append(Vector3(side*(out(z,y)+lift),y,z))
		rows.append(row)
	return skin(rows,material)

func smoke(color,glow):
	var m = bright(color,.12)
	m.metallic = .25
	m.emission_enabled = glow>0.
	m.emission = Color("ff2418")
	m.emission_energy_multiplier = glow
	return m

func build_back(gloss,gap,grey):
	var rows = []
	for z in [1.66,1.74,1.85,2.,2.15,2.28,2.36,2.4]:
		var row = []
		var y = along(top,z)
		var reach = out(z,y)
		for f in [-1.,-.96,-.9,-.5,0.,.5,.9,.96,1.]:
			var x = f*reach
			# The edge of the lid turns up just a little.
			row.append(Vector3(x,y+.018*(1.-f*f)+.01*smoothstep(2.2,2.38,z)*(1.-pow(f,8.)),z+(tail(x,.4)-2.4)*smoothstep(1.9,2.4,z)))
		rows.append(row)
	skin(rows,gloss)
	var lines = surface()
	for i in range(1,rows.size()):
		for j in [2,6]: bar(lines,rows[i-1][j]+Vector3.UP*.001,rows[i][j]+Vector3.UP*.001,.006,.004)
	mesh_node(self,finish_mesh(lines),gap)
	strip(-.77,.77,.03,.43,0.,gloss)
	sleepy = smoke("1a080d",.014)
	awake = smoke("5a1018",2.6)
	strip(-.772,.772,.066,.345,.003,mat("09090b"))
	var panel = bright("0c0c0f",.08)
	panel.metallic = .35
	strip(-.49,.49,.072,.198,.007,panel)
	strip(-.49,.49,.216,.34,.007,panel)
	for side in [-1,1]:
		for part in [[.072,.198],[.216,.34]]:
			tails.append(strip(side*.5,side*.772,part[0],part[1],.008,sleepy))
			tails.append(corner(side,part[0],part[1],.005,sleepy))
		strip(side*.5,side*.772,.199,.215,.011,mat("d3202a",.55))
		corner(side,.199,.215,.008,mat("d3202a",.5))
		# Plain red from the badge out to the lamps.
		strip(side*.17,side*.49,.199,.215,.01,mat("c01d28",.35))
		backups.append(strip(side*.515,side*.6,.082,.178,.01,mat("1a1013")))
	lettering("BERETTA",Vector3(0,.207,tail(0.,.207)+.016),.0009,"f1ece8").scale.x = 1.9
	var key = CylinderMesh.new()
	key.top_radius = .008
	key.bottom_radius = .008
	key.height = .006
	mesh_node(self,key,bright("b9bcc2",.3),Vector3(0,.168,tail(0.,.168)+.01)).rotation.x = PI/2
	# The third brake light sits on the shelf behind the glass.
	third = box(self,backlight(0.,.9,.014),Vector3(.2,.012,.03),"3a0f0d")
	var path = [[0.,2.53],[.4,2.515],[.62,2.475],[.76,2.39],[.832,2.24],[.858,2.],[.862,1.8],[.862,1.675]]
	bumper(path,[[.062,.16],[.064,.02],[.056,.004],[.044,0.],[-.1,.002],[-.205,.016],[-.205,.12]],gloss)
	for y in [.036,.016]: bumper(path,[[y+.002,-.0015],[y-.002,-.0015]],gap)
	bumper(path,[[-.2,.06],[-.204,.012],[-.268,.03],[-.285,.055],[-.285,.2]],grey)
	for side in [-1,1]: strip_on(path,side,.74,.93,.033,.019,mat("b3202a",.4))
	# The plate sits in a shallow pocket.
	box(self,Vector3(0,-.108,2.531),Vector3(.4,.155,.006),GAP)
	mesh_node(self,box_mesh(Vector3(.385,.142,.006)),gloss,Vector3(0,-.108,2.533))
	plate(Vector3(0,-.108,2.541),0.)
	lettering("CHEVROLET",Vector3(.505,-.045,2.505),.00062,"17171a").rotation.y = .2

func box_mesh(size):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

var third
func animate():
	super.animate()
	for lens in tails: lens.material_override = awake if driver.braking else sleepy
	for lens in backups: lens.material_override = mat("fffaf2",1.5) if driver.gear<0 and driver.unit.running else mat("1a1013")
	third.material_override = mat("fa2517",5.) if driver.braking else mat("3a0f0d")

func plate(at,turn):
	var card = Node3D.new()
	add_child(card)
	card.position = at
	card.rotation.y = turn
	box(card,Vector3.ZERO,Vector3(.305,.142,.006),"dcdde2")
	box(card,Vector3(0,.02,.0035),Vector3(.2,.05,.001),"b9c8dc")
	lettering("PLUM 96",Vector3(0,-.012,.008),.00142,"1b2a52").reparent(card,false)

# Bare black steel wheels: a ring of round holes, five nuts and an open hub.
func build_wheel(wheel,side):
	lathe([[-.085,.18],[-.097,.255],[-.082,.293],[-.066,.306],
		[-.044,.306],[-.041,.298],[-.037,.298],[-.034,.306],
		[-.004,.306],[-.002,.298],[.002,.298],[.004,.306],
		[.034,.306],[.037,.298],[.041,.298],[.044,.306],
		[.066,.306],[.083,.294],[.097,.272],[.101,.25],[.099,.248],
		[.101,.246],[.1,.222],[.095,.204],[.086,.19]],side,tire_rubber(.305),wheel)
	var steel = bright("3a3b40",.62)
	steel.metallic = .12
	lathe([[.07,.198],[.094,.194],[.099,.189],[.097,.182],[.08,.177],[.052,.17],[.046,.158],[.058,.14],[.064,.118],[.06,.1],[.046,.088],[.046,.05],[.064,.044],[.066,.034]],side,steel,wheel)
	lathe([[.066,.034],[.03,.031],[.028,0.]],side,mat("0b0b0d"),wheel)
	var holes = surface()
	holes.set_smooth_group(-1)
	var x = Vector3.RIGHT*side
	for i in 16:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+.5)/16)
		dimple(holes,x*.0675+a*.13,a,.0155)
	mesh_node(wheel,finish_mesh(holes),mat("020203"))
	var nuts = surface()
	for i in 5:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/5)*.066
		bar(nuts,a+x*.04,a+x*.064,.02,.02)
	mesh_node(wheel,finish_mesh(nuts),bright("4a4643",.5))

# A dark disc that lies on the sloping face of the wheel.
func dimple(st,at,a,size):
	var x = Vector3.RIGHT*signf(at.x)
	var b = a.cross(x)
	var last
	for j in 15:
		var turn = TAU*j/14
		var out_by = cos(turn)*size
		var p = at+a*out_by+b*sin(turn)*size-x*maxf(0.,out_by)*.25
		if last!=null: for q in [at,last,p]: st.add_vertex(q)
		last = p
