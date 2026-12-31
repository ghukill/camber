extends SceneTree

var game
func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	check.call_deferred()

func check():
	for i in [0,10,11,1,2,3,4,5,6,7,8,9]:
		if i in [10,11,1]:
			var key = InputEventKey.new()
			key.keycode = KEY_V
			key.pressed = true
			game._input(key)
		if i<7: game.mode = i
		if i==7:
			game.mode = 0
			game.car.reset(148.,4.69)
		if i==8:
			var e = InputEventKey.new()
			e.keycode = KEY_X
			e.pressed = true
			Input.parse_input_event(e)
		if i==9:
			game.help = true
		for j in 6: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/private/tmp/camber%d.png"%i)
		print(i," view at ",game.car.position," speed ",game.car.speed)
	quit()
