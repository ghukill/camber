extends RefCounted

const SAVE_PATH = "user://blue-hour.cfg"
const NAMES = ["Sky light","Mist","Warmth","Headlights","Wet sheen","Forest"]
const LOOKS = ["Blue Hour","Last Ferry","First Light"]
const LIMITS = [[35,155],[0,200],[55,145],[25,200],[0,180],[20,140]]
const DEFAULTS = [100,40,145,100,40,100]
const FACTORY = [DEFAULTS,[67,52,126,106,61,100],[107,75,113,77,53,100]]
const CLOCK = [643,713,357]
var session = [DEFAULTS.duplicate(),FACTORY[1].duplicate(),FACTORY[2].duplicate()]
var look = 0
var values = session[0]
var selected = 0
var opened = false
var message = ""
var message_until = 0
var path: String
# The weather over all of this, once there is some.
var storm

func _init(settings_path = SAVE_PATH):
	path = settings_path
	if not path.is_empty():
		for i in LOOKS.size():
			var saved = read_slot(i)
			if saved: session[i].assign(saved)

func read_slot(i):
	var config = ConfigFile.new()
	if path.is_empty() or config.load(path)!=OK: return []
	var stored = config.get_value(LOOKS[i],"levels",[])
	if not stored is Array or stored.size()!=NAMES.size(): return []
	for j in NAMES.size():
		if typeof(stored[j])!=TYPE_INT or stored[j]<LIMITS[j][0] or stored[j]>LIMITS[j][1]: return []
	return stored

func save_slot():
	var config = ConfigFile.new()
	if path.is_empty(): return false
	if FileAccess.file_exists(path) and config.load(path)!=OK: return false
	config.set_value(LOOKS[look],"levels",values.duplicate())
	return config.save(path)==OK

func notify_driver(text):
	message = text
	message_until = Time.get_ticks_msec()+2200

func choose(which):
	look = which
	values = session[look]

func cycle(coast):
	choose((look+1)%LOOKS.size())
	apply(coast)
	notify_driver(LOOKS[look])

func adjust(key, coast):
	match key:
		KEY_BRACKETLEFT: selected = wrapi(selected-1,0,NAMES.size())
		KEY_BRACKETRIGHT: selected = (selected+1)%NAMES.size()
		KEY_MINUS,KEY_EQUAL:
			var delta = 5 if key == KEY_EQUAL else -5
			values[selected] = clampi(values[selected]+delta,LIMITS[selected][0],LIMITS[selected][1])
		KEY_0:
			values.assign(FACTORY[look])
			notify_driver("Factory settings")
		KEY_U:
			notify_driver("Saved locally" if save_slot() else "Save failed")
		KEY_O:
			var saved = read_slot(look)
			if saved: values.assign(saved)
			notify_driver("Recalled" if saved else "No saved settings")
		_: return false
	apply(coast)
	return true

func apply(coast):
	tint(coast)
	coast.forest = values[5]/140.
	for trees in coast.stands:
		trees.visible_instance_count = roundi(trees.instance_count*values[5]/140.)
	coast.sync_trunks()

# Everything but the trees. Changing weather calls this every frame.
func tint(coast):
	var sky = values[0]*.01
	var haze = values[1]*.01
	var warmth = values[2]*.01
	var lamps = values[3]*.01
	for material in [coast.surf,coast.env.sky.sky_material,coast.ridges]:
		material.set_shader_parameter("brightness",sky)
		material.set_shader_parameter("warmth",warmth)
		material.set_shader_parameter("hour",look)
	coast.sun.light_energy = [.38,.105,.42][look]*sky
	coast.sun.light_color = [Color("c8dbff"),Color("91b6ef"),Color("ffdab1")][look]
	coast.sun.rotation_degrees = [Vector3(-29,155,0),Vector3(-45,130,0),Vector3(-14,206,0)][look]
	coast.env.glow_intensity = [.68,.84,.55][look]
	for environment in [coast.env,coast.reflection_env]:
		environment.ambient_light_energy = [.34,.14,.51][look]*sky
		environment.ambient_light_color = [Color("97aed9"),Color("7895d4"),Color("c6cde2")][look]
		environment.fog_density = [.00195,.0017,.00193][look]*haze
		environment.fog_light_energy = sky
		environment.fog_light_color = [Color("485d82"),Color("1a2e52"),Color("798292")][look]
	coast.mist.set_shader_parameter("density",haze)
	coast.mist.set_shader_parameter("tint",[Vector3(.018,.031,.061),Vector3(.003,.008,.018),Vector3(.084,.076,.069)][look])
	coast.ridges.set_shader_parameter("haze",haze)
	coast.surf.set_shader_parameter("wetness",values[4]*.01)
	coast.surf.set_shader_parameter("lamp_power",lamps)
	for light in coast.lamps:
		light.light_energy = 9*lamps
		light.light_color = Color("fff2da").lerp(Color("ffb16f"),(warmth-.55)/.9)
	if storm: cover(coast,sky,haze)
	coast.air_changed()

# Cloud, rain and fog on top of whatever the sky was doing.
func cover(coast,sky,haze):
	var rain = storm.rain
	var murk = storm.murk
	var cloud = storm.cloud
	var gray = [Color("3b4656"),Color("121a28"),Color("747c86")][look]
	var gloom = 1.-[.22,.3,.3][look]*cloud
	coast.sun.light_energy *= 1.-.85*cloud
	for environment in [coast.env,coast.reflection_env]:
		environment.ambient_light_energy *= gloom
		environment.ambient_light_color = environment.ambient_light_color.lerp(Color("bcc4cc"),.6*cloud)
		environment.fog_density += .0021*rain+.0135*murk*murk
		environment.fog_light_color = environment.fog_light_color.lerp(gray,cloud)
	coast.env.volumetric_fog_density = .0028*murk*murk+.0006*rain
	coast.env.volumetric_fog_emission = coast.env.fog_light_color*.5*cloud
	for material in [coast.surf,coast.env.sky.sky_material,coast.ridges]:
		material.set_shader_parameter("overcast",cloud)
	coast.surf.set_shader_parameter("brightness",sky*gloom)
	coast.surf.set_shader_parameter("rain",rain)
	coast.surf.set_shader_parameter("soak",storm.soak)
	coast.surf.set_shader_parameter("wetness",values[4]*.01+.75*storm.soak)
	var air = coast.env.fog_light_color.srgb_to_linear()*sky
	for material in [coast.env.sky.sky_material,coast.ridges]:
		material.set_shader_parameter("murk",clampf(murk*1.05+.12*rain,0.,1.))
		material.set_shader_parameter("air",Vector3(air.r,air.g,air.b))
