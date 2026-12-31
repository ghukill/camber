extends "res://scripts/art.gd"

var wheels = []
var tires = []
var vapor
var tails = []
var fronts = []
var driver
func loft(rows,color):
	var st = surface()
	var old
	for row in rows:
		var ring = []
		for p in row: ring.append(Vector3(p.x,p.y,p.z))
		if old:
			for i in ring.size():
				quad(st,old[i-1],old[i],ring[i],ring[i-1])
		old = ring
	return mesh_node(self,finish_mesh(st),mat(color))

func rod(a,b,width,color):
	var part = box(self,(a+b)*.5,Vector3(width,width,a.distance_to(b)),color)
	part.basis = Basis.looking_at((b-a).normalized(),Vector3.FORWARD if abs((b-a).normalized().y)>.98 else Vector3.UP)

func build(car,paint,car_spec):
	driver = car
	var rubber = "16161c"
	var chrome = "adb1b3"
	var glass = "253648"
	var rows = []
	for row in [[-2.12,.21,.77],[-1.88,.27,.83],[-.83,.335,.85],[1.42,.38,.845],[2.09,.33,.808]]:
		var z = row[0]
		var h = row[1]
		var w = row[2]
		rows.append([Vector3(-w+.06,-.29,z),Vector3(-w,-.15,z),Vector3(-w,h-.055,z),Vector3(.065-w,h,z),Vector3(w-.065,h,z),Vector3(w,h-.055,z),Vector3(w,-.15,z),Vector3(w-.06,-.29,z)])
	loft(rows,paint)
	build_greenhouse(paint,glass,rubber)
	for side in [-1,1]:
		box(self,Vector3(.899*side,.405,-.66),Vector3(.21,.126,.12),rubber)
		box(self,Vector3(.9*side,.41,-.596),Vector3(.175,.092,.01),chrome)
		for strip in [[-1.69,.34],[0.,1.81],[1.7,.35]]:
			box(self,Vector3(.849*side,.004,strip[0]),Vector3(.022,.06,strip[1]),rubber)
		for z in [.23,1.09]:
			box(self,Vector3(.85*side,.235,z),Vector3(.025,.045,.18),rubber)
		for z in [-.67,.36,1.24]:
			box(self,Vector3(.85*side,.15,z),Vector3(.008,.29,.009),rubber)
		for z in [-1.22,1.20]:
			var well = surface()
			for i in 10:
				var a = PI*i/10
				var b = a+PI/10
				var start = Vector3(.852*side,-.205+.354*sin(a),z+.354*cos(a))
				var end = Vector3(.852*side,-.205+.354*sin(b),z+.354*cos(b))
				rod(start,end,.036,rubber)
				quad(well,start,end,Vector3(end.x,-.292,end.z),Vector3(start.x,-.292,start.z))
			mesh_node(self,finish_mesh(well),mat("0a0b10"))
	for side in [-1,1]:
		var z = -2.11 if side<0 else 2.08
		box(self,Vector3(0,-.034,z),Vector3(1.65,.395,.052),paint)
		box(self,Vector3(0,-.119,z),Vector3(1.705,.165,.179),rubber)
		box(self,Vector3(0,-.081,z+side*.092),Vector3(1.61,.016,.01),chrome)
		box(self,Vector3(0,-.11,z+side*.1),Vector3(.329,.15,.016),"c1bca3")
	box(self,Vector3(0,.113,-2.135),Vector3(1.56,.185,.036),rubber)
	box(self,Vector3(0,.168,2.09),Vector3(1.61,.31,.045),paint)
	for i in 4: box(self,Vector3(0,.065+.033*i,-2.16),Vector3(.743,.008,.01),chrome)
	for side in [-1,1]:
		fronts.append(box(self,Vector3(.563*side,.12,-2.166),Vector3(.34,.15,.04),"ffe2ae",4.))
		box(self,Vector3(.76*side,.12,-2.13),Vector3(.075,.15,.085),"fd8f26",1.)
	build_rear(rubber)
	for hub in car_spec.hubs:
		var wheel = Node3D.new()
		add_child(wheel)
		wheels.append(wheel)
		wheel.position = hub+Vector3(sign(hub.x)*car_spec.wheel_offset,-.22,0)
		build_wheel(wheel,signf(hub.x))
	if driver:
		vapor = CPUParticles3D.new()
		vapor.position = Vector3(-.51,-.29,2.195)
		vapor.amount = 27
		vapor.lifetime = 1.82
		vapor.local_coords = false
		vapor.direction = Vector3(.23,.17,1.)
		vapor.spread = 16.
		vapor.gravity = Vector3(.12,.27,0.)
		vapor.initial_velocity_min = .47
		vapor.initial_velocity_max = .88
		vapor.color_ramp = Gradient.new()
		vapor.color_ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		vapor.mesh = QuadMesh.new()
		vapor.material_override = ShaderMaterial.new()
		vapor.material_override.shader = preload("res://shaders/vapor.gdshader")
		add_child(vapor)
	# A rolled lip and a dark bore at the exhaust sound source.
	for spec in [[.033,.48,1.92,"706860"],[.026,.008,2.161,"09090e"]]:
		var pipe = CylinderMesh.new()
		pipe.top_radius = spec[0]
		pipe.bottom_radius = spec[0]
		pipe.height = spec[1]
		mesh_node(self,pipe,mat(spec[3]),Vector3(-.51,-.29,spec[2])).rotation.x = PI/2

func build_greenhouse(paint,glass,rubber):
	loft([[Vector3(-.789,.30,-.89),Vector3(-.78,.35,1.59),Vector3(.78,.35,1.59),Vector3(.789,.30,-.89)],
		[Vector3(-.645,.829,-.22),Vector3(-.64,.829,.96),Vector3(.64,.829,.96),Vector3(.645,.829,-.22)]],glass)
	box(self,Vector3(0,.839,.37),Vector3(1.31,.055,1.22),paint)
	for side in [-1,1]:
		for pair in [[-.89,-.22],[.36,.36],[1.56,.96]]:
			rod(Vector3(side*.786,.327,pair[0]),Vector3(side*.64,.829,pair[1]),.065 if pair[0]<1 else .132,paint if pair[0]!=.36 else rubber)
		rod(Vector3(side*.643,.817,-.22),Vector3(side*.642,.817,.96),.023,rubber)
		rod(Vector3(side*.79,.33,-.88),Vector3(side*.79,.376,1.5),.042,rubber)

		box(self,Vector3(.832*side,.12,-1.8),Vector3(.026,.046,.12),"ef983a",.27)
		rod(Vector3(side*.812,-.245,-.865),Vector3(side*.812,-.245,.84),.019,"66636a")
		rod(Vector3(side*.641,.829,.97),Vector3(side*.779,.356,1.525),.032,rubber)
	for j in 7:
		var u = (j+1)/8.
		box(self,Vector3(0,.829-.479*u,.96+.63*u+.008),Vector3(1.17+.17*u,.003,.003),"6d5555")

func build_rear(rubber):
	for side in [-1,1]:
		tails.append(box(self,Vector3(.555*side,.144,2.124),Vector3(.445,.17,.05),"fa2517",1.5))
		box(self,Vector3(.73*side,.19,2.16),Vector3(.118,.07,.012),"fa7a12",.35)
		box(self,Vector3(.56*side,.141,2.154),Vector3(.44,.013,.011),rubber)
	for spec in [["TOYOTA",-.23,.236,2.12,.00125],["COROLLA",.216,.236,2.12,.00112],["CBR 088",0,-.108,2.195,.00154]]:
		lettering(spec[0],Vector3(spec[1],spec[2],spec[3]),spec[4],"1a2841" if spec[1]==0 else "ddd6c8")

func lettering(text,at,scale_px,color):
	var badge = Label3D.new()
	badge.text = text
	badge.font_size = 41
	badge.pixel_size = scale_px
	badge.position = at
	badge.modulate = Color(color)
	add_child(badge)

func build_wheel(wheel,side):
	# Spin a tire cross-section around the axle. The narrow steps are
	# rain channels in the tread and two raised beads on the sidewall.
	var tire = surface()
	var profile = [[-.088,.17],[-.1,.246],[-.084,.282],[-.07,.292],
		[-.045,.292],[-.042,.284],[-.038,.284],[-.036,.292],
		[-.004,.292],[-.002,.284],[.002,.284],[.004,.292],
		[.036,.292],[.038,.284],[.042,.284],[.045,.292],
		[.07,.292],[.087,.282],[.1,.26],[.104,.248],[.102,.246],
		[.104,.244],[.106,.215],[.104,.208],[.105,.205],[.1,.19],[.086,.17]]
	for i in 48:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/48)
		var b = Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+1)/48)
		var axis = Vector3.RIGHT*side
		for j in range(1,profile.size()):
			var u = profile[j-1]
			var v = profile[j]
			quad(tire,axis*u[0]+a*u[1],axis*u[0]+b*u[1],axis*v[0]+b*v[1],axis*v[0]+a*v[1])
	var rubber = mat("202028")
	if driver:
		rubber = ShaderMaterial.new()
		rubber.shader = preload("res://shaders/tire.gdshader")
		tires.append(rubber)
	mesh_node(wheel,finish_mesh(tire),rubber)
	# Recessed wheel cover with a thin bright rim and twelve slots.
	for spec in [[.186,.204,"55565e"],[.18,.211,"b3b5b6"],[.168,.214,"787982"],
			[.157,.217,"242731"],[.113,.223,"9297a1"],[.087,.23,"adb1b3"],
			[.045,.234,"53525b"],[.038,.238,"87888c"]]:
		var disc = CylinderMesh.new()
		disc.top_radius = spec[0]
		disc.bottom_radius = spec[0]
		disc.height = spec[1]
		mesh_node(wheel,disc,mat(spec[2])).rotation.z = PI/2
	for i in 12:
		var a = TAU*i/12
		var radial = Vector3.UP.rotated(Vector3.RIGHT,a)
		box(wheel,radial*.134+Vector3.RIGHT*.108*side,Vector3(.007,.048,.042),"a4a7aa").rotation.x = a
		if i%3==0:
			box(wheel,radial*.063+Vector3.RIGHT*.117*side,Vector3(.008,.018,.018),"494955").rotation.x = a
	box(wheel,Vector3(.12*side,0,0),Vector3(.004,.009,.049),"b7bbbd")

func animate():
	vapor.emitting = visible and absf(driver.speed)<4.
	for i in 4:
		wheels[i].position.y = -driver.travel[i]
		var angle = driver.wheel_steer(i)
		wheels[i].basis = Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,-driver.wheel_angles[i])
		var up = driver.contacts[i].normal if driver.contacts[i] else driver.basis.y
		var flex = clampf(driver.wheel_load[i]*.000005,0.,.026)
		tires[i].set_shader_parameter("up",wheels[i].global_basis.inverse()*up)
		tires[i].set_shader_parameter("compression",flex)
	for tail in tails: tail.material_override = mat("fa2517",5.0 if driver.braking else 1.5)
