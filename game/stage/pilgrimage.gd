extends MeshInstance3D
## A lost Bactrian caravan. Only its cast shadow moves on the plaster,
## constructed at every sample from stride, sway, reins and individual load geometry.
var trace:=ImmediateMesh.new()
var ink:=ShaderMaterial.new()
var base:=Vector2.ZERO
var mul:=1.
var opacity:=0.


func _init()->void:
	mesh=trace
	custom_aabb=AABB(Vector3(-15,0,-9.5),Vector3(12,5,1))
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh:=Shader.new()
	sh.code="""
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, depth_draw_never;
uniform sampler2D paper:repeat_enable,filter_linear_mipmap;
uniform float shade;
varying vec2 at;
void vertex(){at=VERTEX.xy;}
void fragment(){
	vec3 grain=texture(paper,at*vec2(.45,.92)).rgb;
	float edge=smoothstep(-13.,-12.276,at.x)*(1.-smoothstep(-5.15,-4.59,at.x));
	ALPHA=edge*shade*(.69+.26*grain.r);
	ALBEDO=vec3(.003,.004,.006)+vec3(.018,.013,.009)*grain.g;
}
"""
	ink.shader=sh
	ink.set_shader_parameter("paper",preload("res://inputs/grain.png"))
	ink.render_priority=6


func tri(a:Vector2,b:Vector2,c:Vector2)->void:
	for p in [a,b,c]:
		var q:Vector2=base+p*mul
		trace.surface_add_vertex(Vector3(q.x,q.y,-8.973))


func ellipse(p:Vector2,rx:float,ry:float,angle:=0.)->void:
	var prev:=p+Vector2(rx,0.).rotated(angle)
	for j in 15:
		var a:float=TAU*(j+1)/15.
		var pt:=p+Vector2(rx*cos(a),ry*sin(a)).rotated(angle)
		tri(p,prev,pt)
		prev=pt


func bone(a:Vector2,b:Vector2,r:float,s:float)->void:
	var n:=(b-a).normalized().orthogonal()
	tri(a+n*r,a-n*r,b+n*s)
	tri(a-n*r,b+n*s,b-n*s)


func camel(phase:float,lead:Vector2)->Vector2:
	var lean:=.023*sin(phase*2.+.2)
	for i in 4:
		var f:=phase+PI*(i%2)+(1.46 if i>=2 else 0.)
		var x:=.353 if i>=2 else -.355
		var hip:=Vector2(x,.589+lean)
		var tip:=Vector2(x+.207*cos(f),.027+.107*maxf(sin(f),0.))
		var knee:=(hip+tip)*.5+Vector2((1. if i>=2 else -1.)*(.034+.08*maxf(0.,sin(f))),0.)
		bone(hip,knee,.083,.027)
		bone(knee,tip,.029,.014)
		ellipse(knee,.029,.036)
		ellipse(tip+Vector2(.018,0),.056,.028)
	ellipse(Vector2(0,.644+lean),.489,.219)
	for sign_x in [-1.,1.]:
		var x:float=sign_x*.245
		ellipse(Vector2(x,.803+lean),.137,.226,sign_x*.16)
		var top:=Vector2(x*.424,.961+lean)
		bone(top,top+Vector2(.028,-.369),.135,.138)
	var mouth:=Vector2(.941,1.087+lean+.055*sin(phase))
	bone(Vector2(.337,.641+lean),Vector2(.667,.638+lean),.189,.092)
	bone(Vector2(.652,.62+lean),mouth+Vector2(-.124,.007),.094,.058)
	ellipse(mouth,.189,.074,-.21)
	tri(mouth-Vector2(.138,0),mouth+Vector2(-.161,.155),mouth+Vector2(-.049,.037))
	bone(Vector2(-.426,.713+lean),Vector2(-.602,.35+lean),.021,.005)
	ellipse(Vector2(-.598,.348+lean),.02,.056)
	bone(Vector2(.113,.802+lean),Vector2(.084,.465+lean),.187,.162)
	for j in 4:
		bone(Vector2(-.145+j*.092,.598+lean),Vector2(-.181+j*.092,.384+lean),.011,.008)
	# The reins sag, but the ends stay in the guide's hand and on the preceding load.
	var prev:=mouth
	for j in range(1,10):
		var t:=j/9.
		var q:=mouth.lerp((lead-base)/mul,t)+Vector2(0,-.162*4.*t*(1.-t))
		bone(prev,q,.006,.006)
		prev=q
	return base+Vector2(-.39,.792+lean)*mul


func walker(f:float)->Vector2:
	var dz:=.032*cos(f*2)
	ellipse(Vector2(0.,.993+dz),.081,.111)
	ellipse(Vector2(.0,1.063+dz),.105,.053)
	bone(Vector2(0.,.927+dz),Vector2(-.049,.306+dz),.091,.167)
	bone(Vector2(.01,.826+dz),Vector2(.201,.63+dz),.061,.028)
	bone(Vector2(.193,.64+dz),Vector2(.191,.014),.013,.01)
	var grip:=Vector2(-.369,.674+.041*sin(f))
	var elbow:=Vector2(-.188,.71+dz)
	bone(Vector2(-.039,.906+dz),elbow,.065,.044)
	bone(elbow,grip,.05,.017)
	ellipse(grip,.029,.026,.5)
	# A split hem and the edge of a windblown scarf catch the light.
	tri(Vector2(-.135,.477),Vector2(-.347,.193+dz),Vector2(-.034,.316+dz))
	tri(Vector2(0.,.971+dz),Vector2(-.455,.998+.056*sin(f)),Vector2(-.076,.924))
	for i in 2:
		var a:=f+i*PI
		var tip:=Vector2(.179*cos(a),.045+.068*maxf(0.,sin(a)))
		bone(Vector2(-.05,.39+dz),tip,.063,.026)
		ellipse(tip+Vector2(.026,0),.064,.026)
	return base+grip*mul


func draw(time:float)->void:
	trace.clear_surfaces()
	opacity=(1.-smoothstep(2.53,3.32,time))*smoothstep(.0,.54,time)
	visible=opacity>.001
	if not visible: return
	ink.set_shader_parameter("shade",opacity)
	trace.surface_begin(Mesh.PRIMITIVE_TRIANGLES,ink)
	var lead:=Vector2.ZERO
	for j in 4:
		mul=.976+.038*cos(j*3.1)
		base=Vector2(-8.08+time*.937-j*2.021,.658+.027*sin(j))
		var p:=time*TAU*1.075+j*2.87
		if j==0:
			lead=walker(p)
		else:
			lead=camel(p,lead)
	trace.surface_end()
