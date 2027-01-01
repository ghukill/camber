extends RefCounted

# A baked road, made by tools/bake_road.py. The index says where everything
# is and holds the line of the road and the far hills. The ground itself is
# in parts, read one piece at a time, from any thread.

var path: String
var folder: String
var head: Dictionary
var body = 0

func _init(name):
	path = "res://roads/%s.road"%name
	folder = "res://roads/%s/"%name
	var file = FileAccess.open(path,FileAccess.READ)
	if file.get_buffer(4).get_string_from_ascii()!="CAMB":
		push_error(path+" isn't a baked road")
		return
	var size = file.get_32()
	head = JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
	body = 8+size

# From the index. An entry is where it starts, its size, and its real size.
func whole(entry):
	return fetch(path,body+int(entry[0]),int(entry[1]),int(entry[2]))

# From the ground. Four numbers in a table, beginning with which part.
func piece(table,i):
	return fetch(folder+"%02d.ground"%table[i],table[i+1],table[i+2],table[i+3])

func fetch(name,at,small,raw):
	var file = FileAccess.open(name,FileAccess.READ)
	file.seek(at)
	return file.get_buffer(small).decompress(raw,FileAccess.COMPRESSION_ZSTD)
