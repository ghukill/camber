extends Control

# Pick a car from a spread of postcards. The world holds still while you look.
# The cards are printed by tools/postcards.gd. A car without one yet gets a
# plain card, so a new car can go in the garage before its picture is taken.
const CARD = Vector2i(1800,1200)
const MIDDLE = Vector2(800,420)
const BIG = .49
const INK = Color("3a2c25")
const COUNT = {3:"Three",4:"Four",5:"Five",6:"Six",7:"Seven",8:"Eight"}
var game
var pictures = []
var selected = 0
# Where the spread has slid to, in cards, and how far it has come up.
var place = 0.
var rise = 0.
var loading = -1
var loaded = []
var font = ThemeDB.fallback_font

static func file(spec): return "res://postcards/%s.webp" % spec.name.to_lower().replace(" ","-")

# What the car is, straight from the numbers it drives on.
static func facts(spec):
	var gears = spec.ratios.size()-1
	var wheels = "2WD / 4WD" if spec.four_wheel else ("Front-wheel drive" if spec.driven==[0,1] else ("Rear-wheel drive" if spec.driven==[2,3] else "All-wheel drive"))
	var pounds = str(roundi(spec.mass*.220462)*10)
	return "%s     ·     %s-speed%s     ·     %s,%s lb" % [wheels,COUNT.get(gears,str(gears))," automatic" if spec.converter else "",pounds.left(-3),pounds.right(3)]

func setup(scene):
	game = scene
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	pictures.resize(game.garage.size())
	loaded.resize(game.garage.size())
	loading = WorkerThreadPool.add_task(load_pictures)

func load_pictures():
	for i in loaded.size():
		var path = file(game.garage[i])
		if not FileAccess.file_exists(path): continue
		var image = Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))!=OK: continue
		image.generate_mipmaps()
		loaded[i] = image

func finish():
	WorkerThreadPool.wait_for_task_completion(loading)
	loading = -1
	for i in loaded.size():
		if loaded[i]: pictures[i] = ImageTexture.create_from_image(loaded[i])
	loaded.clear()

func _exit_tree():
	if loading>=0: WorkerThreadPool.wait_for_task_completion(loading)

func open():
	if visible or get_tree().paused: return
	game.look.release()
	game.car.starter = false
	selected = game.chosen
	place = selected
	rise = 0.
	visible = true
	get_tree().paused = true

func close():
	visible = false
	get_tree().paused = false
	if not game.arrived: game.set_off()

func pick():
	if not game.arrived: game.chosen = selected
	close()
	if selected!=game.chosen: game.swap(selected)

func step(by): selected = clampi(selected+by,0,pictures.size()-1)

func _input(event):
	if not visible: return
	if event is InputEventKey:
		# Nothing else hears a key while the cards are out.
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		match event.keycode:
			KEY_RIGHT,KEY_D: step(1)
			KEY_LEFT,KEY_A: step(-1)
			KEY_8: selected = (selected+1)%pictures.size()
			KEY_ENTER,KEY_KP_ENTER,KEY_W,KEY_UP: pick()
			KEY_ESCAPE: close()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: step(1)
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: step(-1)
		if event.button_index==MOUSE_BUTTON_LEFT:
			var hit = under(event.position)
			if hit==selected: pick()
			elif hit>=0: selected = hit
		get_viewport().set_input_as_handled()

# Which card is under the pointer. The top one wins.
func under(at):
	var order = stack()
	order.reverse()
	for i in order:
		if Rect2(-CARD*.5,CARD).has_point(lay(i).affine_inverse()*at): return i
	return -1

# Farthest from the middle first, so the chosen card lands on top.
func stack():
	var order = range(pictures.size())
	order.sort_custom(func(a,b): return absf(a-place)>absf(b-place))
	return order

func lay(i):
	var away = i-place
	var near = 1.-minf(absf(away),1.)
	var reach = signf(away)*(610.*minf(absf(away),1.)+170.*maxf(absf(away)-1.,0.))
	var wobble = [.024,-.031,.017,-.022][i%4]
	var size = lerpf(.3,BIG,smoothstep(0.,1.,near))
	var up = 1.-pow(1.-rise,3.)
	return Transform2D(wobble*(1.-near*.45)+away*.045*(1.-near),Vector2.ONE*size,0.,MIDDLE+Vector2(reach,34.*(1.-near)+700.*(1.-up)))

func _process(dt):
	if loading>=0 and WorkerThreadPool.is_task_completed(loading): finish()
	if not visible: return
	place = lerpf(place,selected,1.-exp(-11.*dt))
	if absf(place-selected)<.001: place = selected
	rise = move_toward(rise,1.,dt*2.2)
	queue_redraw()

func words(y,text,px,color): draw_string(font,Vector2(0,y),text,HORIZONTAL_ALIGNMENT_CENTER,1600,px,color)

func _draw():
	draw_rect(Rect2(0,0,1600,900),Color(.02,.02,.045,.9*rise))
	# The screen adds its own warmth and glow, so the paper stays under white.
	for i in stack():
		var near = 1.-minf(absf(i-place),1.)
		var lit = Color(.67,.69,.74)*lerpf(.42,1.,near)
		lit.a = 1.
		draw_set_transform_matrix(lay(i))
		var card = Rect2(-CARD*.5,CARD)
		for j in 5:
			var shade = StyleBoxFlat.new()
			shade.bg_color = Color(0,0,0,.11)
			shade.set_corner_radius_all(24)
			draw_style_box(shade,Rect2(card.position+Vector2(14,24),card.size).grow(j*9-10))
		if pictures[i]: draw_texture_rect(pictures[i],card,false,lit)
		else:
			draw_rect(card.grow(-8),Color("f1e8d3")*lit)
			draw_string(font,Vector2(-CARD.x*.5,40),game.garage[i].name.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,CARD.x,190,INK*lit)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var spec = game.garage[selected]
	var ready = smoothstep(.55,1.,rise)
	var amber = Color("ffb55f",ready)
	words(66,"CAMBER     /     PICK A CAR",19,amber)
	words(772,spec.title,32,Color("f9e7cf",ready))
	words(808,facts(spec),18,Color("d9cabe",ready))
	words(858,"A   /   D   Look through       ·       W   "+("Take this one" if not game.arrived else ("Stay in this one" if selected==game.chosen and game.metres()>1. else "Drive this one"))+("       ·       Esc   Put them away" if game.arrived else ""),17,amber)
