extends RefCounted

# The 1996 Beretta, a base coupe with the 2.2 and the three-speed automatic.
# It is the first car here with a torque converter. The sources and the
# guesses are in docs/BERETTA.md. corolla.gd explains each number.
var name = "Beretta"
var title = "1996 Chevrolet Beretta"
var postcard = {"caption":"Sunup, heading out","ink":"5a3f9e","light":2,"route":"highway","at":90.,"side":5.2,"turn":0.,"yaw":-24.,"high":1.5,"distance":7.6,"aim":1.5,"fov":42.}

# Long, low and wide, and lighter than it looks.
var mass = 1263.
var inertia = Vector3(1790,1970,560)
var center_of_mass = Vector3(0.,0.,-.23)
var shell_size = Vector3(1.7,1.,4.6)
var shell_height = .24
var hubs = [Vector3(-.641,0,-1.313), Vector3(.641,0,-1.313), Vector3(-.654,0,1.313), Vector3(.654,0,1.313)]
var wheel_offset = .065
var wheelbase = 2.626
var half_track = .712
var ride_height = .49
var stance = .525
var pull_height = .5

# Struts in front, a twist beam behind and a bar at each end. Set up softly.
var springs = [24270.,24270.,17030.,17030.]
var bump_damping = 1990.
var rebound_damping = 2480.
var damping = [1.,1.,.8,.8]
var spring_length = .37
var travel_limits = [.08,.375]
var bump_stop = 100000.
var load_limit = 10600.
var lean = [-.06,-.02]
var dive = .25

# 195/70R14 tires. Vented discs in front, drums behind.
var tire_radius = .305
var tire_load = 3097.
var paved_grip = .97
var wheel_inertia = 1.05
var brakes = [1600.,1600.,820.,820.]
var parking_mask = 0b1100
var settle = .18

# Power rack and pinion.
var lock = .52
var lock_fade = .0104
var steer_in = 8.2
var steer_back = 5.1
var steer_back_fast = 2.

# A slippery body, .36.
var air_drag = .4
var rolling_drag = 155.

# The 2.2 liter pushrod four, 120 hp at 5,200 rpm and 176 Nm at 4,000. It
# pulls from low down and sounds busy doing it.
var torque = 176.
var torque_rpm = 3800.
var torque_fall = .0000076
var eager = 1.08
var vacuum = 58.
var vacuum_range = [1250.,4000.]
var breath = 5600.
var friction = 14.
var friction_per_rpm = .0048
var flywheel = .16
var idle_rpm = 800.
var idle_target = 860.
var idle_gain = .32
var idle_torque = 95.
var limiter = [5650.,6000.]

var crank_rpm = 240.
var crank_torque = 62.
var crank_time = [.55,1.]
var flare = 600.
var flare_fade = 1.

# The 3T40, three speeds and a torque converter. Capacity is in Nm for each
# (rad/s) squared and sets how high the engine revs with the car held still.
# Stall is how much the fluid multiplies torque pulling away. Up is the engine
# speed for each upshift on a light foot, and what a heavy one adds. Down is
# the road speed, in m/s, where it drops back by itself. Kick is the most the
# lower gear may rev when you floor it, after a short wait. The lockup clutch
# joins above lock, in m/s.
var converter = {
	"capacity":.0036, "stall":2.05, "engage":.45,
	"up":[[1650.,3350.],[1750.,3250.]], "down":[3.2,7.4],
	"kick":[3300.,4300.], "wait":.22, "lock":16., "clutch":230.,
}
var driven = [0,1]
var four_wheel = false
var center_lock = false
var ratios = [0.0,2.84,1.6,1.]
var reverse_ratio = 2.07
var final_drive = 3.18
var efficiency = .86
var play = .046
var clutch = 300.
var bite = [800.,1040.,600.]
var shift_time = [.42,.42]
var shift_points = [1650.,3350.,900.]

var voice = "res://scripts/cars/beretta_voice.gd"

var seat = Vector3(-.37,.63,-.1)
var body = "res://scripts/cars/beretta_body.gd"
var dash = "res://scripts/cars/beretta_dash.gd"
# Raspberry Metallic, code 98. The player called it hot plum.
var paint = "86174f"
var hood = ["5c1638","a53c72","8a2c5c"]
var lamp = Vector3(.54,.1,-2.26)
var mirror = Vector3(0,.64,2.5)
var wheel_view = Vector3(-1.25,-.16,-.5)
var nose_view = Vector3(0,-.2,-2.5)
var tailpipe = Vector3(-.45,-.3,2.44)
