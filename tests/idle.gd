extends SceneTree

# Listen to the parked car through the real mixer. Run without --fixed-fps
# so the sound has time to play. Headless keeps it off the speakers.
const Corolla = preload("res://scripts/cars/corolla_voice.gd")
const STEADY = ["motor","intake","valves","exhaust","fan","bearing"]
var game
var ear = AudioEffectCapture.new()
var failed = false

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	review.call_deferred()

func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func wait(seconds):
	await create_timer(seconds).timeout

func loudness(samples,from,count):
	var energy = 0.
	for i in count: energy += pow(samples[posmod(from+i,samples.size())],2)
	return sqrt(energy/count)

# A loop should carry on across its join as if nothing happened.
func check_loop(kind):
	var data = game.sound.tracks[kind].stream.data
	var samples = PackedFloat32Array()
	samples.resize(data.size()/2)
	var peak = 0.
	var step = 0.
	for i in samples.size():
		samples[i] = data.decode_s16(i*2)/32768.
		peak = maxf(peak,absf(samples[i]))
		if i: step = maxf(step,absf(samples[i]-samples[i-1]))
	var join = absf(samples[0]-samples[-1])
	check(peak<.999 and join<=step,"%s joins cleanly, peak %.2f" % [kind,peak])
	return loudness(samples,-24,48)/loudness(samples,0,samples.size())

# Level in dB of the whole mix, the middle a laptop can play and the air above.
func listen(mode,heat):
	game.mode = mode
	game.heat = heat
	game.passing = false
	game.last_turnout = -game.car.position.z
	game.traffic = 700.
	await wait(1.)
	ear.clear_buffer()
	await wait(1.5)
	var frames = ear.get_buffer(ear.get_frames_available())
	check(not game.passing and frames.size()>40000,"Nobody drives through the take")
	var rate = AudioServer.get_mix_rate()
	var a = 1.-exp(-TAU*150./rate)
	var b = 1.-exp(-TAU*800./rate)
	var low = [0.,0.,0.,0.]
	var top = [0.,0.,0.,0.]
	var smooth = [0.,0.,0.,0.]
	var sums = [0.,0.,0.]
	for frame in frames:
		var v = .5*(frame.x+frame.y)
		# Four passes of each filter, so the hum does not leak upward.
		var mid = v
		var air = v
		for i in 4:
			low[i] += a*(mid-low[i])
			mid -= low[i]
			top[i] += b*(air-top[i])
			air -= top[i]
		for i in 4:
			smooth[i] += b*(mid-smooth[i])
			mid = smooth[i]
		sums[0] += v*v
		sums[1] += mid*mid
		sums[2] += air*air
	var result = sums.map(func(sum): return linear_to_db(sqrt(maxf(sum,1e-12)/maxi(1,frames.size()))))
	print("%s, blower %d. All %.1f, middle %.1f, air %.1f dB" % ["Cabin" if mode==0 else "Outside",heat,result[0],result[1],result[2]])
	return result

func review():
	await process_frame
	var sound = game.sound
	# Compare two milliseconds at each join with the whole loop. One steady
	# loop can cross zero there. All six together only go quiet if they fade.
	var held = 0.
	for kind in sound.tracks:
		var level = check_loop(kind)
		if kind in STEADY: held += level/STEADY.size()
	check(held>.35,"Steady loops hold through the join, %.2f" % held)
	for player in sound.tracks.values(): player.play()
	sound.live.start()
	ear.buffer_length = 3.
	AudioServer.add_bus_effect(0,ear)
	game.car.reset(148.,4.69)
	# Let the car arrive before marking the verge visited, or the scripted
	# passer sets off and drives through the middle of the recording.
	await wait(.2)
	var inside = await listen(0,0)
	check(absf(sound.firewall.cutoff_hz-sound.voice.FIREWALL)<5. and absf(sound.glass.cutoff_hz-sound.voice.GLASS)<5.,"Cabin closes around you")
	var warm = await listen(0,2)
	check(absf(warm[0]-inside[0])<1.5,"Blower stays under the idle")
	var outside = await listen(1,2)
	check(sound.firewall.cutoff_hz>19000. and sound.glass.cutoff_hz>19000.,"Outside is open")
	check(outside[2]-outside[0]>inside[2]-inside[0]+8.,"Cabin is darker than outside")
	check(inside[1]-inside[0]>-20.,"Idle leaves something for small speakers")
	# Another car replaces its own sounds and leaves the road alone.
	var road = sound.tracks.road
	var motor = sound.tracks.motor
	var count = sound.get_child_count()
	sound.tune(Corolla.new())
	check(not is_instance_valid(motor) and sound.tracks.road==road and sound.get_child_count()==count,"Change cars, keep the road")
	await process_frame
	check(sound.tracks.motor.is_inside_tree(),"New voice is running")
	for player in sound.tracks.values(): player.stop()
	await wait(.1)
	quit(1 if failed else 0)
