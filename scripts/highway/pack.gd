extends RefCounted

# A baked stretch of road, made by tools/bake_road.py. The header says where
# each piece sits. Pieces are read one at a time, from any thread.

var path: String
var head: Dictionary
var body = 0

func _init(name):
	path = "res://roads/%s.road"%name
	var file = FileAccess.open(path,FileAccess.READ)
	if file.get_buffer(4).get_string_from_ascii()!="CAMB":
		push_error(path+" isn't a baked road")
		return
	var size = file.get_32()
	head = JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
	body = 8+size

func read(entry):
	var file = FileAccess.open(path,FileAccess.READ)
	file.seek(body+int(entry[0]))
	return file.get_buffer(int(entry[1])).decompress(int(entry[2]),FileAccess.COMPRESSION_DEFLATE)
