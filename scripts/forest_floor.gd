extends "res://scripts/art.gd"

var rng = RandomNumberGenerator.new()

func vertex(st,p,color,flex=0.):
	st.set_color(color)
	st.set_uv(Vector2(0.,flex))
	st.add_vertex(p)

func sword_fern():
	var st = surface()
	for i in 10:
		var d = Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
		var across = d.cross(Vector3.UP)
		var length = rng.randf_range(.38,.91)
		var height = rng.randf_range(.42,.75)
		var prev = Vector3.ZERO
		for j in range(1,10):
			var u = j/9.
			var stem = d*length*u+Vector3.UP*(height*sin(2.1*u)-.23*length*u*u)
			var leaf = Color(.034,.095,.024).lerp(Color(.15,.245,.056),u*rng.randf_range(.38,1.))
			for side in [-1,1]:
				var wing = across*side
				var tip = stem + wing*.112*sin(PI*u)+d*.064-Vector3.UP*.026
				vertex(st,prev-wing*.007,leaf,u-.11)
				vertex(st,tip,leaf,u)
				vertex(st,stem+wing*.007,leaf,u)
			prev = stem
	return finish_mesh(st)

func boulder(layered):
	var st = surface()
	var prev = []
	var sides = 11
	for level in 5:
		var ring = []
		for i in sides:
			var d = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/sides)
			var radius = [.64,1.,.83,.55,.0][level]*rng.randf_range(.77,1.24)
			var h = [-.72,-.16,.25,.56,.64][level]
			if level!=4: h += rng.randf_range(-.12,.12)
			ring.append(d*radius+Vector3.UP*h+Vector3.RIGHT*h*.24)
		if level:
			for i in sides:
				var rock = Color(.095,.091,.084) if layered else Color(.055,.069,.072)
				if level==1: rock *= .55
				var moss = Color(.081,.119,.027)*rng.randf_range(.55,1.23)
				var color = moss if level==4 or (level==3 and rng.randf()<.44) else rock*rng.randf_range(.78,1.12)
				for p in [prev[i-1],prev[i],ring[i],prev[i-1],ring[i],ring[i-1]]:
					vertex(st,p,color)
		prev = ring
	return finish_mesh(st)
