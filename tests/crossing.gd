extends SceneTree

# Drive the highway under each look, with traffic, road sound triggers and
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
	begin.call_deferred()

func begin():
	car.reset(-70.)
	game.traffic = 400.
	samples = 0
	peak_error = 0.
	closest = INF
	contacts = [0,0]
	visited.clear()

func _physics_process(_dt):
	samples += 1
	if samples<100: return false
	var s = -car.position.z
	var target = car.to_local(road.point(s+11,1.85,.51))
	car.test_steer = clampf(4.9*target.x/target.length_squared()*(1+.014*car.speed*car.speed)/.53,-1,1)
	car.test_gas = clampf((21-car.speed)*.45,0,1)
	peak_error = maxf(peak_error,abs(road.offset(car.position)-1.85))
	closest = minf(closest,car.position.distance_to(game.other.position))
	game.mode = clampi(int((s+70.)/72.),0,6)
	visited[game.mode] = true
	game.high_beam = s>200 and s<330
	if s>465. or samples>6000:
		print(game.mood.LOOKS[stage]," • max lane error ",peak_error," m, closest pass ",closest," m, seam hits ",contacts," cameras ",visited.size())
		if s<465. or peak_error>1.3 or closest>5.0 or contacts!=[5,5] or visited.size()!=7: failed=true
		stage += 1
		if stage==3:
			quit(1 if failed else 0)
			return false
		game.mood.cycle(game.coast)
		begin()
	return false
