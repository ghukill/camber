extends RefCounted

# The 1989 Toyota Camry LE All-Trac, black, with the moonroof. Sizes, weight
# and power are from the 1988 brochure for the same car. See docs/CAMRY.md.
# corolla.gd explains each number. This one always drives all four wheels.
var name = "Camry"
var title = "1989 Toyota Camry LE All-Trac"
var postcard = {"caption":"Moonrise at the turnout","ink":"2f7f8c","light":0,"route":"fork","at":711.,"side":2.6,"turn":219.,"yaw":140.,"high":1.9,"distance":7.8,"aim":1.35,"fov":42.}

# Low and wide beside the Corolla, with a driveshaft and a second axle to carry.
var mass = 1410.
var inertia = Vector3(1990,2190,680)
var center_of_mass = Vector3(0.,0.,-.2)
var shell_size = Vector3(1.7,1.04,4.46)
var shell_height = .25
var hubs = [Vector3(-.673,0,-1.3), Vector3(.673,0,-1.3), Vector3(-.658,0,1.3), Vector3(.658,0,1.3)]
var wheel_offset = .065
var wheelbase = 2.601
var half_track = .738
var ride_height = .49
var stance = .521
var pull_height = .5

# Struts and a sway bar at both ends. Softer than the Corolla, better damped
# than the Eagle.
var springs = [26750.,26750.,19650.,19650.]
var bump_damping = 2280.
var rebound_damping = 2850.
var damping = [1.,1.,.82,.82]
var spring_length = .37
var travel_limits = [.08,.375]
var bump_stop = 112000.
var load_limit = 11700.
var lean = [-.08,-.02]
var dive = .25

# 185/70R14 all-season tires. Vented discs in front, drums behind.
var tire_radius = .3
var tire_load = 3458.
var paved_grip = .97
var wheel_inertia = 1.1
var brakes = [1800.,1800.,935.,935.]
var parking_mask = 0b1100
var settle = .18

# Variable-assist rack and pinion.
var lock = .54
var lock_fade = .0103
var steer_in = 8.1
var steer_back = 5.
var steer_back_fast = 2.

var air_drag = .43
var rolling_drag = 180.

# The 2.0 liter twin cam, 115 hp at 5,200 rpm and 168 Nm at 4,400. Fuel
# injected, so the throttle is crisp and it pulls evenly from low down.
var torque = 168.
var torque_rpm = 4300.
var torque_fall = .000005
var eager = 1.08
var vacuum = 60.
var vacuum_range = [1250.,4100.]
var breath = 6000.
var friction = 14.
var friction_per_rpm = .0045
var flywheel = .15
var idle_rpm = 750.
var idle_target = 795.
var idle_gain = .32
var idle_torque = 95.
var limiter = [6300.,6650.]

# Injection doesn't care where your foot is. It just starts.
var crank_rpm = 250.
var crank_torque = 62.
var crank_time = [.5,1.]
var flare = 640.
var flare_fade = 1.

# The five-speed All-Trac transaxle. An open center differential shares the
# torque evenly, so one wheel on ice can take it all. Y presses DIFF LOCK,
# which ties the front and rear driveshafts together.
var driven = [0,1,2,3]
var four_wheel = false
var center_lock = true
var converter = {}
var ratios = [0.0,3.538,2.045,1.333,1.028,.82]
var reverse_ratio = 3.583
var final_drive = 4.2
var efficiency = .85
var play = .046
var clutch = 310.
# The All-Trac pulls away without spinning, so let it rev on a steep start.
var bite = [800.,1040.,1000.]
var shift_time = [.28,.13]
var shift_points = [2450.,2700.,1300.]

var voice = "res://scripts/cars/camry_voice.gd"

var seat = Vector3(-.37,.67,-.16)
var body = "res://scripts/cars/camry_body.gd"
var dash = "res://scripts/cars/camry_dash.gd"
var paint = "0b0b0e"
var hood = ["131419","5a6070","464b58"]
var lamp = Vector3(.54,.13,-2.2)
var mirror = Vector3(0,.66,2.42)
var wheel_view = Vector3(-1.23,-.16,-.5)
var nose_view = Vector3(0,-.23,-2.4)
var tailpipe = Vector3(.44,-.27,2.3)
