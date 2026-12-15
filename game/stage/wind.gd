extends Node3D
## The guide's cloth runs counter to the wind. The relief floats behind him,
## in world space. No billboard, no time-dependent random source.
const INK := preload("res://stage/effigy.gdshader")
const PAPER := preload("res://inputs/grain.png")
const SEGMENTS := 48
const Streamer = preload("res://stage/streamer.gd")
const WIDTHS := [.154,.051,.018,.105,.037]
var ribbons := [Streamer.new(),Streamer.new(),Streamer.new(),Streamer.new(),Streamer.new()]
var actor_id := -1
var serial := 0
var ghost := Node3D.new()
var mask: MeshInstance3D
var ring: MeshInstance3D
var kinds := {}
var fabric := MeshInstance3D.new()
var strips := ImmediateMesh.new()
var threads := {}
var amount := 0.


func prepare(paint) -> void:
	add_child(ghost)
	var spirit := preload("res://inputs/apparition.glb").instantiate()
	ghost.add_child(spirit)
	spirit.scale = Vector3.ONE*.727
	for piece in spirit.find_children("*","MeshInstance3D",true,false):
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var wheel := str(piece.name) == "VotiveRing"
		if wheel:
			ring=piece
		else:
			mask=piece
		for i in piece.mesh.get_surface_count():
			var key: String=piece.mesh.surface_get_material(i).resource_name
			var gold := key in ["Sun","Gold","Bronze"]
			var bright := key in ["Glimmer","Fire","Pearl"]
			var label := "wheel" if wheel else ("eye" if bright else ("gold" if gold else "stone"))
			if label not in kinds:
				var mat:=ShaderMaterial.new()
				mat.shader=INK
				mat.set_shader_parameter("paper",PAPER)
				mat.set_shader_parameter("gold",gold)
				mat.set_shader_parameter("eye",bright)
				mat.set_shader_parameter("halo",wheel)
				mat.render_priority = 1 if wheel else (4 if bright else (3 if gold else 2))
				kinds[label]=mat
			piece.set_surface_override_material(i,kinds[label])
	assert(mask and ring)
	add_child(fabric)
	fabric.mesh = strips
	fabric.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fabric.custom_aabb = AABB(Vector3(-13,-1,-13),Vector3(26,14,26))
	for k in ["SilkMist","ReedTrail","Weft","DryTrail"]:
		threads[k]=paint.weave(k)


func ribbon(points: PackedVector3Array, spans: PackedVector3Array, normals: PackedVector3Array,
		key: String, u:float,v:float,push:float) -> void:
	strips.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,threads[key])
	for i in points.size():
		for edge in [u,v]:
			strips.surface_set_uv(Vector2(float(i)/SEGMENTS,float(edge)))
			strips.surface_set_normal(normals[i])
			strips.surface_add_vertex(points[i]+spans[i]*float(edge)+normals[i]*push)
	strips.surface_end()


func draw(clock: float, rig, rise:float, power:float, frac:float) -> void:
	var base: Transform3D = rig.root.global_transform
	var phase:=TAU*clock/12.
	amount = power
	ghost.visible=amount>.001
	if ghost.visible:
		ghost.position=base*Vector3(2.695+.11*sin(phase*4),2.477-(1.-amount)*1.188+.081*cos(phase*4),-2.32)
		ghost.rotation.y=rig.root.rotation.y-.229+.115*sin(phase*2)
		ghost.rotation.x=.059+.128*(1.-amount)
		mask.rotation=Vector3(.086+.138*(1.-rise),-.055,-.037)
		ring.rotation.z=-.19*clock
		for mat in kinds.values():
			mat.set_shader_parameter("minute", clock)
			mat.set_shader_parameter("fade", amount)
	strips.clear_surfaces()
	for i in 5:
		var curve: Streamer = ribbons[i]
		var path := curve.interpolate(rig.point("VeilL" if i<3 else "VeilR"),frac)
		var spans:=PackedVector3Array()
		var normals:=PackedVector3Array()
		var size: float=WIDTHS[i]
		var side := i>=3
		var width := Vector3.UP
		for j in SEGMENTS+1:
			var t := float(j)/SEGMENTS
			var a:=phase*4.-7.1*t+1.29*i
			var w:=.956*sin(a-.368)+.277*cos(a*1.5)
			var across := Vector3(cos(w),sin(w),.046) if side else Vector3(.244*sin(a),cos(w),sin(w))
			width = curve.frame_at(j,base.basis*across,width)
			var line := path[mini(j+1,SEGMENTS)]-path[maxi(0,j-1)]
			spans.append(width*size*(.45+.55*smoothstep(.0,.41,t))*(1.-.979*pow(t,9.)))
			normals.append(width.cross(line).normalized())
		ribbon(path,spans,normals,"SilkMist" if not side else "ReedTrail",-1.,1.,0.)
		if i==0 or i==3:
			ribbon(path,spans,normals,"DryTrail",.51,.786,.002)
			ribbon(path,spans,normals,"Weft",.63,.693,.004)
			ribbon(path,spans,normals,"Weft",-.991,-.796,.004)


func advance(clock:float, rig, rise:float, kick:float) -> void:
	if actor_id==rig.owner_id and serial==rig.last_serial: return
	actor_id = rig.owner_id
	serial = rig.last_serial
	var base: Transform3D = rig.root.global_transform
	var phase := TAU*clock/12.
	for i in 5:
		var pt: Vector3=rig.point("VeilL" if i<3 else "VeilR")
		var path:=PackedVector3Array()
		var span: float=[3.244,2.836,3.88,3.08,2.655][i]
		var size: float=WIDTHS[i]
		var side := i>=3
		for j in SEGMENTS+1:
			var t:=float(j)/SEGMENTS
			var a:=phase*4.-7.1*t+1.29*i
			var arch:=t*t*(2.554-1.554*t)
			var x:=t*span*(1.+.143*rise)+.21*sin(a)*t
			var y:=.53*sin(a)*t-.49*t-.164*i*t+.281*arch*rise
			var z:=-.53*t+.386*sin(phase*3.-5.*t)*t
			if side:
				x=-(.621*t+.77*sin(t*PI))+.33*t*sin(a)
				y-=.74*t
				z-=2.03*t
			else:
				y+=.43*sin(1.25*a)*t*sin(PI*t)
			y+=(.323*rise+.365*kick)*sin(t*2.28) + rise*t*.975*smoothstep(.61,.969,t)
			var v:=pt+base.basis*Vector3(x,y,z)
			v.y=maxf(v.y,.085+.063*sin(a))
			path.append(v)
		ribbons[i].push(actor_id,serial,path,span*(1.26 if side else 1.17),size,rig.point("Ribs"),.79)
