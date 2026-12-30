extends SceneTree

var game

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func review():
	for s in [0,128,203,273,348,545,665,680,695,750,1090,1353]:
		game.car.reset(s,8.3 if s in [348,1090] else 1.85)
		game.traffic = s+330
		game.mood.opened = s==750
		var key = InputEventKey.new()
		key.keycode = KEY_X
		key.pressed = s in [348,1090]
		Input.parse_input_event(key)
		for i in 10: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/private/tmp/blue-%d.png"%s)
		print("Captured ",s)
	quit()
