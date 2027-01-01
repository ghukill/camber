extends RefCounted

# Everything that makes the ’88 Corolla drive the way it does. For another
# car, copy this file, change the numbers and pass it to car.setup().
# SI units. Pairs are lists, since Godot rounds a Vector2 to 32 bits.
# Lists of four run front left, front right, rear left, rear right.
var name = "Corolla"
var title = "1988 Toyota Corolla Wagon"

# Its postcard: a place, a light and a camera. Side is metres right of center
# and turn is degrees from the road. Yaw goes around the car, 0 from behind
# and 180 from in front. High, distance and aim are metres. Leave it empty,
# {}, for a plain card. tools/postcards.gd takes the picture.
var postcard = {"caption":"Last light from the shoulder","ink":"d9553f","light":0,"route":"highway","at":148.,"side":5.2,"turn":0.,"yaw":-58.,"high":1.6,"distance":8.,"aim":1.55,"fov":41.}

# Weight and size. The body origin sits between the axles. Negative Z is forward.
var mass = 1030.
var inertia = Vector3(1270,1400,480)
var center_of_mass = Vector3(0.,0.,-.19)
var shell_size = Vector3(1.68,1.04,4.21)
var shell_height = .25
var hubs = [Vector3(-0.71,0,-1.22), Vector3(0.71,0,-1.22), Vector3(-0.71,0,1.20), Vector3(0.71,0,1.20)]
# The model puts each wheel this far outside its mount.
var wheel_offset = .065
var wheelbase = 2.42
var half_track = .775
# How far below the origin the body meets the road, for contact speeds.
var ride_height = .48
# Height of the origin above the road at rest, and how far below it the tires
# pull on the body.
var stance = .511
var pull_height = .5

# Springs and dampers. Lean and dive take out a share of the roll and pitch
# stiffness, so the body moves more while the ride height stays put. Lean is
# front, then rear. A sway bar makes it negative.
var springs = [21650.,21650.,15950.,15950.]
var bump_damping = 1810.
var rebound_damping = 2240.
var damping = [.96,.96,.8,.8]
var spring_length = .355
var travel_limits = [.08,.36]
var bump_stop = 82000.
# The most one spring and damper can push, in newtons.
var load_limit = 8500.
var lean = [.06,.06]
var dive = .24

# Tires and brakes. Grip per newton fades a little above the parked load.
var tire_radius = .29
var tire_load = 2500.
# Grip on pavement beside the Corolla’s.
var paved_grip = 1.
var wheel_inertia = .9
var brakes = [1270.,1270.,660.,660.]
# Which wheels the parking brake locks, one bit each in the list order.
var parking_mask = 0b1100
# Off the gas below about 10 mph the weight of the car settles into the
# ground, up to this many g on firm ground. A steep hill or ice still wins.
var settle = .18

# Steering in radians at the wheels, and how fast the driver can wind it.
var lock = .53
var lock_fade = .0105
var steer_in = 8.5
var steer_back = 5.2
var steer_back_fast = 2.

# Air and rolling drag of the whole car.
var air_drag = .42
var rolling_drag = 130.

# Engine torque in Nm peaks at one speed and falls away as a parabola.
# Eager is a little more than the car in the driveway had. Holding back is
# up to the driver. Vacuum is the drag of a closed throttle.
var torque = 118.
var torque_rpm = 3900.
var torque_fall = .0000042
var eager = 1.14
var vacuum = 44.
var vacuum_range = [1300.,4200.]
# The engine speed the carburetor is sized for.
var breath = 6000.
var friction = 10.4
var friction_per_rpm = .0035
var flywheel = .115
var idle_rpm = 850.
var idle_target = 905.
var idle_gain = .25
var idle_torque = 76.
# The limiter fades in between these.
var limiter = [6320.,6690.]

# The starter: its speed and strength, seconds until the engine catches and
# how much faster with a foot on the gas, then the flare as it does.
var crank_rpm = 235.
var crank_torque = 42.
var crank_time = [.6,1.]
var flare = 620.
var flare_fade = .9

# Gearbox. Driven wheels share the torque equally through open differentials.
# A car with four_wheel can also join the other axle. See eagle.gd.
var driven = [0,1]
var four_wheel = false
# Full-time all-wheel drive can have a button that locks the center
# differential. See camry.gd.
var center_lock = false
# A torque converter makes the car a real automatic. See beretta.gd.
var converter = {}
var ratios = [0.0,3.55,2.05,1.39,1.03,0.82]
var reverse_ratio = 3.32
var final_drive = 4.04
var efficiency = .87
var play = .041
var clutch = 215.
# Engine speeds where the assisted clutch starts to bite and is home, and how
# much later that comes with the gas down.
var bite = [865.,1060.,425.]
# Seconds per shift, with shift assist and by hand.
var shift_time = [.26,.12]
# Shift assist changes up at the first speed on a light foot, adds the second
# for a heavy one, and changes down below the third.
var shift_points = [2550.,2650.,1570.]

# How it sounds.
var voice = "res://scripts/cars/corolla_voice.gd"

# How it looks, inside and out. The driver’s eye, the body and its paint, and
# the hood over the dash as a panel with its left and right edges.
var seat = Vector3(-.36,.68,-.24)
var body = "res://scripts/cars/corolla_body.gd"
var dash = "res://scripts/cars/corolla_dash.gd"
var paint = "e9e9e4"
var hood = ["8e9095","dcd8d0","cecbc6"]
# Headlights on the right, and where the mirror and the low cameras look from.
var lamp = Vector3(.58,.13,-2.23)
var mirror = Vector3(0,.67,2.24)
var wheel_view = Vector3(-1.19,-.16,-.43)
var nose_view = Vector3(0,-.24,-2.28)
var tailpipe = Vector3(.5,-.29,2.13)
