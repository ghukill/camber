extends RefCounted

# Session controls. Forest density changes the visible instance counts, never
# the random seed or the actual route. All scales are relative to the art pass.
const NAMES = ["Sky light","Mist","Warmth","Low beams","Wet sheen","Forest"]
const LIMITS = [[35,155],[0,200],[55,145],[25,200],[0,180],[20,140]]
const DEFAULTS = [100,40,145,100,40,100]
var values = DEFAULTS.duplicate()
var selected = 0
var opened = false

func adjust(key, coast):
	match key:
		KEY_BRACKETLEFT: selected = wrapi(selected-1,0,NAMES.size())
		KEY_BRACKETRIGHT: selected = (selected+1)%NAMES.size()
		KEY_MINUS,KEY_EQUAL:
			var delta = 5 if key == KEY_EQUAL else -5
			values[selected] = clampi(values[selected]+delta,LIMITS[selected][0],LIMITS[selected][1])
		KEY_0: values = DEFAULTS.duplicate()
		_: return false
	apply(coast)
	return true

func apply(coast):
	var sky = values[0]*.01
	var haze = values[1]*.01
	var warmth = values[2]*.01
	var lamps = values[3]*.01
	for material in [coast.surf,coast.env.sky.sky_material,coast.ridges]:
		material.set_shader_parameter("brightness",sky)
		material.set_shader_parameter("warmth",warmth)
	coast.env.ambient_light_energy = .34*sky
	coast.env.fog_density = .00195*haze
	coast.env.fog_light_energy = sky
	if coast.reflection_env:
		coast.reflection_env.fog_density = coast.env.fog_density
		coast.reflection_env.fog_light_energy = sky
		coast.reflection_env.ambient_light_energy = coast.env.ambient_light_energy
	coast.mist.set_shader_parameter("density",haze)
	coast.ridges.set_shader_parameter("haze",haze)
	coast.surf.set_shader_parameter("wetness",values[4]*.01)
	coast.surf.set_shader_parameter("lamp_power",lamps)
	for light in coast.lamps:
		light.light_energy = 9*lamps
		light.light_color = Color("fff2da").lerp(Color("ffb16f"),(warmth-.55)/.9)
	for trees in coast.stands:
		trees.visible_instance_count = roundi(trees.instance_count*values[5]/140.)
