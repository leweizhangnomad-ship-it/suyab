extends RefCounted
## Each sketched mesh is visible in the catalogue using its own glTF swatches.
## The study relights the same swatches in a common pigment space.
const SURFACE := preload("res://stage/wash.gdshader")
const PAPER := preload("res://inputs/grain.png")

var horizon := ShaderMaterial.new()
var far_field := MeshInstance3D.new()
var outline := ShaderMaterial.new()
var library := {}
var court := []
var backdrop := []
var characters := {}
var wash_state := {}
var echo := ShaderMaterial.new()
var day := DirectionalLight3D.new()
var env := Environment.new()


func mix_paint(key: String, group: int, base: Color) -> ShaderMaterial:
	var tag := key+str(group)
	if tag in library:
		return library[tag]
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.resource_name = key
	mat.set_shader_parameter("pigment",PAPER)
	mat.set_shader_parameter("stucco",preload("res://inputs/lime.png"))
	mat.set_shader_parameter("wood",key in ["Char","Bark","Timber","Cedar","Screen"])
	mat.set_shader_parameter("earth",key in ["Adobe","Plaster","OchreWall","Fresco","Marl","Clay","Brick"])
	mat.set_shader_parameter("inlay",key in ["Redstone","Chalk","Verdigris"])
	mat.set_shader_parameter("scarlet",key in ["Silk","Knot"])
	mat.set_shader_parameter("batch",group)
	mat.set_shader_parameter("base",Vector3(base.r,base.g,base.b))
	mat.set_shader_parameter("is_metal",key in ["Brass","Gold","Bronze","Sun","Pewter","Mail","Jade","Pearl","Seal","Stitch"])
	mat.set_shader_parameter("is_banner",key in ["Pennon","PennonTrim","Vane","Banner"])
	mat.set_shader_parameter("is_cloth",key in ["Silk","Knot","Drape","Brocade","Vest","Cloak","Shawl","Mantle","Lacquer","Turban"])
	mat.set_shader_parameter("damask",key in ["Brocade","Vest","Shawl"])
	mat.set_shader_parameter("flesh",key in ["Skin","Flesh","Ochre","Lips"])
	mat.set_shader_parameter("glint",{"Fire":1.5,"Glimmer":1.55,"Ray":1.3,"Light":1.0,"Window":.125}.get(key,0.0))
	if group == 1:
		court.append(mat)
	if group in [0,2,3]:
		backdrop.append(mat)
	library[tag] = mat
	return mat

func weave(key:String) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://stage/woven.gdshader")
	mat.set_shader_parameter("grain",PAPER)
	mat.set_shader_parameter("scarlet",key in ["Silk","Knot"])
	mat.set_shader_parameter("hem",key in ["Gold","Weft"])
	mat.set_shader_parameter("underside",key in ["Knot","ReedTrail"])
	mat.set_shader_parameter("seam",key=="DryTrail")
	return mat


func install(stage: Node3D, camera: Camera3D, actors: Dictionary, scarf: MeshInstance3D) -> void:
	var dome := SphereMesh.new()
	dome.radius = 240.
	dome.height = 480.
	dome.radial_segments = 48
	far_field.mesh = dome
	far_field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	horizon.shader = preload("res://stage/distance.gdshader")
	horizon.set_shader_parameter("paper",PAPER)
	horizon.set_shader_parameter("landscape",preload("res://inputs/tianshan.png"))
	far_field.material_override = horizon
	stage.add_child(far_field)
	var page := MeshInstance3D.new()
	var canvas := QuadMesh.new()
	canvas.size = Vector2(2.0,2.0)
	page.mesh = canvas
	page.position = Vector3(0,0,-1.5)
	page.extra_cull_margin = 36.0
	page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outline.shader = preload("res://stage/outline.gdshader")
	outline.set_shader_parameter("paper",PAPER)
	outline.render_priority = -50
	page.material_override = outline
	camera.add_child(page)
	stage.add_child(day)
	day.position = Vector3(-.79,.67,-.63)
	day.look_at(Vector3.ZERO)
	day.shadow_enabled = true
	day.shadow_bias = .045
	day.shadow_normal_bias = 1.12
	day.directional_shadow_max_distance = 33
	day.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	day.directional_shadow_blend_splits = true
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("998572")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.05
	env.glow_bloom = .0
	env.glow_intensity = .296
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	camera.environment = env
	for instance: String in actors:
		var name := instance.get_slice("_",0)
		var surfaces: Array = actors[instance].find_children("*","MeshInstance3D",true,false)
		if name in ["traveller","keeper"]:
			characters[name] = surfaces
		for obj in surfaces:
			var group := 0
			if name == "court" and str(obj.name) in ["Courtyard","FlowerPaving"]:
				group = 1
			elif name in ["traveller","keeper"]:
				group = 2
			elif name not in ["cargo","vine","court"]:
				group = 3
			if name == "plateau":
				group = 4
			obj.lod_bias = 12.0
			obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
			if name in ["town","plateau","district","beacon","bazaar"]:
				obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in obj.mesh.get_surface_count():
				var key: String = obj.mesh.surface_get_material(i).resource_name
				obj.set_surface_override_material(i,mix_paint(key,group,obj.mesh.surface_get_material(i).albedo_color))
	var scarf_colors := {}
	echo.shader = preload("res://stage/echo.gdshader")
	echo.set_shader_parameter("paper",PAPER)
	echo.render_priority = 6
	# Compile the depth pass under the title fade, before the player can move.
	for piece in characters.traveller:
		piece.material_overlay = echo
	for key in ["Silk","Knot","Gold"]:
		scarf_colors[key] = weave(key)
	scarf.materialize(scarf_colors)


func show_effects(enabled: bool) -> void:
	for mat in court:
		mat.set_shader_parameter("show_ink", enabled)


func tint(key: String, value: float) -> void:
	if wash_state.get(key,-1.)==value:
		return
	wash_state[key] = value
	for obj in characters[key]:
		obj.set_instance_shader_parameter("flash",value)


func sync(t: float, pose, camera: Camera3D, fight) -> void:
	far_field.position = camera.position
	horizon.set_shader_parameter("minute",t)
	var hero: Vector3 = pose.hero.point("Trunk")
	var giant: Vector3 = pose.giant.point("Trunk")
	var paw: Vector3 = pose.giant.point("PalmR",Vector3(0,-.536,.07))
	var gap: float = fight.boss.pos.distance_to(fight.hero.pos)
	# Exclude the courier's overlapping layers if the giant is behind him.
	var depth := hero.direction_to(camera.position).dot(giant-hero)
	var over := (1.-smoothstep(1.87,3.39,gap))*smoothstep(-.12,.64,depth)
	echo.set_shader_parameter("intensity",over)
	if over>.001:
		echo.set_shader_parameter("center",hero)
		echo.set_shader_parameter("roll",float(fight.hero.roll_safe()))
	tint("traveller",-.86*pow(float(fight.hero.flash)/14.,2.))
	tint("keeper",.78*pow(float(fight.boss.hurt)/9.,2.))
	for mat in court:
		mat.set_shader_parameter("courier",hero)
		mat.set_shader_parameter("beast",giant)
		mat.set_shader_parameter("paw",paw)
		mat.set_shader_parameter("contact_center",fight.boss.contact)
		mat.set_shader_parameter("impact_time",pose.impact_time)
		mat.set_shader_parameter("minute",t)
	for mat in backdrop:
		mat.set_shader_parameter("minute",t)
