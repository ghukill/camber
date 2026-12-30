extends SceneTree

var game
var failed = false

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func key(code,down=true):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code):
	key(code)
	key(code,false)

func check(ok, what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func frames():
	for i in 6: await process_frame

func review():
	if DisplayServer.get_name()!="headless": root.size = Vector2i(1440,810)
	var cam = game.free_camera
	game.car.reset(133)
	await frames()
	var traffic = game.traffic
	var spot = game.car.position
	tap(KEY_G)
	await frames()
	check(paused and cam.current and not game.dash.visible,"Enter photo mode")
	var position_before = cam.position
	key(KEY_W)
	key(KEY_E)
	await frames()
	key(KEY_W,false)
	key(KEY_E,false)
	check(cam.position.distance_to(position_before)>.01,"Move while paused")
	check(traffic==game.traffic and game.car.position==spot and game.car.gear==1,"Hold traffic, car and gear")
	tap(KEY_EQUAL)
	check(cam.fov==49,"Adjust field of view")
	var pose = cam.transform
	tap(KEY_TAB)
	await frames()
	check(game.mood.look==1 and cam.transform==pose and game.traffic==traffic,"Compare lighting without changing framing")
	tap(KEY_TAB)
	tap(KEY_TAB)
	cam.status = ""
	if DisplayServer.get_name()!="headless":
		tap(KEY_H)
		for view in [[133,-3.,1.18,139,-7.,1.21],[136,-5.1,.48,140,-6.,.68],[121,2.,1.3,157,1.,5.8],[346,-4.,1.,350,-7.5,.75]]:
			cam.position = game.road.point(view[0],view[1],view[2])
			cam.look_at(game.road.point(view[3],view[4],view[5]))
			await frames()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/private/tmp/camber-bank-%d.png"%view[0])
		tap(KEY_H)
		if "--test-photo" in OS.get_cmdline_user_args():
			tap(KEY_K)
			await frames()
			check(not cam.saving and FileAccess.file_exists(cam.last_file),"Save photograph")
	tap(KEY_ESCAPE)
	await frames()
	check(not paused and game.camera.current and game.dash.visible and game.traffic < traffic,"Resume driving")
	tap(KEY_4)
	await frames()
	tap(KEY_G)
	await frames()
	tap(KEY_G)
	await frames()
	check(game.mode==3 and not paused and game.body.visible,"Restore wheel view")
	quit(1 if failed else 0)
