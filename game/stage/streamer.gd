extends RefCounted
## World-space, fixed-step control polygon for a strip of silk. A damped
## spring keeps the authored wind pattern. Length, floor, torso and the knot
## constrain it. The drawn in-between never feeds back into the solver.
var owner := 0
var tick := 0
var previous := PackedVector3Array()
var present := PackedVector3Array()
var path := PackedVector3Array()
var check_floor := .0
var longest := .0


func push(id:int, sample:int, target:PackedVector3Array, span:float,
		width:float, chest:Vector3, radius:float) -> void:
	if id==owner and sample==tick: return
	var last := target.size()-1
	var step := span/last
	check_floor = width+.022
	var reset := id!=owner or target.size()!=present.size() or absi(tick-sample)>4
	var next := target.duplicate()
	if reset:
		previous = target.duplicate()
		present = target.duplicate()
		longest = .0
	owner = id
	tick = sample
	for j in range(1,last+1):
		var t := float(j)/last
		var v := (present[j]-previous[j]).limit_length(.197*span)
		var pull := lerpf(.47,.081,smoothstep(.0,.88,t))
		var tension := present[j-1]+present[mini(j+1,last)]-2.*present[j]
		next[j] = present[j]+(.61+.117*t)*v + pull*(target[j]-present[j])+.201*tension
		# Keep some of the knot's velocity without moving the end as a unit.
		next[j] += (next[0]-present[0])*(1.-smoothstep(.0,.39,t))*.361
	for iteration in 3:
		# Soft distance constraints. Backwards pass propagates the fold
		# upstream, forwards pass restores the knot and caps extension.
		if iteration==1:
			for j in range(last,1,-1):
				var segment := next[j-1]-next[j]
				var cap := next[j]+segment.limit_length(1.32*step)
				next[j-1] = next[j-1].lerp(cap,.57)
		for j in range(1,last+1):
			var t := float(j)/last
			var away := next[j]-chest
			if away.length_squared()<radius*radius:
				next[j] += (away.normalized()*radius-away)*smoothstep(.0,.26,t)
			var segment := next[j]-next[j-1]
			var max_step := step*1.28
			var along := (target[j]-target[j-1]).normalized()
			var d := segment.length()
			if d<step*.61: segment += along*(step*.61-d)
			next[j] = next[j-1]+segment.limit_length(max_step)
			next[j].y = maxf(next[j].y,minf(check_floor,next[0].y+step*.32*j))
			if iteration==2: longest = maxf(longest,next[j].distance_to(next[j-1])/step)
	previous = next if reset else present
	present = next


func interpolate(knot:Vector3, f:float) -> PackedVector3Array:
	if path.size()!=present.size(): path.resize(present.size())
	var correction := knot-previous[0].lerp(present[0],f)
	for j in path.size():
		var t := float(j)/(path.size()-1)
		path[j] = previous[j].lerp(present[j],f)+correction*(1.-smoothstep(.0,.35,t))
	path[0] = knot
	return path


func frame_at(j:int, preferred:Vector3, prior:Vector3) -> Vector3:
	var tangent := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
	var lay := preferred-tangent*tangent.dot(preferred)
	if j>0:
		var carry := prior-tangent*tangent.dot(prior)
		if carry.dot(lay)<.0: lay = -lay
		lay = carry.normalized().lerp(lay,.362)
	if lay.length_squared()<.00001:
		lay = tangent.cross(Vector3.RIGHT if absf(tangent.x)<.9 else Vector3.UP)
	return lay.normalized()
