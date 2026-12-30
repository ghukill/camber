extends Node3D

var materials = {}
func mat(color, glow=0.0):
	var key = str(color)+str(glow)
	if not materials.has(key):
		var m = StandardMaterial3D.new()
		m.albedo_color = Color(color)
		m.roughness = 0.54
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		if glow:
			m.emission_enabled = true
			m.emission = Color(color)
			m.emission_energy_multiplier = glow
		materials[key] = m
	return materials[key]

func mesh_node(parent,mesh,material,pos=Vector3.ZERO):
	var node = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	parent.add_child(node)
	return node

func box(parent,pos,size,color,glow=0.0):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh_node(parent,mesh,mat(color,glow),pos)

func quad(st,a,b,c,d):
	for p in [a,b,c,a,c,d]: st.add_vertex(p)

func surface():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func finish_mesh(st):
	st.generate_normals()
	return st.commit()
