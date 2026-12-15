extends RefCounted
## Only the town owns this skeleton. Pose offsets never enter a recorded duel.
## Actor coordinates use +Z forward, +X the actor's left. All distances in metres.
var root: Node3D
var skin: MeshInstance3D
var skeleton: Skeleton3D
var index := {}
var rest := {}
var rest_at := {}
var bone := {}
var parent := {}
var job := ""
var offset := .0
var folded := .0
var greeting := .0
var talking := .0
var look := .0
var contact := .0
var scale_factor := 1.
var shade := MeshInstance3D.new()


func _init(model:Node3D,role:String,amount:float,phase:float) -> void:
	root=model
	job=role
	offset=phase
	scale_factor=amount
	root.scale=Vector3.ONE*amount
	skeleton=root.find_children("*","Skeleton3D",true,false)[0]
	skin=root.find_children("*","MeshInstance3D",true,false)[0]
	skin.custom_aabb=AABB(Vector3(-1.13,-.2,-2.1),Vector3(2.26,3.52,4.5))
	for i in skeleton.get_bone_count():
		var key := str(skeleton.get_bone_name(i))
		var j := skeleton.get_bone_parent(i)
		var bind := skeleton.get_bone_global_rest(i)
		assert(bind.basis.is_equal_approx(Basis.IDENTITY))
		var up := str(skeleton.get_bone_name(j)) if j>=0 else ""
		index[key]=i
		parent[key]=up
		rest_at[key]=bind.origin
		rest[key]=bind.origin-rest_at.get(up,Vector3.ZERO)
		bone[key]=bind
	assert(skin.skin!=null and skin.skin.get_bind_count()==skeleton.get_bone_count())
	folded=1. if role in ["fruiter","tiler","water","cook","scribe","weaver","master"] else .0
	var extent:=Vector2(.624,.75)
	if role=="horse": extent=Vector2(.968,1.694)
	if role=="camel": extent=Vector2(1.07,1.93)
	if role=="sheep": extent=Vector2(.661,.881)
	var quad:=PlaneMesh.new()
	quad.size=2.*extent
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://quarter/shade.gdshader")
	shade.mesh=quad
	shade.material_override=ink
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.position=Vector3(.0,.048,.0)
	root.add_child(shade)
	shade.set_instance_shader_parameter("measure",extent)
	shade.set_instance_shader_parameter("animal",.0 if index.has("Pelvis") else 1.)


func pivot(key:String)->Vector3:
	return bone[parent[key]]*rest[key]


func set_pose(key:String,value:Basis,position:Vector3)->void:
	var local:Basis = bone[parent[key]].basis.transposed()*value
	skeleton.set_bone_pose_rotation(index[key],local.get_rotation_quaternion())
	bone[key]=Transform3D(value,position)


func follow(key:String,euler:=Vector3.ZERO) -> void:
	var base:Transform3D=bone[parent[key]]
	var rot := Basis.from_euler(euler)
	skeleton.set_bone_pose_rotation(index[key],rot.get_rotation_quaternion())
	bone[key]=Transform3D(base.basis*rot,base*rest[key])


func place(key:String,value:Vector3) -> void:
	var transform:Transform3D=bone[key]
	transform.origin=value
	bone[key]=transform
	skeleton.set_bone_pose_position(index[key],bone[parent[key]].affine_inverse()*value)


func chain(upper:String, middle:String, end:String, target:Vector3,
		pole:Vector3, tip:Basis) -> Vector3:
	var p := pivot(upper)
	var dir := (target-p).normalized()
	var u:Vector3 = rest[middle]
	var v:Vector3 = rest[end]
	var a:=u.length()
	var b:=v.length()
	var l:=clampf(p.distance_to(target),absf(a-b)+.0004,a+b-.00028)
	var plane:=(pole-dir*pole.dot(dir)).normalized()
	if plane.length_squared()<.1: plane=Vector3.RIGHT
	var dist:=(a*a-b*b+l*l)/(2.*l)
	var hinge:=p+dir*dist+plane*sqrt(maxf(.0,a*a-dist*dist))
	var pin:=p+dir*l
	# Shortest arcs preserve sleeve twist while the bend plane can change sides.
	set_pose(upper,Basis(Quaternion(u.normalized(),(hinge-p).normalized())),p)
	set_pose(middle,Basis(Quaternion(v.normalized(),(pin-hinge).normalized())),hinge)
	set_pose(end,tip,pin)
	return pin


func sew(t:float,phase:float,pace:float,tilt:float) -> void:
	var sway := sin(phase)*pace
	var base := Vector3(.021*sway+.008*sin(t*1.32),.858-.047*pace+.024*sway*sway+.0021*sin(t*2.),
		.015+tilt*.122)
	follow("Pelvis",Vector3(-.02*pace,.127*cos(phase)*pace,-.035*sway))
	place("Pelvis",base)
	var feet:Array[Vector3]=[]
	var toe:Array[float]=[]
	var strides:Array[float]=[]
	var lower:=.0
	for side in ["L","R"]:
		var left:bool=side=="L"
		var sign_x:=1. if left else -1.
		var stride:=fposmod(phase/TAU+(.0 if left else .5),1.)
		var in_air:=smoothstep(.0,.083,stride-.52)*(1.-smoothstep(.896,1.,stride))
		var forward:=1.-stride/.52*2. if stride<=.52 else -cos((stride-.52)/.48*PI)
		var up:=.117*in_air*sin(PI*(stride-.52)/.48)
		var pad:=Vector3(.113*sign_x,.087+up*pace,.0)
		pad.z=lerpf(.069*sign_x,.281*forward,pace)
		feet.append(pad)
		toe.append(in_air)
		strides.append(forward)
		var delta:=pivot("Thigh"+side)-pad
		var length:float=rest["Knee"+side].length()+rest["Foot"+side].length()-.001
		lower=maxf(lower,delta.y-sqrt(maxf(.0,length*length-delta.x*delta.x-delta.z*delta.z)))
	# Lower the pelvis first so a planted ankle stays fixed even under a heavy load.
	place("Pelvis",base-Vector3.UP*lower)
	for i in 2:
		var side: String=["L","R"][i]
		var sign_x:=1. if i==0 else -1.
		var pad:=feet[i]
		var in_air:=toe[i]
		var forward:=strides[i]
		var shoe:=Basis.from_euler(Vector3(.23*in_air*pace,sign_x*.093,.0))
		var tip:=chain("Thigh"+side,"Knee"+side,"Foot"+side,pad,Vector3(.14*sign_x,.0,1.),shoe)
		contact=maxf(contact,tip.distance_to(pad))
		var wide := .54 if job in ["monk","weaver","cook","water"] else .764
		var swing:=pace*(forward*.302-.032+.041*in_air)
		var along:Basis=bone["Thigh"+side].basis
		var bias:=Basis.from_euler(Vector3(-swing-.036+.036*sin(t*1.423+sign_x),.0,.047*sign_x))
		var movement:=bias.slerp(along,wide*.68)
		set_pose("Hem"+side,movement,pivot("Hem"+side))
	shade.set_instance_shader_parameter("pads",Vector4(feet[0].x,feet[0].z+.066,feet[1].x,feet[1].z+.066))
	shade.set_instance_shader_parameter("lift",Vector2(clampf(1.-(feet[0].y-.087)*8.,0.,1.),
			clampf(1.-(feet[1].y-.087)*8.,0.,1.)))


func tasks(t:float,side:String,at:Vector3,pace:float,phase:float) -> void:
	var sign_x := 1. if side=="L" else -1.
	var reach := -sign_x*cos(phase)*pace
	var rest_pos := Vector3(sign_x*(.28+.009*sin(t*1.93)),.886+.014*sin(t*1.69+sign_x)+reach*reach*.108,.101+reach*.255)
	var hand:=rest_pos
	var turning := Vector3(-.181-.433*reach,-.26*sign_x,.086*sign_x)
	var wave := sin(t*2.24)
	var work := .5+.5*sin(1.522*t)
	var focus := 1.-pace
	var hi := greeting
	var social := Vector3(.309*sign_x,1.202+.052*wave,.395)
	var salutation := Vector3(-1.697,.134,.446*sign_x)
	var grip:=.172+.147*pace
	if side=="R":
		grip+=folded*1.086
		match job:
			"fruiter":
				hand=Vector3(-.266+.104*work,1.31+.096*wave,.34).lerp(Vector3(-.168,1.563,.401),hi)
				turning=Vector3(-.382,.015,.219)
			"cook":
				hand=Vector3(-.282,1.048,.228).lerp(Vector3(-.157+sin(t*2.7)*.183,1.157+.049*work,.483+.121*cos(t*2.7)),focus*(1.-hi*.862))
				turning=Vector3(-.67+.29*wave,.03,.264*wave)
			"tiler":
				hand=Vector3(-.066,.973+.187*work,.362).lerp(Vector3(-.176,1.267,.441),hi)
				turning=Vector3(-.248-.057*wave-.37*hi,.252+.49*hi,.162)
			"water":
				hand=Vector3(-.429,.924+.045*pace*cos(phase),.075+.107*reach)
				turning=Vector3(.084*reach,.071,.061)
			"scribe","master":
				hand=Vector3(-.178,1.123+.069*wave,.365)
				if job=="master": hand=hand.lerp(Vector3(-.231,1.446,.379),hi)
				turning=Vector3(-.12,.196,-.23 if job=="scribe" else .073)
			"weaver":
				hand=Vector3(-.155+.226*wave,1.118+.244*work,.413)
				turning=Vector3(-.26,1.38,.0)
			"lodger","clothier":
				hand=hand.lerp(Vector3(-.123,1.096,.231+.032*wave),focus)
				turning=turning.lerp(Vector3(-1.334,-.94,.06),focus)
			"guard":
				hand=Vector3(-.198,1.046,.178)
				turning=Vector3(-.118,.113,-.209)
	else:
		match job:
			"fruiter","cook":
				hand=Vector3(.327+.09*work,.965+.114*work,.409)
				turning=Vector3(-.676,0,.156)
			"tiler","weaver":
				hand=Vector3(.142-.143*work,1.24+.054*wave,.33)
				turning=Vector3(-.081,-.168,-.49)
			"porter","merchant","errand":
				hand=Vector3(.111,1.334+.032*wave,.229)
				turning=Vector3(-2.893,.0,.393)
			"groom":
				hand=hand.lerp(Vector3(.18+.131*wave,1.334+.091*wave,.449),focus)
				turning=turning.lerp(Vector3(-1.806,.0,.385),focus)
			"guard":
				social=Vector3(.549,1.258,.319)
				salutation=Vector3(-1.826,-.586,.737)
			"clothier","water","master":
				social=Vector3(.248,1.49+.044*wave,.342)
				salutation=Vector3(-2.389,-.242,.312+.51*wave)
		if job not in ["master","porter","tiler"]:
			hand=hand.lerp(social,hi)
			turning=turning.lerp(salutation,hi)
	if job=="monk":
		var reverence:=maxf(hi,.958*focus)
		hand=hand.lerp(Vector3(sign_x*.041,1.178+.085*hi,.269),reverence+.272*(1.-reverence))
		turning=turning.lerp(Vector3(-2.981,.0,-sign_x*.101),reverence)
		grip=.014
	# Preserve the same wrist coordinates relative to a breathing chest.
	hand+=at-Vector3(.0,1.225,.008)
	chain("Sleeve"+side,"Elbow"+side,"Wrist"+side,hand,Vector3(sign_x*.551,-.681,-.872),Basis.from_euler(turning))
	follow("Fingers"+side,Vector3(.0,.0,-sign_x*grip))


func animate(t:float,phase:float,pace:float,glance:float,hello:float,speak:float) -> void:
	t+=offset
	greeting=hello
	talking=speak
	look=glance
	contact=.0
	var breath:=.014*sin(t*2.163)+.003*sin(t*4.21)
	var gaze:=sin(t*.917)*.121
	var sway:=sin(phase-.217)*pace
	var glance_down:=.0
	var tilt:=.041+.07*pace
	match job:
		"tiler","weaver","cook":
			tilt+=(.17+.126*sin(t*1.522))*(1.-pace)*(1.-hello*.725)
			glance_down=.446*(1.-pace)
		"merchant","master","guard": tilt-=.04
		"monk","lodger":
			tilt+=hello*.173
			glance_down=.14+hello*.133
		"porter": tilt+=.129+.081*hello
		"scribe": glance_down=.26*(1.-pace)
		"fruiter": glance_down=.123+.146*sin(t*2.24)
	sew(t,phase,pace,tilt)
	follow("Spine",Vector3(tilt*.62+breath,-.126*cos(phase)*pace-.064*greeting,.024*sway))
	follow("Chest",Vector3(tilt*.32+breath,-.139*cos(phase)*pace+glance*.231,.024*sway))
	follow("Neck",Vector3(.019,glance*.281,breath))
	follow("Head",Vector3(-.471*tilt+.053*sin(t*1.367)+glance_down*(1.-hello)+hello*.061*sin(t*5.813),
			.513*glance+gaze*(1.-hello),.026*sin(t*.913)))
	follow("Tail",Vector3(-.051-.104*sin(phase+.516)*pace,.03,.113*sway+.04*sin(t*1.412)))
	follow("Jaw",Vector3(.193*speak*absf(sin(t*14.5)),.0,.0))
	follow("Brow",Vector3(-.018*hello+.016*breath,0,0))
	var blink:=smoothstep(.0,.058,absf(fposmod(t+.031*sin(t*1.4),3.714+offset*.043)-.148))
	skeleton.set_bone_pose_scale(index.Lids,Vector3(1.,.142+.858*blink,1.))
	for k in ["R","L"]: tasks(t,k,bone.Chest.origin,pace,phase)
func animal(t:float,site:Vector3)->void:
	t+=offset
	contact=.0
	var sheep:=job=="sheep"
	var horse:=job=="horse"
	var to:=root.to_local(site)
	var attention:=1.-smoothstep(1.365,4.232,to.length())
	var hear:=clampf(atan2(to.x,to.z),-1.,1.)*attention
	var gasp:=sin(t*1.842)*.008
	var graze:=smoothstep(.11,.729,sin(.671*t+.14))*(1.-attention*.87)
	var listen:=smoothstep(.51,.951,cos(3.815*t))
	var swish:=.5+.5*sin(1.742*t+.36*sin(3.174*t))
	follow("Haunch")
	follow("Spine",Vector3(gasp*.074,.0,.0))
	follow("Chest",Vector3(gasp*.606,.0,.0))
	follow("Neck",Vector3(.043*sin(t*1.37)+graze*(.634 if sheep else .457 if horse else .341),
			.127*sin(.621*t)+hear*.265,.042*cos(t*1.98)))
	follow("Head",Vector3((-.21 if sheep else .132)*attention+graze*(.414 if sheep else .214)+.041*sin(t*2.64),
		.151*sin(t*.886)+hear*.342,.067*cos(t*.713)))
	follow("Jaw",Vector3(.01+.083*absf(sin(t*4.71+.25*sin(t))),.014*sin(5.1*t),0.))
	follow("Tail",Vector3(.061*sin(t*1.7)+.112*swish,.171*cos(t*1.11),(.23+.578*listen)*sin(t*3.721)))
	for k in ["L","R"]:
		var s:=1. if k=="L" else -1.
		follow("Ear"+k,Vector3(-.104+.212*listen,.181*cos(t*3.87+s),s*(.113*sin(t*4.84)-.397*listen)))
		for part in ["Front","Rear"]:
			var label:String=part+k
			var dest:Vector3=rest_at["Foot"+label]
			dest.z+=s*(.053 if part=="Front" else -.042)*(.47 if sheep else 1.)
			var pole:=Vector3(s*.094,.0,1. if part=="Front" else -1.)
			var toe:=chain("Upper"+label,"Knee"+label,"Foot"+label,dest,pole,Basis.IDENTITY)
			contact=maxf(contact,toe.distance_to(dest))
