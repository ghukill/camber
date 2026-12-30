extends RefCounted

const MILE = 1609.344
var distances := PackedFloat32Array([0.0])
var finish := 0.0

func _init():
	for i in 1610:
		var d = center(i).distance_to(center(i + 1))
		distances.push_back(distances[i] + d)
		if distances[-1] >= MILE:
			finish = i + (MILE - distances[i]) / d
			break

func distance(s):
	var i = clampi(floori(s), 0, distances.size()-2)
	return lerpf(distances[i], distances[i+1], s-i)

func x(s):
	return 36*sin(s/104.0) - 13*cos(s/53.0) + 5*sin(s/39.0)

func y(s):
	return 36 - 0.016*s + 3.1*cos(s/108.0) - 1.6*sin(s/62.0)

func center(s):
	return Vector3(x(s), y(s), -s)

func direction(s):
	return (center(s+0.25)-center(s-0.25)).normalized()

func frame(s):
	return Basis.looking_at(direction(s))

func turnout(s):
	var d = min(abs(s-348), abs(s-1090))
	return 1.0 - smoothstep(22,55,d)

func edge(s):
	return 5.2 + 7.5*turnout(s)

func offset(p):
	return (p.x-x(-p.z))*frame(-p.z).x.x

func height(p):
	var s = -p.z
	var t = offset(p)
	var gravel = smoothstep(4.1,4.8,abs(t))
	return y(s)-0.017*abs(t)+gravel*(0.012*sin(s*4.1)+0.017*cos(p.x*5.2+s*2.5))

func point(s,t=0.0,h=0.0):
	var p = center(s)
	p.x += t/frame(s).x.x
	p.y = height(p)+h
	return p
