extends SceneTree

# The whole way in: the cards, the map, and both worlds. Run it headless with
# --fixed-fps 60. Run it in a window to save pictures of each screen.
var game
var failed = false
var rendered = DisplayServer.get_name()!="headless"

func _initialize():
	game = load("res://mile.tscn").instantiate()
	game.ask_first = true
	root.add_child(game)
	review.call_deferred()

func tap(code):
	for down in [true,false]:
		var e = InputEventKey.new()
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func click(at):
	for down in [true,false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform()*at
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func frames(count=5):
	for i in count: await process_frame

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func picture(name):
	if not rendered: return
	await frames(50)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/private/tmp/camber-drives-%s.png"%name)

# Let the sign come up and the world load.
func arrive():
	for i in 12: await process_frame
	for i in 4: await physics_frame

func facing(): return (-game.car.basis.z).dot(game.road.direction(game.road.station(game.car.position)))

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames(30)
	var drives = game.drives
	var car = game.car
	check(game.postcards.visible and paused and not game.arrived and not game.coast,"The cards come out before any world is built")
	await picture("cards")
	tap(KEY_D)
	tap(KEY_W)
	await frames(2)
	check(drives.visible and not game.postcards.visible and game.chosen==1 and not game.arrived,"Pick a car and the map comes out")
	tap(KEY_ESCAPE)
	await frames(2)
	check(game.postcards.visible and not drives.visible and game.postcards.selected==1,"Esc goes back to the cards")
	tap(KEY_W)
	await frames(60)
	for i in 400:
		if drives.sheet: break
		await create_timer(.02).timeout
	check(drives.sheet and drives.pictures.size()==1+3*drives.PLACES.size(),"The map and a picture of every drive")
	check(drives.selected==0 and drives.way==1 and drives.sky==0,"It opens on the sandbox, northbound, Blue Hour")
	await picture("sandbox")
	tap(KEY_D)
	tap(KEY_TAB)
	tap(KEY_TAB)
	tap(KEY_S)
	await frames(2)
	check(drives.selected==1 and drives.sky==2 and drives.way==-1,"D, Tab and S pick the lake, First Light, eastbound")
	tap(KEY_E)
	tap(KEY_E)
	tap(KEY_E)
	tap(KEY_E)
	tap(KEY_Q)
	await frames(2)
	check(drives.weather==3,"Q and E pick the weather")
	for code in [KEY_K,KEY_M,KEY_G,KEY_8,KEY_O,KEY_APOSTROPHE]: tap(code)
	check(not game.postcards.visible and not game.free_camera.active and drives.visible,"Other keys do nothing")
	await picture("lake")
	tap(KEY_W)
	await frames(2)
	await arrive()
	check(game.weather.kind==3 and game.weather.murk==1.,"Foggy, as asked")
	check(game.arrived and not drives.visible and not paused and game.stretch=="olympic" and car.spec.name=="Eagle","W drives the lake in the Eagle")
	check(facing()<-.99 and absf(game.road.offset(car.position)+1.85)<.1 and car.position.y>game.road.center(game.road.station(car.position)).y,"Parked in the eastbound lane, facing east")
	check(game.mood.look==2 and game.map.get_script().resource_path.ends_with("chart.gd"),"First Light, with the lake's own map")
	check(game.traffic_way==1 and game.traffic<game.road.station(car.position),"The other car is coming the other way")
	await picture("east")
	# Meet the oncoming car.
	car.test_driver = true
	var start = game.road.station(car.position)
	var side = game.road.offset(game.other.position)
	check(side>1.5,"and keeps to its own side, %.1f m"%side)
	tap(KEY_HOME)
	game.weather.choose(0,true)
	game.mood.apply(game.coast)
	for i in 4: await physics_frame
	check(facing()<-.99 and absf(game.road.station(car.position)-start)<1.,"Home starts the same drive again")
	# Cruise and the lane, by key, heading back up the numbers.
	car.parked = false
	car.launch_hold = false
	car.linear_velocity = -car.basis.z*13.
	for i in 4: car.unit.omega[i] = 13./car.spec.tire_radius
	car.gear = 3
	for i in 3: await physics_frame
	tap(KEY_O)
	tap(KEY_U)
	for i in 240: await physics_frame
	check(car.cruise.on and car.cruise.lane and absf(game.road.offset(car.position)+1.72)<.3,"Cruise and lane keeping work heading east, %.2f m off"%absf(game.road.offset(car.position)+1.72))
	await picture("cruise")
	var moving = car.speed
	tap(KEY_0)
	await frames(3)
	check(drives.visible and paused and drives.selected==1 and drives.way==-1 and drives.sky==2,"0 brings the map out where you are")
	tap(KEY_ESCAPE)
	await frames(2)
	check(not drives.visible and not paused and car.speed>moving*.9 and car.cruise.on,"Esc and you roll on")
	# Off to the sandbox by pointer.
	tap(KEY_0)
	await frames(60)
	click(drives.CORNER.get_center())
	check(drives.selected==0 and drives.way==1,"Click the corner for the sandbox")
	# Port Townsend is the end of the line, with one way to go.
	click(drives.spots[5])
	check(drives.selected==5 and drives.way==1,"Click a dot for Port Townsend")
	await picture("townsend")
	tap(KEY_S)
	check(drives.way==1,"There is only one way out of it")
	for i in 3: tap(KEY_A)
	check(drives.selected==2,"Back along the road to Port Angeles")
	await picture("angeles")
	click(drives.CORNER.get_center())
	click(drives.air_box(1).get_center())
	check(drives.weather==1,"Click the weather")
	click(drives.sky_box(1).get_center())
	check(drives.sky==1,"Click a sky")
	click(Vector2(1060,654))
	check(drives.way==-1,"Click the heading to turn around")
	click(Vector2(1100,300))
	await arrive()
	check(game.stretch=="" and game.arrived and car.spec.name=="Eagle" and not car.cruise.on and car.parked,"Click the picture and go")
	check(facing()<-.99 and absf(car.position.y-game.road.point(456.,-1.85,.51).y)<.2,"Southbound at the north end")
	check(game.weather.kind==1 and game.weather.rain>.2 and car.unit.wetness>.4,"in a drizzle")
	check(game.mood.look==1 and game.coast.ferry and game.map.get_script().resource_path.ends_with("map.gd"),"Last Ferry, the ferry, and the sandbox's map")
	check(game.coast.lamps.size()==2 and game.backup.get_parent()==car,"Headlights and backup light came along")
	await picture("south")
	# Far down the long road, the map opens on the nearest place.
	game.travel("olympic",1,[45000.,-1.])
	await arrive()
	tap(KEY_0)
	await frames(2)
	check(drives.selected==3,"0 finds the nearest place, %s"%drives.PLACES[drives.selected].title)
	tap(KEY_ESCAPE)
	await frames(2)
	game.travel("",1)
	await arrive()
	# Back and forth without piling up.
	var sizes = []
	for lap in 2:
		for where in ["olympic",""]:
			game.travel(where,1)
			for i in 30: await process_frame
			sizes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			sizes.append(OS.get_static_memory_usage()/1e6)
			if rendered: sizes.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1e6)
	var half = sizes.size()/2
	var steady = true
	for i in half: steady = steady and sizes[half+i]<sizes[i]*1.06+8.
	check(steady,"Only one world at a time. Nodes and MB for lake, sandbox, lake, sandbox: "+str(sizes.map(func(n): return roundi(n))))
	check(game.car.way==1 and facing()>.99,"and northbound again")
	quit(1 if failed else 0)
