extends RefCounted

# The 2005 Subaru Forester XS, without the turbo, unfortunately. The sources and
# the guesses are in docs/SIX_CARS.md. corolla.gd explains each number.
var name = "Forester"
var title = "2005 Subaru Forester XS"
var postcard = {"caption":"Above the snow line","ink":"2c4f9a","light":0,"route":"climb","at":1120.,"side":0.,"turn":0.,"yaw":146.,"high":1.15,"distance":8.,"aim":1.55,"fov":41.}

# Tall, but the flat engine sits low between the front wheels.
var mass = 1410.0
var inertia = Vector3(1980,2180,560)
var center_of_mass = Vector3(0.,0.,-.177)
var shell_size = Vector3(1.72,1.2,4.38)
var shell_height = .34
var hubs = [Vector3(-0.683,0,-1.2625), Vector3(0.683,0,-1.2625), Vector3(-0.678,0,1.2625), Vector3(0.678,0,1.2625)]
var wheel_offset = .065
var wheelbase = 2.525
var half_track = 0.748
var ride_height = 0.545
var stance = 0.575
var pull_height = .5

# Struts at all four corners, with long travel and a bar at each end.
var springs = [26790.,26790.,20210.,20210.]
var bump_damping = 2420.
var rebound_damping = 3000.
var damping = [1.,1.,.84,.84]
var spring_length = .39
var travel_limits = [.085,.41]
var bump_stop = 112000.
var load_limit = 11700.
var lean = [.03,.06]
var dive = .25

# 215/60R16 tires with some tread on them. Discs all round.
var tire_radius = .332
var tire_load = 3457.
var paved_grip = .98
var wheel_inertia = 1.3
var brakes = [1990.,1990.,1030.,1030.]
var parking_mask = 0b1100
var settle = .18

# Quick power steering.
var lock = .56
var lock_fade = .0104
var steer_in = 8.4
var steer_back = 5.1
var steer_back_fast = 2.

var air_drag = .5
var rolling_drag = 190.

# The EJ253, a 2.5 liter flat four. 165 hp at 5,600 rpm and 225 Nm at 4,000, and
# it pulls from nothing.
var torque = 225.
var torque_rpm = 3900.
var torque_fall = .0000052
var eager = .93
var vacuum = 60.
var vacuum_range = [1200.,4100.]
var breath = 5800.
var friction = 14.
var friction_per_rpm = .0046
var flywheel = .16
var idle_rpm = 700.
var idle_target = 750.
var idle_gain = .36
var idle_torque = 110.
var limiter = [6250.,6600.]

var crank_rpm = 230.
var crank_torque = 60.
var crank_time = [.5,1.]
var flare = 600.
var flare_fade = 1.

# Five speeds and all-wheel drive that never switches off. Coupling is the
# viscous unit inside the center differential, as in eagle.gd.
var driven = [0,1,2,3]
var four_wheel = false
var center_lock = false
var converter = {}
var coupling = 70.
var coupling_fade = 2.5
var ratios = [0.0,3.45,2.06,1.45,1.09,.78]
var reverse_ratio = 3.33
var final_drive = 4.11
var efficiency = .86
var play = .046
var clutch = 380.
var bite = [720.,940.,430.]
var shift_time = [.3,.14]
var shift_points = [2150.,2850.,1350.]

var voice = "res://scripts/cars/forester_voice.gd"

# Silver, bumpers and all.
var seat = Vector3(-.37,.77,-.02)
var body = "res://scripts/cars/forester_body.gd"
var dash = "res://scripts/cars/forester_dash.gd"
var paint = "9ca1a6"
var hood = ["75797f","b9bdc2","a5a9ae"]
var lamp = Vector3(.6,.2,-2.08)
var mirror = Vector3(0,.78,2.15)
var wheel_view = Vector3(-1.26,-.14,-.5)
var nose_view = Vector3(0,-.14,-2.36)
var tailpipe = Vector3(.55,-.3,2.2)
