extends SceneTree

var car = preload("res://scripts/drive.gd").new()
var road = preload("res://scripts/road.gd").new()
var ticks = 0
var error = 0.0
var highest = 1
func _initialize():
	root.add_child(car)
	car.setup(road)
	car.test_driver = true

func _physics_process(_dt):
	ticks += 1
	var s = -car.position.z
	if ticks < 120: return false
	var target = car.to_local(road.point(s+11,1.85,.51))
	car.test_steer = clampf(4.9*target.x/target.length_squared()*(1+.014*car.speed*car.speed)/.53,-1,1)
	car.test_gas = clampf((22-car.speed)*.45,0,1)
	error = max(error,abs(road.offset(car.position)-1.85))
	highest = max(highest,car.gear)
	if ticks%1200 == 0: print(s," speed ",car.speed," gear ",car.gear," error ",error)
	if car.finished or ticks > 15000:
		print("Finished ",car.finished," max deviation ",error," highest gear ",highest)
		quit(0 if car.finished and error < 1.3 and highest>=3 else 1)
	return false
