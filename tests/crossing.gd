extends SceneTree

# Exercise each look in a running mile, with traffic, road sound triggers and
# all seven cameras. Fast-forward by choosing a lower fixed render rate.
var game
var road
var car
var stage = 0
var samples = 0
var contacts = [0,0]
var closest = INF
var peak_error = 0.
var visited = {}
var failed = false

func _initialize():
	game = preload("res://mile.tscn").instantiate()
	root.add_child(game)
	road = game.road
	car = game.car
	car.test_driver = true
	car.seam_crossed.connect(func(axle,_speed): contacts[axle]+=1)
	# Cross in the wooded fog bank.
	game.traffic = 436.

func _physics_process(_dt):
	samples += 1
	if samples<100: return false
	var s = -car.position.z
	var target = car.to_local(road.point(s+11,1.85,.51))
	car.test_steer = clampf(4.9*target.x/target.length_squared()*(1+.014*car.speed*car.speed)/.53,-1,1)
	car.test_gas = clampf((21-car.speed)*.45,0,1)
	peak_error = maxf(peak_error,abs(road.offset(car.position)-1.85))
	closest = minf(closest,car.position.distance_to(game.other.position))
	game.mode = int(s/104.)%7
	visited[game.mode] = true
	game.high_beam = s>440 and s<690
	if car.finished or samples>15000:
		print(game.mood.LOOKS[stage]," • max lane error ",peak_error," m, closest pass ",closest," m, seam hits ",contacts," cameras ",visited.size())
		if not car.finished or peak_error>1.3 or closest>5.0 or contacts!=[14,14] or visited.size()!=7: failed=true
		stage += 1
		if stage==3:
			quit(1 if failed else 0)
			return false
		game.mood.cycle(game.coast)
		game.traffic = 436.
		game.coast.ferry.travel = 0.
		car.reset(0)
		samples = 0
		peak_error = 0.
		closest = INF
		contacts = [0,0]
		visited.clear()
	return false
