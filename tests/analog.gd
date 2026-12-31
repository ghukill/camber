extends SceneTree

class Pad:
	var axes = {}
	var buttons = []
	var ids = [2,5]
	func get_connected_joypads(): return ids
	func get_joy_name(id): return "H-pattern shifter" if id==5 else "Wheel"
	func get_joy_axis(id,index): return axes.get(Vector2i(id,index),0.)
	func is_joy_button_pressed(id,index): return Vector2i(id,index) in buttons

var failed = false
func check(ok,label):
	if not ok: failed = true
	print("PASS " if ok else "FAIL ",label)

func _initialize():
	review.call_deferred()

func review():
	if DisplayServer.get_name()!="headless":
		for i in 45: await process_frame
	var ids = Input.get_connected_joypads()
	print("Detected joypads ",ids)
	for id in ids: print(id," ",Input.get_joy_name(id))
	var car = preload("res://scripts/drive.gd").new()
	var bus = Pad.new()
	var pad = preload("res://scripts/analog.gd").new("")
	bus.axes = {Vector2i(2,0):.075,Vector2i(2,5):.42,Vector2i(2,4):.76}
	pad.poll(car,bus)
	check(pad.steering==0. and absf(pad.accelerator-.4)<.02 and absf(pad.brake-.75)<.02,"Stick dead zone and independent proportional pedals")
	bus.buttons = [Vector2i(2,JOY_BUTTON_RIGHT_SHOULDER),Vector2i(2,JOY_BUTTON_A)]
	pad.poll(car,bus)
	pad.poll(car,bus)
	check(car.gear==2 and not car.automatic and pad.handbrake,"One shift per press and momentary rear lock")
	var wheel = preload("res://scripts/analog.gd").new("res://docs/controls.example.cfg")
	bus.axes[Vector2i(2,0)] = -.5
	bus.axes[Vector2i(2,3)] = -1.
	for gear in range(1,6):
		bus.buttons = [Vector2i(5,gear-1)]
		wheel.poll(car,bus)
		check(car.gear==gear,"Gate "+str(gear))
	check(wheel.clutch==1. and absf(wheel.steering+.49)<.02,"Inverted clutch and linear steering")
	bus.buttons.clear()
	wheel.poll(car,bus)
	check(car.gear==0,"Between gates selects neutral")
	bus.buttons = [Vector2i(5,5)]
	wheel.poll(car,bus)
	check(car.gear==0,"A sixth gate finds nothing in a five-speed")
	bus.buttons.clear()
	wheel.poll(car,bus)
	bus.buttons = [Vector2i(5,6)]
	wheel.poll(car,bus)
	check(car.gear==-1,"Reverse gate")
	bus.ids = []
	wheel.poll(car,bus)
	check(car.gear==0 and wheel.accelerator==0. and wheel.brake==0. and wheel.clutch==0.,"Disconnect clears input")
	car.free()
	quit(1 if failed else 0)
