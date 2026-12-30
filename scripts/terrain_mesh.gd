extends RefCounted

# Split strips across the slope for frustum culling. Reuse the index lists
# for every strip of the same width. Preserve every perimeter vertex in the
# distant mesh so adjacent patches can change resolution independently.
var layouts = {}

func triangles(width,rows,step):
	var indices = PackedInt32Array()
	for j in range(0,rows,step):
		var height = mini(step,rows-j)
		for k in range(0,width-1,step):
			var span = mini(step,width-1-k)
			var a = j*width+k
			var b = a+height*width
			var c = a+span
			var d = b+span
			if step==1 or (j>0 and j+height<rows and k>0 and k+span<width-1):
				indices.append_array(PackedInt32Array([a,b,d,a,d,c]))
				continue
			var mid = a+(height>>1)*width+(span>>1)
			for edge in [[a,b,width,k==0],[b,d,1,j+height==rows],[d,c,-width,k+span==width-1],[c,a,-1,j==0]]:
				if edge[3]:
					for v in range(edge[0],edge[1],edge[2]):
						indices.append_array(PackedInt32Array([mid,v,v+edge[2]]))
				else:
					indices.append_array(PackedInt32Array([mid,edge[0],edge[1]]))
	return indices

func strip(land,first,left,right):
	var width = right-left+1
	var vertices = PackedVector3Array()
	var colors = PackedColorArray()
	var offsets = PackedVector2Array()
	var repairs = PackedVector2Array()
	var soil = PackedFloat32Array()
	for j in range(first,first+land.CHUNK_ROWS+1):
		var start = j*land.WIDTH+left
		var end = start+width
		vertices.append_array(land.vertices.slice(start,end))
		colors.append_array(land.layers.slice(start,end))
		offsets.append_array(land.offsets.slice(start,end))
		repairs.append_array(land.repairs.slice(start,end))
		soil.append_array(land.extra.slice(start*4,end*4))
	if not layouts.has(width):
		layouts[width] = [triangles(width,land.CHUNK_ROWS,1),triangles(width,land.CHUNK_ROWS,4)]
	var data = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_CUSTOM0] = soil
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = offsets
	data[Mesh.ARRAY_TEX_UV2] = repairs
	data[Mesh.ARRAY_INDEX] = layouts[width][0]
	var result = ArrayMesh.new()
	var lods = {} if right==land.WIDTH-1 else {.084:layouts[width][1]}
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods,Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return result
