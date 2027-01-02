extends "res://scripts/cabin.gd"

# Gauges and trim the later dashes share. Each dash sets its colors, then puts
# the pieces where they belong. The wheel stands in front, so nothing that
# matters goes below about 860.
var day = Color("e9ebe6")
var night = Color("cfeadb")
var ink = day
var needle = Color("ff4a2c")
# A St. Christopher on a cord, for travel. Cars that had one set this.
var saint = false
var swing = Vector2.ZERO
var pace = Vector2.ZERO
var was = Vector3.ZERO

func lit(): return game.headlights and wake>0.

# A smooth outline through a few points, for the hood over the gauges.
func outline(points):
	var curve = Curve2D.new()
	for i in points.size():
		var way = (points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)])/6.
		curve.add_point(points[i],-way,way)
	return curve.tessellate(4,3.)

func back_glass():
	if saint: pendant()

# It hangs from the mirror and lags behind whatever the car does.
func pendant():
	var dt = clampf(get_process_delta_time(),.001,.05)
	var v = car.linear_velocity
	var push = (v-was)/dt
	was = v
	if push.length()>30.: push = Vector3.ZERO
	var pull = Vector2(-push.dot(car.basis.x),push.dot(car.basis.z))/9.8
	# Two swings in step with the clock, a little drag, and never past the glass.
	for i in 2:
		pace += ((pull-swing)*42.-pace*1.5)*dt*.5
		swing += pace*dt*.5
	swing = swing.limit_length(.8)
	var top = Vector2(1243,203)
	var long = 128.*(1.+.08*swing.y)
	var hang = Vector2(sin(swing.x),cos(swing.x))
	var c = top+hang*long
	draw_line(top,c-hang*20.,Color("15130f"),2.2,true)
	draw_set_transform(c,-swing.x,Vector2(1.-.25*absf(swing.y),1.))
	var silver = Color("b9bcc0")*SHADE[game.mood.look]
	silver.a = 1.
	draw_arc(Vector2(0,-21),4.,0,TAU,14,silver,1.6,true)
	draw_set_transform(c,-swing.x,Vector2(.8,1.))
	draw_circle(Vector2.ZERO,19,silver.darkened(.35),true,-1,true)
	draw_circle(Vector2(-.6,-.8),17.4,silver,true,-1,true)
	draw_circle(Vector2.ZERO,14.6,silver.darkened(.22),true,-1,true)
	# A man with a staff and a child on his shoulder, worn nearly smooth.
	var worn = silver.lightened(.28)
	draw_line(Vector2(-1,10),Vector2(0,-2),worn,5.,true)
	draw_circle(Vector2(-1,-5),2.7,worn,true,-1,true)
	draw_circle(Vector2(4.5,-8),2.2,worn,true,-1,true)
	draw_line(Vector2(3.5,-5.5),Vector2(1,-1),worn,3.,true)
	draw_line(Vector2(-6.5,-8),Vector2(-5.5,11),worn,1.3,true)
	draw_set_transform(Vector2.ZERO)

func hand(c,r,angle,cap,color=needle,wide=3.8):
	var d = Vector2.from_angle(angle)
	draw_line(c-d*cap*1.15,c+d*r,Color(color,.16),wide*2.6,true)
	draw_line(c-d*cap*1.15,c+d*r,color,wide,true)
	draw_circle(c,cap,Color("131316"),true,-1,true)
	draw_arc(c,cap-1.,PI,TAU,20,Color("45464c"),1.3,true)

func at_value(d,value): return deg_to_rad(lerpf(d.from,d.to,value/d.top))

# A round dial. From and to are degrees, 0 to the right and clockwise. Top is
# the last number, step is between numbers, and each step has parts marks.
# Red starts a red line. Scale divides what is printed.
func dial(c,r,d):
	if lit(): glow(c,r+10.,d.get("light","9fe0c0"),.05)
	var count = int(round(d.top/d.step))*d.parts
	for i in count+1:
		var value = d.top*i/count
		var way = Vector2.from_angle(at_value(d,value))
		var big = i%int(d.parts)==0
		var col = Color("ff4a34") if value>=d.get("red",INF) else ink
		draw_line(c+way*(r-(r*.13 if big else r*.075)),c+way*r,col,2.8 if big else 1.4,true)
		if big and not value in d.get("skip",[]):
			var p = c+way*(r*(1.-d.get("inset",.28)))
			var px = int(d.get("px",20))
			label(p.x-30,p.y+px*.36,str(int(round(value/d.get("scale",1.)))),px,d.marked[value] if value in d.get("marked",{}) else ink,60)
	if d.has("red"): draw_arc(c,r-2.,at_value(d,d.red),at_value(d,d.top),20,Color("ff4a34"),4.,true)

# The kilometres inside a speedometer.
func metric(c,r,d,top,step,px=10,color=Color("8fb7c9")):
	for i in range(0 if d.get("zero",false) else 1,int(top/step)+1):
		var p = c+Vector2.from_angle(at_value(d,i*step/1.609344))*r
		label(p.x-16,p.y+px*.36,str(int(i*step)),px,color,32)

func mph(): return absf(car.speed)*2.23694

# A little gauge on an arc, with its marks and a red end.
func meter(c,r,from,to,at,marks,hot=-1):
	draw_arc(c,r,from,to,30,ink,1.6,true)
	for i in marks:
		var d = Vector2.from_angle(lerpf(from,to,i/(marks-1.)))
		draw_line(c+d*r*.82,c+d*r,Color("ff4a34") if i==hot else ink,2.6,true)
	hand(c,r*.86,lerpf(from,to,clampf(at,-.03,1.03)),maxf(5.,r*.13),needle,3.)

func minutes(): return game.mood.CLOCK[game.mood.look]+int(game.elapsed/60)

func clock_words():
	var m = minutes()
	return "%d:%02d"%[1+(int(m/60)-1)%12,m%60]

# A clock with hands. It keeps running with the key off.
func clock(c,r,px=17):
	if lit(): glow(c,r+8.,"9fe0c0",.05)
	for i in 12:
		var d = Vector2.from_angle(TAU*i/12.)
		draw_line(c+d*r*(.8 if i%3==0 else .88),c+d*r*.98,ink,2.6 if i%3==0 else 1.5,true)
	for part in [[12,-PI/2],[3,0.],[6,PI/2],[9,PI]]:
		var p = c+Vector2.from_angle(part[1])*r*.63
		label(p.x-16,p.y+px*.36,str(part[0]),px,ink,32)
	var m = minutes()
	hand(c,r*.5,TAU*(m/720.-.25),r*.08,needle,4.4)
	hand(c,r*.8,TAU*(m/60.-.25),r*.08,needle,3.)

func odometer(x,y,from,digits=6,px=14,paper="040405"):
	var odo = str(from+int(game.metres()/1609.344)).pad_zeros(digits)
	panel(x-3,y-px-1,digits*px*.82+6,px+6,paper,2)
	for i in digits: label(x+i*px*.82,y,odo[i],px,ink,px*.82)

# The gear letters in a row. A lit square sits behind the one you are in.
func selector(x,y,letters,wide=36,high=26,paper="040405",on="e8a04a"):
	panel(x-5,y-4,letters.size()*wide+10,high+8,paper,4)
	var now = car.unit.box.lever(car) if car.unit.box else ""
	# The top gear by hand is the same as D.
	if now not in letters: now = "D"
	for i in letters.size():
		var here = letters[i]==now
		if here: panel(x+i*wide,y,wide,high,Color(on) if wake>0. else Color(on).darkened(.65),3)
		label(x+i*wide,y+high*.76,letters[i],int(high*.75),Color("1a0f05") if here else Color("9a9d9b"),wide)

func telltales(x,y):
	if car.rear_locked: label(x,y,"BRAKE",14,Color("ff5440"),76)
	warning(x,y+20)
	if game.headlights: label(x,y-20,"HIGH" if game.high_beam else "LIGHTS",13,Color("7fcaff" if game.high_beam else "8ce6ab"),76)

func knob(c,r,turn,color="2c2e33",mark="f2f2ee"):
	draw_circle(c,r+3.,Color("08080a"),true,-1,true)
	draw_circle(c,r,vinyl(color),true,-1,true)
	draw_arc(c,r-1.,PI*1.05,PI*1.9,30,vinyl(color).lightened(.3),1.6,true)
	var d = Vector2.from_angle(turn)
	draw_line(c+d*r*.35,c+d*r*.9,Color(mark),2.6,true)

# The heater and fan, shared because they all do the same three things.
func heater_knobs(y,xs,r=22):
	knob(Vector2(xs[0],y),r,deg_to_rad(-210.+60.*game.heat))
	knob(Vector2(xs[1],y),r,deg_to_rad(-90.))
	knob(Vector2(xs[2],y),r,deg_to_rad(-30.))

# The top of the steering wheel, as bands of radius, color and width.
func rim(bands,stretch=1.18):
	draw_set_transform_matrix(Transform2D(0.,Vector2(stretch,1.),0.,wheel))
	for band in bands: draw_arc(Vector2.ZERO,band[0],PI,TAU,155,vinyl(band[1]),band[2],true)
	draw_set_transform(Vector2.ZERO)

# Draw on the face of the wheel, so it turns with your hands.
func on_wheel(stretch=1.18):
	draw_set_transform_matrix(Transform2D(0.,Vector2(stretch,1.),0.,wheel)*Transform2D(-car.steer*12.,Vector2.ZERO))

func off_wheel(): draw_set_transform(Vector2.ZERO)

func padded(points,color,border,shrink=Vector2(.95,.94)):
	poly(points,vinyl(color))
	draw_polyline(PackedVector2Array(points+[points[0]]),vinyl(border),2.2,true)
	var mid = Vector2.ZERO
	for p in points: mid += p/points.size()
	poly(points.map(func(p): return mid+(p-mid)*shrink),vinyl(color).darkened(.13))

# Soft light from the sky, fading down the dash.
func shade(from=640,rows=9):
	for i in rows: panel(0,from+i*(900-from)/float(rows),1600,(900-from)/float(rows),Color(.04,.04,.055,.045*(i+1)))
