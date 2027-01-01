extends SceneTree

# Frame times over four stretches of the long road, just under a minute. The
# car glides at 120 m/s, over three times as fast as it can take the bends, so
# the ground has to load faster than it ever will in play. Needs a window.
#   bin/run --script tests/trip.gd
# Add rain for the worst weather.
# A bay, the four-lane, a town, and the lake.
const LEGS = [[21000.,1],[56000.,1],[72500.,-1],[104600.,1]]
const LONG = 1400.

var game

func _initialize():
	game = load("res://mile.tscn").instantiate()
	game.stretch = "olympic"
	root.add_child(game)
	measure.call_deferred()

func measure():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(2560,1440)
	var land = game.road.terrain
	if "rain" in OS.get_cmdline_user_args(): game.weather.choose(2,true)
	game.mood.apply(game.coast)
	for leg in LEGS:
		var way = float(leg[1])
		game.travel("olympic",leg[1],[leg[0],leg[0]])
		game.car.freeze = true
		for i in 60: await process_frame
		game.coast.slowest = 0
		game.coast.hung = 0
		var s = leg[0]
		var times = PackedFloat32Array()
		var worst = []
		var most = 0
		var jumps = game.coast.jumps
		var last = Time.get_ticks_usec()
		while absf(s-leg[0])<LONG:
			var facing = game.road.frame(s)
			if way<0.: facing = facing*Basis(Vector3.UP,PI)
			game.car.transform = Transform3D(facing,game.road.point(s,1.85*way,.51))
			await process_frame
			var now = Time.get_ticks_usec()
			var took = (now-last)*.001
			last = now
			times.append(took)
			worst.append([snappedf(took,.1),roundi(s)])
			most = maxi(most,game.coast.pieces.size())
			s += way*minf(took*.001,.1)*120.
		times.sort()
		worst.sort_custom(func(a,b): return a[0]>b[0])
		var n = times.size()
		print("From %d  %d frames  middle %.1f ms  99%% under %.1f  99.9%% under %.1f  worst %s"%[leg[0],n,times[n/2],times[int(n*.99)],times[int(n*.999)],str(worst.slice(0,5))])
		print("   over 16.7 ms: %d  over 33 ms: %d  pieces hung %d, most at once %d, slowest hang %.1f ms, emergency loads %d"%[n-times.bsearch(16.7),n-times.bsearch(33.3),game.coast.hung,most,game.coast.slowest*.001,game.coast.jumps-jumps])
	print("Static memory %d MB, video memory %d MB, draws %d, primitives %d"%[Performance.get_monitor(Performance.MEMORY_STATIC)/1e6,Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
