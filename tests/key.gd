extends SceneTree

# Turn the key every way a person might, in three cars, then listen to what
# the live engine makes of it.
const Live = preload("res://scripts/engine.gd")
var game
var failed = false

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func key(code,down=true):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	root.push_input(event)

func seconds(n):
	for i in int(n*120.): await physics_frame

func crank(limit):
	key(KEY_K)
	var took = 0.
	while not game.car.unit.running and took<limit:
		await physics_frame
		took += 1./120.
	key(KEY_K,false)
	return took

func on_the_key(title):
	var car = game.car
	var idle = car.spec.idle_target
	car.test_driver = true
	await seconds(1.)
	game.mode = 0
	key(KEY_K)
	key(KEY_K,false)
	check(not car.unit.running,title+" switches off with a tap")
	await seconds(.15)
	check(car.rpm>.3*idle,"The flywheel carries on, %d rpm" % car.rpm)
	await seconds(1.6)
	check(absf(car.rpm)<2. and absf(car.speed)<.01,"Then it stops, %.3f rpm" % car.rpm)
	await seconds(1.5)
	check(game.dash.wake==0. and game.sound.power==0. and game.sound.tracks.fan.volume_linear<.002,"Gauges and blower go with it")
	car.test_gas = 1.
	await seconds(.5)
	check(car.parked and absf(car.rpm)<2. and absf(car.speed)<.01,"Gas alone does nothing")
	car.test_gas = 0.
	key(KEY_K)
	await seconds(.2)
	check(car.unit.cranking and car.rpm>.5*car.spec.crank_rpm and car.rpm<1.2*car.spec.crank_rpm,"The starter turns it at %d rpm" % car.rpm)
	key(KEY_K,false)
	await seconds(1.5)
	check(not car.unit.running and absf(car.rpm)<2.,"Let go early and it doesn’t start")
	var took = await crank(6.)
	var top = 0.
	for i in 120:
		await physics_frame
		top = maxf(top,car.rpm)
	check(car.unit.running and top>idle*1.2,"Catches after %.1f s and flares to %d rpm" % [took,top])
	await seconds(4.)
	check(absf(car.rpm-idle)<90.,"Settles at %d rpm" % car.rpm)
	return took

func review():
	await process_frame
	var car = game.car
	car.reset(148.,4.69)
	var quick = await on_the_key("The Corolla")
	for code in [KEY_8,KEY_8,KEY_ENTER]: key(code)
	await seconds(.5)
	car.reset(148.,4.69)
	var slow = await on_the_key("The Eagle")
	check(slow>quick+.4,"The Eagle needs more coaxing")
	# Two cars on, past the Camry, is the automatic.
	game.swap(3)
	await seconds(.5)
	car.reset(148.,4.69)
	await on_the_key("The Beretta")
	check(car.unit.box.lever(car)=="P","And it waits in park")
	game.swap(1)
	await seconds(.5)
	key(KEY_K)
	key(KEY_K,false)
	await seconds(2.)
	for code in [KEY_8,KEY_8,KEY_ENTER]: key(code)
	await seconds(.5)
	check(not car.unit.running and absf(car.rpm)<2.,"Change cars in the quiet and it stays quiet")
	car.recover()
	await seconds(.5)
	check(not car.unit.running,"Recovering doesn’t start it")
	key(KEY_ENTER)
	await seconds(.5)
	check(car.unit.running and car.rpm>600.,"Restarting the trip does")
	# Off while rolling. Neutral coasts, and a gear drags the engine around.
	var rolled = {}
	for gear in [0,3]:
		car.reset(148.)
		car.automatic = false
		await seconds(.3)
		car.toggle_parking_brake()
		car.shift(gear)
		car.linear_velocity = -car.basis.z*14.
		car.unit.omega.fill(14./car.spec.tire_radius)
		await seconds(.5)
		key(KEY_K)
		key(KEY_K,false)
		await seconds(1.5)
		rolled[gear] = [car.speed,car.rpm]
		if gear==3:
			key(KEY_K)
			await seconds(.1)
			key(KEY_K,false)
			check(car.unit.running,"A touch of the key while the road turns it, and it catches")
	check(rolled[0][0]>rolled[3][0]+.5 and rolled[0][1]<60. and rolled[3][1]>800.,"Coasts free in neutral, turned by the wheels in gear")
	car.automatic = true
	await quiet()
	listen()
	quit(1 if failed else 0)

func quiet():
	var car = game.car
	var hush = game.sound.hush
	car.reset(148.,4.69)
	game.mode = 0
	await seconds(.5)
	check(hush.depth==0. and game.sound.tracks.grove.volume_linear<.005,"Nothing extra under a running engine")
	key(KEY_K)
	key(KEY_K,false)
	await seconds(5.)
	hush.heard.metal = 0
	await seconds(20.)
	var first = hush.heard.metal
	hush.still += 100.
	hush.heard.metal = 0
	await seconds(20.)
	check(first>25 and hush.heard.metal<first/3,"The exhaust ticks as it cools, %d then %d" % [first,hush.heard.metal])
	check(hush.depth==1. and game.sound.tracks.grove.volume_linear>.02,"Wind in the trees comes up")
	check(hush.heard.roof>1 and hush.heard.wet==0,"Drips on the roof over your head")
	game.mode = 1
	hush.heard.roof = 0
	await seconds(20.)
	check(hush.heard.wet>0 and hush.heard.roof==0,"And on the ground outside")

# Render the engine by itself and look at the numbers.
func listen():
	for title in ["corolla","eagle","camry","beretta"]:
		var voice = load("res://scripts/cars/%s_voice.gd" % title).LIVE
		var live = Live.new()
		live.tune(voice)
		var top = voice.redline
		var levels = {}
		var worst = 0.
		var sane = true
		var spent = 0
		for part in [["idle",800.,.24,1.,0.],["pull",top,1.,1.,0.],["coast",top*.6,.05,1.,0.],["crank",210.,0.,0.,1.],["off",0.,0.,0.,0.]]:
			var energy = 0.
			var last = null
			# The last pulse takes a moment to drain out of the pipe.
			var blocks = 480 if part[0]=="off" else 160
			for i in blocks:
				live.wanted = PackedFloat32Array([part[1],part[2],part[3],0.,part[4],0.,0.,1.,0.])
				var start = Time.get_ticks_usec()
				live.render(live.BLOCK)
				spent += Time.get_ticks_usec()-start
				for j in live.BLOCK:
					for v in [live.bay[j].x,live.pipe_out[j].x]:
						sane = sane and is_finite(v) and absf(v)<=1.
						if i>=blocks-80: energy += v*v
					if last!=null and i>10: worst = maxf(worst,absf(live.pipe_out[j].x-last))
					last = live.pipe_out[j].x
			levels[part[0]] = linear_to_db(sqrt(energy/80./live.BLOCK)+1e-7)
		print("  %s: %s dB, %.0f%% of a core" % [title,levels,spent/1e4/((4.*160.+480.)*live.BLOCK/live.rate)])
		check(sane and worst<.25,"%s renders without a click, biggest step %.2f" % [title.capitalize(),worst])
		check(levels.pull>levels.idle+2. and levels.coast<levels.pull-3.5 and levels.crank>-45. and levels.off<-90.,"Louder pulling than idling, hollow off the gas, silent when stopped")
		live.free()
