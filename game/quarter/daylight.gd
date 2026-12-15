extends "res://stage/paint.gd"
## The street owns its own sky, sun and colour pipeline. The original court
## stays on the shared stage renderer, even when both worlds are resident.
const WEST := Vector3(-.203,.277,-.94)
var edge_pass:MeshInstance3D
var portals:=PackedVector4Array()
var halls:=PackedVector4Array()
var previous:=-1.

func survey(rooms:Dictionary)->void:
	portals.clear()
	halls.clear()
	assert(rooms.size()==4)
	for rect:Array in rooms.values():
		var direction:Vector2={"E":Vector2.RIGHT,"S":Vector2.DOWN,"N":Vector2.UP,"W":Vector2.LEFT}[rect[5]]
		var across:=direction.x!=.0
		var x:float=(rect[2] if direction.x>0 else rect[0]) if across else rect[6]
		var z:float=rect[6] if across else (rect[3] if direction.y>0 else rect[1])
		var span:float=rect[2]-rect[0] if across else rect[3]-rect[1]
		portals.append(Vector4(x,z,direction.x,direction.y))
		halls.append(Vector4(rect[7]*.5,rect[8],span,rect[4]))

func light_openings(mat:ShaderMaterial)->void:
	mat.set_shader_parameter("portals",portals)
	mat.set_shader_parameter("halls",halls)


func swatch(key:String,base:Color,loose:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://quarter/traveller.gdshader")
	mat.resource_name=key
	light_openings(mat)
	mat.set_shader_parameter("grain",PAPER)
	mat.set_shader_parameter("site",preload("res://quarter/art/site.png"))
	mat.set_shader_parameter("sun",WEST.normalized())
	mat.set_shader_parameter("base",Vector3(base.r,base.g,base.b))
	mat.set_shader_parameter("loose",loose)
	mat.set_shader_parameter("metal",key in ["Bronze","Sun","Pewter","Mail","Gold","Stitch","Brass"])
	mat.set_shader_parameter("scarlet",key in ["Silk","Knot","Drape"])
	mat.set_shader_parameter("glazed",key in ["Jade","Lacquer","Pearl","Horn"])
	mat.set_shader_parameter("felt",key in ["Shawl","Mantle","Navy","Night","Coalcloth"])
	mat.set_shader_parameter("wrap",key in ["Reed","Straw","Linen","Wrap","Braid"])
	mat.set_shader_parameter("skin",key in ["Skin","Flesh","Ochre","Lips"])
	return mat

func mix_paint(key:String,group:int,base:Color)->ShaderMaterial:
	if group!=2: return super.mix_paint(key,group,base)
	if key not in library: library[key]=swatch(key,base.srgb_to_linear(),false)
	return library[key]

func weave(key:String)->ShaderMaterial:
	var colors:={"Silk":"bc2117","Knot":"932019","Gold":"e7a045"}
	return swatch(key,Color(colors[key]).srgb_to_linear(),true)

func install(stage:Node3D, camera:Camera3D, actors:Dictionary, scarf:MeshInstance3D)->void:
	super.install(stage,camera,actors,scarf)
	for child in camera.get_children():
		if child is MeshInstance3D and child.material_override==outline:
			edge_pass=child
	assert(edge_pass!=null)
	edge_pass.visible=false
	outline.shader=preload("res://quarter/veil.gdshader")
	outline.set_shader_parameter("paper",PAPER)
	for part in characters.traveller:
		part.material_overlay=null
		part.layers=2
	scarf.layers=2
	scarf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	far_field.mesh.radius=298.
	far_field.mesh.height=596.
	horizon.shader=preload("res://quarter/afterglow.gdshader")
	horizon.set_shader_parameter("sun",WEST.normalized())
	day.position=WEST.normalized()
	day.look_at(Vector3.ZERO)
	day.light_specular=.72
	day.shadow_normal_bias=.91
	day.shadow_bias=.034
	day.shadow_blur=1.14
	day.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	day.directional_shadow_split_1=.106
	day.directional_shadow_split_2=.239
	day.directional_shadow_split_3=.524
	var air:=ShaderMaterial.new()
	air.shader=preload("res://quarter/bounce.gdshader")
	air.set_shader_parameter("sun",WEST.normalized())
	var sky:=Sky.new()
	sky.sky_material=air
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	env.sky=sky
	env.background_mode=Environment.BG_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution=1.
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ssao_radius=.67
	env.ssao_intensity=1.975
	env.ssao_power=1.49
	env.ssao_detail=.61
	env.ssao_light_affect=.22
	env.ssao_sharpness=.869
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_white=5.1
	env.tonemap_exposure=1.147
	env.glow_intensity=.112
	env.glow_hdr_threshold=1.26
	atmosphere(0.)

func atmosphere(amount:float)->void:
	if previous==amount: return
	previous=amount
	# The last alley takes its cue from the same second shadow as the music.
	# Restore everything when leaving it, including after a court visit.
	var shade:=smoothstep(.0,1.,amount)
	day.light_color=Color("ffce88").lerp(Color("97afee"),shade)
	day.light_energy=lerpf(3.38,.122,shade)
	env.ambient_light_energy=lerpf(1.318,.582,shade)
	edge_pass.visible=amount>.024
	outline.set_shader_parameter("moon",amount)
	horizon.set_shader_parameter("veil",amount)
