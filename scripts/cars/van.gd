extends RefCounted

# The 1979 Chevrolet panel van the player grew up with. Long, tall and empty, with
# an enormous engine in the front seat. The sources and the guesses are in
# docs/SIX_CARS.md. corolla.gd explains each number.
var name = "Chevy Van"
var title = "1979 Chevrolet Chevy Van"
var postcard = {"caption":"The long way home","ink":"b8862c","light":0,"route":"highway","at":178.,"side":5.6,"turn":0.,"yaw":-148.,"high":1.5,"distance":9.6,"aim":1.75,"fov":43.}

# Two tons, and half of it higher than you would like.
var mass = 1930.0
var inertia = Vector3(3900,4150,1180)
var center_of_mass = Vector3(0.,.1,-.095)
var shell_size = Vector3(1.98,1.62,5.05)
var shell_height = .58
var hubs = [Vector3(-0.815,0,-1.5875), Vector3(0.815,0,-1.5875), Vector3(-0.8,0,1.5875), Vector3(0.8,0,1.5875)]
var wheel_offset = .065
var wheelbase = 3.175
var half_track = 0.88
var ride_height = 0.56
var stance = 0.59
var pull_height = .5

# Coils and control arms in front, leaf springs behind. Nothing in it was ever in
# a hurry to settle.
var springs = [27850.,27850.,24690.,24690.]
var bump_damping = 2500.
var rebound_damping = 3050.
var damping = [1.,1.,.8,.8]
var spring_length = .42
var travel_limits = [.085,.43]
var bump_stop = 154000.
var load_limit = 16100.
var lean = [-.08,.16]
var dive = .24

# 225/75R15 tires on rally wheels. Discs in front, drums behind.
var tire_radius = .35
var tire_load = 4732.
var paved_grip = .84
var wheel_inertia = 1.9
var brakes = [2870.,2870.,1490.,1490.]
var parking_mask = 0b1100
var settle = .18

# Recirculating ball, lots of it, and light as a feather.
var lock = .56
var lock_fade = .0092
var steer_in = 6.2
var steer_back = 4.3
var steer_back_fast = 2.

var air_drag = 1.15
var rolling_drag = 260.

# The 350, a 5.7 liter V8 with a four-barrel carburetor. About 165 hp at 3,800 rpm
# and 350 Nm at 2,400. It hardly notices the van.
var torque = 352.
var torque_rpm = 2300.
var torque_fall = .000021
var eager = 1.02
var vacuum = 105.
var vacuum_range = [850.,3000.]
var breath = 4300.
var friction = 27.
var friction_per_rpm = .0085
var flywheel = .3
var idle_rpm = 600.
var idle_target = 640.
var idle_gain = .9
var idle_torque = 210.
var limiter = [4650.,4950.]

var crank_rpm = 180.
var crank_torque = 125.
var crank_time = [1.1,1.6]
var flare = 480.
var flare_fade = 1.

# The Turbo Hydra-matic 350, three speeds, worked from the steering column. The
# converter never locks. beretta.gd explains the numbers.
var driven = [2,3]
var four_wheel = false
var center_lock = false
var converter = {
	"capacity":.0108, "stall":2., "engage":.5,
	"up":[[1350.,2850.],[1400.,2750.]], "down":[3.,7.2],
	"kick":[2900.,3800.], "wait":.24, "lock":999., "clutch":0.,
}
var ratios = [0.0,2.52,1.52,1.]
var reverse_ratio = 2.07
var final_drive = 3.08
var efficiency = .86
var play = .046
var clutch = 300.
var bite = [800.,1040.,600.]
var shift_time = [.42,.42]
var shift_points = [1650.,3350.,900.]

var voice = "res://scripts/cars/van_voice.gd"

# Charcoal that goes blue under a gray sky. You sit up over the front wheels.
var seat = Vector3(-.5,1.02,-.86)
var body = "res://scripts/cars/van_body.gd"
var dash = "res://scripts/cars/van_dash.gd"
var paint = "3a4a5a"
var hood = ["242d37","576a7b","445362"]
var lamp = Vector3(.74,.13,-2.3)
var mirror = Vector3(0,1.15,2.6)
var wheel_view = Vector3(-1.5,-.1,-.66)
var nose_view = Vector3(0,-.1,-2.6)
var tailpipe = Vector3(.72,-.36,2.5)
