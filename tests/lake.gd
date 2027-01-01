extends SceneTree

# Lake Crescent. Run the parts side by side:
#   bin/run --headless --fixed-fps 60 --script tests/lake.gd -- ground
#   and the same with west, east, and edges.

var game
var failed = 0

func check(ok,text):
	print("PASS " if ok else "FAIL ",text)
	if not ok: failed += 1

func _initialize():
	game = load("res://mile.tscn").instantiate()
	game.stretch = "lake_crescent"
	root.add_child(game)
	begin.call_deferred()

func begin():
	for i in 4: await physics_frame
	var parts = OS.get_cmdline_user_args()
	if parts.is_empty(): parts = ["ground","west","east","edges"]
	for part in parts: await call(part)
	quit(1 if failed else 0)

func ground():
	var road = game.road
	var land = road.terrain
	var off = 0.
	for s in range(20,int(road.length)-20,7):
		for t in [-7.,-1.8,0.,3.,7.5]:
			var side = road.right(s)
			var p = road.flat(s)+side*t
			var at = road.locate(Vector3(p.x,0.,p.y))
			off = maxf(off,maxf(absf(at.x-s),absf(at.y-t)))
	check(off<.05,"Every spot finds its own station and offset, within %.3f m"%off)
	var far = road.locate(road.center(3000.))
	var near = road.locate(road.center(600.))
	check(absf(far.x-3000.)<.1 and absf(near.x-600.)<.1,"Jumping between distant places still finds them")
	var turn = 0.
	for s in range(600,3600,50):
		var f = road.frame(s)
		turn = maxf(turn,absf((-f.z).dot(road.direction(s))-1.))
		turn = maxf(turn,absf(f.x.dot(Vector3(road.right(s).x,0.,road.right(s).y))-1.))
	check(turn<.01,"The road's frame faces along it with right on the right")
	var step = 0.
	var dry = INF
	var old = null
	for i in int((land.END_PAVING-land.START_PAVING)*4):
		var s = land.START_PAVING+i*.25
		var h = road.point(s,1.85).y
		if old!=null: step = maxf(step,absf(h-old))
		old = h
		dry = minf(dry,h-land.level)
	check(step<.045,"No step in the lane, %.3f m at most in a quarter metre"%step)
	check(dry>1.,"The road stays %.1f m above the lake"%dry)
	# Out of the strip and onto the tiles around the car.
	var gap = 0.
	for s in range(int(road.home)-20,int(road.home)+600,9):
		var last = null
		for k in 31:
			var h = road.point(s,6.5+k*.1).y
			if last!=null: gap = maxf(gap,absf(h-last))
			last = h
	check(gap<.35,"Strip and tiles meet, %.2f m at most in 10 cm"%gap)
	var p = road.point(900.,1.)
	var normal = land.sample(p).normal
	var ahead = road.point(900.5,1.)
	check(absf((ahead-p).normalized().dot(normal))<.01,"The normal is square to the road")
	check(land.sample(road.point(900.)).surface_name()=="Asphalt" and land.sample(road.point(900.,4.4)).surface_name()=="Gravel","Pavement, then gravel")

func west(): await drive(1.)
func east(): await drive(-1.)

func drive(way):
	var road = game.road
	var land = road.terrain
	var car = game.car
	var start = land.START_PAVING+20. if way>0. else land.END_PAVING-20.
	var finish = land.END_PAVING-60. if way>0. else land.START_PAVING+60.
	car.reset(start,1.85*way)
	if way<0.: car.pending_pose.basis = car.pending_pose.basis*Basis(Vector3.UP,PI)
	car.test_driver = true
	car.parked = false
	car.launch_hold = false
	await physics_frame
	await physics_frame
	var wide = 0.
	var air = 0
	var most = 0
	var fast = 0.
	var ticks = 0
	var rate = Engine.physics_ticks_per_second
	var s = start
	while (finish-s)*way>0. and ticks<rate*260:
		var at = road.locate(car.position)
		s = at.x
		var ahead = car.to_local(road.point(s+way*(7.+car.speed*.42),1.85*way,.51))
		car.test_steer = clampf(4.9*ahead.x/ahead.length_squared()*(1.+.014*car.speed*car.speed)/.53,-1.,1.)
		# A touch over the 35 mph limit.
		car.test_gas = clampf((17.-car.speed)*.5,0.,1.)
		car.test_brake = clampf((car.speed-18.5)*.3,0.,1.)
		if ticks>120:
			wide = maxf(wide,absf(at.y-1.85*way))
			for load_n in car.wheel_load: if load_n<=0.: air += 1
			fast = maxf(fast,car.speed)
		most = maxi(most,game.coast.pieces.size())
		ticks += 1
		await physics_frame
	var name = "West" if way>0. else "East"
	check((finish-s)*way<=0.,"%s: drove it all in %d s, up to %d mph"%[name,ticks/rate,fast*2.237])
	check(wide<1.1,"%s: kept to the lane, %.2f m off at most"%[name,wide])
	check(air<12,"%s: wheels stay on the road, %d ticks light"%[name,air])
	check(most<330,"%s: %d pieces loaded at most"%[name,most])
	check(game.coast.pieces.size()>100 and land.strips.size()<24,"%s: pieces behind are dropped, %d strips left"%[name,land.strips.size()])

func edges():
	var road = game.road
	var land = road.terrain
	var car = game.car
	car.test_driver = true
	# Into the rail on the lake side, at 45 mph and a bad angle.
	var s = 0.
	for k in range(int(land.START_PAVING)+100,int(land.END_PAVING)-200):
		if road.read(k,road.RAIL_RIGHT)>.5 and road.read(k+90,road.RAIL_RIGHT)>.5 and absf(road.read(k+40,road.BEND))<.002:
			s = float(k)
			break
	car.reset(s,1.85)
	await physics_frame
	await physics_frame
	car.parked = false
	car.linear_velocity = road.direction(s).rotated(Vector3.UP,-.3)*20.
	var wide = 0.
	for i in 240:
		await physics_frame
		wide = maxf(wide,road.offset(car.position))
	check(wide<land.RAIL-.3,"The rail holds the car at %.2f m, standing at %.2f"%[wide,land.RAIL])
	check(car.position.y>land.level+1.,"The car isn't in the lake")
	car.reset(land.END_PAVING-22.,1.85)
	await physics_frame
	await physics_frame
	car.parked = false
	car.linear_velocity = road.direction(land.END_PAVING-22.)*18.
	var reached = 0.
	for i in 420:
		await physics_frame
		reached = maxf(reached,road.station(car.position))
	check(reached>land.END_PAVING and reached<land.END_PAVING+5.,"The barricade stops the car, %.1f m past the line"%(reached-land.END_PAVING))
	car.recover()
	await physics_frame
	await physics_frame
	check(absf(absf(road.offset(car.position))-1.85)<.3,"Backspace puts the car back in a lane")
	car.restart()
	await physics_frame
	await physics_frame
	check(absf(road.station(car.position)-road.home)<2.,"Enter goes back to the start")
