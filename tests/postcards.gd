extends SceneTree

# The postcard menu, by key and by pointer.
var game
var failed = false

func _initialize():
	game = preload("res://mile.tscn").instantiate()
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

func review():
	await frames(20)
	var rack = game.postcards
	var car = game.car
	check(not rack.visible and not paused,"Scripts drive right away")
	# The cards load in the background, and frames fly by with no window.
	var since = Time.get_ticks_msec()
	while rack.loading>=0 and Time.get_ticks_msec()-since<10000: await frames(1)
	for i in game.garage.size():
		var spec = game.garage[i]
		if spec.postcard.is_empty(): continue
		check(rack.pictures[i] and rack.pictures[i].get_size()==Vector2(rack.CARD),"%s has its card.   %s.   %s" % [spec.name,spec.title,rack.facts(spec)])
	car.test_driver = true
	car.test_gas = .7
	for i in 120: await physics_frame
	var speed = car.speed
	var trip = car.trip_metres
	tap(KEY_8)
	var spot = car.position
	var light = game.mood.look
	await frames(60)
	check(rack.visible and paused and speed>2. and car.position==spot,"8 brings out the cards and the world waits")
	check(rack.selected==0 and rack.rise==1.,"Yours is on top")
	for code in [KEY_TAB,KEY_R,KEY_K,KEY_M,KEY_G]: tap(code)
	check(game.mood.look==light and car.gear>0 and car.unit.running and not game.map.visible and not game.free_camera.active,"Other keys do nothing")
	tap(KEY_A)
	check(rack.selected==0,"No card to the left of the first")
	tap(KEY_D)
	check(rack.selected==1 and game.chosen==0,"D looks at the next one without taking it")
	tap(KEY_ESCAPE)
	await frames(2)
	check(not rack.visible and not paused and game.chosen==0 and car.speed>2.,"Esc puts them away and you roll on")
	tap(KEY_8)
	tap(KEY_W)
	await frames(2)
	check(game.chosen==0 and not paused and car.trip_metres>=trip and car.speed>2.,"W on your own card changes nothing")
	trip = car.trip_metres
	car.test_gas = 0.
	tap(KEY_8)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	await frames(10)
	check(game.chosen==1 and car.spec.name=="Eagle" and car.parked,"Enter takes the Eagle")
	check(absf(car.trip_metres-trip)<1. and trip>1.,"And doesn’t restart the trip")
	tap(KEY_8)
	await frames(60)
	# The Corolla’s card peeks out on the left.
	click(rack.lay(0)*Vector2(-500,0))
	check(rack.selected==0 and rack.visible,"Click a card to look at it")
	await frames(60)
	click(Vector2(20,20))
	check(rack.visible and rack.selected==0,"A click on nothing does nothing")
	click(rack.MIDDLE)
	await frames(5)
	check(game.chosen==0 and not rack.visible and not paused,"Click it again to drive it")
	tap(KEY_G)
	tap(KEY_8)
	check(game.free_camera.active and not rack.visible,"Not from the photo camera")
	tap(KEY_G)
	quit(1 if failed else 0)
