extends RefCounted
## The slow palm from the study now follows a real target up to its commitment.
const Body = preload("res://actor/body.gd")
const Guard = preload("res://combat/keeper.gd")
const Travel = preload("res://combat/travel.gd")
const Stride = preload("res://actor/stride.gd")

var rise := 0.
var power := 0.
var kick := 0.
var ink_time := 12.
var active := 0.
var hand := "R"
var trunk := Vector3.ZERO
var pelvis := Vector3.ZERO
var tilt := Vector3.ZERO
var head := Vector3.ZERO
var right := Vector3.ZERO
var left := Vector3.ZERO
var pole_r := Vector3.ZERO
var pole_l := Vector3.ZERO
var palm_r := Vector3.ZERO
var palm_l := Vector3.ZERO
var feet: Array[Vector3] = []
var breath := 0.


static func bell(a:float,b:float,t:float) -> float:
	return sin(PI*smoothstep(a,b,t))


static func hold(a:float,b:float,c:float,d:float,t:float) -> float:
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))


func seal(t:float, rig:Body, keeper:Guard) -> void:
	ink_time = (t-keeper.impact_at)/60.
	var load_up := hold(0.,19.,21.,39.,t)
	rise = hold(11.,47.,69.,90.,t)
	power = hold(24.,53.,70.,88.,t)
	kick = bell(71.,115.,t)
	active = hold(72.,82.,90.,99.,t)
	var rise_hand := smoothstep(14.,53.,t)
	var fall := smoothstep(69.,90.,t)
	var hit := hold(70.,90.,101.,142.,t)
	var drive := hold(67.,90.,108.,159.,t)
	var lift := hold(105.,132.,133.,160.,t)
	var rumble := .0
	if t>=90.:
		rumble = sin((t-90.)*.34)*exp(-.124*(t-90.))
	var goal := rig.root.to_local(Travel.world(keeper.contact,.536))-Basis(Vector3.UP,.158)*Vector3(0,0,.07)
	var reach := clampf(goal.z/3.1,.39,1.)
	var move := hold(67.,87.,121.,162.,t)
	feet[0].z += .987*move*reach
	feet[0].y += .297*bell(67.,87.,t)+.204*bell(121.,162.,t)
	feet[1].z += .254*hold(85.,99.,109.,123.,t)*reach
	feet[1].y += .092*(bell(85.,99.,t)+bell(109.,123.,t))
	trunk += Vector3(.116*rise-.106*drive,-.286*load_up+.049*rise-.517*hit-.068*rumble,
		.937*drive*reach-.086*rise+.143*lift)
	var drive_side := hold(65.,88.,98.,143.,t)
	var recoil := bell(90.,111.,t)
	tilt += Vector3(.182*load_up-.211*rise+.874*drive_side+.289*lift+.069*recoil,
		-.31*rise+.553*drive_side-.085*lift, -.185*rise+.113*drive_side+.026*rumble)
	pelvis += Vector3(.12*recoil,.114*hold(63.,83.,100.,141.,t)-.135*rise,-.031*load_up)
	head.y += .178*drive-.146*lift
	head.x += -.087*rise+.049*rumble
	var home := right
	right += Vector3(.056,-.19,.31)*load_up
	right = right.lerp(Vector3(-1.456-.17*rise,4.725+.085*breath,.68),rise_hand)
	right += Vector3(-.56,.73,1.32)*bell(16.,52.,t)
	right = right.lerp(goal,fall)
	right += Vector3(-.397,.462,.889)*bell(69.,90.,t)
	right += Vector3(-.034,.017,-.016)*rumble
	right = right.lerp(home,smoothstep(104.,160.,t))
	right += Vector3(-.374,.281,.214)*bell(117.,148.,t)
	pole_r = Vector3(-1,.046+.74*hit,-.68+1.6*hit)
	palm_r = Vector3(-2.898*hold(28.,49.,70.,90.,t)-.44*bell(72.,90.,t),.158,.09*breath*(1.-hit))
	left += Vector3(.602*rise+.796*hit,.946*rise+.52*hit,.68*rise-.82*hit)
	left += Vector3(.176,.342,-.23)*bell(73.,101.,t)
	left -= Vector3(.11,.21,.24)*bell(25.,56.,t)
	palm_l.z = .39*hit


func sweep(at:float, side:float, first:float, end:float, t:float, flourish:=false) -> void:
	var p := t-at
	var ready := hold(first,at-18.,at-10.,at+1.,t)
	var swing := smoothstep(-11.,14.,p)
	var reach := hold(-12.,-.5,4.,21.,p)
	var follow := hold(at-8.,at+9.,at+11.,end,t)
	var hold_arm := hold(first,at-12.,at+11.,end,t)
	var direction := (swing-.50)*2.821
	var windup := 1. if flourish else .0
	rise = ready*(.36+.29*windup)
	kick = bell(at-10.,at+24.,t)
	active = hold(-10.,-3.,9.,21.,p)
	hand = "L" if side>0. else "R"
	var lead_step := hold(first,at-19.,at-14.,at-2.,t)
	var drive := hold(at-14.,at+2.,at+11.,end-2.,t)
	pelvis += Vector3(.077*(lead_step-drive),
			side*(.175*lead_step-.242*drive),side*(.096*lead_step-.065*drive))
	trunk += Vector3(side*(.24*ready-.384*follow),-.286*ready-.375*reach,.315*reach)
	tilt += Vector3(.176*ready+.412*reach+.24*follow,
		side*(.78*ready-1.116*follow-.266*reach),side*(.181*ready-.283*follow))
	head.y += side*(.19*follow-.12*ready)
	var arc := Vector3(-side*sin(direction)*2.774,1.424-.27*reach+.314*follow,cos(direction)*2.686+.16)
	arc.y += (.396+.774*windup)*ready
	var off := Vector3(-side*.604,2.152,.981).lerp(Vector3(-side*1.624,2.234,-.91),follow)
	var lag := (smoothstep(-9.,16.,p)-.5)*2.821
	var hand_tip := Vector3(-.862*reach-.147,side*(-.12-lag),side*(-1.13-.17*reach))
	if side>0.:
		left = left.lerp(arc,hold_arm)
		right = right.lerp(off,hold_arm)
		palm_l = palm_l.lerp(hand_tip,hold_arm)
		pole_l = Vector3(1.,.6,-.64)
		palm_r.x -= .56*ready
	else:
		right = right.lerp(arc,hold_arm)
		left = left.lerp(off,hold_arm)
		palm_r = palm_r.lerp(hand_tip,hold_arm)
		pole_r = Vector3(-1.,.6,-.64)
		palm_l.x -= .56*ready


const LINKS := ["trunk","pelvis","tilt","head","right","left","pole_r","pole_l","palm_r","palm_l"]


func pair(t:float) -> void:
	# Overlap both gestures through the transfer. The hips reverse first.
	var neutral := {}
	var outgoing := {}
	if t>58. and t<84.:
		for key in LINKS: neutral[key]=get(key)
	if t<84.:
		sweep(51.,-1.,11.,97.,t)
		var cross := hold(.0,12.,16.,36.,t)
		right = right.lerp(Vector3(.31,2.293,1.23),cross)
		left = left.lerp(Vector3(-.273,2.022,1.37),cross)
		palm_r.x -= 1.22*cross
		palm_l.x -= 1.22*cross
		head.x += .175*cross
		trunk.y -= .242*cross
		if t<=58.: return
		for key in LINKS:
			outgoing[key]=get(key)
			set(key,neutral[key])
	var release := active
	var momentum := kick
	sweep(113.,1.,61.,173.,t,true)
	var high := 1.-smoothstep(64.,91.,t)
	right = right.lerp(Vector3(2.365,1.812,.391),high)
	left = left.lerp(Vector3(1.655,2.31,-.783),high)
	trunk.x += .337*high
	tilt += Vector3(.174,.814,.219)*high
	palm_r.z += 1.08*high
	power = .48*hold(75.,91.,96.,111.,t)
	if t>=84.: return
	for key in LINKS:
		var offset := 0. if key in ["pelvis","trunk"] else (6. if key in ["palm_l","palm_r"] else 3.)
		var blend := smoothstep(58.+offset,78.+offset,t)
		set(key,outgoing[key].lerp(get(key),blend))
	if t<=72.:
		hand = "R"
		active = release
	kick = momentum


func rush(t:float) -> void:
	var load_up := hold(0.,27.,42.,61.,t)
	var surge := hold(39.,58.,73.,108.,t)
	var thrust := hold(55.,68.,76.,119.,t)
	var brake := hold(64.,73.,78.,97.,t)
	var recoil := bell(81.,125.,t)
	rise = .63*load_up
	power = .314*hold(19.,41.,45.,58.,t)
	kick = surge
	active = hold(48.,60.,74.,88.,t)
	pelvis += Vector3(-.133*load_up+.072*brake,.157*hold(37.,58.,71.,114.,t),.056*recoil)
	trunk += Vector3(.19*load_up-.213*surge,-.47*load_up-.18*surge-.29*brake,
		-.168*load_up+.57*thrust-.14*recoil)
	tilt += Vector3(.52*load_up+.601*surge+.217*brake,
		-.28*load_up+.314*surge,-.163*surge)
	head.x += .21*load_up-.095*surge
	right = right.lerp(Vector3(-.899,2.522,1.274),load_up)
	left = left.lerp(Vector3(.621,1.234,1.794),load_up)
	right = right.lerp(Vector3(-.581,1.491,1.821),surge)
	left = left.lerp(Vector3(.757,1.466,1.699),surge)
	right = right.lerp(Vector3(-.266,1.391,2.851),thrust)
	left = left.lerp(Vector3(.333,1.126,2.581),thrust)
	palm_r += Vector3(-1.227*load_up-1.033*surge,0.,.258*surge)
	palm_l += Vector3(-1.049*surge,0.,-.269*surge)
	pole_r.y += .71*surge
	pole_l.y += .56*surge


func kneel(t:float) -> void:
	var break_step := smoothstep(2.,35.,t)
	var down := smoothstep(25.,72.,t)
	var exhale := smoothstep(67.,132.,t)
	var jolt := .0
	if t>=67.:
		jolt = sin((t-67.)*.31)*exp(-.14*(t-67.))
	power = hold(9.,44.,53.,126.,t)
	rise = power
	kick = bell(24.,87.,t)
	trunk += Vector3(-.21*down,-.26*break_step-.742*down-.063*jolt,-.23*break_step)
	tilt += Vector3(-.486*break_step+1.195*down+.123*exhale,.196*break_step,-.22*down)
	head.x += -.12*break_step+.87*down
	right = right.lerp(Vector3(-1.38,2.3,1.09),break_step).lerp(Vector3(-1.19,.548,1.55),down)
	left = left.lerp(Vector3(.44,2.483,1.01),break_step).lerp(Vector3(.57,.72,1.56),down)
	feet[0].z -= .449*break_step
	feet[1].z += .61*break_step


func animate(rig:Body, keeper:Guard, step:Stride, clock:float, f:float, sub:float) -> void:
	var stamp := float(step.serial)/60. if step.serial else clock
	if not rig.begin(keeper,step,stamp,f): return
	pose(rig,keeper,step,stamp,1.,.0)
	rig.finish(keeper,f)


func pose(rig:Body, keeper:Guard, step:Stride, clock:float, f:float, sub:float) -> void:
	var t := maxf(.0,keeper.age+sub)
	rig.transition(keeper,keeper.action*10+keeper.move_id,t,7.)
	feet = step.feet(keeper,f)
	var speed := step.drive
	var stride := sin(step.phase)*speed
	var swing := cos(step.phase)*speed
	breath = sin(clock*1.62)+.219*sin(clock*3.24)
	var pain := sin(PI*keeper.hurt/9.)
	var weary := 1.-smoothstep(.0,.52,float(keeper.hp)/Guard.LIFE)
	var shiver := sin(1.62*clock-.49)
	pelvis = Vector3(.012*breath,.029*sin(clock*1.66-.26),.03*step.under_load)
	trunk = Vector3(.052*breath-.073*stride,1.831+.027*breath-.067*speed+.082*absf(stride),.041-.043*pain)
	tilt = Vector3(.106+.026*breath+.127*speed-.088*pain,.014+.139*swing,.023*breath+.053*stride)
	head = Vector3(.249-.081*pain,-.045,-.043*breath-.074*pain)
	right = Vector3(-1.034-.078*breath,1.317+.055*breath+.23*swing,.763+.72*swing)
	left = Vector3(1.084+.073*breath,1.286-.057*breath-.19*swing,.751-.71*swing)
	pole_r = Vector3(-1.,.06,-.77)
	pole_l = Vector3(1.,.0,-.895)
	palm_r = Vector3(-.221,.159,.056*breath)
	palm_l = Vector3(-.297,.06,.0)
	tilt.z += .017*weary*shiver-.025*pain
	tilt.x += .035*weary-.019*shiver
	palm_r.x -= .051*shiver
	palm_l.z += .087*shiver
	left.y += .025*shiver-.071*weary
	head.y += .018*sin(clock*1.18)+.046*pain
	rise = 0.
	power = 0.
	kick = 0.
	ink_time = 12.
	active = 0.
	hand = "R"
	if keeper.action==Guard.CAST:
		match keeper.move_id:
			Guard.SEAL: seal(t,rig,keeper)
			Guard.GALE: sweep(43.,1.,0.,92.,t)
			Guard.PAIR: pair(t)
			Guard.RUSH: rush(t)
	elif keeper.action==Guard.FALLEN:
		kneel(t)
	var boots: Array[Basis] = [Basis(Vector3.UP,-.17),Basis(Vector3.UP,.31)]
	var hips := tilt*Vector3(.46,.41,.42)+Vector3(.0,-.087*swing,-.049*step.under_load)+pelvis
	rig.grip = .165+.71*active+.19*rise
	rig.strain = .234*rise+.671*active+.154*power
	for i in 2: boots[i] *= Basis(Vector3.RIGHT,step.toe_angle[i])
	rig.stance(trunk,Basis.from_euler(tilt),feet,boots,true,Basis.IDENTITY,Basis.from_euler(hips))
	rig.arm("R",right,pole_r,palm_r,hold(84.,89.,99.,112.,t) if keeper.action==Guard.CAST and keeper.move_id==Guard.SEAL else .0)
	rig.arm("L",left,pole_l,palm_l)
	rig.chest(head-tilt*Vector3(.59,.62,.79))
