extends RefCounted

# The 1982 Volvo 240 DL wagon. A brick with a turning circle a taxi would envy.
# The sources and the guesses are in docs/SIX_CARS.md. corolla.gd explains each
# number.
var name = "240"
var title = "1982 Volvo 240 DL Wagon"
var postcard = {"caption":"First snow on The Climb","ink":"2f6d8f","light":2,"route":"climb","at":1050.,"side":0.,"turn":0.,"yaw":-38.,"high":1.5,"distance":8.6,"aim":1.55,"fov":40.}

# Upright and honest, with its weight split almost evenly.
var mass = 1380.0
var inertia = Vector3(2240,2470,520)
var center_of_mass = Vector3(0.,0.,-.026)
var shell_size = Vector3(1.7,1.1,4.72)
var shell_height = .28
var hubs = [Vector3(-0.645,0,-1.32), Vector3(0.645,0,-1.32), Vector3(-0.625,0,1.32), Vector3(0.625,0,1.32)]
var wheel_offset = .065
var wheelbase = 2.64
var half_track = 0.71
var ride_height = 0.508
var stance = 0.538
var pull_height = .5

# Struts in front, a live axle on coils behind and a bar at each end. Tall and
# softly sprung, so it heels over and then hangs on.
var springs = [21550.,21550.,20710.,20710.]
var bump_damping = 2050.
var rebound_damping = 2560.
var damping = [1.,1.,.82,.82]
var spring_length = .38
var travel_limits = [.08,.385]
var bump_stop = 110000.
var load_limit = 11500.
var lean = [-.04,.06]
var dive = .3

# 185R14 tires, and discs all round.
var tire_radius = .318
var tire_load = 3383.
var paved_grip = .9
var wheel_inertia = 1.15
var brakes = [1870.,1870.,970.,970.]
var parking_mask = 0b1100
var settle = .18

# The front wheels turn a very long way.
var lock = .66
var lock_fade = .0112
var steer_in = 7.4
var steer_back = 4.8
var steer_back_fast = 2.

var air_drag = .58
var rolling_drag = 175.

# The B21F, a 2.1 liter iron four with fuel injection. About 105 hp, and in no
# hurry to find them.
var torque = 160.
var torque_rpm = 3000.
var torque_fall = .0000055
var eager = 1.07
var vacuum = 52.
var vacuum_range = [1150.,3800.]
var breath = 5300.
var friction = 14.
var friction_per_rpm = .005
var flywheel = .19
var idle_rpm = 800.
var idle_target = 850.
var idle_gain = .34
var idle_torque = 100.
var limiter = [5550.,5900.]

var crank_rpm = 210.
var crank_torque = 66.
var crank_time = [.7,1.1]
var flare = 560.
var flare_fade = 1.

# The BW55, three speeds and a converter that never locks. beretta.gd explains
# the numbers.
var driven = [2,3]
var four_wheel = false
var center_lock = false
var converter = {
	"capacity":.0037, "stall":2., "engage":.5,
	"up":[[1700.,3200.],[1800.,3050.]], "down":[3.2,7.4],
	"kick":[3200.,4100.], "wait":.24, "lock":999., "clutch":0.,
}
var ratios = [0.0,2.45,1.45,1.]
var reverse_ratio = 2.21
var final_drive = 3.91
var efficiency = .86
var play = .046
var clutch = 300.
var bite = [800.,1040.,600.]
var shift_time = [.42,.42]
var shift_points = [1650.,3350.,900.]

var voice = "res://scripts/cars/volvo240_voice.gd"

# Ivory over a tan cabin.
var seat = Vector3(-.37,.7,-.02)
var body = "res://scripts/cars/volvo240_body.gd"
var dash = "res://scripts/cars/volvo240_dash.gd"
var paint = "e4d8ae"
var hood = ["a69c7c","eee5c3","ded4b0"]
var lamp = Vector3(.6,.17,-2.2)
var mirror = Vector3(0,.7,2.3)
var wheel_view = Vector3(-1.24,-.16,-.5)
var nose_view = Vector3(0,-.16,-2.5)
var tailpipe = Vector3(-.5,-.27,2.43)
