extends "res://tests/fork.gd"

func review():
	if rendered: root.size = Vector2i(1440,810)
	await frames()
	fork = road.terrain.fork
	var trail = road.terrain.hollow
	var land = road.terrain
	game.mode = 1
	game.visit(fork,trail.junction-16.)
	await frames()
	if rendered: await capture("dirt-turn",-.59,.39,7.)
	print("Hollow ",trail.length," m")
	var seen = {}
	var grade = 0.
	var last = fork.point(trail.junction)
	for i in int(trail.length):
		var p = trail.point(i)
		var soil = land.sample(p)
		p.y = soil.height
		grade = maxf(grade,absf(p.y-last.y))
		last = p
		seen[soil.surface_name()] = true
	print(seen," grade ",grade)
	check(seen.has("Grass") and seen.has("Dirt") and seen.has("Needles") and seen.has("Gravel"),"Continuous soft surfaces")
	check(grade<.23,"Graded entrance")
	var marks = {}
	var press = 0.
	var ok = await follow(fork.point(trail.junction-5.),3.,2.5)
	ok = ok and await follow(trail.point(2.),2.7,2.3)
	for d in range(5,140,2):
		if not ok: break
		ok = await follow(trail.point(d),3.2,3.6)
		for contact in car.contacts:
			marks[contact.surface_name()] = true
			press = maxf(press,contact.pressed)
		if rendered and d in [53,101,137]:
			car.test_gas = 0.
			car.test_brake = 1.
			await capture("hollow"+str(d),-.8 if d==101 else .41,.24,5.9)
			car.test_brake = 0.
	print("Tires ",marks," pressed ",press)
	check(ok and marks.has("Mud") and marks.has("Needles") and marks.has("Grass") and marks.has("Dirt"),"Turn off gravel and reach the firs through the wet rut")
	check(press>.3 and not land.tracks.pages.is_empty(),"Tires compress their path")
	car.test_gas = 0.
	car.test_brake = 1.
	await frames()
	car.shift(-1)
	car.test_steer = 0.
	car.test_creep = true
	car.test_gas = 1.
	car.test_brake = 0.
	await frames(72)
	print("Reverse speed ",car.speed)
	check(car.speed<-.35 and car.speed> -2.6,"Feather reverse on needles")
	car.test_gas = 0.
	car.test_creep = false
	car.recover()
	await frames()
	check(car.parked and land.sample(car.position).needles>.5,"Recover in the hollow")
	car.test_steer = 1.
	await frames()
	check(car.wheel_steer(1)>car.wheel_steer(0) and car.wheel_steer(0)>0.,"Inner tire follows tighter circle")
	check(game.body.tires[0].get_shader_parameter("compression")>.003,"Loaded tire flexes")
	if rendered:
		game.body.hide()
		game.body = game.sedan
		await capture("tire",-1.24,.01,2.39)
		await capture("idle",-.5,.13,4.7)
	await weight_transfer()
	quit(1 if failed else 0)

# Positive travel means the strut extended. Compare pairs on the same
# chassis to separate pitch and roll from the road rising under all four.
func weight_transfer():
	car.test_steer = 0.
	car.reset(145.)
	await frames()
	var squat = 0.
	var dive = 0.
	var roll = 0.
	for tick in 350:
		car.test_gas = 1. if tick<196 else 0.
		car.test_steer = .66 if tick>=142 and tick<207 else 0.
		car.test_brake = 1. if tick>=207 else 0.
		await physics_frame
		var t = car.travel
		var pitch = .5*(t[0]+t[1]-t[2]-t[3])
		if tick<142: squat = maxf(squat,pitch)
		if tick>207: dive = maxf(dive,-pitch)
		if tick>=142 and tick<238: roll = maxf(roll,.5*(t[1]+t[3]-t[0]-t[2]))
	print("Travel differences in metres ",[squat,roll,dive])
	check(squat>.004 and roll>.004 and dive>.004,"Rear compression on launch, outside compression on turn and front compression on braking")
