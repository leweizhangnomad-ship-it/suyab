extends RefCounted
## Yaw in the same convention as the actors. Camera motion has no authority over hits.
const Travel = preload("res://combat/travel.gd")
const ARM := 4.03
const LIMIT := 10.12
var locked := true
var yaw := 0.
var previous := 0.
var tilt := -.165
var old_tilt := -.165
var blend := 1.
var old_blend := 1.


func _init(player, boss) -> void:
	yaw = Travel.angle(boss.pos-player.pos)
	previous = yaw


func update(player, boss, turn: Vector2, toggle: bool) -> void:
	previous = yaw
	old_tilt = tilt
	old_blend = blend
	if toggle:
		locked = not locked
	var target := Travel.angle(boss.pos-player.pos)
	if locked:
		var diff := angle_difference(yaw,target)
		var pace := minf(absf(diff)*.322,.117)
		yaw += signf(diff)*pace
		tilt = lerpf(tilt,-.165,.16)
	else:
		yaw -= turn.x
		tilt = clampf(tilt-turn.y,-.65,.285)
	yaw = wrapf(yaw,-PI,PI)
	blend = move_toward(blend,1. if locked else 0.,.085)


func axes(input: Vector2, player, boss) -> Vector2:
	# Once locked, A/D orbit at constant radius. Facing the mouse uses the same WASD frame.
	var f := Travel.ahead(yaw)
	if locked:
		f = player.pos.direction_to(boss.pos)
	return (input.y*f+input.x*Travel.right(f)).limit_length()


func frame(player, boss, t: float) -> Dictionary:
	var p: Vector2 = player.location(t)
	var b: Vector2 = boss.location(t)
	var f := Travel.ahead(lerp_angle(previous,yaw,t))
	var r := Travel.right(f)
	var w := lerpf(old_blend,blend,t)
	var close := 1.-smoothstep(1.46,5.25,p.distance_to(b))
	var offset := lerpf(.36,2.65+1.56*close,w)
	var free := lerpf(old_tilt,tilt,t)
	var arm := lerpf(4.26*cos(free),ARM-1.311*close,w)
	# Retract the complete shoulder boom along the segment from the hero. Its
	# lateral offset can itself reach the rim, even when its length is zero.
	var boom := r*offset-f*arm
	var along := p.dot(boom.normalized())
	var reach := -along+sqrt(maxf(0.,LIMIT*LIMIT-p.length_squared()+along*along))
	var ratio := minf(1.,(reach-.14)/boom.length())
	offset *= ratio
	arm *= ratio
	var origin := p + r*offset
	var tight := clampf((1.-ratio)*3.44,0.,1.)
	var high := lerpf(1.53-arm*tan(free),2.41+tight*.46+1.12*close,w)
	var eye := Travel.world(origin-arm*f,high)
	var depth := maxf(.44,(b-p).dot(f))
	# Converge on the space between the actors. A shoulder view gives their hands
	# separate silhouettes without changing the radial directions of the controls.
	var aim := atan2(offset,arm+depth*.55+.22)*w
	f = f.rotated(-aim)
	var base := maxf(.3,(p-origin).dot(f)+cos(aim)*arm)
	var low := -atan2(high+.54,base)
	var top := atan2(5.48-high,maxf(1.,base+(b-p).dot(f)))
	var middle := .5*(top+low)
	var pitch := lerpf(free,middle,w)
	var fov := lerpf(56.,clampf(rad_to_deg(top-low)+7.3,51.,71.),w)
	var direction := Travel.world(f*cos(pitch),sin(pitch))
	return {"eye":eye,"direction":direction,"fov":fov}


func place(camera: Camera3D, player, boss, fraction: float, shake := Vector3.ZERO) -> void:
	var shot := frame(player,boss,fraction)
	camera.fov = shot.fov
	camera.position = shot.eye+shake
	camera.look_at(camera.position+shot.direction)
