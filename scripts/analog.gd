extends RefCounted

# Godot-normalised joypad inputs. A wheel, pedals and gate can each
# select a separate device by name in user://controls.cfg.
var config = ConfigFile.new()
var steering = 0.
var accelerator = 0.
var brake = 0.
var clutch = 0.
var handbrake = false
var buttons = {}
var gate = 0

func _init(path="user://controls.cfg"):
	if FileAccess.file_exists(path) and config.load(path)!=OK:
		push_warning("Could not read "+path)
		config.clear()

func device(bus,ids,section):
	var name = config.get_value(section,"device","")
	if name=="":
		return ids[0] if not ids.is_empty() else -1
	for id in ids:
		if bus.get_joy_name(id)==name: return id
	return -1

func axis(bus,id,section,default_axis):
	if id<0: return 0.
	var index = int(config.get_value(section,"axis",default_axis))
	if index<0 or index>=JOY_AXIS_MAX: return 0.
	var raw = bus.get_joy_axis(id,index)
	var zero = float(config.get_value(section,"rest",0.))
	var end = float(config.get_value(section,"full",1.))
	if is_equal_approx(end,zero): return 0.
	var value = (raw-zero)/(end-zero)
	var wheel = section=="steering"
	if not wheel: value = maxf(value,0.)
	var dead = clampf(config.get_value(section,"deadzone",.10 if wheel else .035),0.,.95)
	value = signf(value)*clampf((absf(value)-dead)/(1.-dead),0.,1.)
	return value*(.65+.35*value*value) if wheel and config.get_value(section,"curve",true) else value

func held(bus,id,key,fallback=-1):
	var i = int(config.get_value("buttons",key,fallback))
	return id>=0 and i>=0 and i<JOY_BUTTON_MAX and bus.is_joy_button_pressed(id,i)

func pressed(bus,id,key,fallback):
	var down = held(bus,id,key,fallback)
	var edge = down and not buttons.get(key,false)
	buttons[key] = down
	return edge

func poll(car,bus=Input):
	var ids = bus.get_connected_joypads()
	steering = axis(bus,device(bus,ids,"steering"),"steering",JOY_AXIS_LEFT_X)
	accelerator = axis(bus,device(bus,ids,"accelerator"),"accelerator",JOY_AXIS_TRIGGER_RIGHT)
	brake = axis(bus,device(bus,ids,"brake"),"brake",JOY_AXIS_TRIGGER_LEFT)
	clutch = axis(bus,device(bus,ids,"clutch"),"clutch",-1)
	var id = device(bus,ids,"buttons")
	handbrake = held(bus,id,"handbrake",JOY_BUTTON_A)
	var up = pressed(bus,id,"up",JOY_BUTTON_RIGHT_SHOULDER)
	var down = pressed(bus,id,"down",JOY_BUTTON_LEFT_SHOULDER)
	if up or down:
		car.automatic = false
		car.shift(car.gear+(1 if up else -1))
	if pressed(bus,id,"assist",JOY_BUTTON_Y): car.automatic = not car.automatic
	if pressed(bus,id,"reverse",JOY_BUTTON_X): car.shift(1 if car.gear<0 else -1)
	if pressed(bus,id,"neutral",JOY_BUTTON_B): car.shift(0)
	if pressed(bus,id,"cruise",JOY_BUTTON_DPAD_UP): car.cruise.toggle(car)
	if pressed(bus,id,"lane",JOY_BUTTON_DPAD_DOWN): car.cruise.keep_lane(car)
	if pressed(bus,id,"slower",JOY_BUTTON_DPAD_LEFT): car.cruise.nudge(-1)
	if pressed(bus,id,"faster",JOY_BUTTON_DPAD_RIGHT): car.cruise.nudge(1)
	var selected = 0
	for gear in [-1,1,2,3,4,5,6]:
		if held(bus,id,"reverse_gate" if gear<0 else "gear"+str(gear)):
			selected = gear
			break
	if gate!=selected:
		car.automatic = false
		car.shift(selected)
		gate = selected
