extends SceneTree

# Compare identical inputs and starting speeds across both landscapes.
var road = preload("res://scripts/road.gd").new()
var car = preload("res://scripts/drive.gd").new()
var failed = false
var file: FileAccess

func _initialize():
	root.add_child(car)
	car.setup(road)
	car.test_driver = true
	run.call_deferred()

func run():
	file = FileAccess.open("/private/tmp/camber-contact.csv",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	var columns = ["drive","action","seconds","speed_mps","rpm","gear"]
	for name in ["fl","fr","rl","rr"]: columns.append_array([name+"_slip_mps",name+"_travel_mm"])
	file.store_csv_line(columns)
	for ground in [false,true]:
		if ground: road.terrain = preload("res://scripts/ground.gd").new(road)
		if ground: car.setup(road)
		for action in ["coast","downshift","lift","gravel_stop"]:
			await compare(action,ground)
	file.close()
	quit(1 if failed else 0)

func aim(lane,branch):
	var ahead = road.point(-car.position.z+8.,lane)
	if branch: ahead = branch.point(branch.curve.get_closest_offset(car.position)+7.)
	var to = car.to_local(ahead)
	car.test_steer = clampf(4.9*to.x/to.length_squared()*(1.+.014*car.speed*car.speed)/.53,-1.,1.)

func compare(action,ground):
	var gravel = action=="gravel_stop"
	var branch = road.terrain.fork if ground and gravel else null
	var lane = 5.12 if gravel else 1.85
	car.test_gas = 0.
	car.test_brake = 0.
	car.test_steer = 0.
	car.automatic = true
	if branch: car.place(Transform3D(branch.frame(32.),branch.point(32.)))
	else: car.reset(312. if gravel else (67. if action=="lift" else 12.),lane)
	for i in 50: await physics_frame
	var target = 7. if gravel else 13.
	for tick in 1300:
		aim(lane,branch)
		car.test_gas = clampf((target+.92-car.speed)*.7,0.,1.)
		await physics_frame
		if car.speed>=target: break
	var entry = car.speed
	if absf(entry-target)>.3 or car.parked: failed = true
	car.automatic = false
	car.test_gas = 0.
	match action:
		"downshift": car.shift(1)
		"coast": car.shift(0)
		"gravel_stop": car.test_brake = 1.
	var distance = 0.
	var peak = 0.
	for tick in 360:
		aim(lane,branch)
		var before = car.wheel_angles.duplicate()
		await physics_frame
		if car.parked or car.pending_pose: failed = true
		distance += absf(car.speed)/120.
		peak = maxf(peak,car.rpm)
		if tick%12!=0: continue
		var row = ["ground" if ground else "mile",action,"%.3f"%((tick+1)/120.),"%.3f"%car.speed,str(roundi(car.rpm)),str(car.gear)]
		for i in 4:
			# Infer rolling slip from rendered tread rotation on both versions.
			var tread = angle_difference(before[i],car.wheel_angles[i])*.29*120.
			var v = car.linear_velocity+car.angular_velocity.cross(car.basis*(car.spec.hubs[i]+Vector3.DOWN*.48))
			var heading = -car.basis.z.rotated(car.basis.y,-car.wheel_steer(i))
			row.append_array(["%.3f"%(tread-v.dot(heading)),"%.1f"%(car.travel[i]*1000.)])
		file.store_csv_line(row)
	print("ground " if ground else "mile ",action," %.2f -> %.2f m/s, %.2f m, peak %.0f rpm"%[entry,car.speed,distance,peak])
	if gravel and absf(car.speed)>.18: failed = true
