extends SceneTree

var game
var failed = false
var rendered = DisplayServer.get_name()!="headless"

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

# The next car, by way of the postcards.
func trade():
	for code in [KEY_8,KEY_8,KEY_ENTER]: tap(code)

func park(s,side):
	game.car.reset(s,side)
	game.last_turnout = -300.
	game.passing = false
	game.traffic = s+190.

func frames(count=5):
	for i in count: await process_frame

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func view(label,yaw,pitch,distance):
	var look = game.look
	look.active = true
	look.desired_yaw = yaw
	look.desired_pitch = pitch
	look.desired_distance = distance
	await frames(36)
	if rendered:
		await RenderingServer.frame_post_draw
		var path = "/private/tmp/camber-garage-"+label+".png"
		check(root.get_texture().get_image().save_png(path)==OK,path)

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames()
	var corolla = game.bodies[0]
	var eagle = game.bodies[1]
	var camry = game.bodies[2]
	var asked = OS.get_cmdline_user_args()
	var wanted = "Corolla"
	for spec in game.garage: if "--"+spec.name.to_lower().replace(" ","-") in asked: wanted = spec.name
	check(game.car.spec.name==wanted,"Launch car")
	while game.chosen!=0: trade()
	await frames()
	check(not corolla.visible and not eagle.visible,"Cabin hides both exteriors")
	check(game.dashes[0].visible and not game.dashes[1].visible,"Corolla dash")
	park(148.,4.69)
	tap(KEY_2)
	game.mood.message_until = 0
	await frames()
	check(corolla.visible and not eagle.visible and corolla.tails.size()==2 and corolla.fronts.size()==2,"Only the Corolla is out")
	for n in 2:
		var title = game.car.spec.name.to_lower()
		await view(title+"-quarter",-1.03,.16,4.73)
		await view(title+"-side",-PI/2,.033,4.68)
		await view(title+"-hatch",-.13,.118,3.83)
		game.mood.cycle(game.coast)
		game.mood.message_until = 0
		await view(title+"-night",-.69,.12,4.9)
		for i in 2: game.mood.cycle(game.coast)
		game.mood.message_until = 0
		if n: break
		var spot = game.car.position
		var facing = -game.car.basis.z
		trade()
		await frames(20)
		var car = game.car
		check(game.chosen==1 and eagle.visible and not corolla.visible,"8 brings out the Eagle")
		check(Vector2(car.position.x-spot.x,car.position.z-spot.z).length()<.2 and facing.dot(-car.basis.z)>.995,"Same spot, same way round")
		check(car.mass==1556. and car.parked and car.unit.four,"With its own numbers, parked, in 4WD")
		check(game.sound.voice.get_script().resource_path==car.spec.voice,"And its own voice")
		check(eagle.tails.size()==2 and eagle.fronts.size()==4,"Four headlights")
	var car = game.car
	# The switch wants a standstill.
	tap(KEY_Y)
	check(not car.unit.four and car.unit.driven==[2,3],"Y selects 2WD")
	car.test_driver = true
	car.test_gas = .6
	await frames(90)
	tap(KEY_Y)
	check(car.speed>1. and not car.unit.four,"Not on the move")
	car.test_gas = 0.
	car.test_brake = 1.
	tap(KEY_L)
	await frames(4)
	check(eagle.tails[0].material_override.emission_energy_multiplier==5. and not eagle.fronts[0].material_override.emission_enabled,"Brake and headlight states follow the car")
	# process_frame fires before the camera and wheel animation. Sample
	# after that pass and before the next pair of 120 Hz physics ticks.
	await physics_frame
	check(is_equal_approx(eagle.wheels[0].position.y,-car.travel[0]),"Suspension travel reaches the wheels")
	for i in 240:
		await physics_frame
		if absf(car.speed)<.1: break
	tap(KEY_Y)
	check(car.unit.four,"Back to 4WD once stopped")
	tap(KEY_ENTER)
	await frames()
	check(game.chosen==1 and game.body==eagle,"Restart keeps the car")
	for n in game.garage.size():
		# Once around the garage.
		var lenses = game.body.backups
		var dark = lenses.size()>=2 and not game.backup.visible and lenses.all(func(lens): return not lens.material_override.emission_enabled)
		tap(KEY_R)
		await frames()
		var lit = game.backup.visible and lenses.all(func(lens): return lens.material_override.emission_enabled)
		tap(KEY_R)
		await frames()
		check(dark and lit and not game.backup.visible,"%s lights its white lamps only in reverse" % game.car.spec.name)
		trade()
		await frames()
	tap(KEY_1)
	await frames()
	check(game.dashes[1].visible and not game.dashes[0].visible,"Eagle dash")
	tap(KEY_G)
	await frames()
	check(game.free_camera.active and eagle.visible and not corolla.visible,"Photo camera uses the current body")
	tap(KEY_G)
	await frames()
	check(not eagle.visible and not corolla.visible,"Cabin restored")
	trade()
	await frames()
	check(game.chosen==2 and game.dashes[2].visible and not game.dashes[1].visible,"Then the Camry")
	check(game.car.mass==1410. and game.car.unit.driven==[0,1,2,3] and not game.car.unit.joined,"All-wheel drive, center open")
	check(camry.tails.size()==2 and camry.fronts.size()==2 and camry.backups.size()==2,"With all its lamps")
	tap(KEY_Y)
	for i in 4: await physics_frame
	check(game.car.unit.joined,"Y locks the center differential")
	trade()
	await frames()
	var box = game.car.unit.box
	check(game.chosen==3 and game.dashes[3].visible and box and box.lever(game.car)=="P","Then the Beretta, in park")
	game.car.test_gas = .4
	game.car.test_brake = 0.
	await frames(60)
	check(box.lever(game.car)=="D" and game.car.speed>1.,"Gas takes it out of park and into D")
	game.car.test_gas = 0.
	tap(KEY_E)
	check(box.lever(game.car)=="2","E holds second")
	tap(KEY_T)
	check(box.lever(game.car)=="D","And T goes back to D")
	tap(KEY_2)
	await frames()
	var beretta = game.bodies[3]
	check(beretta.visible and beretta.tails.size()==8 and beretta.fronts.size()==2 and beretta.backups.size()==2,"With all its lamps")
	var asleep = beretta.tails[0].material_override.emission_energy_multiplier
	game.car.test_brake = 1.
	await frames(4)
	check(asleep<.1 and beretta.tails[0].material_override.emission_energy_multiplier>2.,"Its smoked lamps light up for the brake")
	game.car.test_brake = 0.
	tap(KEY_1)
	while game.chosen!=game.garage.size()-1:
		trade()
		await frames()
		var spec = game.car.spec
		check(game.dash==game.dashes[game.chosen] and game.dash.visible and game.sound.voice.get_script().resource_path==spec.voice,"Then the %s, with its own dash and voice" % spec.title)
		check(game.body.tails.size()>=2 and game.body.fronts.size()>=2 and absf(game.car.mass-spec.mass)<.1 and game.car.parked,"With all its lamps")
	trade()
	await frames()
	check(game.car.spec.ratios.size()==6 and not game.car.unit.asked,"The Corolla is a five-speed, and the button stays behind")
	check(game.car.mass==1030. and game.car.unit.driven==[0,1] and not game.car.unit.four,"The Corolla comes back as it was")
	tap(KEY_Y)
	check(not game.car.unit.four,"It has no switch")
	# Trading cars upside down puts the next one back on its wheels.
	game.car.place(Transform3D(game.car.basis,game.car.position))
	await frames()
	game.car.pending_pose = null
	game.car.transform = Transform3D(game.car.basis.rotated(game.car.basis.z,PI),game.car.position+Vector3.UP)
	trade()
	await frames(20)
	check(game.car.basis.y.y>.9,"Never hands you a car on its roof")
	quit(1 if failed else 0)
