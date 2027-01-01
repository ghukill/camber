extends SceneTree

# The long road, from Port Townsend to Lake Crescent. Run the parts side by
# side, each in under a minute:
#   bin/run --headless --fixed-fps 60 --script tests/highway.gd -- ground 0
#   and the same with ground 1 to ground 7, edges, shift and places.
# The ground parts are an eighth of the road each and don't drive.
const PARTS = 8
var game
var road
var land
var failed = 0

func check(ok,text):
	print("PASS " if ok else "FAIL ",text)
	if not ok: failed += 1

func _initialize():
	var asked = OS.get_cmdline_user_args()
	if asked.is_empty():
		print("Name a part: ground 0 to 7, edges, shift or places")
		quit(1)
		return
	if asked[0]=="ground":
		road = load("res://scripts/highway/route.gd").new(load("res://scripts/highway/pack.gd").new("olympic"))
		land = load("res://scripts/highway/land.gd").new(road)
		road.terrain = land
		ground(int(asked[1]))
		land.road = null
		quit(1 if failed else 0)
		return
	game = load("res://mile.tscn").instantiate()
	game.stretch = "olympic"
	root.add_child(game)
	begin.call_deferred(asked[0])

func begin(part):
	for i in 4: await physics_frame
	road = game.road
	land = road.terrain
	await call(part)
	quit(1 if failed else 0)

# Bring zero along, and load the ground near a station.
func near(s):
	var p = road.at(s,0.,0.)
	road.east = roundf(p.x/road.MOVE)*road.MOVE
	road.south = roundf(p.y/road.MOVE)*road.MOVE
	var cell = Vector2i(floori(p.x/land.cell),floori(p.y/land.cell))
	for z in range(-1,2):
		for x in range(-1,2):
			var i = land.at_cell.get(cell+Vector2i(x,z),-1)
			if i<0 or land.tiles.has(i): continue
			var size = land.cell/land.tiles_table[i*land.TILE+land.RES]+3
			land.tiles[i] = pack_heights(i,size)
	if land.tiles.size()>60: land.tiles.erase(land.tiles.keys()[0])
	if land.strips.size()>12: land.strips.erase(land.strips.keys()[0])

func pack_heights(i,size): return road.pack.piece(land.tiles_table,i*land.TILE+land.PLACE).slice(0,size*size*4).to_float32_array()

func ground(part):
	var from = lerpf(land.START_PAVING,land.END_PAVING,float(part)/PARTS)
	var to = lerpf(land.START_PAVING,land.END_PAVING,float(part+1)/PARTS)
	var off = [0.,0.]
	var turn = 0.
	var step = [0.,0.]
	var seam = [0.,0.]
	var steep = [0.,0.]
	var kink = [0.,0.]
	var low = [INF,0.]
	var odd = []
	var missing = 0
	var old = [null,null,null,null]
	var s = from
	var n = 0
	while s<to:
		if n%64==0: near(s)
		# The height under both wheels' worth of every lane, twice a metre.
		for k in 4:
			var t = road.lane_at(s,k%2)*(1. if k<2 else -1.)
			var h = land.on_strip(s,t).x
			if old[k]!=null and absf(h-old[k])>step[0]: step = [absf(h-old[k]),s]
			old[k] = h
		if n%8==0:
			var side = road.right(s)
			var extra = road.extra(s)
			for t in [-7.-extra,-1.8,0.,3.,7.5+extra]:
				var p = road.flat(s)+side*t
				var at = road.locate(Vector3(p.x,0.,p.y))
				var gone = maxf(absf(at.x-s),absf(at.y-t))
				if gone>off[0]: off = [gone,s]
			var f = road.frame(s)
			turn = maxf(turn,absf((-f.z).dot(road.direction(s))-1.))
			turn = maxf(turn,absf(f.x.normalized().dot(Vector3(side.x,0.,side.y))-1.))
			var rise = absf(road.read(s+8.,road.HEIGHT)-road.read(s,road.HEIGHT))/8.
			if rise>steep[0]: steep = [rise,s]
			var sag = absf(road.read(s+8.,road.HEIGHT)+road.read(s-8.,road.HEIGHT)-2.*road.read(s,road.HEIGHT))/64.
			if sag>kink[0]: kink = [sag,s]
			# Water is mapped coarsely, so look a little to both sides as well.
			var wet = -1000.
			for t in range(-48,49,12): wet = maxf(wet,land.water(road.center(s)+Vector3(side.x,0.,side.y)*t))
			var over = road.read(s,road.HEIGHT)-wet
			if over<low[0]: low = [over,s]
			for hand in [-1.,1.]:
				# Pavement in every lane, then gravel, then whatever's beyond.
				for slot in 2:
					var name = land.sample(Vector3(road.flat(s).x,0.,road.flat(s).y)+Vector3(side.x,0.,side.y)*hand*road.lane_at(s,slot)).surface_name()
					if name!="Asphalt" and odd.size()<4: odd.append([name,roundi(s)])
				if road.read(s,road.BRIDGE)>.01: continue
				var t = hand*(7.45+extra)
				var p = road.flat(s)+side*t
				if land.at_cell.get(Vector2i(floori((p.x+road.east)/land.cell),floori((p.y+road.south)/land.cell)),-1)<0: missing += 1
				var miss = absf(land.on_land(Vector3(p.x,0.,p.y)).x-land.on_strip(s,t).x)
				if miss>seam[0]: seam = [miss,s]
		s += .5
		n += 1
	var what = "%.1f to %.1f km"%[from*.001,to*.001]
	check(off[0]<.06,"%s: every spot finds its own station and offset, within %.3f m, at %d"%[what,off[0],off[1]])
	check(turn<.02,"%s: the road's frame faces along it, right on the right, %.4f"%[what,turn])
	check(step[0]<.075,"%s: no step in any lane, %.3f m at most in half a metre, at %d"%[what,step[0],step[1]])
	check(steep[0]<.095,"%s: steepest %.1f%%, at %d"%[what,steep[0]*100.,steep[1]])
	check(kink[0]<.006,"%s: no kinks, sharpest crest or dip %.0f m in radius, at %d"%[what,1./maxf(kink[0],.00001),kink[1]])
	check(low[0]>.8,"%s: never under water, %.1f m above it at least, at %d"%[what,low[0],low[1]])
	check(odd.is_empty(),"%s: pavement in every lane %s"%[what,str(odd)])
	check(missing==0 and seam[0]<.45,"%s: strip and ground meet within %.2f m, at %d. %d missing"%[what,seam[0],seam[1],missing])

func at_rest():
	await physics_frame
	await physics_frame
	game.car.parked = false
	game.car.launch_hold = false

func edges():
	var car = game.car
	car.test_driver = true
	# Into the rail at 45 mph and a bad angle, on two lanes and on four.
	for wide in [false,true]:
		for hand in [1,-1]:
			var what = road.RAIL_RIGHT if hand>0 else road.RAIL_LEFT
			var s = 0.
			for k in range(int(land.START_PAVING)+100,int(land.END_PAVING)-200,7):
				if (road.extra(k)>3.)==wide and (road.extra(k+90)>3.)==wide and road.read(k,what)>.5 and road.read(k+45,what)>.5 and road.read(k+90,what)>.5 and absf(road.read(k+40,road.BEND))<.002:
					s = float(k if hand>0 else k+90)
					break
			game.travel("olympic",hand,[s,s])
			await at_rest()
			car.linear_velocity = road.direction(s)*hand*20.
			car.linear_velocity = car.linear_velocity.rotated(Vector3.UP,-.3)
			var out = 0.
			for i in 240:
				await physics_frame
				out = maxf(out,hand*road.offset(car.position)-road.extra(road.station(car.position)))
			check(s>0. and out>2. and out<land.RAIL-.3,"Rail at %d, %s, %s side: holds the car at %.2f m, standing at %.2f"%[s,"four lanes" if wide else "two lanes","right" if hand>0 else "left",out,land.RAIL])
	# Both ends are closed.
	for way in [1,-1]:
		var end = land.END_PAVING if way>0 else land.START_PAVING
		game.travel("olympic",way,[end-way*22.,end-way*22.])
		await at_rest()
		car.linear_velocity = road.direction(end-way*22.)*way*18.
		var reached = -INF
		for i in 420:
			await physics_frame
			reached = maxf(reached,(road.station(car.position)-end)*way)
		check(reached>0. and reached<5.,"The barricade at the %s end stops the car, %.1f m past the line"%["lake" if way>0 else "Port Townsend",reached])
		car.recover()
		await at_rest()
		check(absf(absf(road.offset(car.position))-road.lane_at(road.station(car.position)))<.4,"Backspace puts the car back in a lane")
	# Backspace on the divided road.
	game.travel("olympic",1,[58000.,-1.])
	await at_rest()
	car.position = road.point(58050.,0.,.8)
	car.recover()
	await at_rest()
	var off = absf(road.offset(car.position))
	check(off>road.read(58050.,road.MEDIAN)+1. and absf(road.station(car.position)-58050.)<6.,"Backspace from the middle grass lands on pavement, %.1f m out"%off)
	car.restart()
	game.settle_in()
	await at_rest()
	check(absf(road.station(car.position)-58000.)<2.,"Enter goes back to where you set out")

# Zero follows the car, and the drive doesn't notice.
func shift():
	var car = game.car
	car.test_driver = true
	var runs = []
	for run in 2:
		game.travel("olympic",1,[95000.,-1.])
		for i in 20: await physics_frame
		car.parked = false
		car.launch_hold = false
		car.linear_velocity = -car.basis.z*20.
		for i in 4: car.unit.omega[i] = 20./car.spec.tire_radius
		car.gear = 4
		for i in 3: await physics_frame
		car.cruise.toggle(car)
		car.cruise.keep_lane(car)
		var log = []
		for i in 600:
			if run==1 and i in [200,350]:
				var move = Vector3(1000.,0.,-1000.)*(1. if i==200 else -2.)
				road.east += move.x
				road.south += move.z
				game.coast.rebase()
				car.shift_by(move)
				game.head.last_position -= move
			await physics_frame
			var at = road.locate(car.position)
			log.append([at.x,at.y,car.speed,car.position.y,car.wheel_load[0]])
		runs.append(log)
	var worst = [0.,0.,0.,0.,0.]
	for i in 600: for k in 5: worst[k] = maxf(worst[k],absf(runs[1][i][k]-runs[0][i][k]))
	check(worst[0]<.1 and worst[1]<.01 and worst[2]<.02 and worst[3]<.01,"Moving zero changes nothing: %.3f m along, %.4f m across, %.4f m/s, %.4f m up, %.0f N"%worst)
	# A glide through several moves. Everything stays hung where it should.
	car.freeze = true
	var far = 0.
	var moved = 0
	var last = road.east+road.south
	for i in 240:
		var s = 62000.+i*25.
		car.transform = Transform3D(road.frame(s),road.point(s,1.8,.51))
		await physics_frame
		await process_frame
		far = maxf(far,maxf(absf(car.position.x),absf(car.position.z)))
		if road.east+road.south!=last: moved += 1
		last = road.east+road.south
	var wrong = 0
	for key in game.coast.pieces:
		var piece = game.coast.pieces[key]
		if piece.node.position.distance_to(Vector3(piece.east-road.east,piece.node.position.y,piece.south-road.south))>.01: wrong += 1
	check(moved>=3 and far<1500.,"Zero moved %d times in 6 km, the car never more than %d m from it"%[moved,far])
	check(wrong==0 and game.coast.pieces.size()>100,"All %d pieces hang in the right place"%game.coast.pieces.size())

# Everywhere the picker can send you, both ways.
func places():
	var Drives = load("res://scripts/drives.gd")
	for place in Drives.PLACES:
		if place.stretch.is_empty(): continue
		for k in place.ways.size():
			var way = 1-2*k
			var start = Time.get_ticks_msec()
			game.travel(place.stretch,way,place.from)
			var took = Time.get_ticks_msec()-start
			await at_rest()
			var car = game.car
			var s = road.station(car.position)
			var wanted = place.from[k]
			if wanted<0.: wanted = road.home if way>0 else land.END_PAVING-24.
			var faces = (-car.basis.z).dot(road.direction(s))*way
			for i in 200: await physics_frame
			var loads = 0
			for w in car.wheel_load: if w>300.: loads += 1
			check(absf(s-wanted)<30. and faces>.99 and absf(road.offset(car.position)*way-road.lane_at(s))<.5 and loads==4 and car.basis.y.y>.97,"%s, %s: on all fours in the right lane at %d, there in %d ms"%[place.title,place.ways[k],s,took])
			check(land.strips.size()>6 and land.tiles.size()>60,"   with %d strips and %d squares of ground around it"%[land.strips.size(),land.tiles.size()])
