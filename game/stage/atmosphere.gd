extends Node3D
## Chimneys along the road, sparks and low dust. Wind fields return to phase after twelve seconds.
var columns:=[]


func plume(where:Vector3,w:float,h:float,warmth:float,kind:int=0)->void:
	var obj:=MeshInstance3D.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2(w,h)
	obj.mesh=quad
	var material:=ShaderMaterial.new()
	material.shader=preload("res://stage/smoke.gdshader")
	material.set_shader_parameter("paper",preload("res://inputs/grain.png"))
	material.set_shader_parameter("light_only",kind==1)
	material.set_shader_parameter("haze",kind==2)
	material.set_shader_parameter("warm",warmth)
	material.set_shader_parameter("seed",fposmod(.491*columns.size(),1.))
	material.render_priority=-24+kind
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.extra_cull_margin=w
	obj.material_override=material
	add_child(obj)
	obj.position=where+Vector3.UP*(h*.5 if kind!=1 else 0.)
	columns.append(material)


func _ready()->void:
	plume(Vector3(-25,3,-25),9,13,.17)
	plume(Vector3(-10,2,-23),9,9,.0)
	plume(Vector3(-12,.97,-16),5.7,7,.85)
	plume(Vector3(-4,1.94,-18),7,9,.22)
	plume(Vector3(16,1.47,-20),8,13,.16)
	plume(Vector3(-39,1,-29),14,19,.0)
	plume(Vector3(-16,4,-37),9,13,1.)
	plume(Vector3(2,-.8,-11.217),18,4.77,.43,2)
	plume(Vector3(-11,-.61,-3.54),12,2.71,.42,2)
	plume(Vector3(11,-.49,-1.38),11,1.97,1.,2)
	plume(Vector3(.0,-.85,11.64),18,4.25,.46,2)
	plume(Vector3(12,2.19,20.44),10,11,.38)
	plume(Vector3(-11,2.4,25.1),8,16,.65)
	plume(Vector3(32,2.05,8.1),12,19,.13)
	plume(Vector3(-11.466,3.22,-11.27),3.5,3.5,1.,1)
	plume(Vector3(7.24,2.668,-11.916),3.28,3.28,1.,1)
	plume(Vector3(4.974,5.561,-12.6),2.41,2.41,1.,1)
	plume(Vector3(13.78,5.548,-12.599),2.29,2.29,1.,1)
	plume(Vector3(19.27,5.26,17.07),7.,9.2,.34)
	plume(Vector3(-16.4,3.68,23.71),6.,10.6,.51)
	plume(Vector3(11.34,1.512,-4.34),2.14,2.14,.78,1)
	plume(Vector3(12.32,1.512,.10),2.14,2.14,.89,1)
	plume(Vector3(-11.43,1.227,4.51),2.4,2.4,.61,1)
	plume(Vector3(-9.06,1.227,7.99),2.1,2.1,.87,1)


func update(t:float)->void:
	for mat in columns:
		mat.set_shader_parameter("minute",t)
