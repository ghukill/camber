extends RefCounted

# The 1994 Subaru Impreza hatchback. The player didn’t have it long and has no
# photos, so this is the ordinary one. The sources and the guesses are in
# docs/SIX_CARS.md. corolla.gd explains each number.
var name = "Impreza"
var title = "1994 Subaru Impreza"
var postcard = {"caption":"Halfway up The Fork","ink":"1f6f86","light":2,"route":"fork","at":690.,"side":0.,"turn":0.,"yaw":-140.,"high":1.1,"distance":7.4,"aim":1.5,"fov":42.}

# Small, low and light on its feet.
var mass = 1313.0
var inertia = Vector3(1780,1960,460)
var center_of_mass = Vector3(0.,0.,-.19)
var shell_size = Vector3(1.66,1.02,4.3)
var shell_height = .25
var hubs = [Vector3(-0.67,0,-1.26), Vector3(0.67,0,-1.26), Vector3(-0.66,0,1.26), Vector3(0.66,0,1.26)]
var wheel_offset = .065
var wheelbase = 2.52
var half_track = 0.735
var ride_height = 0.488
var stance = 0.518
var pull_height = .5

# Struts at all four corners and a bar at each end.
var springs = [25300.,25300.,19080.,19080.]
var bump_damping = 2200.
var rebound_damping = 2730.
var damping = [1.,1.,.84,.84]
var spring_length = .365
var travel_limits = [.08,.37]
var bump_stop = 105000.
var load_limit = 10900.
var lean = [.02,.04]
var dive = .25

# 175/70R14 tires. Vented discs in front, drums behind.
var tire_radius = .298
var tire_load = 3219.
var paved_grip = .95
var wheel_inertia = 1.
var brakes = [1660.,1660.,860.,860.]
var parking_mask = 0b1100
var settle = .18

# Power rack and pinion.
var lock = .56
var lock_fade = .0104
var steer_in = 8.6
var steer_back = 5.2
var steer_back_fast = 2.

var air_drag = .42
var rolling_drag = 160.

# The EJ18, a 1.8 liter flat four. 110 hp at 5,600 rpm and 149 Nm at 4,400. It
# likes to rev and has to.
var torque = 149.
var torque_rpm = 4200.
var torque_fall = .0000048
var eager = 1.01
var vacuum = 48.
var vacuum_range = [1300.,4200.]
var breath = 6000.
var friction = 12.
var friction_per_rpm = .0042
var flywheel = .14
var idle_rpm = 740.
var idle_target = 800.
var idle_gain = .34
var idle_torque = 90.
var limiter = [6250.,6600.]

var crank_rpm = 235.
var crank_torque = 54.
var crank_time = [.55,1.]
var flare = 600.
var flare_fade = 1.

# The 4EAT, four speeds with a lockup clutch in the top one. Plates at the back
# of the gearbox send drive to the rear axle, coupling in eagle.gd. beretta.gd
# explains the rest.
var driven = [0,1,2,3]
var four_wheel = false
var center_lock = false
var converter = {
	"capacity":.0027, "stall":2.05, "engage":.42,
	"up":[[1900.,3800.],[1950.,3700.],[2000.,3500.]], "down":[3.,6.8,11.5],
	"kick":[3900.,4900.,4700.], "wait":.2, "lock":17., "clutch":190.,
}
var coupling = 110.
var coupling_fade = 3.
var ratios = [0.0,2.79,1.55,1.,.69]
var reverse_ratio = 2.27
var final_drive = 4.11
var efficiency = .86
var play = .046
var clutch = 300.
var bite = [800.,1040.,600.]
var shift_time = [.42,.42]
var shift_points = [1650.,3350.,900.]

var voice = "res://scripts/cars/impreza_voice.gd"

# Blue, with a touch of green.
var seat = Vector3(-.35,.64,-.12)
var body = "res://scripts/cars/impreza_body.gd"
var dash = "res://scripts/cars/impreza_dash.gd"
var paint = "1a6384"
var hood = ["16445a","2b84a2","22708d"]
var lamp = Vector3(.56,.1,-2.02)
var mirror = Vector3(0,.66,2.1)
var wheel_view = Vector3(-1.2,-.16,-.46)
var nose_view = Vector3(0,-.18,-2.3)
var tailpipe = Vector3(.5,-.3,2.18)
