extends RefCounted
## A level gaze and relaxed hands on the same hand/boot/cloth rig as the bout.
## Step.phase is shared with the planted foot, so speed changes do not restart it.
const Pilot = preload("res://combat/pilgrim.gd")
const Body = preload("res://actor/body.gd")
const Stride = preload("res://actor/stride.gd")
var rush := 0.
var glance := Vector2.ZERO
var gaze := Vector2.ZERO


func animate(rig:Body, hero:Pilot, step:Stride, _clock:float, f:float) -> void:
	var t := float(step.serial)/60.
	if not rig.begin(hero,step,t,f): return
	var walk := step.drive
	var run := smoothstep(.47,1.,walk)
	var strength := sqrt(walk)
	var turn := clampf(angle_difference(hero.old_yaw,hero.yaw)*5.,-1.,1.)
	var breath := sin(t*1.94)+.156*sin(t*3.88-.42)
	var swing := sin(step.phase-1.25)*strength
	var rise := .5-.5*cos(step.phase*2.-.34)
	var weight := sin(step.phase)*strength
	var tilt := Vector3(.044+.014*breath+.187*run+.024*walk, -.046+.183*swing, .033*weight-.074*turn)
	var waist := Vector3(.034+.051*run,-.132*swing,-.058*weight)
	var center := Vector3(.021*weight+.011*sin(1.94*t-.67),
			.865+.008*breath+walk*(-.079+.055*rise),.013+.029*walk)
	var feet := step.feet(hero,1.)
	var boots: Array[Basis] = [Basis(Vector3.UP,-.214), Basis(Vector3.UP,.147)]
	for i in 2: boots[i] *= Basis(Vector3.RIGHT,step.toe_angle[i])
	rig.grip = .181+.23*run
	rig.strain = .065+.31*walk
	rig.stance(center,Basis.from_euler(tilt),feet,boots,true,Basis.IDENTITY,Basis.from_euler(waist))
	var root: Vector3 = rig.solved.Trunk.origin
	for side in 2:
		var sign_side := 2.*side-1.
		var follow := -sign_side*swing
		var forward := .059+.036*breath+.07*run+(.279+.071*run)*follow
		var lift := -.069+.011*sin(t*1.94-.61)+.154*run+.112*follow*follow+.104*follow*run
		var palm := Vector3(sign_side*(.299+.012*breath+.036*walk),lift,forward)
		var pole := Vector3(sign_side*.47,-.53,-.852)
		var wrist := Vector3(-.25-.36*follow-.47*run,sign_side*.01,sign_side*.08)
		rig.arm(Body.SIDES[side],root+palm,pole,wrist)
	gaze = gaze.lerp(glance,.076)
	var head := Vector3(-.043+.029*cos(t*1.94)+gaze.y,.09*sin(t*.92)+.23*turn+gaze.x,.015*breath)
	var coat := Vector3(-.058-.165*walk-.052*breath,-.104*swing,.05*sin(t*1.94-.59))
	rig.chest(head-tilt*Vector3(.82,.72,.68),coat)
	rush = .172*walk
	rig.finish(hero,f)
