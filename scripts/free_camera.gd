extends Camera3D

# This camera keeps processing while the car, traffic and cabin are paused.
var game
var active = false
var moving = false
var hints = true
var saving = false
var previous_mouse_mode
var overlay = CanvasLayer.new()
var guide = Label.new()
var status = ""
var expires = 0
var last_file = ""

func setup(scene):
	game = scene
	process_mode = Node.PROCESS_MODE_ALWAYS
	near = .04
	far = scene.camera.far
	overlay.layer = 8
	add_child(overlay)
	overlay.add_child(guide)
	guide.position = Vector2(42,810)
	guide.add_theme_font_size_override("font_size",18)
	guide.add_theme_color_override("font_color",Color("ffe0ae"))
	var background = StyleBoxFlat.new()
	background.bg_color = Color("0b0b13de")
	background.set_corner_radius_all(9)
	background.content_margin_left = 18
	background.content_margin_right = 18
	background.content_margin_top = 10
	background.content_margin_bottom = 10
	guide.add_theme_stylebox_override("normal",background)
	overlay.hide()

func enter():
	if get_tree().paused: return
	active = true
	game.render_scale()
	game.look.release()
	hints = true
	status = ""
	game.dash.hide()
	game.body.show()
	game.mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
	global_transform = game.camera.global_transform
	fov = game.camera.fov
	# A cabin start would place the lens inside the exterior model.
	if game.mode == 0:
		global_position = game.car.to_global(Vector3(-2.6,1.55,5.1))
		look_at(game.car.position - game.car.basis.z*1.6)
		fov = 52
	rotation = Vector3(rotation.x,rotation.y,0)
	make_current()
	get_tree().paused = true

func leave():
	stop_looking()
	active = false
	game.render_scale()
	overlay.hide()
	game.camera.make_current()
	game.body.visible = game.mode != 0
	game.dash.show()
	get_tree().paused = false

func stop_looking():
	if moving:
		Input.mouse_mode = previous_mouse_mode
		moving = false

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		stop_looking()

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G:
			if active: leave()
			else: enter()
			return
		if not active: return
		match event.keycode:
			KEY_ESCAPE: leave()
			KEY_TAB:
				game.mood.cycle(game.coast)
				status = game.mood.LOOKS[game.mood.look]
				expires = Time.get_ticks_msec()+1400
			KEY_H: hints = not hints
			KEY_K: photograph()
			KEY_MINUS: fov = minf(100,fov+3.)
			KEY_EQUAL: fov = maxf(15,fov-3.)
	if not active: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed and not moving:
				previous_mouse_mode = Input.mouse_mode
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				moving = true
			elif not event.pressed: stop_looking()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			fov = clampf(fov+(-3 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 3),15,100)
	if event is InputEventMouseMotion and moving:
		var delta = event.relative*.0025*(fov/60.)
		rotation = Vector3(clampf(rotation.x-delta.y,-1.55,1.55),rotation.y-delta.x,0.)

func axis(positive,negative):
	return float(Input.is_key_pressed(positive))-float(Input.is_key_pressed(negative))

func _process(dt):
	if not active: return
	var direction = basis.x*axis(KEY_D,KEY_A) + basis.z*axis(KEY_S,KEY_W) + Vector3.UP*axis(KEY_E,KEY_Q)
	var speed = 24. if Input.is_key_pressed(KEY_SHIFT) else 5.
	if Input.is_key_pressed(KEY_ALT): speed = .8
	position += direction.limit_length(1.) * speed * dt
	if Time.get_ticks_msec()>expires: status = ""
	overlay.visible = not saving and (hints or not status.is_empty())
	guide.text = status if status else "FREE CAMERA   ·   %d°    /    WASD move     Q E down/up     Right drag look     Scroll zoom     Tab light     K save     H hide     G return"%roundi(fov)

func photograph():
	if saving: return
	saving = true
	overlay.hide()
	await RenderingServer.frame_post_draw
	if active:
		var folder = ProjectSettings.globalize_path("user://photos")
		var result = DirAccess.make_dir_recursive_absolute(folder)
		var file = folder.path_join("Camber-%s-%d.png"%[Time.get_datetime_string_from_system().replace(":","-"),Time.get_ticks_msec()])
		if result == OK: result = get_viewport().get_texture().get_image().save_png(file)
		if result == OK:
			last_file = file
			status = "Saved   "+file
		else:
			status = "Capture failed   "+error_string(result)
		print(status)
		expires = Time.get_ticks_msec()+4500
	saving = false
