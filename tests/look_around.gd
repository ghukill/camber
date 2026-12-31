extends SceneTree

# Use --fixed-fps 60. Omit --headless to save the review frames on macOS.
var game
var failed = false
var rendered = DisplayServer.get_name()!="headless"

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func send(event):
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func key(code,down):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	send(event)

func tap(code):
	key(code,true)
	key(code,false)

func button(code,down=true):
	var event = InputEventMouseButton.new()
	event.button_index = code
	event.pressed = down
	send(event)

func drag(x,y,release=true):
	button(MOUSE_BUTTON_RIGHT)
	var event = InputEventMouseMotion.new()
	event.relative = root.get_final_transform().basis_xform(Vector2(x,y))
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT
	send(event)
	if release: button(MOUSE_BUTTON_RIGHT,false)

func park(s,side):
	game.car.reset(s,side)
	game.last_turnout = -300.
	game.passing = false
	game.traffic = s+190.

func frames(count=32):
	for i in count: await process_frame

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func capture(label):
	if not rendered: return
	await RenderingServer.frame_post_draw
	var path = "/private/tmp/camber-look-"+label+".png"
	check(root.get_texture().get_image().save_png(path)==OK,path)

func levels(effect):
	effect.clear_buffer()
	await frames(15)
	var samples = effect.get_buffer(effect.get_frames_available())
	var energy = Vector2.ZERO
	for frame in samples: energy += frame*frame
	print("Motor stereo energy ",energy," over ",samples.size()," samples")
	return energy

func stereo():
	# Route just the motor through a temporary bus. The capture contains
	# the game mix from that bus only and never reads a microphone.
	var bus = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus,"Motor check")
	var capture_bus = AudioEffectCapture.new()
	AudioServer.add_bus_effect(bus,capture_bus)
	var motor = game.sound.live.nose
	motor.bus = "Motor check"
	tap(KEY_2)
	await frames(3)
	drag(314,0)
	await frames()
	var left = await levels(capture_bus)
	drag(-628,0)
	await frames()
	var right = await levels(capture_bus)
	check(left.x>left.y and right.y>right.x,"Stereo motor changes sides across the car")
	motor.bus = "Master"
	AudioServer.remove_bus(bus)

func review():
	root.size = Vector2i(1440,810) if rendered else Vector2i(1600,900)
	var car = game.car
	var camera = game.camera
	var look = game.look
	var tracks = game.sound.tracks
	await frames()
	drag(180,0,false)
	await frames(2)
	check(game.glance==1 and not game.body.visible,"Drag toward the passenger window")
	button(MOUSE_BUTTON_RIGHT,false)
	await frames(2)
	check(not game.glance and not look.dragging and game.sound.live.tail.volume_linear<.001,"Return to quiet cabin")
	park(148.,5.6)
	tap(KEY_2)
	await frames()
	var home = car.to_local(camera.position)
	var traffic = game.traffic
	var spot = car.position
	key(KEY_W,true)
	drag(310,-55)
	await frames(6)
	check(look.active and look.blend>0 and look.blend<1,"Ease away from the chase mount")
	await frames()
	key(KEY_W,false)
	check(not paused and spot.distance_to(car.position)>.15 and game.traffic<traffic and car.speed>0,"Keep driving and passing traffic live")
	check(absf(car.steer)<.001 and not look.dragging and look.active,"Release the mouse without steering or recentering")
	var far = camera.position.distance_to(car.position)
	for i in 4: button(MOUSE_BUTTON_WHEEL_UP)
	await frames()
	check(camera.position.distance_to(car.position)<far*.65,"Dolly closer")
	check(tracks.stones.volume_linear>.01 and tracks.road.volume_linear>.01,"Rolling tires and gravel audible outside")
	await capture("side")
	var angle = look.yaw
	var distance = look.distance
	drag(0,0,false)
	tap(KEY_G)
	await frames(2)
	var held = car.position
	drag(-180,100)
	button(MOUSE_BUTTON_WHEEL_UP)
	await frames(5)
	check(paused and game.free_camera.active and not look.dragging and held==car.position,"Photo mode releases driving drag and freezes the car")
	tap(KEY_ESCAPE)
	await frames(3)
	check(not paused and camera.current and absf(look.yaw-angle)<.001 and absf(look.distance-distance)<.01,"Photo controls leave the driving orbit intact")
	tap(KEY_ESCAPE)
	await frames()
	check(not look.active and look.blend==0 and car.to_local(camera.position).distance_to(home)<.1,"Smooth reset to live chase")
	tap(KEY_4)
	await frames(3)
	drag(115,-30)
	for i in 4: button(MOUSE_BUTTON_WHEEL_UP)
	await frames()
	var hub = game.body.wheels[0].global_position
	check(camera.is_position_in_frustum(hub) and camera.position.distance_to(hub)<1.1,"Zoom to front wheel")
	check(camera.is_position_in_frustum(hub+Vector3.UP*.3) and camera.is_position_in_frustum(hub-Vector3.UP*.3),"Frame the tread and contact patch")
	check(camera.position.y-game.road.height(camera.position)>.12,"Lens above the gravel")
	await capture("wheel")
	tap(KEY_2)
	park(148.,5.6)
	await frames()
	check(not look.active and not look.dragging,"Changing mounts clears orbit")
	drag(-32,-78)
	for i in 8: button(MOUSE_BUTTON_WHEEL_UP)
	await frames(44)
	var tail = game.sound.live.tail.volume_linear
	var engine = game.sound.live.nose.volume_linear
	check(tail>engine and game.sound.live.tail.global_position.distance_to(camera.position)<1.6,"Exhaust close at the tail")
	await capture("tail")
	drag(572,0)
	await frames(44)
	check(game.sound.live.nose.volume_linear>engine*1.4 and game.sound.live.tail.volume_linear<tail*.6,"Engine forward, exhaust recedes")
	check(tracks["pass"].global_position==game.passer.position and game.road.offset(tracks.grove.global_position)<-8,"Traffic and trees stay in the world")
	await capture("nose")
	button(MOUSE_BUTTON_MIDDLE)
	await frames()
	check(not look.active and look.blend==0,"Middle click resets")
	for mount in [KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7]:
		tap(mount)
		await frames(2)
		drag(560,200)
		await frames()
		check(look.active and camera.is_position_in_frustum(look.pivot(game)),"Orbit from exterior mount "+OS.get_keycode_string(mount))
	drag(-150,0,false)
	tap(KEY_ENTER)
	await frames(3)
	check(not look.active and not look.dragging and absf(car.position.z+56.)<.1,"Restart clears drag and orbit")
	tap(KEY_1)
	await frames()
	check(game.mirror.render_target_update_mode==SubViewport.UPDATE_ALWAYS and tracks.fan.volume_linear>.1 and tracks.grove.volume_linear<.005,"Restore mirror and cabin mix")
	tap(KEY_H)
	await frames(2)
	await capture("guide")
	tap(KEY_H)
	if rendered and "--check-stereo" in OS.get_cmdline_user_args():
		await stereo()
	quit(1 if failed else 0)
