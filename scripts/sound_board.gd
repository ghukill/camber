extends RefCounted

# Live sliders for the engine, one set for each car. Works like the light
# panel. The names on the left match the trims in scripts/engine.gd.
const SAVE_PATH = "user://engine-sound.cfg"
const PARTS = ["engine","exhaust","intake","grit","open","uneven","taps"]
const NAMES = ["Engine bay","Exhaust","Intake","Grit","Brightness","Unevenness","Valve ticks"]
const MOST = 300
var opened = false
var selected = 0
var levels = {}
var car = ""
var path

func _init(settings_path=SAVE_PATH): path = settings_path

func values(): return levels[car]

func tune(name,live):
	car = name
	if not levels.has(car): levels[car] = recall()
	send(live)

func recall():
	var plain = PARTS.map(func(_part): return 100)
	var config = ConfigFile.new()
	if path.is_empty() or config.load(path)!=OK: return plain
	var stored = config.get_value(car,"levels",[])
	if not stored is Array or stored.size()!=PARTS.size(): return plain
	for v in stored:
		if typeof(v)!=TYPE_INT or v<0 or v>MOST: return plain
	return stored

func save():
	var config = ConfigFile.new()
	if path.is_empty(): return false
	if FileAccess.file_exists(path) and config.load(path)!=OK: return false
	config.set_value(car,"levels",values().duplicate())
	return config.save(path)==OK

func send(live):
	var next = {}
	for i in PARTS.size(): next[PARTS[i]] = values()[i]*.01
	live.ask(live.wanted,next)

func adjust(key,live,mood):
	match key:
		KEY_BRACKETLEFT: selected = wrapi(selected-1,0,PARTS.size())
		KEY_BRACKETRIGHT: selected = (selected+1)%PARTS.size()
		KEY_MINUS,KEY_EQUAL: values()[selected] = clampi(values()[selected]+(10 if key==KEY_EQUAL else -10),0,MOST)
		KEY_0:
			values().fill(100)
			mood.notify_driver("Factory sound")
		KEY_U: mood.notify_driver("Saved locally" if save() else "Save failed")
		KEY_O:
			levels[car] = recall()
			mood.notify_driver("Recalled")
		_: return false
	send(live)
	return true
