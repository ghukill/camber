extends SceneTree

func _initialize():
	var game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	measure.call_deferred(game)

func measure(game):
	game.car.reset(170)
	game.car.test_driver = true
	game.car.test_gas = 1.
	await physics_frame
	await physics_frame
	game.car.linear_velocity = game.road.direction(170)*18.
	for stage in ["warmup","cabin","exterior","mirror","forest"]:
		if stage=="exterior": game.mode = 1
		if stage=="mirror": game.mode = 0
		if stage=="forest": game.headlights = false
		var start = Time.get_ticks_usec()
		for i in 48:
			var ahead = game.car.to_local(game.road.point(-game.car.position.z+11,1.85,.51))
			game.car.test_steer = clampf(4.9*ahead.x/ahead.length_squared()*(1+.014*game.car.speed*game.car.speed)/.53,-1,1)
			await process_frame
		print(root.size, " at ", roundi(-game.car.position.z), " m ", stage," ",roundi(48000000./(Time.get_ticks_usec()-start))," FPS, draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
