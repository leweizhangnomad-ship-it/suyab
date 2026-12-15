extends RefCounted
## Planar motion on the level upper platform. Positions are (world X, world Z).
## Every call integrates exactly one 60 Hz tick. Root motion stays in the simulation.
const RATE := 60
const STEP := 1.0 / RATE
const RIM := 6.35
const GUARD_RIM := 5.54
const GAP := 1.56
const WALK := 3.82

var pos: Vector2
var last: Vector2
var yaw: float
var old_yaw: float
var velocity := Vector2.ZERO
var shove := Vector2.ZERO
var radius: float
var speed := 0.


func _init(at: Vector2, toward: Vector2, big := false) -> void:
	radius = GUARD_RIM if big else RIM
	pos = at
	last = at
	yaw = angle(toward-at)
	old_yaw = yaw


static func angle(v: Vector2) -> float:
	return atan2(v.x, v.y)


static func ahead(rot: float) -> Vector2:
	return Vector2(sin(rot),cos(rot))


static func right(front: Vector2) -> Vector2:
	return Vector2(-front.y,front.x)


static func world(v: Vector2, height := 0.) -> Vector3:
	return Vector3(v.x,height,v.y)


func front() -> Vector2:
	return ahead(yaw)


func begin() -> void:
	last = pos
	old_yaw = yaw


func face(dir: Vector2, turn_rate: float) -> void:
	if dir.length_squared()>.00001:
		yaw = rotate_toward(yaw,angle(dir),turn_rate*STEP)


func integrate(wish: Vector2, extra := Vector2.ZERO, snap := false) -> void:
	var accel := 46. if wish.length_squared()<.01 else 33.
	velocity = wish if snap else velocity.move_toward(wish,accel*STEP)
	pos = (pos+(velocity+shove)*STEP+extra).limit_length(radius)
	shove = shove.move_toward(Vector2.ZERO, 23.*STEP)


## The traveller may roll past a shoulder but cannot pass through the keeper.
## Share any remaining correction if the traveller has reached the boundary.
static func separate(hero, guard, slip := 0.) -> void:
	var line: Vector2 = hero.pos-guard.pos
	if line.length_squared() >= GAP*GAP:
		return
	var normal := line.normalized()
	if line.length_squared() < .00001:
		normal = guard.front()
	if absf(slip)>.0:
		normal = normal.rotated(slip*.085)
	var goal: Vector2 = guard.pos + normal*GAP
	hero.pos = goal.limit_length(hero.radius)
	var gap: Vector2 = guard.pos-hero.pos
	if gap.length_squared()<GAP*GAP:
		guard.pos = (hero.pos + gap.normalized()*GAP).limit_length(guard.radius)


func finish() -> void:
	speed = last.distance_to(pos)*RATE


func location(t: float) -> Vector2:
	return last.lerp(pos,t)


func heading(t: float) -> float:
	return lerp_angle(old_yaw,yaw,t)
