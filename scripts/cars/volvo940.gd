extends RefCounted

# The 1993 Volvo 940 Turbo. Square shoulders, rear-wheel drive and a turbo that
# thinks about it first. The sources and the guesses are in docs/SIX_CARS.md.
# corolla.gd explains each number.
var name = "940"
var title = "1993 Volvo 940 Turbo"
var postcard = {"caption":"Five hundred dollars, or best offer","ink":"8f1f2b","light":0,"route":"highway","at":112.,"side":5.2,"turn":0.,"yaw":-36.,"high":1.5,"distance":8.2,"aim":1.5,"fov":41.}

# A little nose-heavy until the boost comes in.
var mass = 1385.0
var inertia = Vector3(2320,2560,500)
var center_of_mass = Vector3(0.,0.,-.09)
var shell_size = Vector3(1.74,1.05,4.8)
var shell_height = .25
var hubs = [Vector3(-0.67,0,-1.385), Vector3(0.67,0,-1.385), Vector3(-0.665,0,1.385), Vector3(0.665,0,1.385)]
var wheel_offset = .065
var wheelbase = 2.77
var half_track = 0.735
var ride_height = 0.502
var stance = 0.532
var pull_height = .5

# Struts in front and a live axle behind. The bar at the back is a stout one,
# so the tail is easy to talk into things.
var springs = [22400.,22400.,19900.,19900.]
var bump_damping = 2230.
var rebound_damping = 2780.
var damping = [1.,1.,.86,.86]
var spring_length = .38
var travel_limits = [.08,.38]
var bump_stop = 110000.
var load_limit = 11500.
var lean = [.0,-.06]
var dive = .26

# 195/65R15 tires on ten-spoke alloys. Discs all round.
var tire_radius = .312
var tire_load = 3396.
var paved_grip = .97
var wheel_inertia = 1.15
var brakes = [1840.,1840.,950.,950.]
var parking_mask = 0b1100
var settle = .18

# It shares the 240’s knack for turning around in the road.
var lock = .66
var lock_fade = .0108
var steer_in = 8.2
var steer_back = 5.
var steer_back_fast = 2.

var air_drag = .44
var rolling_drag = 165.

# The B230FT, 2.3 liters and a turbo with an intercooler. 162 hp at 4,800 rpm and
# 264 Nm at 3,450 once the turbo is awake, and a plain old four before that.
var torque = 264.
var torque_rpm = 3450.
var torque_fall = .000013
var eager = 1.0
# Off is the share of that torque with no boost. Wake and full are the engine
# speeds where the turbo starts to push and has all it wants. Lag and drop are
# how slowly it comes and goes, in seconds.
var turbo = {"off":.56, "wake":1700., "full":3050., "lag":.55, "drop":.16}
var vacuum = 58.
var vacuum_range = [1200.,4000.]
var breath = 5300.
var friction = 15.
var friction_per_rpm = .005
var flywheel = .18
var idle_rpm = 780.
var idle_target = 840.
var idle_gain = .34
var idle_torque = 105.
var limiter = [5750.,6100.]

var crank_rpm = 220.
var crank_torque = 68.
var crank_time = [.55,1.]
var flare = 600.
var flare_fade = 1.

# The AW71, three speeds and an overdrive. beretta.gd explains the numbers.
var driven = [2,3]
var four_wheel = false
var center_lock = false
var converter = {
	"capacity":.0036, "stall":2., "engage":.45,
	"up":[[1750.,3550.],[1850.,3400.],[1950.,3150.]], "down":[3.2,7.4,12.5],
	"kick":[3600.,4500.,4300.], "wait":.2, "lock":999., "clutch":0.,
}
var ratios = [0.0,2.45,1.45,1.,.69]
var reverse_ratio = 2.22
var final_drive = 3.73
var efficiency = .86
var play = .046
var clutch = 300.
var bite = [800.,1040.,600.]
var shift_time = [.42,.42]
var shift_points = [1650.,3350.,900.]

var voice = "res://scripts/cars/volvo940_voice.gd"

# Red, gone a little chalky on top.
var seat = Vector3(-.38,.655,-.02)
var body = "res://scripts/cars/volvo940_body.gd"
var dash = "res://scripts/cars/volvo940_dash.gd"
var paint = "b01a26"
var hood = ["6f1620","c2303a","9d2630"]
var lamp = Vector3(.62,.1,-2.2)
var mirror = Vector3(0,.66,2.4)
var wheel_view = Vector3(-1.26,-.16,-.5)
var nose_view = Vector3(0,-.2,-2.5)
var tailpipe = Vector3(-.5,-.28,2.5)
