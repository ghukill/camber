extends "res://scripts/art.gd"

var wheels = []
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
	mesh_node(self,finish_mesh(st),mat(color))

func rod(a,b,width,color):
	var part = box(self,(a+b)*.5,Vector3(width,width,a.distance_to(b)),color)
	part.basis = Basis.looking_at((b-a).normalized(),Vector3.FORWARD if abs((b-a).normalized().y)>.98 else Vector3.UP)

func build(car,paint):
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
	loft([[Vector3(-.789,.30,-.89),Vector3(-.78,.35,1.59),Vector3(.78,.35,1.59),Vector3(.789,.30,-.89)],
		[Vector3(-.645,.829,-.22),Vector3(-.64,.829,.96),Vector3(.64,.829,.96),Vector3(.645,.829,-.22)]],glass)
	box(self,Vector3(0,.839,.37),Vector3(1.31,.055,1.22),paint)
	for side in [-1,1]:
		for pair in [[-.89,-.22],[.36,.36],[1.56,.96]]:
			rod(Vector3(side*.786,.327,pair[0]),Vector3(side*.64,.829,pair[1]),.065 if pair[0]<1 else .132,paint if pair[0]!=.36 else rubber)
		rod(Vector3(side*.79,.33,-.88),Vector3(side*.79,.376,1.5),.042,rubber)
		box(self,Vector3(.899*side,.405,-.66),Vector3(.21,.126,.12),rubber)
		box(self,Vector3(.9*side,.41,-.596),Vector3(.175,.092,.01),chrome)
		box(self,Vector3(.849*side,.004,0),Vector3(.022,.06,3.7),rubber)
		for z in [.23,1.09]:
			box(self,Vector3(.85*side,.235,z),Vector3(.025,.045,.18),rubber)
		for z in [-.67,.36,1.24]:
			box(self,Vector3(.85*side,.15,z),Vector3(.008,.29,.009),rubber)
		for z in [-1.22,1.20]:
			for i in 10:
				var a = PI*i/10
				var b = a+PI/10
				rod(Vector3(.852*side,-.205+.354*sin(a),z+.354*cos(a)),Vector3(.852*side,-.205+.354*sin(b),z+.354*cos(b)),.043,rubber)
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
		tails.append(box(self,Vector3(.555*side,.144,2.124),Vector3(.445,.17,.05),"fa2517",1.5))
		box(self,Vector3(.73*side,.19,2.16),Vector3(.118,.07,.012),"fa7a12",.35)
		box(self,Vector3(.56*side,.141,2.154),Vector3(.44,.013,.011),rubber)
	for spec in [["TOYOTA",-.23,.236,2.12,.00125],["COROLLA",.216,.236,2.12,.00112],["CBR 088",0,-.108,2.195,.00154]]:
		var badge = Label3D.new()
		badge.text = spec[0]
		badge.font_size = 41
		badge.pixel_size = spec[4]
		badge.position = Vector3(spec[1],spec[2],spec[3])
		badge.modulate = Color("1a2841") if spec[1]==0 else Color("ddd6c8")
		add_child(badge)
	for hub in preload("res://scripts/drive.gd").HUBS:
		var wheel = Node3D.new()
		add_child(wheel)
		wheels.append(wheel)
		wheel.position = hub+Vector3(sign(hub.x)*.065,-.22,0)
		for spec in [[.304,.21,rubber],[.196,.221,chrome],[.143,.225,"555664"],[.074,.23,chrome]]:
			var mesh = CylinderMesh.new()
			mesh.top_radius = spec[0]
			mesh.bottom_radius = spec[0]
			mesh.height = spec[1]
			mesh_node(wheel,mesh,mat(spec[2])).rotation.z = PI/2
		for i in 6:
			var a = PI*i/6
			box(wheel,Vector3.ZERO,Vector3(.228,.333,.026),chrome).rotation.x = a
	box(self,Vector3(0,-.469,0),Vector3(1.54,.009,3.86),"060910")

func animate():
	for i in 4:
		wheels[i].position.y = -driver.travel[i]
		wheels[i].basis = Basis(Vector3.UP,-driver.steer if i<2 else 0)*Basis(Vector3.RIGHT,-driver.wheel_angles[i])
	for tail in tails: tail.material_override = mat("fa2517",5.0 if driver.braking else 1.5)
