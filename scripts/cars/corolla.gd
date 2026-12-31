extends RefCounted

# Everything that makes the ’88 Corolla drive the way it does. For another
# car, copy this file, change the numbers and pass it to car.setup().
# SI units. Pairs are lists, since Godot rounds a Vector2 to 32 bits.
# Lists of four run front left, front right, rear left, rear right.
var name = "Corolla"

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

# Springs and dampers. Lean and dive take out a share of the roll and pitch
# stiffness, so the body moves more while the ride height stays put.
var springs = [21650.,21650.,15950.,15950.]
var bump_damping = 1810.
var rebound_damping = 2240.
var damping = [.96,.96,.8,.8]
var spring_length = .355
var travel_limits = [.08,.36]
var bump_stop = 82000.
var lean = .06
var dive = .24

# Tires and brakes. Grip per newton fades a little above the parked load.
var tire_radius = .29
var tire_load = 2500.
var wheel_inertia = .9
var brakes = [1010.,1010.,590.,590.]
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
var friction = 10.4
var friction_per_rpm = .0035
var flywheel = .115
var idle_rpm = 850.
var idle_target = 905.
var idle_gain = .25
var idle_torque = 76.
# The limiter fades in between these.
var limiter = [6320.,6690.]

# Gearbox. Driven wheels share the torque equally through open differentials.
var driven = [0,1]
var ratios = [0.0,3.55,2.05,1.39,1.03,0.82,0.68]
var reverse_ratio = 3.32
var final_drive = 4.04
var efficiency = .87
var play = .041
var clutch = 215.
# Seconds per shift, with shift assist and by hand.
var shift_time = [.26,.12]
# Shift assist changes up at the first speed on a light foot, adds the second
# for a heavy one, and changes down below the third.
var shift_points = [2550.,2650.,1570.]

# How it sounds.
var voice = "res://scripts/cars/corolla_voice.gd"

# The driver’s eye, and the bodies to choose from. Hood colors are the
# panel and its left and right edges as seen over the dash.
var seat = Vector3(-.36,.68,-.24)
var bodies = [
	{"name":"Sedan","model":"res://scripts/sedan.gd","paint":"a13e34","hood":["502734","a77377","936570"]},
	{"name":"Wagon","model":"res://scripts/wagon.gd","paint":"ded9cd","hood":["8e8990","e4cbb1","cec5c1"]},
]
