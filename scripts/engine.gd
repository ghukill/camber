extends Node

# A live engine. Nothing here is a recording. Each cylinder sends a pulse down
# the pipe when it fires, and the pipe, the air box and the block ring at their
# own pitch however fast the pulses come. That is what a loop played faster
# gets wrong, and why this one can slow to a stop.
# The car's voice says how big and how uneven everything is. See LIVE there.
const BLOCK = 480
# Seconds of sound kept ready. Long enough to ride out a slow frame.
const READY = .05
enum {RPM,LOAD,FIRE,ROUGH,CRANK,WHINE_HZ,WHINE,LEAK,OVERRUN}
var now = PackedFloat32Array([0.,0.,0.,0.,0.,0.,0.,0.,0.])
# Set by the tuning panel, 1 as shipped.
var trim = {"engine":1.,"exhaust":1.,"intake":1.,"grit":1.,"open":1.,"uneven":1.,"taps":1.}
var nose
var tail
var on = true
var rate = 44100.
var spec
var thread
# Lock guards the requests for an instant. Busy covers a whole block, and only
# changing cars waits for it.
var lock = Mutex.new()
var busy = Mutex.new()
var alive = false
# What the main thread last asked for, and any knocks since.
var wanted = now.duplicate()
var knocks = []

func setup(nose_speaker,tail_speaker):
	nose = nose_speaker
	tail = tail_speaker
	rate = AudioServer.get_mix_rate()
	for speaker in [nose,tail]:
		speaker.stream = AudioStreamGenerator.new()
		speaker.stream.mix_rate = rate
		speaker.stream.buffer_length = READY
		speaker.volume_linear = 0.
		add_child(speaker)

func tune(live):
	busy.lock()
	spec = live
	clear()
	busy.unlock()

func start():
	if alive or not spec: return
	nose.play()
	tail.play()
	alive = true
	thread = Thread.new()
	thread.start(feed.bind(nose.get_stream_playback(),tail.get_stream_playback()))

func stop():
	if not alive: return
	alive = false
	thread.wait_to_finish()
	nose.stop()
	tail.stop()

func _exit_tree(): stop()

func ask(next,levels=trim):
	lock.lock()
	wanted = next
	trim = levels
	lock.unlock()

# A single thud through the body, from 0 to 1, with its pitch in Hz.
func knock(amount,pitch):
	lock.lock()
	if knocks.size()<4: knocks.append(Vector2(amount,pitch))
	lock.unlock()

func feed(front,back):
	while alive:
		while mini(front.get_frames_available(),back.get_frames_available())>=BLOCK:
			busy.lock()
			render(BLOCK)
			busy.unlock()
			front.push_buffer(bay)
			back.push_buffer(pipe_out)
		OS.delay_usec(2500)

# Everything below belongs to whoever renders.
var bay = PackedVector2Array()
var pipe_out = PackedVector2Array()
const MASK = 4095
var tube = PackedFloat32Array()
var s = PackedFloat64Array()
var cylinder = 0
var beat = 0
var spot = 0
var luck = 1983
var luck2 = 1988
var cut = 0.
var drive = 1.

func clear():
	s.resize(42)
	s.fill(0.)
	s[1] = 1.
	tube.resize(MASK+1)
	tube.fill(0.)
	cylinder = 0
	beat = 0
	cut = 0.

# Two numbers for a ringing part, from its pitch and how sharply it rings.
func ring(at,part): return 2.*sin(PI*minf(at[part][0],rate*.15)/rate)

func render(n):
	bay.resize(n)
	pipe_out.resize(n)
	lock.lock()
	var next = wanted
	var mine = trim
	var hits = knocks
	knocks = []
	lock.unlock()
	var cylinders = spec.uneven.size()
	var turns = cylinders/(120.*rate)
	var step = now[RPM]*turns
	var step_by = (next[RPM]*turns-step)/n
	var load_n = clampf(next[LOAD],0.,1.)
	var rpm = maxf(next[RPM],1.)
	# Compression fights the crank. At idle you feel it, on the starter you
	# hear every one go by.
	var ripple = .62*exp(-rpm/230.)
	var pulse_fade = exp(-spec.pulse*maxf(next[RPM],20.)*turns)
	# A light load opens the valve on less pressure, so the pulse starts softer.
	# Softer isn't quieter, so make up what the slower start takes away.
	var firm = smoothstep(.2,.8,load_n)
	var pulse_rise = pulse_fade*exp(-1./(spec.crack*lerpf(3.6,1.,firm)*rate))
	var swell = lerpf(1.45,1.,firm)
	var draw_fade = exp(-3.6*maxf(next[RPM],20.)*turns)
	var draw_rise = draw_fade*exp(-1./(.0024*rate))
	var tap_fade = exp(-1./(spec.tap[1]*rate))
	# Off the gas the note closes up and goes hollow. This is the difference
	# between pulling and coasting.
	var open = clampf(.3*rpm/spec.redline+.7*load_n,0.,1.)
	var cut_to = 1.-exp(-TAU*lerpf(spec.shut,spec.open,open)*mine.open/rate)
	var drive_to = (spec.grit[0]+spec.grit[1]*load_n)*mine.grit
	if cut==0.:
		cut = cut_to
		drive = drive_to
	var cut_by = (cut_to-cut)/n
	var drive_by = (drive_to-drive)/n
	var hiss_k = 1.-exp(-TAU*2600./rate)
	var gust = spec.gust*(.35+.65*load_n)
	var reach = clampi(roundi(spec.pipe[0]*rate),8,MASK-2)
	var echo = spec.pipe[1]
	var damp = 1.-exp(-TAU*spec.pipe[2]/rate)
	var m1 = ring(spec.muffler,0); var mq1 = 1./spec.muffler[0][1]; var mg1 = spec.muffler[0][2]*mq1
	var m2 = ring(spec.muffler,1); var mq2 = 1./spec.muffler[1][1]; var mg2 = spec.muffler[1][2]*mq2
	var i1 = ring(spec.airbox,0); var iq1 = 1./spec.airbox[0][1]; var ig1 = spec.airbox[0][2]*iq1
	var i2 = ring(spec.airbox,1); var iq2 = 1./spec.airbox[1][1]; var ig2 = spec.airbox[1][2]*iq2
	var b1 = ring(spec.block,0); var bq1 = 1./spec.block[0][1]; var bg1 = spec.block[0][2]*bq1
	var b2 = ring(spec.block,1); var bq2 = 1./spec.block[1][1]; var bg2 = spec.block[1][2]*bq2
	var t1 = 2.*sin(PI*spec.tap[0]/rate)
	var tap_level = spec.tap[2]*mine.taps*smoothstep(60.,500.,rpm)*(1.-.65*smoothstep(1200.,3000.,rpm))
	var pull = spec.pull*mine.intake*load_n*smoothstep(150.,900.,rpm)*(.55+.45*rpm/spec.redline)
	var body = spec.body*mine.engine
	var straight = spec.straight
	var out_gain = spec.exhaust*mine.exhaust/tanh(maxf(drive_to,.3))
	var leak = next[LEAK]*spec.leak
	var hum = TAU*next[WHINE_HZ]/rate
	var whine = now[WHINE]; var whine_by = (next[WHINE]-whine)/n
	var crank = now[CRANK]; var crank_by = (next[CRANK]-crank)/n
	var roar = spec.fan*pow(rpm/spec.redline,2.)
	var fan_k = 2.*sin(PI*310./rate)
	var fire = next[FIRE]
	var might = .88+.62*rpm/spec.redline
	var rough = next[ROUGH]
	var burble = next[OVERRUN]
	var spread = lerpf(.13,.035,load_n)*mine.uneven
	var dc_k = 1.-exp(-TAU*26./rate)
	for hit in hits:
		s[34] += hit.x
		s[35] = hit.y
		s[36] = 0.
	var thud_fade = exp(-1./(.05*rate))
	# Work in locals. Script variables on the object are several times slower.
	var pos = s[0]; var due = s[1]; var half = s[2]
	var d1 = s[3]; var d2 = s[4]; var a1 = s[5]; var a2 = s[6]; var tap = s[7]
	var hiss = s[8]; var hiss2 = s[9]; var back = s[10]
	var ml1 = s[11]; var mb1 = s[12]; var ml2 = s[13]; var mb2 = s[14]
	var il1 = s[15]; var ib1 = s[16]; var il2 = s[17]; var ib2 = s[18]
	var bl1 = s[19]; var bb1 = s[20]; var bl2 = s[21]; var bb2 = s[22]
	var tl = s[23]; var tb = s[24]; var lp1 = s[25]; var lp2 = s[26]
	var dc = s[27]; var dc2 = s[28]; var hum_at = s[29]; var gear = s[30]
	var fl = s[31]; var fb = s[32]; var blade = s[33]
	var thud = s[34]; var thud_hz = s[35]; var thud_at = s[36]
	for i in n:
		step += step_by
		var go = step
		if ripple>.012: go *= 1.-ripple*cos(TAU*(pos-due))
		pos += go
		if pos>=due:
			# This cylinder's turn. Fires, misses or only pumps air.
			luck = (luck*1103515245+12345)&0x7fffffff
			var chance = luck/2147483648.
			luck = (luck*1103515245+12345)&0x7fffffff
			var wobble = luck/1073741824.-1.
			var size = .1
			if fire>0. and chance>=rough:
				size = (.52+.48*load_n)*might*(1.+(spec.uneven[cylinder]-1.)*mine.uneven+spread*wobble)
				# Shut the gas at speed and it fires late and ragged.
				if burble>0.: size *= 1.-burble*(.35+.45*wobble)+(1.9*burble if chance<spec.pops else 0.)
			d1 += size
			d2 += size
			cylinder += 1
			if cylinder>=cylinders:
				cylinder = 0
				pos -= cylinders
			due = cylinder+spec.late[cylinder]*mine.uneven
			if cylinder==0: due = spec.late[0]*mine.uneven
		half += go*2.
		if half>=1.:
			half -= 1.
			beat = (beat+1)%spec.lash.size()
			tap = spec.lash[beat]
			if beat&1:
				a1 += 1.
				a2 += 1.
		luck = (luck*1103515245+12345)&0x7fffffff
		luck2 = (luck2*69069+5)&0x7fffffff
		var white = luck2/1073741824.-1.
		hiss += hiss_k*(luck/1073741824.-1.-hiss)
		hiss2 += hiss_k*(white-hiss2)
		d1 *= pulse_fade
		d2 *= pulse_rise
		var puff = (d1-d2)*swell
		# Down the pipe, and the part that comes back from the open end.
		var push = puff*(1.+gust*hiss)
		back += damp*(tube[(spot-reach)&MASK]-back)
		push -= echo*back
		tube[spot] = push
		spot = (spot+1)&MASK
		ml1 += m1*mb1; mb1 += m1*(push-ml1-mq1*mb1)
		ml2 += m2*mb2; mb2 += m2*(push-ml2-mq2*mb2)
		cut += cut_by
		drive += drive_by
		lp1 += cut*(straight*push+mg1*mb1+mg2*mb2-lp1)
		lp2 += cut*(lp1-lp2)
		dc += dc_k*(lp2-dc)
		var pipe = tanh((lp2-dc)*drive)*out_gain
		# Under the hood.
		a1 *= draw_fade
		a2 *= draw_rise
		var gulp = (a1-a2)*(1.+2.2*hiss2)*pull
		il1 += i1*ib1; ib1 += i1*(gulp-il1-iq1*ib1)
		il2 += i2*ib2; ib2 += i2*(gulp-il2-iq2*ib2)
		bl1 += b1*bb1; bb1 += b1*(puff-bl1-bq1*bb1)
		bl2 += b2*bb2; bb2 += b2*(puff-bl2-bq2*bb2)
		tap *= tap_fade
		var tick = tap*(.4+.6*white)
		tl += t1*tb; tb += t1*(tick-tl-.42*tb)
		var bay_now = body*(.5*puff+bg1*bb1+bg2*bb2)+ig1*ib1+ig2*ib2+.12*gulp+tap_level*tb+leak*pipe
		whine += whine_by
		if whine>.0004:
			hum_at = fmod(hum_at+hum,TAU)
			bay_now += whine*(sin(hum_at)+.33*sin(2.*hum_at+.4)+.12*sin(3.*hum_at))
		if roar>.0004:
			blade = fmod(blade+go*spec.blades,1.)
			fl += fan_k*fb; fb += fan_k*(white-fl-.9*fb)
			bay_now += roar*(fb+.25*hiss2)*(.7+.3*sin(TAU*blade))
		crank += crank_by
		if crank>.002:
			# The starter's little gear on the big ring. It labors on every
			# compression and races between them.
			gear = fmod(gear+go*spec.starter[0]/cylinders*2.,1.)
			var strain = .62+.38*cos(TAU*(pos-due))
			var teeth = sin(TAU*gear)+.5*sin(2.*TAU*gear+.7)+.28*sin(3.*TAU*gear)+.5*hiss2
			bay_now += crank*spec.starter[1]*strain*teeth
		if thud>.0005:
			thud *= thud_fade
			thud_at += TAU*thud_hz*(1.+.7*thud)/rate
			bay_now += thud*(.55*sin(thud_at)+.16*hiss2*thud)
		dc2 += dc_k*(bay_now-dc2)
		bay_now -= dc2
		# Round off anything that would clip.
		bay_now = tanh(bay_now)
		bay[i] = Vector2(bay_now,bay_now)
		pipe_out[i] = Vector2(pipe,pipe)
	for part in [[0,pos],[1,due],[2,half],[3,d1],[4,d2],[5,a1],[6,a2],[7,tap],[8,hiss],[9,hiss2],[10,back],[11,ml1],[12,mb1],[13,ml2],[14,mb2],[15,il1],[16,ib1],[17,il2],[18,ib2],[19,bl1],[20,bb1],[21,bl2],[22,bb2],[23,tl],[24,tb],[25,lp1],[26,lp2],[27,dc],[28,dc2],[29,hum_at],[30,gear],[31,fl],[32,fb],[33,blade],[34,thud],[35,thud_hz],[36,thud_at]]: s[part[0]] = part[1]
	now = next
