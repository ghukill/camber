extends SceneTree

# Drive the length of the highway on the throttle, shift assist on.
var car = preload("res://scripts/drive.gd").new()
var road = preload("res://scripts/road.gd").new()
var ticks = 0
var error = 0.0
var highest = 1
func _initialize():
	road.terrain = preload("res://scripts/ground.gd").new(road)
	root.add_child(car)
	car.setup(road)
	car.test_driver = true
	car.reset(-70.)

func _physics_process(_dt):
	ticks += 1
	var s = -car.position.z
	if ticks < 120: return false
	var target = car.to_local(road.point(s+11,1.85,.51))
	car.test_steer = clampf(4.9*target.x/target.length_squared()*(1+.014*car.speed*car.speed)/.53,-1,1)
	car.test_gas = clampf((22-car.speed)*.45,0,1)
	error = max(error,abs(road.offset(car.position)-1.85))
	highest = max(highest,car.gear)
	if s>465. or ticks > 6000:
		var ok = s>465. and error<1.3 and highest>=3
		print("PASS " if ok else "FAIL ","End of the pavement at %.0f mph, %.2f m off line, highest gear %d" % [car.speed*2.237,error,highest])
		quit(0 if ok else 1)
	return false
