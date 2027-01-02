extends "res://scripts/body.gd"

# Body parts the later cars share. A car gives its outlines, then asks for
# sides, a hood, glass, a roof and lamps that follow them. Lengths are in
# metres from the body origin, with negative Z forward, as in body.gd.
const BLACK = "141417"
# The shape of each end. Profile is how far along the car the metal is at each
# height, lowest first. Plan is how far it falls back toward the corners.
var nose = {"profile":[[-.3,-2.],[.4,-2.]],"plan":[[0.,0.],[.8,.1]]}
var tail = {"profile":[[-.3,2.],[.4,2.]],"plan":[[0.,0.],[.8,.1]]}
# Rows of position, height, half width and crown, from front to back.
var roof = []
var third
var tread = "202028"

func table(rows,at):
	if at<=rows[0][0]: return rows[0][1]
	for i in range(1,rows.size()):
		if at<=rows[i][0]: return remap(at,rows[i-1][0],rows[i][0],rows[i-1][1],rows[i][1])
	return rows[-1][1]

func front(x,y): return table(nose.profile,y)+table(nose.plan,absf(x))
func back(x,y): return table(tail.profile,y)-table(tail.plan,absf(x))

func box_mesh(size):
	var mesh = BoxMesh.new()
	mesh.size = size
	return mesh

func block(at,size,material): return mesh_node(self,box_mesh(size),material,at)

# A skin over rows of points.
func skin(rows,material):
	var st = surface()
	for i in range(1,rows.size()):
		for j in range(1,rows[i].size()): quad(st,rows[i-1][j-1],rows[i-1][j],rows[i][j],rows[i][j-1])
	return mesh_node(self,finish_mesh(st),material)

# Part of the nose or the tail. Foot and head are its left and right edges at
# the bottom and the top.
func patch(where,foot,head,y0,y1,lift,material,across=16,up=4):
	var away = -1. if where==front else 1.
	var rows = []
	# Bend where the metal bends, or one patch cuts through another.
	var heights = []
	for j in up+1: heights.append(float(j)/up)
	for p in (nose if where==front else tail).profile:
		if p[0]>y0+.004 and p[0]<y1-.004: heights.append((p[0]-y0)/(y1-y0))
	heights.sort()
	for t in heights:
		var y = lerpf(y0,y1,t)
		var row = []
		for i in across+1:
			var x = lerpf(lerpf(foot[0],head[0],t),lerpf(foot[1],head[1],t),float(i)/across)
			row.append(Vector3(x,y,where.call(x,y)+away*lift))
		rows.append(row)
	return skin(rows,material)

# The same on both sides of the middle.
func pair(where,foot,head,y0,y1,lift,material):
	var made = []
	for side in [-1,1]: made.append(patch(where,foot.map(func(x): return x*side),head.map(func(x): return x*side),y0,y1,lift,material))
	return made

# A lamp that carries on along the side. Foot and head are where it starts and
# ends along the car at the bottom and the top.
func corner(side,foot,head,y0,y1,lift,material):
	var rows = []
	for j in 5:
		var t = j/4.
		var y = lerpf(y0,y1,t)
		var row = []
		for i in 7:
			var z = lerpf(lerpf(foot[0],head[0],t),lerpf(foot[1],head[1],t),i/6.)
			row.append(Vector3(side*(out(z,y)+lift),y,z))
		rows.append(row)
	return skin(rows,material)

# How wide the car is where an end meets the sides, at one height.
func reach(where,y):
	var x = .8
	for i in 8: x = out(where.call(x,y),y)
	return x

# The whole nose or tail, and the corners that close it against the sides.
# Edge is where the sides stop along the car.
func cap(where,y0,y1,to,material):
	var away = -1. if where==front else 1.
	patch(where,[-reach(where,y0),reach(where,y0)],[-reach(where,y1),reach(where,y1)],y0,y1,0.,material,24,8)
	for side in [-1,1]:
		var rows = []
		for j in 9:
			var row = []
			for i in 6:
				var start = where.call(reach(where,lerpf(y0,y1,j/8.)),lerpf(y0,y1,j/8.))
				var z = lerpf(start,to-away*.004,i/5.)
				var y = lerpf(y0,maxf(y1,along(top,z)),j/8.)
				row.append(Vector3(side*out(z,y),y,z))
			rows.append(row)
		skin(rows,material)

# Both sides of the car from the sill to the windows. Swell is how far the
# metal stands out around each wheel, and how wide that lip is.
func sides(from,to,under,swell,material):
	var lip = func(z,y):
		var r = INF
		for axle in axles: r = minf(r,Vector2(z-axle,y-axle_height).length())
		return swell[0]*(1.-smoothstep(arch+.01,arch+swell[1],r))
	var low = func(z): return opening(z,arch,under.call(z))
	var high = func(z): return along(top,z)
	var places = stations(from,to,[arch,arch+swell[1]])
	for side in [-1,1]: band(side,places,low,high,lip,material,9)

# The dark middle of the car, so nothing shows through.
func core(length,width=1.5,height=.44):
	block(Vector3(0,-.03,.05),Vector3(1.2,height,length),mat("0b0b0f"))
	block(Vector3(0,-.27,.02),Vector3(width,.03,absf(axles[1]-axles[0])-.85),mat("121216"))

# The hood runs from the top of the nose to the cowl. Crown is how much it
# rises in the middle at each end. Raised is a center panel, as its share of
# the width and its height.
func bonnet(edge_y,to,crown,raised,bow,material,gap):
	var across = [-1.,-.97,-.91,-.8,-raised[0]-.04,-raised[0]+.03,-.3,0.,.3,raised[0]-.03,raised[0]+.04,.8,.91,.97,1.]
	var rows = []
	for i in 15:
		var t = i/14.
		var z = lerpf(front(0.,edge_y),to,t)
		var back_by = func(x): return (front(x,edge_y)-front(0.,edge_y))*pow(1.-t,1.6)
		var wide = .8
		for j in 5: wide = out(maxf(z+back_by.call(wide),top[0][0]),edge_y)
		var row = []
		for f in across:
			var x = f*wide
			var at = z+back_by.call(x)
			var y = lerpf(edge_y,along(top,maxf(at,top[0][0])),smoothstep(0.,.14,t))
			var lift = lerpf(crown[0],crown[1],smoothstep(0.,1.,t))*(1.-f*f)
			if absf(f)<raised[0]: lift += raised[1]*smoothstep(.03,.25,t)
			row.append(Vector3(x,y+lift,at-bow*(1.-f*f)*t*t))
		rows.append(row)
	skin(rows,material)
	var lines = surface()
	for i in range(1,rows.size()):
		for j in [2,12]: bar(lines,rows[i-1][j]+Vector3.UP*.002,rows[i][j]+Vector3.UP*.002,.006,.006)
	mesh_node(self,finish_mesh(lines),gap)

# The lid of a trunk, from the foot of the back window to the top of the tail.
# Lip is how far its edge turns up.
func deck(from,edge_y,crown,lip,material,gap):
	var rows = []
	var end = back(0.,edge_y)
	for i in 10:
		var t = i/9.
		var z = lerpf(from,end,t)
		var y = along(top,minf(z,top[-1][0]))
		var reach = out(minf(z,edge[-1][0]),y)
		var row = []
		for f in [-1.,-.97,-.91,-.5,0.,.5,.91,.97,1.]:
			var x = f*reach
			row.append(Vector3(x,lerpf(y,edge_y,smoothstep(.93,1.,t))+crown*(1.-f*f)+lip*smoothstep(.6,.95,t)*(1.-pow(f,8.)),z+(back(x,edge_y)-end)*t*t))
		rows.append(row)
	skin(rows,material)
	var lines = surface()
	for i in range(1,rows.size()):
		for j in [2,6]: bar(lines,rows[i-1][j]+Vector3.UP*.002,rows[i][j]+Vector3.UP*.002,.006,.006)
	mesh_node(self,finish_mesh(lines),gap)

# A sheet of curved glass, given its foot and head as half width, height and
# position. Bow is how far the middle stands out at each, along the car. Crown
# is how much higher the middle is.
func lay(s,f,t,lift=0.):
	var mid = 1.-f*f
	var away = signf(s.foot[2]-s.head[2])
	return Vector3(f*lerpf(s.foot[0],s.head[0],t),lerpf(s.foot[1]+s.crown[0]*mid,s.head[1]+s.crown[1]*mid,t)+lift*.7,lerpf(s.foot[2],s.head[2],t)+away*(mid*lerpf(s.bow[0],s.bow[1],t)+lift*.7))

func glazing(s,wide,t0,t1,lift,material,top_wide=-1.):
	var rows = []
	for i in 9:
		var row = []
		var reach = wide if top_wide<0. else lerpf(wide,top_wide,i/8.)
		for j in 17: row.append(lay(s,lerpf(-reach,reach,j/16.),lerpf(t0,t1,i/8.),lift))
		rows.append(row)
	return skin(rows,material)

# Wipers lying low on a sheet of glass, as pairs of points across and up it.
func wipers(s,runs):
	for run in runs:
		rod(lay(s,run[0],run[1],.016),lay(s,run[2],run[3],.014),.014,BLACK)
		block(lay(s,run[0],run[1],.016),Vector3(.035,.03,.04),mat(BLACK))

# Thin heater wires across a back window.
func heater(s,wide,count,color="5b4747"):
	for i in count:
		var t = lerpf(.14,.84,i/(count-1.))
		rod(lay(s,-wide,t,.016),lay(s,wide,t,.016),.0025,color)

# A point on the leaning glass beside the seats.
func beside(side,p,lift=0.):
	return Vector3(side*(remap(p[1],glass_foot[0],glass_head[0],glass_foot[1],glass_head[1])+lift),p[1],p[0])

# A line drawn around a window, or along part of it.
func bead(side,points,wide,high,lift,material,closed=false):
	var st = surface()
	st.set_smooth_group(-1)
	for i in range(0 if closed else 1,points.size()): bar(st,beside(side,points[i-1],lift),beside(side,points[i],lift),wide,high)
	return mesh_node(self,finish_mesh(st),material)

func roof_at(x,z):
	for i in range(1,roof.size()):
		if z<=roof[i][0] or i==roof.size()-1:
			var u = clampf(inverse_lerp(roof[i-1][0],roof[i][0],z),0.,1.)
			var f = x/(lerpf(roof[i-1][2],roof[i][2],u)+.006)
			return lerpf(roof[i-1][1],roof[i][1],u)+lerpf(roof[i-1][3],roof[i][3],u)*(1.-f*f)-.022*pow(absf(f),14.)

# Bow is how far the middle of the front and back edges stand out.
func build_roof(material,bow=[0.,0.]):
	var rows = []
	for i in roof.size():
		var part = roof[i]
		var t = float(i)/(roof.size()-1)
		var row = []
		for f in [-1.,-.985,-.93,-.7,-.35,0.,.35,.7,.93,.985,1.]:
			var x = f*(part[2]+.006)
			row.append(Vector3(x,part[1]+part[3]*(1.-f*f)-.022*pow(absf(f),14.),part[0]+(1.-f*f)*(bow[1]*smoothstep(.6,1.,t)-bow[0]*smoothstep(.4,0.,t))))
		rows.append(row)
	skin(rows,material)

# A seal, then dark glass that follows the roof.
func moonroof(half,from,to):
	var tint = bright("27333f",.06)
	tint.metallic = .55
	for part in [[0.,.004,mat(BLACK)],[.022,.007,tint]]:
		var rows = []
		for i in 9:
			var z = lerpf(from+part[0],to-part[0],i/8.)
			var row = []
			for j in 13:
				var x = lerpf(-half+part[0],half-part[0],j/12.)
				row.append(Vector3(x,roof_at(x,z)+part[1],z))
			rows.append(row)
		skin(rows,part[2])

# Rails along the roof on little feet, with bars across at the places given.
func rails(x,from,to,high,material,bars,bar_material):
	var st = surface()
	for side in [-1,1]:
		var path = [[from,.004],[from+.07,high*.75],[from+.2,high],[(from+to)*.5,high],[to-.2,high],[to-.07,high*.75],[to,.004]]
		for i in range(1,path.size()):
			var ends = [path[i-1],path[i]].map(func(p): return Vector3(side*x,roof_at(x,p[0])+p[1],p[0]))
			bar(st,ends[0],ends[1],.032,.024)
	mesh_node(self,finish_mesh(st),material)
	for z in bars:
		var y = roof_at(x,z)+high+.03
		rod(Vector3(-x-.02,y,z),Vector3(x+.02,y,z),.036,bar_material)
		for side in [-1,1]: block(Vector3(side*x,y-.02,z),Vector3(.05,.055,.075),mat(bar_material))

func pulls(places,size,material,cup="08080a"):
	for side in [-1,1]:
		for at in places:
			var x = out(at[0],at[1])
			block(Vector3(side*(x+.001),at[1]-.008,at[0]),Vector3(.012,size[1]*1.9,size[0]*1.06),mat(cup))
			block(Vector3(side*(x+.012),at[1]+.004,at[0]),Vector3(.026,size[1],size[0]),material)

# Mirrors in rounded shells, on a foot in the corner of the front window.
func mirrors(at,size,material,foot,glass="939ba3"):
	var caps = []
	for side in [-1,1]:
		var st = surface()
		var old
		for ring in [[-.57,.0],[-.55,.3],[-.42,.62],[-.2,.86],[.1,.98],[.42,1.],[.5,.95],[.46,.84]]:
			var loop = []
			for i in 24:
				var turn = TAU*i/24.
				var way = Vector2(cos(turn),sin(turn))
				way *= ring[1]*.5/pow(pow(absf(way.x),4.)+pow(absf(way.y),4.),.25)
				loop.append(Vector3(way.x*size.x,way.y*size.y,ring[0]*size.z))
			if old: for i in 24: quad(st,old[i-1],old[i],loop[i],loop[i-1])
			old = loop
		var shell = mesh_node(self,finish_mesh(st),material,Vector3(side*at.x,at.y,at.z))
		mesh_node(shell,box_mesh(Vector3(size.x*.86,size.y*.84,.01)),mat(glass),Vector3(0.,0.,size.z*.44))
		caps.append(shell)
		rod(Vector3(side*(at.x-size.x*.3),at.y-size.y*.25,at.z),beside(side,foot,.004),.045,BLACK)
	return caps

func flaps(places,size,color="111114",word="",ink="d9dbde"):
	for side in [-1,1]:
		for z in places:
			var flap = block(Vector3(side*(out(z,-.2)-size.x*.5-.012),-.2-size.y*.5,z),Vector3(size.x,size.y,.012),mat(color))
			flap.rotation.x = -.08
			if word and z>0.: lettering(word,Vector3(flap.position.x,flap.position.y-size.y*.3,z+.016),.00052,ink)

# Plates are made up, never a real one.
func plate(at,turn,words,ink="1a2841",paper="d8d6cb",stripe="3e6f86",tip=0.):
	var card = Node3D.new()
	add_child(card)
	card.position = at
	card.rotation = Vector3(tip,turn,0.)
	box(card,Vector3.ZERO,Vector3(.305,.152,.008),paper)
	box(card,Vector3(0,.058,.005),Vector3(.29,.022,.002),stripe)
	lettering(words,Vector3(0,-.012,.008),.00154*minf(1.,7./words.length()),ink).reparent(card,false)

func brake_light(at,size):
	third = box(self,at,size,"3a0f0d")
	return third

func animate():
	super.animate()
	if third: third.material_override = mat("fa2517",5.) if driver.braking else mat("3a0f0d")

# A tire, from its radius, half its width and the radius of the rim.
func rubber(wheel,side,radius,half,rim):
	var wall = radius-rim
	lathe([[-.84*half,rim-.006],[-half*1.02,rim+wall*.5],[-half*.9,radius-.014],[-half*.74,radius],
		[-half*.46,radius],[-half*.43,radius-.008],[-half*.38,radius-.008],[-half*.35,radius],
		[-half*.05,radius],[-half*.02,radius-.008],[half*.02,radius-.008],[half*.05,radius],
		[half*.35,radius],[half*.38,radius-.008],[half*.43,radius-.008],[half*.46,radius],
		[half*.74,radius],[half*.9,radius-.013],[half*1.01,rim+wall*.58],[half*1.04,rim+wall*.44],[half*1.02,rim+wall*.42],
		[half*1.03,rim+wall*.3],[half*.98,rim+wall*.1],[half*.9,rim-.004]],side,tire_rubber(radius),wheel)

# Spokes cut from one plate. Each row is a radius, half the width there and how
# far out it stands. Lean turns the outer end of each spoke.
func spokes(wheel,side,count,rows,material,deep=.03,offset=0.,lean=0.):
	var st = surface()
	st.set_smooth_group(-1)
	var x = Vector3.RIGHT*side
	for i in count:
		var ends = []
		for row in rows:
			var turn = TAU*i/count+offset+lean*(row[0]-rows[0][0])
			var away = Vector3(0,cos(turn),sin(turn))*row[0]+x*row[2]
			var around = Vector3(0,-sin(turn),cos(turn))*row[1]
			ends.append([away+around,away-around])
		for j in range(1,ends.size()):
			var a = ends[j-1]
			var b = ends[j]
			quad(st,a[0],a[1],b[1],b[0])
			for k in 2: quad(st,a[k],b[k],b[k]-x*deep,a[k]-x*deep)
	return mesh_node(wheel,finish_mesh(st),material)

func nuts(wheel,side,count,radius,x,size,color):
	for i in count:
		var turn = TAU*i/count
		box(wheel,Vector3(side*x,cos(turn)*radius,sin(turn)*radius),Vector3(size,size,size),color).rotation.x = turn

# Dark openings punched in a ring.
func holes(wheel,side,count,radius,x,tall,wide,color="050507"):
	for i in count:
		var turn = TAU*(i+.5)/count
		box(wheel,Vector3(side*x,cos(turn)*radius,sin(turn)*radius),Vector3(.006,tall,wide),color).rotation.x = turn
