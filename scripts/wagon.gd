extends "res://scripts/sedan.gd"

# Both bodies share the same wheelbase, belt line and drivetrain. Keep the
# tall quarter glass and the last pillar close to the back of the car.
func loft(rows,color):
	var panel = super.loft(rows,color)
	# The lower body is the only loft that extends below the door handles.
	if rows[0][0].y<0:
		var finish = ShaderMaterial.new()
		finish.shader = preload("res://shaders/ivory.gdshader")
		finish.set_shader_parameter("paint",Color(color))
		panel.material_override = finish
	return panel

func build_greenhouse(paint,glass,rubber):
	var seal = "29272b"
	var steel = "797876"
	mat(glass).roughness = .32
	loft([[Vector3(-.789,.31,-.89),Vector3(-.778,.325,2.078),
		Vector3(.778,.325,2.078),Vector3(.789,.31,-.89)],
		[Vector3(-.646,.85,-.21),Vector3(-.663,.85,1.93),
		Vector3(.663,.85,1.93),Vector3(.646,.85,-.21)]],glass)
	# Shallow crown with turned down edges, rain gutters and a hatch lip.
	var roof = []
	for section in [[-.25,.846,.652],[-.1,.887,.67],[1.67,.898,.689],[1.958,.867,.682]]:
		var z = section[0]
		var y = section[1]
		var w = section[2]
		roof.append([Vector3(-w,.826,z),Vector3(-w,y-.016,z),
			Vector3(.045-w,y,z),Vector3(w-.045,y,z),Vector3(w,y-.016,z),Vector3(w,.826,z)])
	loft(roof,paint)
	box(self,Vector3(0,.843,-.224),Vector3(1.306,.043,.063),paint)
	box(self,Vector3(0,.845,1.942),Vector3(1.37,.055,.053),paint)
	for side in [-1,1]:
		# A, B, C and D pillars. The seals sit just proud of the glass.
		for pair in [[-.89,-.21,.069],[.34,.34,.06],[1.23,1.19,.076],[2.053,1.91,.115]]:
			var bottom = Vector3(.791*side,.331,pair[0])
			var top = Vector3((.647+.008*(pair[1]+.21))*side,.85,pair[1])
			rod(bottom,top,pair[2]+.014,seal)
			if pair[0]!=.34:
				rod(bottom+Vector3.RIGHT*side*.011,top+Vector3.RIGHT*side*.011,pair[2],paint)
		rod(Vector3(.796*side,.328,-.88),Vector3(.791*side,.37,1.29),.038,rubber)
		rod(Vector3(.791*side,.37,1.29),Vector3(.782*side,.344,2.055),.038,rubber)
		rod(Vector3(.667*side,.82,-.19),Vector3(.685*side,.82,1.93),.024,seal)
		rod(Vector3(.672*side,.849,-.19),Vector3(.693*side,.854,1.94),.016,steel)
		# Narrow rail with three rubber feet and a satin edge.
		for z in [.08,.89,1.73]:
			box(self,Vector3(.538*side,.922,z),Vector3(.076,.077,.118),rubber)
		box(self,Vector3(.538*side,.963,.905),Vector3(.054,.041,1.82),rubber)
		box(self,Vector3(.566*side,.964,.905),Vector3(.007,.015,1.76),steel)
		box(self,Vector3(.832*side,.132,-1.79),Vector3(.02,.04,.122),"f69a37",.46)
		# Folded sill below the doors.
		rod(Vector3(.808*side,-.247,-.87),Vector3(.808*side,-.247,.85),.024,"938574")
	for z in [.21,1.59]:
		box(self,Vector3(0,.988,z),Vector3(1.21,.029,.047),rubber)
		box(self,Vector3(0,1.004,z),Vector3(1.09,.005,.036),steel)
	# Place the heating wires and parked wiper on the sloping hatch glass.
	var hatch = Node3D.new()
	add_child(hatch)
	hatch.position = Vector3(0,.34,2.079)
	hatch.rotation.x = -.275
	for i in 8:
		box(hatch,Vector3(0,.064+i*.054,.002),Vector3(1.31-i*.017,.0025,.003),"6e5550")
	box(hatch,Vector3(0,.023,.002),Vector3(1.49,.048,.03),rubber)
	box(hatch,Vector3(-.34,.038,.03),Vector3(.07,.041,.036),seal)
	box(hatch,Vector3(-.09,.083,.053),Vector3(.51,.018,.021),rubber).rotation.z = .18
	box(hatch,Vector3(.17,.129,.034),Vector3(.598,.024,.024),rubber).rotation.z = -.044

func build_rear(rubber):
	# Tall corner lamps leave the center of the tailgate free for the latch.
	for side in [-1,1]:
		var x = side*.735
		box(self,Vector3(x,.16,2.12),Vector3(.17,.361,.066),rubber)
		tails.append(box(self,Vector3(x,.15,2.157),Vector3(.142,.146,.035),"fa2517",1.5))
		box(self,Vector3(x,.274,2.157),Vector3(.142,.08,.035),"f48221",.46)
		box(self,Vector3(x,.035,2.157),Vector3(.142,.058,.035),"cac2b0")
		box(self,Vector3(x,.15,2.176),Vector3(.145,.009,.007),"972925")
		box(self,Vector3(.637*side,.16,2.114),Vector3(.008,.34,.008),"46434a")
	box(self,Vector3(0,.248,2.122),Vector3(1.24,.082,.019),rubber)
	box(self,Vector3(0,.23,2.145),Vector3(.31,.051,.04),"38353a")
	box(self,Vector3(0,.215,2.17),Vector3(.245,.011,.013),"97908a")
	lettering("TOYOTA",Vector3(-.48,.25,2.137),.00113,"dfdcd4")
	lettering("COROLLA",Vector3(.46,.25,2.137),.00105,"dfdcd4")
	lettering("CBR 088",Vector3(0,-.108,2.195),.00154,"1a2841")
