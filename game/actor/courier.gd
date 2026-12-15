extends RefCounted
## Actor-local body mechanics. Contact frames are read from the action rules.
const Pilot = preload("res://combat/pilgrim.gd")
const Travel = preload("res://combat/travel.gd")
const Body = preload("res://actor/body.gd")
const Stride = preload("res://actor/stride.gd")
var rush := 0.
var arm_side := "R"
var acting := 0.
var takeoff: Array[Vector3] = []
var last_roll_age := -1
var roll_contact := -1


static func arch(a: float, peak: float, hold: float, b: float, t: float) -> float:
	return smoothstep(a,peak,t)*(1.-smoothstep(hold,b,t))


func animate(rig: Body, hero: Pilot, step: Stride, clock: float, f: float, sub: float) -> void:
	var stamp := float(step.serial)/60. if step.serial else clock
	if not rig.begin(hero,step,stamp,f): return
	pose(rig,hero,step,stamp,1.,.0)
	rig.finish(hero,f)


func pose(rig: Body, hero: Pilot, step: Stride, clock: float, f: float, sub: float) -> void:
	var t := maxf(.0,hero.age+sub)
	# A hit can catch a roll with both ankles above the support plane. Keep
	# rotating into a landing as the trunk recoils, then plant the feet.
	# Only the visual pose carries over. Hit stop, damage and input stay live.
	var struck := hero.action==Pilot.HURT or hero.action==Pilot.DOWN
	if rig.before.is_empty() or not struck:
		roll_contact = -1
	elif hero.age==0 and last_roll_age>=18 and last_roll_age<31:
		roll_contact = last_roll_age+1
	last_roll_age = hero.age if hero.action==Pilot.ROLL else -1
	var landing_steps := 32-roll_contact if roll_contact>=0 else 0
	var landing := t<landing_steps
	# At the handoff the lowest point can move from a sleeve to a boot.
	# Keep intermediate samples in contact even though the end pose is planted.
	rig.landing_arc = landing_steps>0 and t==landing_steps
	var action := Pilot.ROLL if landing else hero.action
	rig.transition(hero,action*10+hero.sequence,maxf(.0,t-landing_steps),3.5 if action==Pilot.ROLL else 5.)
	var feet := step.feet(hero,f)
	var boots: Array[Basis] = [Basis(Vector3.UP,-.34),Basis(Vector3.UP,.13)]
	var speed := step.drive
	var direction := step.travel_dir
	var stride := sin(step.phase)*speed
	var arm := cos(step.phase)*speed
	var breath := sin(clock*2.23)+.24*sin(clock*4.46+.32)
	var tired := 1.-smoothstep(8.,63.,hero.stamina)
	breath += tired*(.37*sin(clock*4.46-.43)+.11*cos(clock*6.69))
	var vest := Vector3(-.092-.046*breath-.19*speed,-.081*arm,.074*breath)
	var sway := Vector3(-.019*breath-.037*stride,.856+.013*breath-.063*speed+.059*absf(stride),.026+.018*arm)
	var tilt := Vector3(.182+.026*breath+.19*speed,-.18+.213*arm,.039*breath+.056*stride)
	sway.x += .034*step.under_load+.022*direction.x
	tilt.x += .063*direction.y
	tilt.z -= .073*direction.x+.019*step.under_load
	tilt.y += .06*direction.x+.035*sin(2.*clock-.21)
	var head := Vector3(-.185,.073,.054*breath)
	head.y += .09*direction.x-.021*sin(clock*1.7)
	head.z += .054*direction.x
	var R := Vector3(-.326+.039*breath,.157+.18*arm,.304+.248*arm)
	var L := Vector3(.22,.336-.117*arm,.504-.238*arm)
	var pole_r := Vector3(-.85,-.43,-.5)
	var pole_l := Vector3(.9,-.49,-.31)
	var wrap_r := Vector3(-.45,-.39,-.39)
	var wrap_l := Vector3(-.77,.04,.36)
	# Weight stays on the lead leg. The hands respond one beat after the ribs.
	var recover := sin(clock*2.23-.62)+.12*sin(clock*4.46-.14)
	R += Vector3(-.012*recover,.023*recover-.047*tired,-.031*tired)
	L += Vector3(.013*recover,.028*recover-.059*tired,.019*recover)
	wrap_l.x -= .056*recover
	wrap_r.z += .063*recover+.039*arm
	tilt.x += .043*tired
	var spin := Basis.IDENTITY
	var airborne := false
	var pelvic := Vector3.ZERO
	rush = .16*speed
	acting = 0.
	match action:
		Pilot.STRIKE:
			# Plant, unwind from the hips, carry the shoulder through contact,
			# then let the palm describe a shorter return arc above the elbows.
			var seq := hero.sequence
			var lead := -1. if seq==1 else 1.
			var heavy := float(seq==2)
			var second := float(seq==1)
			arm_side = "L" if seq==1 else "R"
			var hit := float(Pilot.START[seq])
			var end := float(Pilot.READY[seq])
			var at := t-hit
			var rise := smoothstep(.0,hit-6.5,t)
			var uncoil := smoothstep(-8.4,1.,at)
			var over := smoothstep(-1.,8.4,at)
			var settle := 1.-smoothstep(hit+7.,end-2.,t)
			var load_up := rise*(1.-uncoil)
			var push := uncoil*settle
			var coil := arch(.0,hit-7.6,hit-7.5,hit+.6,t)
			var hips_first := arch(hit-9.1,hit-.8,hit+2.,end-4.,t)
			var fling := arch(hit-3.,hit+6.,hit+9.,end-1.,t)
			var recoil := arch(hit+1.,hit+6.,hit+8.,end,t)
			var stretch := smoothstep(-6.55,1.25,at)
			var hand_start := smoothstep(-7.85,1.3,at)
			var loaded := smoothstep(.0,hit-6.4,t)
			var through := smoothstep(-2.,7.2,at)
			var return_arm := smoothstep(hit+5.,end-.37,t)
			acting = arch(hit-6.,hit-.5,hit+3.4,hit+12.,t)
			pelvic += Vector3(-.068*coil+.093*hips_first,
					lead*(-.33*coil+.364*hips_first+.059*fling),-.088*lead*(coil-hips_first))
			sway += Vector3(lead*(.076*push-.071*coil),-(.112+.051*heavy)*coil-.059*push-.033*recoil,
				.126*hips_first-.06*coil+.028*fling)
			tilt += Vector3((.12-.234*heavy)*load_up+(.24+.098*heavy)*push+.064*fling-.13*recoil,
				lead*(-.643*load_up+(.934-.102*second)*push+.287*fling),
				lead*((-.149-.052*heavy)*load_up+.131*push+.046*fling))
			head += Vector3(.045*load_up-.11*acting-.032*fling,-.09*lead*acting,-.067*lead*fling)
			vest += Vector3(-.243*push-.113*recoil,lead*(.116*load_up-.302*fling),.164*lead*recoil)
			# The middle strike hooks in from the side. The last one has a
			# longer high arc and drops its weight into the follow-through.
			var winding := Vector3(-lead*(.425+.105*second+.146*heavy),
					.254+.197*second+.462*heavy,-.135+.111*second-.054*heavy)
			var goal := Vector3(-lead*(.071+.037*heavy),.398+.082*second+.121*heavy,.999+.094*heavy)
			var origin_hand := R if seq!=1 else L
			var active := origin_hand.lerp(winding,loaded)
			active.x = lerpf(active.x,goal.x,hand_start)
			active.y = lerpf(active.y,goal.y,stretch)
			active.z = lerpf(active.z,goal.z,stretch)
			var arc := sin(PI*stretch)
			active.x += lead*(-(.202+.178*second)*arc+(.433+.203*second)*through)
			active.y += (.099+.163*heavy)*arc-(.042+.271*heavy)*over
			active.z -= (.143+.147*second)*over
			active = active.lerp(origin_hand,return_arm)
			active.x -= lead*.136*sin(PI*return_arm)
			active.y -= .105*sin(PI*return_arm)
			var off := Vector3(.458*lead,.285,.643).lerp(Vector3(.423*lead,.073,-.207),uncoil)
			var relax := .84*push+.091*fling
			var wrist := Vector3(-1.25*acting-.317*relax,-lead*(.161*load_up-.46*fling),lead*(.378*acting+.23*fling))
			var block := lerpf(.0,.67,loaded)*(1.-return_arm)+.282*push
			if seq==1:
				L = active
				R = R.lerp(off,block)
				wrap_l = wrap_l.lerp(wrist,clampf(load_up*.53+acting+.63*fling,.0,1.))
				pole_l += Vector3(-.074,.135+.27*acting,-.166)*rise*settle
			else:
				R = active
				L = L.lerp(off,block)
				wrap_r = wrap_r.lerp(wrist,clampf(load_up*.53+acting+.63*fling,.0,1.))
				pole_r += Vector3(.074,.091+.276*acting+.35*heavy,-.127)*rise*settle
			rush = .18*load_up+.396*push+.293*fling
		Pilot.ROLL:
			# Hook one elbow towards the ribs and pass the shoulders between
			# the feet. The leading leg unfolds first, keeping the exit low.
			if landing:
				t += roll_contact
			var direct := rig.root.global_basis.inverse()*Travel.world(hero.roll_dir)
			var axis := Vector3.UP.cross(direct).normalized()
			var roll_side := -1. if direct.x<-.18 else 1.
			var reverse := maxf(.0,-direct.z)
			var side := absf(direct.x)
			var fold := arch(.0,7.2,21.8,34.4,t)
			var scoop := arch(.0,4.5,5.5,10.6,t)
			var unfold := arch(18.5,25.2,26.1,35.8,t)
			var tuck := arch(1.,8.,19.4,31.,t)
			var rock := smoothstep(-1.45,30.45,t)
			var initial := smoothstep(-1.45,30.45,.0)
			var angle := TAU*clampf((rock-initial)/(1.-2.*initial),.0,1.)
			spin = Basis(axis,angle)
			airborne = t>.0 and t<32.
			sway = sway.lerp(Vector3(.031*roll_side,.762,.012),fold)
			sway.y -= .16*scoop+.165*unfold
			sway += .064*(scoop-unfold)*direct
			tilt = tilt.lerp(Vector3(.867-.19*side,.36*roll_side,-.189*roll_side),fold)
			tilt.x += (.155-.369*reverse)*scoop+.217*unfold
			tilt.z -= direct.x*(.16*scoop+.14*unfold)
			head = head.lerp(Vector3(.997,-.073*roll_side,.23*roll_side),fold)
			vest = vest.lerp(Vector3(-.185,.131*roll_side,-.137*roll_side),fold)
			var touch := arch(.0,5.8,6.,12.2,t)
			var brace := arch(18.,23.,24.,32.,t)
			if t==.0 or takeoff.is_empty() or rig.before.is_empty():
				takeoff.clear()
				for i in 2:
					var key := "Foot"+str(Body.SIDES[i])
					var at: Vector3 = rig.prior_base*rig.before[key].origin if rig.before.has(key) else rig.root.transform*feet[i]
					takeoff.append(at)
			var reach := Vector3(.0,-.077,.174)+Vector3(.024,-.117,.121)*reverse
			R = R.lerp(Vector3(-.263,.039,.424),fold)
			L = L.lerp(Vector3(.239,.127,.462),fold)
			R += reach*(touch if roll_side<.0 else brace)
			L += reach*(brace if roll_side<.0 else touch)
			wrap_r += Vector3(-.56,.142,.421)*tuck
			wrap_l += Vector3(-.51,-.198,-.412)*tuck
			pole_r += Vector3(.431,-.097,.393)*tuck
			pole_l += Vector3(-.333,-.073,.332)*tuck
			for i in 2:
				var sign_i := float(i*2-1)
				var shift := sign_i*roll_side
				var collect := arch(.24+.56*shift,6.07+.74*shift,21.2+.82*shift,30.7+.67*shift,t)
				if t<7.:
					feet[i] = rig.root.transform.inverse()*takeoff[i]
				var heel := Vector3(.162*sign_i,-.374+.084*shift,.097+.108*shift)
				heel.y += .092*tuck-.063*unfold
				heel.z += .154*tuck+.049*reverse-.103*scoop
				feet[i] = feet[i].lerp(sway+spin*heel,collect)
				boots[i] = spin*boots[i]*Basis(Vector3.RIGHT,(.726+.117*shift)*tuck)
			rush = .53*fold+.173*unfold
	if struck:
		t = maxf(.0,hero.age+sub)
		var recoil := arch(-3.,5.,5.1,22.,t)
		if landing: recoil *= smoothstep(-.25,4.,t)
		var lost := smoothstep(5.,42.,t) if hero.action==Pilot.DOWN else .0
		var away := rig.root.global_basis.inverse()*Travel.world(hero.last_hit)
		var bend := Vector3(away.z,0.,-away.x)
		sway += .114*recoil*away+Vector3(0.,-.134*recoil-.367*lost,-.117*lost)
		tilt += bend*.59*recoil+Vector3(.969,-.27,.16)*lost
		head.x += .21*recoil+.714*lost
		R = R.lerp(Vector3(-.624,.33,.176),recoil).lerp(Vector3(-.381,-.206,.53),lost)
		L = L.lerp(Vector3(.637,.32,.134),recoil).lerp(Vector3(.205,.15,.158),lost)
		feet[0].z -= .31*lost
		feet[1].z += .28*lost
		rush = .37*recoil
	var lean := spin*Basis.from_euler(tilt)
	var hips := tilt*Vector3(.42,.46,.36)+Vector3(.0,-.136*arm,-.058*step.under_load)
	hips += pelvic
	if airborne: hips = tilt*Vector3(.568,.49,.481)
	rig.grip = .233-.102*tired+acting+.49*speed+.25*float(airborne)
	rig.strain = acting+.46*speed+.55*float(airborne)
	for i in 2:
		if not airborne: boots[i] *= Basis(Vector3.RIGHT,step.toe_angle[i])
	rig.stance(sway,lean,feet,boots,not airborne,spin,spin*Basis.from_euler(hips))
	var origin: Vector3 = rig.solved.Trunk.origin
	rig.arm("R",origin+spin*R,spin*pole_r,(spin*Basis.from_euler(wrap_r)).get_euler())
	rig.arm("L",origin+spin*L,spin*pole_l,(spin*Basis.from_euler(wrap_l)).get_euler())
	rig.chest(head-tilt*Vector3(.51,.71,.57),vest)
	if airborne:
		rig.clear_floor()
