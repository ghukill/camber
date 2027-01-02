extends RefCounted

# The 2022 Volkswagen Tiguan SEL R-Line. The quiet, modern one. The sources and
# the guesses are in docs/SIX_CARS.md. corolla.gd explains each number.
var name = "Tiguan"
var title = "2022 Volkswagen Tiguan SEL R-Line"
var postcard = {"caption":"Nowhere to be till Monday","ink":"3d5a73","light":2,"route":"fork","at":711.,"side":2.6,"turn":219.,"yaw":144.,"high":1.5,"distance":8.2,"aim":1.5,"fov":41.}

# Heavy, and it hides it well.
var mass = 1749.0
var inertia = Vector3(2760,3040,800)
var center_of_mass = Vector3(0.,0.,-.2)
var shell_size = Vector3(1.82,1.25,4.64)
var shell_height = .38
var hubs = [Vector3(-0.725,0,-1.395), Vector3(0.725,0,-1.395), Vector3(-0.725,0,1.395), Vector3(0.725,0,1.395)]
var wheel_offset = .065
var wheelbase = 2.79
var half_track = 0.79
var ride_height = 0.555
var stance = 0.585
var pull_height = .5

# Struts in front, four links behind and a bar at each end, all quite firm.
var springs = [33670.,33670.,25430.,25430.]
var bump_damping = 3150.
var rebound_damping = 3900.
var damping = [1.,1.,.88,.88]
var spring_length = .375
var travel_limits = [.09,.38]
var bump_stop = 139000.
var load_limit = 14600.
var lean = [-.06,-.04]
var dive = .16

# 255/40R20 tires. Big discs all round.
var tire_radius = .355
var tire_load = 4288.
var paved_grip = 1.07
var wheel_inertia = 1.7
var brakes = [2640.,2640.,1370.,1370.]
var parking_mask = 0b1100
var settle = .18

# Electric power steering, quick and light.
var lock = .55
var lock_fade = .01
var steer_in = 9.
var steer_back = 5.6
var steer_back_fast = 2.

var air_drag = .47
var rolling_drag = 200.

# The EA888, 2.0 liters and a small, eager turbo. 184 hp at 6,000 rpm and 300 Nm
# from under 2,000.
var torque = 300.
var torque_rpm = 2700.
var torque_fall = .0000072
var eager = .87
# As in volvo940.gd. This one hardly makes you wait.
var turbo = {"off":.66, "wake":1050., "full":1800., "lag":.16, "drop":.1}
var vacuum = 62.
var vacuum_range = [1100.,4200.]
var breath = 5600.
var friction = 14.
var friction_per_rpm = .0044
var flywheel = .17
var idle_rpm = 700.
var idle_target = 740.
var idle_gain = .4
var idle_torque = 125.
var limiter = [6250.,6550.]

var crank_rpm = 260.
var crank_torque = 75.
var crank_time = [.35,1.]
var flare = 420.
var flare_fade = 1.

# Eight speeds. The lockup clutch works from third, so it feels tied to the road.
# The rear axle is brought in by a clutch, coupling in eagle.gd. beretta.gd
# explains the rest.
var driven = [0,1,2,3]
var four_wheel = false
var center_lock = false
var converter = {
	"capacity":.0058, "stall":1.85, "engage":.35,
	"up":[[1750.,4350.],[1700.,4300.],[1700.,4250.],[1700.,4200.],[1700.,4150.],[1700.,4000.],[1750.,3900.]],
	"down":[1.9,3.7,6.2,9.2,11.2,13.8,17.],
	"kick":[4400.,4700.,4800.,4800.,4700.,4600.,4400.], "wait":.16,
	"from":3, "lock":7., "clutch":380.,
}
var coupling = 120.
var coupling_fade = 3.
var ratios = [0.0,5.59,3.14,1.95,1.43,1.21,1.,.82,.67]
var reverse_ratio = 4.0
var final_drive = 3.45
var efficiency = .86
var play = .046
var clutch = 300.
var bite = [800.,1040.,600.]
var shift_time = [.2,.2]
var shift_points = [1650.,3350.,900.]

var voice = "res://scripts/cars/tiguan_voice.gd"

# Dark metallic gray.
var seat = Vector3(-.39,.84,-.08)
var body = "res://scripts/cars/tiguan_body.gd"
var dash = "res://scripts/cars/tiguan_dash.gd"
var paint = "4a4f56"
var hood = ["2f3338","6a7078","555b62"]
var lamp = Vector3(.66,.17,-2.18)
var mirror = Vector3(0,.84,2.3)
var wheel_view = Vector3(-1.34,-.13,-.56)
var nose_view = Vector3(0,-.13,-2.48)
var tailpipe = Vector3(.6,-.33,2.36)
