extends RefCounted

var file: FileAccess
var elapsed = 0.
var path = ""

func toggle():
	if file:
		file.close()
		file = null
		return false
	path = "user://corolla-%d-%d.csv"%[int(Time.get_unix_time_from_system()),Time.get_ticks_usec()]
	file = FileAccess.open(path,FileAccess.WRITE)
	if not file: return false
	elapsed = 0.
	var names = ["seconds","speed_mps","rpm","gear","throttle","brake","steer_rad","clutch_nm","wetness"]
	for tire in ["fl","fr","rl","rr"]:
		for field in ["rad_s","slip_mps","side_mps","travel_mm","load_n","grip"]:
			names.append(tire+"_"+field)
	file.store_csv_line(names)
	print("Camber recording ",ProjectSettings.globalize_path(path))
	return true

func sample(car,dt,brake):
	var u = car.unit
	var row = [elapsed,car.speed,car.rpm,car.gear,car.throttle,brake,car.steer,u.clutch_nm,u.wetness]
	for i in 4:
		row.append_array([u.omega[i],u.slip[i],u.cross_speed[i],car.travel[i]*1000.,car.wheel_load[i],car.tire_grip(i)])
	file.store_csv_line(PackedStringArray(row))
	elapsed += dt
