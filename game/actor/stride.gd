extends RefCounted
## Two alternating foot plants, in world space. Only the swing foot is free.
const Travel = preload("res://combat/travel.gd")
var big: bool
var planted: Array[Vector3] = []
var before: Array[Vector3] = []
var active := -1
var next := 1
var elapsed := 0
var duration := 0
var source := Vector3.ZERO
var step_velocity := Vector2.ZERO
var phase := 0.
var stride_phase := 1
var drive := 0.
var contact := false
var stride_length := 0.
var serial := 0
var toe_angle := [0.,0.]
var under_load := 0.
var travel_dir := Vector2.ZERO
var foot_phase := .0
var shown: Array[Vector3] = []
var shown_before: Array[Vector3] = []
var foot_velocity: Array[Vector3] = [Vector3.ZERO,Vector3.ZERO]


func _init(body, giant: bool) -> void:
	big = giant
	for i in 2:
		planted.append(home(body,i))
	before.assign(planted)
	shown.assign(planted)
	shown_before.assign(planted)


func home(body, i: int) -> Vector3:
	var side := float(2*i-1)
	var lateral := (.615 if big else .202) - drive*(.093 if big else .069)
	var forward := (-.177 if big else .134)*(1.-.8*drive)
	var offset := Vector2(side*lateral,side*forward).rotated(-body.yaw)
	return Travel.world(body.pos+offset,.196 if big else .104)


func advance(body, rushing := false) -> void:
	serial += 1
	shown_before.assign(shown)
	for i in 2: toe_angle[i] = move_toward(toe_angle[i],.0,.065)
	contact = false
	before.assign(planted)
	var drift: Vector2 = (body.pos-body.last)*Travel.RATE
	step_velocity = step_velocity.lerp(drift,.44)
	var pace := clampf(step_velocity.length()/(2.3 if big else 3.82),0.,1.)
	travel_dir = travel_dir.lerp(step_velocity.rotated(body.yaw).limit_length(4.)*.25,.34)
	drive = move_toward(drive,pace,.135)
	under_load = lerpf(under_load,float(1-active*2) if active>=0 else .0,.25)
	var resting := Vector3.ZERO
	if active == -1:
		var miss := [home(body,0).distance_to(planted[0]),home(body,1).distance_to(planted[1])]
		var tolerance := .094 if big else .048
		if pace<.08 and maxf(miss[0],miss[1])<tolerance:
			foot_velocity.fill(Vector3.ZERO)
			shown.assign(planted)
			return
		active = next
		if miss[1-next]>miss[next]+tolerance:
			active = 1-next
		next = 1-active
		# A quick reversal may lift the same foot twice. Continue the torso cycle.
		stride_phase = 1-stride_phase
		elapsed = 0
		duration = roundi(lerpf(24 if big else 16,17 if big else 11,pace))
		source = planted[active]
	if rushing and duration>8:
		elapsed = roundi(8.*elapsed/duration)
		duration = 8
	elapsed += 1
	var t := clampf(float(elapsed)/duration,.0,1.)
	foot_phase = t
	toe_angle[active] = sin(t*TAU)*(.276 if big else .408)*drive*clampf(travel_dir.y*1.42,-1.,1.)
	var u := t*t*(3.-2.*t)
	var lead := (duration*(1.41-t))/Travel.RATE
	resting = home(body,active)
	var stride := step_velocity.limit_length(2.9 if big else 4.1)*lead
	var target := resting+Travel.world(stride)
	phase = (stride_phase+t)*PI
	planted[active] = source.lerp(target,u)
	planted[active].y += ( .08+drive*(.132 if big else .099) )*sin(PI*t)
	# A very abrupt reversal can exceed the anatomical reach of a planted foot.
	for i in 2:
		var rest := home(body,i)
		var diff := planted[i]-rest
		planted[i] = rest+diff.limit_length(.828 if big else .413)
		# If the character turns back into the last step, the landing spot
		# can cross the ankle. Round that reversal only while the foot is up.
		# Neither the logical plant nor the contact event is edited here.
		var swing := 1.-smoothstep(.64,1.,t) if i==active else .0
		var actual := planted[i]-shown_before[i]
		var error := actual-foot_velocity[i]
		var accel := .098 if big else .069
		var max_lag := (.112 if big else .077)*swing
		var lag := (error-error.limit_length(accel)).limit_length(max_lag)
		lag.y = .0
		shown[i] = planted[i]-lag
		foot_velocity[i] = shown[i]-shown_before[i]
	if elapsed>=duration:
		stride_length = source.distance_to(planted[active])
		contact = stride_length>(.25 if big else .17)
		active = -1


func feet(body, fraction: float) -> Array[Vector3]:
	var inverse := Basis(Vector3.UP,-body.heading(fraction))
	var origin := Travel.world(body.location(fraction))
	var points: Array[Vector3] = []
	for i in 2:
		points.append(inverse*(shown_before[i].lerp(shown[i],fraction)-origin))
	return points
