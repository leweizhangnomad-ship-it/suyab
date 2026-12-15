extends RefCounted
## All targets are expressed in actor space, +Z forward, in metres. The skin's
## original joint axes are applied only when writing the local skeleton pose.
const SIDES := ["R", "L"]
var root: Node3D
var bones: Skeleton3D
var skin: MeshInstance3D
var index := {}
var parents := {}
var rest := {}
var rest_at := {}
var orient := {}
var solved := {}
var big := false
var ankle_height := 0.0
var heel_error := 0.0
var arm_limit := 0.0
var owner_id := 0
var state := -1
var source := {}
var fade := .0
var last_serial := -1
var earlier := {}
var before := {}
var current := {}
var preview_only := false
var resolved := false
var pose_spin := Basis.IDENTITY
var last_spin := Basis.IDENTITY
var bend_sides := {}
var local_rotations := {}
var mantle_swing := Vector3.ZERO
var mantle_rate := Vector3.ZERO
var breath := 0.
var clock := 0.
var strain := 0.
var grip := 0.
var step_drive := .0
var grounded := true
var landing_arc := false
var twist := .0
var contacts := {}
var stride_error := {}
var prior_base := Transform3D.IDENTITY


func _init(model: Node3D, keeper: bool) -> void:
	root = model
	big = keeper
	bones = root.find_children("*","Skeleton3D",true,false)[0]
	skin = root.find_children("*","MeshInstance3D",true,false)[0]
	skin.custom_aabb = AABB(Vector3(-4,-1,-4),Vector3(8,7.5,8)) if big else AABB(Vector3(-1.6,-.5,-1.6),Vector3(3.2,3.,3.2))
	for i in bones.get_bone_count():
		var key := str(bones.get_bone_name(i))
		index[key] = i
		var p := bones.get_bone_parent(i)
		var parent := str(bones.get_bone_name(p)) if p>=0 else ""
		parents[key] = parent
		var bind := bones.get_bone_global_rest(i)
		orient[key] = bind.basis.orthonormalized()
		rest_at[key] = bind.origin
		rest[key] = bind.origin-rest_at.get(parent,Vector3.ZERO)
		solved[key] = Transform3D(Basis.IDENTITY,bind.origin)
	ankle_height = rest_at.FootR.y
	arm_limit = rest.LowerR.length()+rest.PalmR.length()
	assert(index.size()==45 and skin.skin!=null and skin.skin.get_bind_count()==45)
	var samples: Array = JSON.parse_string(FileAccess.get_file_as_string("res://actor/support.json"))
	for row: Array in samples[int(big)]:
		var influences := []
		var point_at := Vector3(row[1],row[2],row[3])
		for part: Array in row[4]:
			influences.append([part[0],point_at-rest_at[part[0]],part[1]])
		if not contacts.has(row[0]): contacts[row[0]] = []
		contacts[row[0]].append(influences)


## Evaluate dynamics once per physical sample. Animation is a one-way consumer
## of the fight and has no authority over action clocks, damage or locomotion.
func begin(body, stride, stamp:float, frac:float) -> bool:
	var serial: int = stride.serial if stride.serial else -1-roundi(stamp*60.)
	var id: int = body.get_instance_id()
	if owner_id==id and last_serial==serial and not current.is_empty():
		project(body,frac)
		return false
	if id!=owner_id:
		owner_id = id
		state = -1
		earlier = {}
		before = {}
		current = {}
		solved = {}
		for key: String in rest_at:
			solved[key] = Transform3D(Basis.IDENTITY,rest_at[key])
		bend_sides.clear()
		stride_error.clear()
		local_rotations.clear()
		mantle_swing = Vector3.ZERO
		mantle_rate = Vector3.ZERO
		pose_spin = Basis.IDENTITY
	last_serial = serial
	earlier = before
	before = current
	if not current.is_empty():
		solved = current.duplicate()
	root.position = Vector3(body.pos.x,0.,body.pos.y)
	prior_base = Transform3D(Basis(Vector3.UP,body.old_yaw),Vector3(body.last.x,0.,body.last.y))
	root.rotation.y = body.yaw
	clock = stamp
	step_drive = stride.drive
	breath = sin(stamp*(1.62 if big else 2.23))+.193*sin(stamp*(3.24 if big else 4.46)+.34)
	last_spin = pose_spin
	twist = 0.
	strain = .0
	grip = .0
	resolved = false
	landing_arc = false
	return true


func finish(body, frac:float) -> void:
	current = solved
	project(body,frac)


func project(body, frac:float) -> void:
	if preview_only: return
	var at: Vector2 = body.location(frac)
	root.position = Vector3(at.x,0.,at.y)
	root.rotation.y = body.heading(frac)
	if before.is_empty() or frac>.99999:
		solved = current
	else:
		solved = {}
		for key: String in current:
			var old: Transform3D = before[key]
			var value: Transform3D = current[key]
			var display := old.interpolate_with(value,frac)
			if key.begins_with("Hem") or key.begins_with("Fringe") or key.begins_with("Flex") or key.begins_with("Quad"):
				# Auxiliary joints scale along rest axes. World-space scale
				# decomposition can flip an oblique, compressed panel.
				var a: Basis = (old.basis*orient[key])
				var b: Basis = (value.basis*orient[key])
				var turn := a.orthonormalized().slerp(b.orthonormalized(),frac)
				display.basis = turn*Basis.from_scale(a.get_scale().lerp(b.get_scale(),frac))*orient[key].transposed()
			if not earlier.is_empty():
				# Reconstruct the arc between two authored ticks without latency.
				# Zero correction at rest. Keep contact ticks and endpoints exact.
				var step := value.origin-old.origin
				var previous: Vector3 = old.origin-earlier[key].origin
				var bend := (previous-step).limit_length(minf(.062,step.length()*.81))
				display.origin += bend*(frac*(1.-frac)*.5)
			solved[key] = display
		if not grounded or landing_arc: clear_floor()
	flush()


static func soften(x: float, limit: float, width: float) -> float:
	var f := maxf(.0,width-absf(x-limit))
	return minf(x,limit)-f*f/(4.*width)


func transition(_body:RefCounted, action:int, time:float, length:=6.) -> void:
	if state!=action:
		source = before.duplicate() if not before.is_empty() and time<length else {}
		state=action
		stride_error.clear()
	fade = .0 if source.is_empty() else 1.-smoothstep(-.37,length,time)
	if fade<=.0: source.clear()


func follow(name:String, parent:String, relative:=Basis.IDENTITY) -> void:
	var from: Transform3D = solved[parent]
	solved[name] = Transform3D(from.basis*relative,from*rest[name])


## Move the bend plane along the limb without flipping it when the authored
## elbow pole happens to point straight at the wrist. Keep full bone length.
func chain(a_key:String, b_key:String, end_key:String, start:Vector3,
		target:Vector3, pole:Vector3, tip:Basis) -> Vector3:
	var u: Vector3 = rest[b_key]
	var v: Vector3 = rest[end_key]
	var a := u.length()
	var b := v.length()
	var delta := target-start
	var axis := delta.normalized() if delta.length_squared()>.000001 else Vector3.DOWN
	var span := clampf(delta.length(),absf(a-b)+.0002,a+b-.0002)
	var forward := pole-axis*axis.dot(pole)
	var trust := smoothstep(.061,.47,forward.length())
	var past := Vector3.ZERO
	if bend_sides.has(a_key):
		past = pose_spin*last_spin.transposed()*bend_sides[a_key]
		past -= axis*past.dot(axis)
	if forward.length_squared()<.00001:
		forward = past if past.length_squared()>.00001 else axis.cross(Vector3.UP if absf(axis.y)<.9 else Vector3.RIGHT)
	var lateral := forward.normalized()
	if past.length_squared()>.0001:
		past = past.normalized()
		var turn := past.signed_angle_to(lateral,axis)
		var limit := .216 if big else .247
		lateral = past.rotated(axis,clampf(turn*.43*trust,-limit,limit))
	bend_sides[a_key] = lateral
	var along := (a*a-b*b+span*span)/(2.*span)
	var hinge := start + axis*along + lateral*sqrt(maxf(.0,a*a-along*along))
	var end := start+axis*span
	var ref := u.cross(v).normalized()
	var n := lateral.cross(axis).normalized()
	var r := segment(a_key,u.normalized(),ref,(hinge-start).normalized(),n)
	var l := segment(b_key,v.normalized(),ref,(end-hinge).normalized(),n)
	solved[a_key] = Transform3D(r,start)
	solved[b_key] = Transform3D(l,hinge)
	solved[end_key] = Transform3D(tip,end)
	return end


func segment(label:String, first:Vector3, pole:Vector3, aim:Vector3, normal:Vector3) -> Basis:
	# Carry forward the material's binormal before applying the new twist.
	# This also handles arms passing directly over the head.
	var src := Basis(first,pole,first.cross(pole))
	var dst := Basis(aim,normal,aim.cross(normal))
	var goal := (dst*src.transposed()).orthonormalized()
	if before.has(label):
		var previous: Basis = pose_spin*last_spin.transposed()*before[label].basis
		var tangent := previous*first
		var roll := Basis(Quaternion(tangent.normalized(),aim))*previous
		var difference := (roll*pole).signed_angle_to(normal,aim)
		return (Basis(aim,clampf(difference*.37,-.231,.231))*roll).orthonormalized()
	return goal


func stance(center:Vector3, tilt:Basis, feet:Array[Vector3], boots:Array[Basis],
		plant:=true, spin:=Basis.IDENTITY, pelvis:=Basis.IDENTITY) -> void:
	pose_spin = spin
	grounded = plant
	var waist := pelvis
	if fade>.0:
		center = center.lerp(source.Trunk.origin,fade)
		tilt = tilt.slerp(source.Ribs.basis,fade)
		waist = waist.slerp(source.Trunk.basis,fade)
	if plant:
		if fade>.0:
			# Keep the previous plant when a hit interrupts a step. Release
			# the residual offset gradually as the actor recovers their balance.
			var correction := root.transform.inverse()*prior_base
			for i in 2:
				var key := "Foot"+str(SIDES[i])
				if not stride_error.has(i):
					var at: Vector3 = correction*source[key].origin
					stride_error[i] = (at-feet[i]).limit_length(.61 if big else .205)
				feet[i] += stride_error[i]*fade
				boots[i] = boots[i].slerp(source[key].basis,fade)
		# A layered lunge can coincide with the last walking step. Keep the
		# lower shoe planted and preserve the other foot's relative lift.
		var excess := minf(feet[0].y,feet[1].y)-ankle_height
		for i in 2: feet[i].y -= excess
		# Project the pelvis into the intersection of the two reachable disks at
		# the desired height. Finish with a soft knee, not a locked straight leg.
		var height := minf(center.y,1.295 if big else .664)
		for pass_id in 3:
			for i in 2:
				var side: String = SIDES[i]
				var hip: Vector3 = waist*rest["Thigh"+side]
				var reach: float = rest["Shin"+side].length()+rest["Foot"+side].length()-.004
				var h := maxf(.0,height+hip.y-feet[i].y)
				var limit := sqrt(maxf(.0,reach*reach-h*h))
				var offset := Vector2(center.x+hip.x-feet[i].x,center.z+hip.z-feet[i].z)
				var pull := offset.limit_length(limit)-offset
				center.x+=pull.x
				center.z+=pull.y
		for i in 2:
			var side: String = SIDES[i]
			var hip: Vector3 = waist*rest["Thigh"+side]
			var reach: float = rest["Shin"+side].length()+rest["Foot"+side].length()-.001
			var d := center+hip-feet[i]
			var ceiling := feet[i].y+sqrt(maxf(.0,reach*reach-d.x*d.x-d.z*d.z))-hip.y
			center.y = soften(center.y,ceiling,.119 if big else .053)
	solved.Trunk = Transform3D(waist,center)
	var core := waist.slerp(tilt,.49)
	solved.Spine = Transform3D(core,solved.Trunk*rest.Spine)
	solved.Ribs = Transform3D(tilt,solved.Spine*rest.Ribs)
	heel_error = 0.
	for i in 2:
		var k: String = SIDES[i]
		var pivot: Vector3 = solved.Trunk*rest["Thigh"+k]
		var bend := spin*Vector3((i*2-1)*(.447 if big else .302),.017,1.)
		var lift := maxf(.0,feet[i].y-ankle_height)
		var shoe := boots[i]
		if plant:
			var flat := Basis(Vector3.UP,shoe.get_euler().y)
			shoe = flat.slerp(shoe,smoothstep(.003,.09 if big else .063,lift))
		var end := chain("Thigh"+k,"Shin"+k,"Foot"+k,pivot,feet[i],bend,shoe)
		heel_error = maxf(heel_error,end.distance_to(feet[i]))
		var contraction := 1.-pivot.distance_to(end)/(1.707 if big else .848)
		muscle("Quad"+k,"Thigh"+k,rest["Shin"+k],clampf(1.8*contraction,.0,1.)+.19*strain)
		var toe := -.26*smoothstep(.003,.136,lift) if plant else .0
		follow("Toe"+k,"Foot"+k,Basis(Vector3.RIGHT,toe))


## Non-uniform scale only on isolated intermediate deformation joints. The
## end points of the parent segment and its mechanical length stay unchanged.
func muscle(name:String,parent:String,axis:Vector3,amount:float) -> void:
	follow(name,parent)
	var tendon := axis.normalized()
	var direction := Basis(Quaternion(Vector3.UP,tendon))
	var w := clampf(amount,.0,1.)
	var girth := 1.+(.112 if big else .086)*w
	var dilation := Basis.from_scale(Vector3(girth,1.-.039*w,girth))
	var at: Transform3D = solved[name]
	at.basis = at.basis*direction*dilation*direction.transposed()
	solved[name] = at


func arm(side:String, point:Vector3, pole:Vector3, wrist:=Vector3.ZERO, accuracy:=.0) -> void:
	var key := "Palm"+side
	var outward := -1. if side=="R" else 1.
	var turn := Basis.from_euler(wrist)
	if fade>.0:
		var old: Transform3D = source[key]
		point = point.lerp(old.origin,fade)
		turn = turn.slerp(old.basis,fade)
		var v: Vector3 = source["Lower"+side].origin-source["Upper"+side].origin
		pole = pole.lerp(v.normalized(),fade)
	var chest_frame: Transform3D = solved.Ribs
	var socket: Vector3 = chest_frame*rest["Shoulder"+side]
	var neutral: Vector3 = chest_frame.basis*rest["Upper"+side]
	var to := (point-socket).normalized()
	# As the hand reaches forward the collarbone travels with it and the
	# scapula lifts. Ease in before reaching the end of the elbow's range.
	var demanded := (point-socket-neutral).length()/arm_limit
	var action := .152+.426*smoothstep(.63,1.12,demanded)+.057*strain
	var glide := neutral.normalized()
	var reach_dir := to-glide*to.dot(glide)
	var arm_shift := Basis(Quaternion(glide,(glide+action*reach_dir).normalized()))
	var rotation := arm_shift*chest_frame.basis
	var shoulder := socket+arm_shift*neutral
	solved["Shoulder"+side] = Transform3D(rotation,socket)
	var span := point-shoulder
	var extension := soften(span.length(),arm_limit-.0006,.076*arm_limit)
	var length_min := arm_limit*(.202 if big else .253)
	var amount := clampf(accuracy,.0,1.)
	if before.has(key):
		# Avoid a wrist passing through the shoulder as an interrupted action
		# changes direction. Preserve the exact final landing of the slow palm.
		var previous: Transform3D = before[key]
		var movement := pose_spin*last_spin.transposed()
		var last_bearing: Vector3 = movement*(previous.origin-before["Upper"+side].origin).normalized()
		var angle := last_bearing.angle_to(span)
		if angle>.478 and amount<1.:
			span = last_bearing.slerp(span.normalized(),lerpf(.478/angle,1.,amount))*span.length()
		var old_basis := movement*previous.basis
		var distance := old_basis.get_rotation_quaternion().angle_to(turn.get_rotation_quaternion())
		if distance>.361:
			turn = old_basis.slerp(turn,lerpf(.361/distance,1.,amount))
	var wish := shoulder+span.normalized()*maxf(length_min,extension)
	var tip := chain("Upper"+side,"Lower"+side,key,shoulder,wish,pole,turn)
	var bend := 1.-tip.distance_to(shoulder)/arm_limit
	muscle("Flex"+side,"Upper"+side,rest["Lower"+side],.116+1.81*bend+.421*strain)
	var fore: Transform3D = solved["Lower"+side]
	var axis := fore.origin.direction_to(tip)
	var along: Vector3 = rest[key].normalized()
	var across := along.cross(Vector3.RIGHT).normalized()
	var aim := turn*across
	aim -= axis*aim.dot(axis)
	var roll := (fore.basis*across).signed_angle_to(aim,axis)
	roll = clampf(roll,-1.071,1.071)*.616
	var prev := float(local_rotations.get(side,roll))
	roll = lerpf(prev,roll,.31)
	local_rotations[side] = roll
	var pronate := Basis(axis,roll)*fore.basis
	solved["Twist"+side] = Transform3D(pronate,fore*rest["Twist"+side])
	for digit in 5:
		var firm := clampf(grip+.045*breath+.055*sin(clock*3.14+digit*.62),.0,1.)
		var curl := (lerpf(-.208,.444,firm) if big and side=="L" else lerpf(-.238,.067,firm))
		curl *= (1.+.069*digit) if digit<4 else -.61
		var splay := .051*(1.-firm)*(float(digit)-1.5)
		follow("Finger"+str(digit)+side,key,Basis.from_euler(Vector3(splay,.0,-outward*curl)))


func chest(head:Vector3, mantle:=Vector3.ZERO) -> void:
	var glance := Basis.from_euler(head)
	if fade>.0: glance = glance.slerp(source.Ribs.basis.inverse()*source.Brow.basis,fade)
	var cervical := Basis.IDENTITY.slerp(glance,.39)
	follow("Neck","Ribs",cervical)
	follow("Brow","Neck",cervical.transposed()*glance)
	if big:
		for side in SIDES:
			follow("Veil"+side,"Ribs",Basis.IDENTITY)
	else:
		follow("Mantle","Ribs",Basis.from_euler(mantle))
		follow("SilkTie","Mantle")
	drape()


func drape() -> void:
	var drive := step_drive
	var amplitude := .074 if big else .123
	var local: Basis = pose_spin.transposed()*solved.Ribs.basis
	var fall := local.get_euler()
	var target := Vector3(-.093-.15*drive-.13*strain-.29*fall.x+amplitude*sin(clock*2.93),
						  -.46*fall.y+.08*cos(clock*3.2),-.21*fall.z+.054*sin(clock*2.31+.78))
	# Damped angular inertia. Updated exactly once at each non-frozen tick.
	mantle_rate = .72*mantle_rate+(target-mantle_swing)*.076
	mantle_swing += mantle_rate
	for i in 2:
		var side: String = SIDES[i]
		var sign_i := float(2*i-1)
		var leader := "Ribs" if big else "Mantle"
		var phase := clock*4.18+sign_i*1.88
		var fan := amplitude*sin(phase)+.07*sign_i*strain
		var flow := Vector3(.48*mantle_swing.x,.46*mantle_swing.y+fan*.37,mantle_swing.z+.34*fan)
		if big:
			# A long panel hanging down the back lags behind the ribcage.
			flow.x -= .52*maxf(.0,fall.x)
		follow("Cape"+side,leader,Basis.from_euler(flow))
		var tail := Vector3(.43*mantle_swing.x+.068*sin(phase-.83),.47*mantle_swing.y,.62*fan)
		follow("Fringe"+side,"Cape"+side,Basis.from_euler(tail))
		var hip: Transform3D = solved.Trunk
		var leg: Transform3D = solved["Thigh"+side]
		var leg_dir: Vector3 = hip.basis.transposed()*leg.basis*rest["Shin"+side].normalized()
		var flap := Vector3(-.475*leg_dir.z+.34*mantle_swing.x-.142*drive+.043*fan,
				.414*mantle_swing.y-.12*sign_i*drive, .433*leg_dir.x+.47*fan)
		follow("Hem"+side,"Trunk",Basis.from_euler(flap))
	# Both sides must exist before reading vertices across a centre seam.
	if not grounded: return
	for side in SIDES:
		if big and solved.Trunk.origin.y<1.54:
			fold("Fringe"+side)
		if solved.Trunk.origin.y < (1.22 if big else .89):
			fold("Hem"+side)


func flush() -> void:
	for name: String in index:
		var p: String = parents[name]
		var absolute: Transform3D = solved[name]
		absolute.basis = absolute.basis*orient[name]
		if p!="":
			var parent: Transform3D = solved[p]
			parent.basis = parent.basis*orient[p]
			absolute = parent.inverse()*absolute
		bones.set_bone_pose(index[name],absolute)
	bones.force_update_all_bone_transforms()


func point(key:String,offset:=Vector3.ZERO) -> Vector3:
	return root.global_transform*(solved[key]*offset)


func lowest(key:String) -> float:
	var low := INF
	for sample: Array in contacts.get(key,[]):
		var y := .0
		for part: Array in sample:
			var at: Transform3D = solved[part[0]]
			y += (at*part[1]).y*part[2]
		low = minf(low,y)
	return low


## Compress the hanging end as it pools on the ground. Do not push up the
## entire body when a vent in the coat meets the floor on a kneeling pose.
func fold(key:String) -> void:
	var low := lowest(key)
	if low>.034: return
	var panel: Transform3D = solved[key]
	var height := maxf(.03,panel.origin.y-low)
	var depth := -soften(low-.012,.0,.022)
	var compress := clampf(1.-1.73*depth/height,.33,1.)
	var frame: Basis = panel.basis*orient[key]
	var expand := 1.+.086*(1.-compress)
	var squash := Basis.from_scale(Vector3(expand,compress,compress))
	panel.basis = frame*squash*orient[key].transposed()
	solved[key] = panel


## Preserve the full roll speed. Use weighted skin support on the side of
## the body presented to the ground, including the brim, boots and sleeves.
func clear_floor() -> void:
	var low := INF
	for key: String in contacts:
		low = minf(low,lowest(key))
	var delta := .007-low
	for label: String in solved:
		solved[label].origin.y += delta
