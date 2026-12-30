extends SceneTree

var game

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func review():
	root.size = Vector2i(1440,810)
	for kind in ["start","clean","heavy","turnout","bend","second","shack","drive","repair","gravel","guide","settings","high","traffic","crest","rail","fence","house","ditch","sign","stud","barrier"]:
		game.mode = 0
		game.get_node("Display").visible = kind!="clean"
		var tube = game.get_node("Display/Tube").material
		tube.set_shader_parameter("heavy_crt",kind=="heavy")
		tube.set_shader_parameter("strength",1.36 if kind=="heavy" else 1.)

		var e = InputEventKey.new()
		e.keycode = KEY_X
		e.pressed = kind in ["turnout","second"]
		Input.parse_input_event(e)
		game.mood.opened = kind=="settings"
		game.help = kind=="guide"
		game.high_beam = kind=="high"
		var s = 0
		match kind:
			"turnout": game.pull_over()
			"second": game.pull_over(1)
			"bend","high": s = 125
			"shack": s = 1226
			"drive": s = 1205
			"repair":
				s = 85
				game.mode = 4
			"gravel":
				s = 315
				game.mode = 1
			"traffic": s = 205
			"crest": s = 811
			"rail":
				s = 110
				game.mode = 2
			"fence": s = 692
			"house": s = 674
			"ditch","stud","barrier":
				s = 179
				game.mode = 4
			"sign": s = 55
		if not e.pressed: game.car.reset(s)
		game.traffic = s+25 if kind=="traffic" else s+230
		for i in 3:
			if i>0 and kind not in ["start","clean","heavy","turnout","bend","shack"]: break
			game.mood.look = (i+2)%3
			game.mood.cycle(game.coast)
			game.mood.message_until = 0
			for j in 7: await process_frame
			if kind in ["ditch","barrier","stud"]:
				var cam = game.free_camera
				cam.enter()
				cam.hints = false
				var side = -1 if kind=="ditch" else 1
				var t = 0 if kind=="stud" else 4.8*side
				cam.position = game.road.point(183,t*.72,.57)
				cam.look_at(game.road.point(186,t*1.12,.29))
				for frame in 4: await process_frame
			await RenderingServer.frame_post_draw
			var filename = "/private/tmp/camber-hour-%s%d.png"%[kind,i]
			if root.get_texture().get_image().save_png(filename)!=OK:
				quit(1)
				return
			if game.free_camera.active: game.free_camera.leave()
			print(filename)
	quit()
