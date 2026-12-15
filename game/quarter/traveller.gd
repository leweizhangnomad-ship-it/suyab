extends RefCounted
## Reuse the signed courier skin, foot plants and cloth. City motion never
## mutates a Bout, consumes stamina or writes to the battle recorder.
const Travel = preload("res://combat/travel.gd")
const Pilot = preload("res://combat/pilgrim.gd")
const Stride = preload("res://actor/stride.gd")
const Body = preload("res://actor/body.gd")
const Lanes = preload("res://quarter/lanes.gd")
const Silk = preload("res://stage/silk.gd")
const Courier = preload("res://quarter/stroll.gd")
const PACE := 1.6
const QUICK := 3.82
var grid: Lanes
var person: Pilot
var steps: Stride
var rig: Body
var pose := Courier.new()
var scarf: Silk
var compass := PI
var pitch := .146
var arm := 4.15
var goal := 4.15
var span := 4.15
var lens := 56.0
var aim := false
var hidden := false
var sidestep := .435
var pivot := Vector3.ZERO
var elapsed := 0.
var distance := .0


func _init(survey:Lanes) -> void:
	grid = survey
	arrive(grid.origin, PI)


func arrive(pos: Vector2, yaw: float) -> void:
	compass = yaw
	pitch = .146
	person = Pilot.new(pos,pos+Travel.ahead(yaw))
	steps = Stride.new(person,false)
	distance = .0
	arm = goal
	sidestep = .93 if grid.inside(pos)!="" else .435
	if rig:
		rig.last_serial = -1
		rig.owner_id = 0
		rig.before.clear()
		rig.current.clear()
		scarf.actor_id = -1
		for ribbon in scarf.ribbons: ribbon.owner = -1


func equip(node: Node3D) -> Node3D:
	var model: Node3D = preload("res://inputs/traveller.glb").instantiate()
	node.add_child(model)
	rig = Body.new(model, false)
	scarf = Silk.new()
	node.add_child(scarf)
	scarf.custom_aabb = AABB(Vector3(-70,-4,-60), Vector3(140,13,120))
	return model


func look(delta: Vector2) -> void:
	compass = wrapf(compass-delta.x,-PI,PI)
	pitch = clampf(pitch+delta.y,-.835,1.01)


func walk(input: Vector2, slow: bool) -> void:
	var front := Travel.ahead(compass)
	step(front*input.y + Travel.right(front)*input.x, slow)


func step(direction: Vector2, slow: bool) -> void:
	person.begin()
	var wish := direction.limit_length() * (PACE if slow else QUICK)
	var braking := wish.length_squared()<.01
	var gain := 29. if braking else 18.
	person.velocity = person.velocity.move_toward(wish, gain/60.)
	person.pos = grid.sweep(person.pos,person.velocity/60.,grid.radius)
	var drift := person.pos-person.last
	distance += drift.length()
	person.face(drift.normalized() if drift.length()>.004 else wish,9.3)
	person.age += 1
	steps.advance(person)
	elapsed += 1./60.
	if rig:
		rig.preview_only = true
		pose.animate(rig,person,steps,elapsed,1.)
		scarf.advance(elapsed,rig,pose.rush,Travel.world(steps.step_velocity))
		rig.preview_only = false


func place(camera: Camera3D, f: float, dt: float) -> void:
	var current := person.location(f)
	var focus := 1.535 if aim else 1.39
	pivot = Travel.world(current,focus)
	var ahead := Travel.world(Travel.ahead(compass))
	var right := Travel.world(Travel.right(Travel.ahead(compass)))
	var direction := ahead*cos(pitch)-Vector3.UP*sin(pitch)
	var ease := 1. - exp(-13.5*dt)
	span = lerpf(span, .10 if aim else goal, ease)
	var housed := grid.inside(current)!=""
	sidestep = lerpf(sidestep,.93 if housed else .435,1.-exp(-5.7*dt))
	var shoulder := sidestep*smoothstep(1.1,2.86,span)
	var offset := -direction*span + right*shoulder
	var reach := grid.reach(pivot, pivot+offset)
	arm = minf(reach,lerpf(arm,reach,1.-exp(-7.3*dt)))
	camera.position = pivot + offset.normalized()*arm
	camera.basis = Basis.looking_at(direction)
	lens = lerpf(lens, 39.6 if aim else 56., ease)
	camera.fov = lens
	if rig:
		pose.animate(rig,person,steps,elapsed,f)
		scarf.draw(elapsed,rig,f)
		hidden = arm < (1.41 if hidden else 1.16)
		rig.root.visible = not hidden
		scarf.visible = not hidden
