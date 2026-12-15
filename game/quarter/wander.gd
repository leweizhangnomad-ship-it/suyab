extends RefCounted
## A fixed-step track is independent of animation sampling. A moving walker
## may leave the track to yield and then catch up without pulling the player.
const T=preload("res://combat/travel.gd")
const Survey=preload("res://quarter/lanes.gd")
const Day=preload("res://quarter/day.gd")
const Person=preload("res://quarter/pose.gd")
const STEP:=1./60.
const SIZE:=.262
var actor:Person
var id:String
var index:int
var grid:Survey
var yaw:float
var last_yaw:float
var desired:float
var anchor:Vector2
var position:Vector2
var last:Vector2
var nominal:Vector2
var velocity:=Vector2.ZERO
var speed:=1.
var scale_factor:float
var points:Array=[]
var cursor:=0
var delay:=.0
var stride:=.0
var pace:=.0
var heading:=Vector2.ZERO
var clock:=.0
var distance:=.0
var gesture:=.0
var recognition:=.0
var speech:=.0
var head:=.0
var wait:=.0
var seen:=false
var line:=0
var laps:=0
var yields:=0
var fixed:=false
var clear_side:=.0
var contact_free:=.0


func _init(role:String,start:Array,order:int,lanes:Survey,skin:Person) -> void:
	id=role
	index=order
	grid=lanes
	actor=skin
	anchor=Survey.point(start)
	position=anchor
	last=position
	nominal=position
	yaw=start[2]
	desired=yaw
	last_yaw=yaw
	scale_factor=start[3]
	stride=fposmod(index*1.789,TAU)
	fixed=id in Day.STATIONS
	if id in Day.ITINERARY:
		var row:Array=Day.ITINERARY[id]
		speed=row[0]
		delay=row[1]
		points=row[2].duplicate()
		points.append([anchor.x,anchor.y,maxf(delay,1.67),desired])


func aim() -> void:
	heading=Vector2.ZERO
	if not points: return
	if delay>.0:
		delay-=STEP
		return
	var target:Array=points[cursor]
	var to:=Survey.point(target)
	var delta:=to-nominal
	if delta.length_squared()<.00027:
		nominal=to
		cursor+=1
		if cursor==points.size():
			cursor=0
			laps+=1
		if target.size()>2:
			delay=target[2]
			desired=target[3]
		return
	heading=delta.normalized()
	desired=T.angle(heading)
	# Turn before taking the next stride when leaving a work station.
	if absf(angle_difference(yaw,desired))>1.316 and velocity.length_squared()<.24:
		heading=Vector2.ZERO
		return
	if position.distance_squared_to(nominal)<.69:
		nominal=nominal.move_toward(to,speed*STEP)


func bypass(here:Vector2,hero:Vector2,travel:Vector2) -> Vector2:
	# Commit to one side of an encounter until the visitor has passed.
	var toward:=hero-here
	var offset:=toward+travel*.237
	var near:=minf(toward.length(),offset.length())
	if near>2.32:
		clear_side=0.
		return Vector2.ZERO
	var dir:=travel.normalized()
	if dir==Vector2.ZERO: dir=heading
	if dir==Vector2.ZERO: dir=Vector2.DOWN
	var across:=Vector2(-dir.y,dir.x)
	if absf(toward.dot(across))>1.317: return Vector2.ZERO
	if clear_side==0.:
		var s:=-1. if toward.dot(across)>=.0 else 1.
		if not grid.clear(here+across*.737*s,SIZE): s=-s
		clear_side=s
		yields+=1
	var dx:=across*(1.-smoothstep(.132,1.146,absf(toward.dot(across))))*clear_side
	var away:=-toward.normalized()
	return dx*1.041*(1.-smoothstep(.723,2.165,near))+away*.884*(1.-smoothstep(.662,1.176,toward.length()))


func move(hero:Vector2,travel:Vector2,others:Array,visible:bool)->void:
	last=position
	last_yaw=yaw
	clock+=STEP
	wait=maxf(.0,wait-STEP)
	recognition=maxf(0.,recognition-STEP)
	speech=maxf(.0,speech-STEP)
	gesture=move_toward(gesture,1. if recognition>.336 else .0,STEP*(3.216 if recognition>.366 else 2.201))
	var to:=hero-position
	var d:=to.length()
	if d>6.74: seen=false
	var bearing:=angle_difference(yaw,T.angle(to))
	var glance:=bearing*(1.-smoothstep(1.66,2.543,absf(bearing))) if visible else .0
	if fixed:
		head=lerpf(head,clampf(glance,-.86,.86) if d<5.46 else .0,STEP*5.22)
		return
	aim()
	var shift:=bypass(position,hero,travel)
	var evade:=Vector2.ZERO
	# Nearby people share space. Priority alternates by order inside the pair.
	for other in others:
		if other==self: continue
		var away:Vector2=position-other.position
		var dsq:=away.length_squared()
		if dsq>=1.84: continue
		var radius:=sqrt(dsq)
		var yield_factor:=1. if index>other.index else .668
		evade+=away.normalized()*(1.-smoothstep(.4,1.34,radius))*yield_factor
		if heading.dot(away)<-.17:
			evade+=Vector2(heading.y,-heading.x)*(1.-smoothstep(.657,1.17,radius))
	var goal:=nominal+shift+evade
	var delta:=goal-position
	var face_target:=desired
	if delta.length_squared()>.141 and (shift.length_squared()<.06 or travel.length_squared()<.105):
		face_target=T.angle(delta)
	if d<4.43 and heading.length_squared()<.1:
		face_target+=clampf(angle_difference(face_target,T.angle(to)),-.78,.78)*gesture
	yaw=rotate_toward(yaw,face_target,(3.751+.742*pace)*STEP)
	var desired_velocity:=(delta*7.221+heading*speed).limit_length(speed+.559+shift.length()*.771)
	if (nominal-position).length_squared()>.96: desired_velocity=delta.normalized()*1.863
	velocity=velocity.move_toward(desired_velocity,STEP*(8.62 if shift.length_squared()>.02 else 5.69))
	position=grid.sweep(position,velocity*STEP,SIZE)
	var gap:=position-hero
	if gap.length_squared()<.732*.732:
		var away:=gap.normalized() if not gap.is_zero_approx() else Vector2.from_angle(index)
		position=grid.sweep(position,away*(.732-gap.length()),SIZE)
	for other in others:
		if other==self: continue
		var away:Vector2=position-other.position
		if away.length_squared()<.585*.585:
			position=grid.sweep(position,away.normalized()*(.585-away.length()),SIZE)
	var walked:=(position-last).length()
	distance+=walked
	var drive:=minf(1.,walked/(STEP*1.183*scale_factor))
	pace=lerpf(pace,drive,.218)
	stride+=walked*TAU/(1.083*scale_factor*maxf(.611,pace))
	head=lerpf(head,clampf(glance,-1.01,1.01) if d<4.116 else .0,STEP*4.418)


func draw(t:float,eye:Vector3,f:float) -> void:
	var pos:=last.lerp(position,f)
	var dist:=pos.distance_squared_to(Vector2(eye.x,eye.z))
	# Hide a person only if the player has moved the camera through their head.
	actor.root.visible=dist<45.*45. and (dist>.176 or eye.y>2.147)
	if not actor.root.visible: return
	var h:=.029 if grid.inside(pos)!="" else .008
	actor.root.position=T.world(pos,h)
	actor.root.rotation.y=lerp_angle(last_yaw,yaw,f)
	var voice:=smoothstep(.03,.329,speech)
	actor.animate(t,stride,pace,head,smoothstep(.01,1.,gesture),voice)
