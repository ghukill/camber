extends "res://scripts/branch.gd"

# Start a side road tangent to the chosen side of its parent. Leave the
# parent bed intact, blending material and grade across its outer shoulder.
var junction: float
var mouth: float
func _init(parent,station,side,knots):
	super()
	junction = station
	mouth = parent.half_width(station,side)
	var nodes = [parent.point(station)]
	for k in knots: nodes.append(Vector3(k.x,k.y,-k.z))
	curve.bake_interval = .5
	for i in nodes.size():
		var tangent: Vector3
		if i==0: tangent = parent.frame(station).x*side*7.
		elif i==nodes.size()-1: tangent = (nodes[i]-nodes[i-1])/3.
		else: tangent = (nodes[i+1]-nodes[i-1])/6.
		curve.add_point(nodes[i],-tangent,tangent)
	length = curve.get_baked_length()
	widths.max_value = 20.
	widths.add_point(Vector2(0.,5.))
	for i in knots.size():
		widths.add_point(Vector2(curve.get_closest_offset(nodes[i+1])/length,knots[i].w))

func half_width(d,_side=0.):
	return .5*widths.sample(d/length)+2.8*(1.-smoothstep(2.,11.,d))

func stamp(land,road,i,p,center,d,offset,width,edge):
	if d<mouth-.6: return
	var layer = land.layers[i]
	var blend = smoothstep(mouth-.6,mouth+5.,d)*(1.-smoothstep(.35,REACH-width-.38,edge))
	p.y = lerpf(p.y,bed(road,p,center,d,offset),blend)
	land.vertices[i] = p
	var strength = smoothstep(mouth-.52,mouth+.45,d)*(1.-smoothstep(-.24,.67,edge))
	var mat = mixture(d,offset)
	layer.g = lerpf(layer.g,mat.x,strength)
	layer.b = lerpf(layer.b,mat.y,strength)
	layer.r = lerpf(layer.r,shade(d),blend)
	layer.a = lerpf(layer.a,1.,strength)
	land.layers[i] = layer
	land.set_soil(i,mat.z*strength,mat.w*strength)

# Grass, gravel, packed earth, needles. Mud uses part of the earth weight.
func mixture(_d,_offset):
	return Vector4(0.,1.,0.,0.)
