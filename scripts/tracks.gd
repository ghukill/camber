extends RefCounted

# A 64 m square per layer, eight samples per metre. Only upload tiles
# crossed by a loaded tire. The same print is read by the next axle.
const ORIGIN = Vector2(-864.,-608.)
const GRID = Vector2i(17,13)
const SIZE = 512
var atlas = Texture2DArray.new()
var ready = false
var pages = {}
var dirty = {}
var last = [null,null,null,null]

func bind(material):
	if DisplayServer.get_name()=="headless": return
	if not ready:
		var blank = Image.create(SIZE,SIZE,false,Image.FORMAT_R8)
		var images: Array[Image] = []
		images.resize(GRID.x*GRID.y)
		images.fill(blank)
		ready = atlas.create_from_images(images)==OK
	material.set_shader_parameter("tracks",atlas)
	material.set_shader_parameter("track_grid",Vector4(ORIGIN.x,ORIGIN.y,GRID.x,GRID.y))

func flush():
	if dirty.is_empty(): return
	if DisplayServer.get_name()!="headless":
		for key in dirty: atlas.update_layer(pages[key],key)
	dirty.clear()

func read(p):
	var xy = (Vector2(p.x,p.z)-ORIGIN)*8.
	if xy.x<0. or xy.y<0. or xy.x>=GRID.x*SIZE or xy.y>=GRID.y*SIZE: return 0.
	var tile = Vector2i(xy)/SIZE
	var key = tile.x+tile.y*GRID.x
	if not pages.has(key): return 0.
	return pages[key].get_pixel(int(xy.x)%SIZE,int(xy.y)%SIZE).r

func roll(i,p,load):
	var xy = (Vector2(p.x,p.z)-ORIGIN)*8.
	var prev = last[i]
	if prev==null or prev.distance_to(xy)>6.: prev = xy
	elif prev.distance_to(xy)<.58: return
	last[i] = xy
	var steps = maxi(1,ceili(prev.distance_to(xy)))
	for j in range(1,steps+1):
		var center = prev.lerp(xy,float(j)/steps)
		for y in range(int(center.y)-1,int(center.y)+2):
			for x in range(int(center.x)-1,int(center.x)+2):
				var pressure = 1.-smoothstep(.38,1.38,center.distance_to(Vector2(x+.5,y+.5)))
				if pressure<=0. or x<0 or y<0 or x>=SIZE*GRID.x or y>=SIZE*GRID.y: continue
				var key = (x>>9)+(y>>9)*GRID.x
				if not pages.has(key): pages[key] = Image.create(SIZE,SIZE,false,Image.FORMAT_R8)
				var page = pages[key]
				var old = page.get_pixel(x%SIZE,y%SIZE).r
				var stamp = pressure*clampf(load/3600.,.18,.85)
				page.set_pixel(x%SIZE,y%SIZE,Color(old+(1.-old)*stamp,0,0))
				dirty[key] = true
