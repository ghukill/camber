extends RefCounted

# The 1983 AMC Eagle wagon with the 4.2 liter six and the five-speed. Sizes,
# ratios and paint are from the factory catalog. See docs/EAGLE.md.
# corolla.gd explains each number. This one has a front axle you can choose.
var name = "Eagle"
var title = "1983 AMC Eagle Wagon"
var postcard = {"caption":"First light on The Climb","ink":"b5471f","light":2,"route":"climb","at":780.,"side":0.,"turn":0.,"yaw":140.,"high":.8,"distance":7.6,"aim":1.6,"fov":42.}

# A long nose over a cast-iron six, standing tall on its springs.
var mass = 1556.
var inertia = Vector3(2450,2700,790)
var center_of_mass = Vector3(0.,.0,-.14)
var shell_size = Vector3(1.82,1.08,4.58)
var shell_height = .27
var hubs = [Vector3(-.692,0,-1.388), Vector3(.692,0,-1.388), Vector3(-.667,0,1.388), Vector3(.667,0,1.388)]
var wheel_offset = .065
var wheelbase = 2.776
var half_track = .757
var ride_height = .54
var stance = .571
var pull_height = .5

# Soft springs with a big sway bar in front and none behind. The body tips
# a long way and the nose runs wide before the tail does.
var springs = [26900.,26900.,21700.,21700.]
var bump_damping = 2150.
var rebound_damping = 2560.
var damping = [1.,1.,.84,.84]
var spring_length = .4
var travel_limits = [.085,.42]
var bump_stop = 122000.
var load_limit = 12800.
var lean = [-.06,.3]
var dive = .28

# P195/75R15 all-season tires. Power discs in front, drums behind.
var tire_radius = .331
var tire_load = 3815.
var paved_grip = .88
var wheel_inertia = 1.5
var brakes = [1900.,1900.,1060.,1060.]
var parking_mask = 0b1100
var settle = .18

# Light power steering. A 37 foot turning circle, curb to curb.
var lock = .585
var lock_fade = .0098
var steer_in = 7.2
var steer_back = 4.7
var steer_back_fast = 2.

var air_drag = .66
var rolling_drag = 205.

# The real six made 285 Nm at 1,800 rpm and about 115 hp at 3,200. Ours leans
# on that. A little more shove down low, and out of breath sooner.
var torque = 285.
var torque_rpm = 1800.
var torque_fall = .000028
var eager = 1.2
var vacuum = 92.
var vacuum_range = [850.,2900.]
var breath = 4300.
var friction = 23.
var friction_per_rpm = .0085
var flywheel = .23
var idle_rpm = 660.
var idle_target = 700.
var idle_gain = .7
var idle_torque = 130.
var limiter = [4650.,4950.]

# An old carburetor needs some coaxing. Give it a little gas and it helps.
var crank_rpm = 185.
var crank_torque = 95.
var crank_time = [1.5,1.7]
var flare = 430.
var flare_fade = .6

# Borg-Warner T-5. In 2WD the front wheels roll free. In 4WD the center
# differential splits the torque evenly and a viscous coupling, in Nm per
# rad/s, holds the two driveshafts near the same speed. It takes more slip to
# add torque as the fluid shears, from about coupling_fade rad/s.
var driven = [2,3]
var four_wheel = true
var center_lock = false
var converter = {}
var coupling = 95.
var coupling_fade = 3.
var ratios = [0.0,4.03,2.37,1.50,1.00,.86]
var reverse_ratio = 3.76
var final_drive = 2.73
var efficiency = .86
var play = .05
var clutch = 420.
var bite = [675.,850.,420.]
var shift_time = [.34,.17]
var shift_points = [1950.,2050.,1040.]

var voice = "res://scripts/cars/eagle_voice.gd"

var seat = Vector3(-.38,.655,.02)
var body = "res://scripts/cars/eagle_body.gd"
var dash = "res://scripts/cars/eagle_dash.gd"
# Jamaican Beige (2J) over Copper Brown Metallic (1E).
var paint = ["dcb78c","8a4320"]
var hood = ["a08c68","ecd7ae","d8c094"]
var lamp = Vector3(.58,.17,-2.2)
var mirror = Vector3(0,.63,2.2)
var wheel_view = Vector3(-1.27,-.17,-.52)
var nose_view = Vector3(0,-.17,-2.42)
var tailpipe = Vector3(-.5,-.2,2.2)
