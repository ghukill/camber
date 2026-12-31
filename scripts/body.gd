extends "res://scripts/art.gd"

# What every car body is made from. Lengths are in metres from the body
# origin, with negative Z forward. A car lists the shape of its sides and adds
# its own face, glass and trim. See scripts/cars.

var wheels = []
var tires = []
var vapor
var tails = []
var backups = []
var fronts = []
var driver

func loft(rows,color):
	var st = surface()
	var old
	for row in rows:
		var ring = []
		for p in row: ring.append(Vector3(p.x,p.y,p.z))
		if old:
			for i in ring.size():
				quad(st,old[i-1],old[i],ring[i],ring[i-1])
		old = ring
	return mesh_node(self,finish_mesh(st),mat(color))

func rod(a,b,width,color):
	var part = box(self,(a+b)*.5,Vector3(width,width,a.distance_to(b)),color)
	part.basis = Basis.looking_at((b-a).normalized(),Vector3.FORWARD if abs((b-a).normalized().y)>.98 else Vector3.UP)

# The outline of a side, as pairs of position along the car and value. Edge is
# the half width at its widest, and top is the line where the hood and the
# windows start. Arch is the radius of the wheel openings.
var edge = []
var top = []
var arch = .35
var axles = [-1.22,1.20]
var axle_height = -.22
var waist = .08
var tumble = .045
var tuck = .03

# Read an outline, with its corners rounded off.
func along(line,z):
	var sum = 0.
	for offset in [-.05,0.,.05]:
		var at = clampf(z+offset,line[0][0],line[-1][0])
		for i in range(1,line.size()):
			if at<=line[i][0]:
				sum += remap(at,line[i-1][0],line[i][0],line[i-1][1],line[i][1])/3.
				break
	return sum

# Distance out to the sheet metal. It leans in toward the glass and the sill.
func out(z,y):
	var rise = (y-waist)/.3
	return along(edge,z)-(tumble if rise>0. else tuck)*rise*rise

# Height of a circle around the nearest wheel, or the floor beside it.
func opening(z,radius,floor_y):
	var reach = minf(absf(z-axles[0]),absf(z-axles[1]))
	return maxf(floor_y,axle_height+sqrt(radius*radius-reach*reach)) if reach<radius else floor_y

# Positions along the car, close together where an arch turns down.
func stations(from,to,radii):
	var list = [from,to]
	for i in 40: list.append(lerpf(from,to,i/40.))
	for axle in axles:
		for radius in radii:
			for i in 17: list.append(axle-cos(PI*i/16.)*radius)
	list = list.filter(func(z): return z>=from and z<=to)
	list.sort()
	return list

# One band of the side between two heights, pushed out from the metal.
func band(side,places,low,high,push,material,steps=4):
	var st = surface()
	for i in range(1,places.size()):
		if places[i]-places[i-1]<.0005: continue
		var old
		for j in steps+1:
			var pair = []
			for z in [places[i-1],places[i]]:
				var bottom = low.call(z)
				var y = lerpf(bottom,maxf(bottom,high.call(z)),float(j)/steps)
				pair.append(Vector3(side*(out(z,y)+push.call(z,y)),y,z))
			if old: quad(st,old[0],old[1],pair[1],pair[0])
			old = pair
	return mesh_node(self,finish_mesh(st),material)

# The dark inside of each wheel opening, and the edge of the metal around it.
func liner(radius,material,reach=.0):
	for side in [-1,1]:
		for axle in axles:
			var st = surface()
			var last
			for i in 25:
				var a = PI*i/24.
				var z = axle-cos(a)*radius
				var y = axle_height+sin(a)*radius
				var ring = [Vector3(side*(out(z,y)-.004+reach),y,z),Vector3(side*.5,y,z)]
				if last: quad(st,last[0],last[1],ring[1],ring[0])
				last = ring
			mesh_node(self,finish_mesh(st),material)

# A polygon laid on the leaning glass beside the seats. Points are z and y.
var glass_foot = [.35,.775]
var glass_head = [.80,.635]
func pane(side,points,lift,material):
	var st = surface()
	var flat = PackedVector2Array()
	for p in points: flat.append(Vector2(p[0],p[1]))
	for i in Geometry2D.triangulate_polygon(flat):
		var p = flat[i]
		st.add_vertex(Vector3(side*(remap(p.y,glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+lift),p.y,p.x))
	return mesh_node(self,finish_mesh(st),material)

# A flat sheet across the car, from its left edge at each height.
func sheet(rows,material):
	var st = surface()
	for i in range(1,rows.size()):
		var a = rows[i-1]
		var b = rows[i]
		quad(st,Vector3(-a[0],a[1],a[2]),Vector3(a[0],a[1],a[2]),Vector3(b[0],b[1],b[2]),Vector3(-b[0],b[1],b[2]))
	return mesh_node(self,finish_mesh(st),material)

# A bumper or molding that wraps around a corner. The path is half of its plan
# as x and z. Each row is a height and how far that row steps in.
func bumper(path,rows,material):
	var line = []
	for i in range(path.size()-1,0,-1): line.append(Vector2(-path[i][0],path[i][1]))
	for p in path: line.append(Vector2(p[0],p[1]))
	var facing = signf(path[0][1])
	var st = surface()
	var old
	for row in rows:
		var ring = []
		for i in line.size():
			var run = (line[mini(i+1,line.size()-1)]-line[maxi(i-1,0)]).normalized()
			var p = line[i]-Vector2(-run.y,run.x)*facing*row[1]
			ring.append(Vector3(p.x,row[0],p.y))
		if old:
			for i in range(1,ring.size()): quad(st,old[i-1],old[i],ring[i],ring[i-1])
		old = ring
	return mesh_node(self,finish_mesh(st),material)

# A thin line drawn on the side, for door gaps, stripes and moldings.
func trace(side,points,width,height,material,lift=0.):
	var st = surface()
	st.set_smooth_group(-1)
	for i in range(1,points.size()):
		var a = points[i-1]
		var b = points[i]
		var count = maxi(1,ceili(Vector2(a[0],a[1]).distance_to(Vector2(b[0],b[1]))/.12))
		for j in count:
			var ends = []
			for u in [float(j)/count,float(j+1)/count]:
				var z = lerpf(a[0],b[0],u)
				var y = lerpf(a[1],b[1],u)
				ends.append(Vector3(side*(out(z,y)+lift),y,z))
			bar(st,ends[0],ends[1],width,height)
	return mesh_node(self,finish_mesh(st),material)

# One square bar added to a mesh in progress. Deep runs across the car.
func bar(st,a,b,deep,high):
	var run = (b-a).normalized()
	var x = Vector3.RIGHT if absf(run.x)<.9 else Vector3.BACK
	var up = run.cross(x).normalized()*high*.5
	x = up.cross(run).normalized()*deep*.5
	var corners = [x+up,up-x,-x-up,x-up]
	for i in 4:
		var j = (i+1)%4
		quad(st,a+corners[i],a+corners[j],b+corners[j],b+corners[i])
	quad(st,a+corners[0],a+corners[1],a+corners[2],a+corners[3])
	quad(st,b+corners[3],b+corners[2],b+corners[1],b+corners[0])

# Spin a profile of [distance out, radius] pairs around the axle.
func lathe(profile,side,material,parent,steps=48):
	var st = surface()
	for i in steps:
		var a = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/steps)
		var b = Vector3.UP.rotated(Vector3.RIGHT,TAU*(i+1)/steps)
		var axis = Vector3.RIGHT*side
		for j in range(1,profile.size()):
			var u = profile[j-1]
			var v = profile[j]
			quad(st,axis*u[0]+a*u[1],axis*u[0]+b*u[1],axis*v[0]+b*v[1],axis*v[0]+a*v[1])
	return mesh_node(parent,finish_mesh(st),material)

# Paint with a little road spray low on the doors.
func paint(color,metal=0.,spray=-.05,rough=.36):
	var finish = ShaderMaterial.new()
	finish.shader = preload("res://shaders/paint.gdshader")
	finish.set_shader_parameter("paint",Color(color))
	finish.set_shader_parameter("metal",metal)
	finish.set_shader_parameter("rough",rough)
	finish.set_shader_parameter("spray_top",spray)
	return finish

func bright(color="c9ccd0",rough=.24):
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.metallic = .72
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func pane_glass():
	var m = StandardMaterial3D.new()
	m.albedo_color = Color("2b3846")
	m.metallic = .3
	m.roughness = .13
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func mount_wheels(car_spec):
	for hub in car_spec.hubs:
		var wheel = Node3D.new()
		add_child(wheel)
		wheels.append(wheel)
		wheel.position = hub+Vector3(sign(hub.x)*car_spec.wheel_offset,-.22,0)
		build_wheel(wheel,signf(hub.x))

func build_wheel(_wheel,_side): pass

func tire_rubber(radius):
	if not driver: return mat("202028")
	var rubber = ShaderMaterial.new()
	rubber.shader = preload("res://shaders/tire.gdshader")
	rubber.set_shader_parameter("radius",radius)
	tires.append(rubber)
	return rubber

# A rolled lip and a dark bore, with a wisp of vapor while the car idles.
func exhaust(at):
	if driver:
		vapor = CPUParticles3D.new()
		vapor.position = at+Vector3(0.,0.,.035)
		vapor.amount = 27
		vapor.lifetime = 1.82
		vapor.local_coords = false
		vapor.direction = Vector3(.23,.17,1.)
		vapor.spread = 16.
		vapor.gravity = Vector3(.12,.27,0.)
		vapor.initial_velocity_min = .47
		vapor.initial_velocity_max = .88
		vapor.color_ramp = Gradient.new()
		vapor.color_ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
		vapor.mesh = QuadMesh.new()
		vapor.material_override = ShaderMaterial.new()
		vapor.material_override.shader = preload("res://shaders/vapor.gdshader")
		add_child(vapor)
	for part in [[.033,.48,-.24,"706860"],[.026,.008,.001,"09090e"]]:
		var pipe = CylinderMesh.new()
		pipe.top_radius = part[0]
		pipe.bottom_radius = part[0]
		pipe.height = part[1]
		mesh_node(self,pipe,mat(part[3]),at+Vector3(0.,0.,part[2])).rotation.x = PI/2

func lettering(text,at,scale_px,color,turn=0.):
	var badge = Label3D.new()
	badge.text = text
	badge.font_size = 41
	badge.pixel_size = scale_px
	badge.position = at
	badge.rotation.y = turn
	badge.modulate = Color(color)
	add_child(badge)
	return badge

func animate():
	vapor.emitting = visible and absf(driver.speed)<4. and driver.unit.running
	for i in 4:
		wheels[i].position.y = -driver.travel[i]
		var angle = driver.wheel_steer(i)
		wheels[i].basis = Basis(Vector3.UP,-angle)*Basis(Vector3.RIGHT,-driver.wheel_angles[i])
		var up = driver.contacts[i].normal if driver.contacts[i] else driver.basis.y
		var flex = clampf(driver.wheel_load[i]*.000005,0.,.026)
		tires[i].set_shader_parameter("up",wheels[i].global_basis.inverse()*up)
		tires[i].set_shader_parameter("compression",flex)
	for tail in tails: tail.material_override = mat("fa2517",5.0 if driver.braking else 1.5)
	for lens in backups: lens.material_override = mat("fffaf2",1.5) if driver.gear<0 and driver.unit.running else mat("d9d3c6")
