extends "res://scripts/art.gd"

# A double-ended ferry follows the shore. Its turnarounds lie beyond the mile.
var travel = 0.
var water

func build(surface_material):
	water = surface_material
	var green = "1b4743"
	var cream = "ede5c5"
	var metal = "313636"
	box(self,Vector3(0,.53,0),Vector3(12,2.2,56),green)
	box(self,Vector3(0,1.75,0),Vector3(12.2,.44,61),cream)
	box(self,Vector3(0,3.,0),Vector3(10.,2.5,40),metal)
	box(self,Vector3(0,4.55,0),Vector3(12.6,.6,54),cream)
	box(self,Vector3(0,6.,0),Vector3(10.5,2.7,46),cream)
	box(self,Vector3(0,7.48,0),Vector3(11.4,.43,48),green)
	for end in [-1,1]:
		box(self,Vector3(0,8.45,17*end),Vector3(7.,2.1,8.1),cream)
		box(self,Vector3(0,9.5,17*end),Vector3(7.4,1.5,8.3),"283436")
		box(self,Vector3(0,10.34,17*end),Vector3(8.,.34,8.6),cream)
		box(self,Vector3(0,12.,15*end),Vector3(.19,3.3,.19),metal)
		box(self,Vector3(0,13.8,15*end),Vector3(.4,.4,.4),"ffeac9",4.)
		box(self,Vector3(0,1.48,29*end),Vector3(9.,1.1,4.8),green)
		box(self,Vector3(0,8.8,4.*end),Vector3(3.,3.,2.45),green)
		box(self,Vector3(0,10.46,4.*end),Vector3(3.15,.41,2.65),metal)
		for side in [-1,1]:
			box(self,Vector3(5.87*side,3.,23*end),Vector3(.5,2.7,1.),cream)
			box(self,Vector3(5.9*side,7.7,22*end),Vector3(.45,.48,.45),"f94823" if side<0 else "83f4a7",3.2)
	var panes = []
	for side in [-1,1]:
		for i in range(-10,11):
			if i in [-7,2,6]: continue
			panes.append(Transform3D(Basis.IDENTITY,Vector3(side*5.27,6.2,i*2.04)))
	var mesh = BoxMesh.new()
	mesh.size = Vector3(.14,1.08,1.48)
	var windows = MultiMesh.new()
	windows.transform_format = MultiMesh.TRANSFORM_3D
	windows.mesh = mesh
	windows.instance_count = panes.size()
	for i in panes.size(): windows.set_instance_transform(i,panes[i])
	var glazing = MultiMeshInstance3D.new()
	glazing.multimesh = windows
	glazing.material_override = mat("ffcb7a",2.6)
	add_child(glazing)
	update_route(0.)

func update_route(dt):
	travel = fposmod(travel+7.5*dt,5800.)
	var s = pingpong(travel+1040.,2900.)-650.
	position = Vector3(183.+7.*sin(.003*s),.075*sin(travel*.16),-s)
	rotation.y = .021*cos(.003*s)
	water.set_shader_parameter("vessel",Vector3(position.x,position.z,1. if travel+1040.<2900. or travel+1040.>5800. else -1.))
