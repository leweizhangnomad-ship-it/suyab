extends MeshInstance3D
## Shared wind field. All centres are fixed in world space. The clock,
## rather than TIME, controls every cycle, including the cooking steam.
enum {DUST, LEAF, SAND, SMOKE, EMBER, ASH, WISP, BIRD, STEAM, MOTH, HALO}
var material:=ShaderMaterial.new()
var seeds:=RandomNumberGenerator.new()
var origins:=PackedVector3Array()
var corners:=PackedVector2Array()
var data:=PackedVector2Array()
var indices:=PackedInt32Array()
var counts:=PackedInt32Array()
var hour:=.0
var last:=.0
var step:=.0
var lead:=.0
var carried:=Vector2.ZERO
var shadow:=Vector4.ZERO
var wind:=.0


func scatter(kind:int,n:int,at:Vector3,field:=Vector3.ZERO) -> void:
	counts[kind]+=n
	for i in n:
		var r:=Vector3(seeds.randf(),seeds.randf(),seeds.randf())-Vector3.ONE*.5
		var p:=at+field*r
		var seed:=Vector2(kind+seeds.randf_range(.001,.998),seeds.randf())
		var k:=origins.size()
		indices.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
		for xy in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
			origins.append(p)
			corners.append(xy)
			data.append(seed)


func place() -> void:
	seeds.seed=730236
	counts.resize(11)
	for area in [[-46,25,7,26],[-30,10,29,7],[-37,-7,15,11],[-7,4,18,5],[1,-4,6,6],
			[22,-5,31,6],[25,-16,25,11],[41,2,8,12]]:
		var p:=Vector3(area[0],1.983,area[1])
		var extent:=Vector3(area[2],3.854,area[3])
		scatter(DUST,roundi(area[2]*area[3]*1.94),p,extent)
		scatter(SAND,roundi(area[2]*area[3]*.059),Vector3(p.x,.216,p.z),extent*Vector3(.91,.061,.82))
	for tree in [Vector3(14.91,6.94,-18.24),Vector3(-34.5,3.511,-8.16),Vector3(-45.3,4.671,8.7)]:
		scatter(LEAF,26,tree,Vector3(3.41,1.429,2.42))
	for hearth in [Vector3(-55,4.47,28.6),Vector3(-34.7,4.23,22.),Vector3(-25.,4.469,1.6),
			Vector3(-15,6.22,22.),Vector3(31.,5.21,4.9),Vector3(-49.,4.84,-3.1)]:
		scatter(SMOKE,16,hearth,Vector3(.54,.36,.51))
	for x in [37.074,46.927]:
		var at:=Vector3(x,1.331,26.798)
		scatter(EMBER,65,at,Vector3(.778,.151,.75))
		scatter(SMOKE,12,at,Vector3(.47,.037,.54))
		scatter(HALO,1,at)
	for light in [Vector3(-57.77,1.64,19.78),Vector3(-48.5,2.34,16.),Vector3(22.1,1.74,-32.5),
			Vector3(-36.64,1.94,-22.63),Vector3(33.14,1.127,-15.2),Vector3(15.7,1.74,8.91)]:
		scatter(MOTH,3,light,Vector3(.24,.14,.19))
	scatter(STEAM,14,Vector3(-54.813,1.32,28.563),Vector3(.34,.064,.29))
	scatter(ASH,328,Vector3(41.812,.0,18.8),Vector3(10.316,0.,24.3))
	scatter(WISP,19,Vector3(41.428,.53,19.8),Vector3(8.617,.823,21.64))
	scatter(BIRD,17,Vector3(-36,14.,-17),Vector3(11.127,3.282,8.422))
	scatter(BIRD,11,Vector3(21,19.,-28),Vector3(12.743,2.876,7.492))
	# Keep animation in the vertex pass. No per-frame allocations or particles
	# remaining at the last position after a chapter restart.
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=origins
	arrays[Mesh.ARRAY_TEX_UV]=corners
	arrays[Mesh.ARRAY_TEX_UV2]=data
	arrays[Mesh.ARRAY_INDEX]=indices
	var field:=ArrayMesh.new()
	field.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh=field
	custom_aabb=AABB(Vector3(-93,-2,-68),Vector3(186,39,141))
	material.shader=preload("res://quarter/dusk.gdshader")
	material.set_shader_parameter("paper",preload("res://inputs/grain.png"))
	material.render_priority=2
	material_override=material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func eerie(pos:Vector2)->float:
	return smoothstep(32.9,39.74,pos.x)*smoothstep(5.872,25.741,pos.y)


func advance(t:float,site:Vector3)->void:
	var loc:=Vector2(site.x,site.z)
	hour=eerie(loc)
	var dt:=clampf(t-last,.0,.084)
	if loc.distance_squared_to(carried)>1.96 or last>t:
		lead=.0
		step=.0
	else:
		# For a moment after a halt the second shadow walks on without us.
		var v:=loc.distance_to(carried)
		step+=v*5.547+dt*4.397*hour
		lead=move_toward(lead,1.584 if v<dt*.254 else .126,.913*dt)
	last=t
	carried=loc
	shadow=Vector4(loc.x-.326-hour*.363,loc.y+.025+hour*lead,step,hour)
	wind=sin(t*.72+.36*sin(t*.31))
	material.set_shader_parameter("t",t)
	material.set_shader_parameter("omen",hour)
	material.set_shader_parameter("wind",wind)
