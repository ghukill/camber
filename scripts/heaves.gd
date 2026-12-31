extends RefCounted

# A few bumps big enough to see coming. Most of the ground stays as it was.
# They are part of the terrain mesh, so what you see is what the tires hit.
static func pick(cell,salt):
	return fposmod(sin(cell*127.1+salt*311.7)*43758.5453,1.)

# At most one heave or hole in each stretch of a back road, either right
# across it or under one pair of wheels. Slow down, steer around or take off.
static func road(d,offset,spacing,height):
	var cell = floorf(d/spacing)
	if pick(cell,1.)<.2: return 0.
	var middle = (cell+.25+.5*pick(cell,2.))*spacing
	var reach = 2.+1.5*pick(cell,3.)
	var u = absf(d-middle)/reach
	if u>=1.: return 0.
	var size = height*(.65+.35*pick(cell,4.))
	if pick(cell,5.)<.3: size *= -.8
	var side = pick(cell,6.)
	if side>.45:
		size *= 1.-smoothstep(.45,1.25,absf(offset-(.8 if side>.72 else -.8)))
	return size*(.5+.5*cos(PI*u))

# Old stumps and frost mounds under the grass, clear of the highway.
static func field(land):
	const CELL = 21.
	for row in range(int((land.SOUTH+30.)/CELL),int((land.NORTH-30.)/CELL)):
		for col in range(-14,4):
			var id = row*57.+col
			if pick(id,7.)<.45: continue
			var x = (col+.2+.6*pick(id,8.))*CELL
			var s = (row+.2+.6*pick(id,9.))*CELL
			var radius = 2.+1.5*pick(id,10.)
			var size = .14+.14*pick(id,11.)
			for j in range(ceili((s-radius-land.SOUTH)/land.STEP),floori((s+radius-land.SOUTH)/land.STEP)+1):
				for i in range(land.column(j,x-radius),land.column(j,x+radius)+1):
					var p = land.vertices[i]
					var u = Vector2(p.x-x,-p.z-s).length()/radius
					if u>=1.: continue
					var clear = smoothstep(9.,14.,absf(land.offsets[i].x))
					land.vertices[i].y += clear*size*(.5+.5*cos(PI*u))
