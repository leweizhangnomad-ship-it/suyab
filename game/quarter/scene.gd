extends Node3D
## The architectural layers share a palette and a single explicitly versioned projection.
const Survey = preload("res://quarter/lanes.gd")
const ART := "res://quarter/art/"
const LAYERS := ["oldtown","newtown","fold","marketcloth","paths","hills","horizon","office",
	"compound","inn","dayun","votive","road","food","cloth","copper","home","rest","registry","lamps","tilework","braziers",
	"garden","vine","corners"]
var surface := ShaderMaterial.new()
var layers := {}
var world: Survey
var lights: Array[OmniLight3D] = []
var wick:=PackedFloat32Array()
var dusk:=preload("res://quarter/dusk.gd").new()
var ink


func adorn(node:Node3D) -> void:
	for part: MeshInstance3D in node.find_children("*","MeshInstance3D",true,false):
		part.material_override = surface
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
		part.lod_bias = 1.21
		part.layers = 2


func setup(grid: Survey,paint) -> void:
	world = grid
	ink=paint
	surface.shader = preload("res://quarter/surface.gdshader")
	paint.light_openings(surface)
	surface.set_shader_parameter("sun",paint.WEST.normalized())
	surface.set_shader_parameter("site",preload("res://quarter/art/site.png"))
	surface.set_shader_parameter("ink",preload("res://inputs/grain.png"))
	surface.set_shader_parameter("lime",preload("res://inputs/lime.png"))
	for key: String in LAYERS:
		var model: Node3D = load(ART+key+".glb").instantiate()
		adorn(model)
		if key in ["hills","horizon"]:
			for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(model)
		layers[key] = model
	for loc in [[25,4.35,-32.3,6.2,.53], [22.1,2.1,-32.45,3.21,.814], [27.9,2.1,-32.45,3.21,.814],
			[-37,2.01,-22.41,5.43,.546],[-57.74,1.89,19.78,2.28,.767],
			[14.94,2.52,7.74,4.82,.394],[-54.32,1.48,27.07,3.6,.66],
			[-48.2,2.21,15.85,3.16,.472],[-28.66,2.38,6.94,3.13,.362],
			[-31.17,1.52,-21.42,3.67,.466],[15.64,1.81,8.99,2.42,.384],
			[33.12,1.36,-15.125,2.48,.654],[-33.96,2.17,14.687,4.71,.287],
			[37.08,1.373,26.8,4.37,.862],[46.92,1.373,26.8,4.37,.862]]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(loc[0],loc[1],loc[2])
		lamp.omni_range = loc[3]
		lamp.omni_attenuation = .95
		lamp.light_color = Color("ffba71")
		lamp.light_energy = loc[4]
		lamp.light_cull_mask = 2
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 28.
		lamp.distance_fade_length = 12.
		lights.append(lamp)
		wick.append(loc[4])
		add_child(lamp)
	add_child(dusk)
	dusk.place()


func grounding(rig)->void:
	surface.set_shader_parameter("heel_l",rig.point("FootL",Vector3(0.,-rig.ankle_height,-.018)))
	surface.set_shader_parameter("heel_r",rig.point("FootR",Vector3(0.,-rig.ankle_height,-.018)))
	surface.set_shader_parameter("tip_l",rig.point("ToeL",Vector3(0.,-.045,.037)))
	surface.set_shader_parameter("tip_r",rig.point("ToeR",Vector3(0.,-.045,.037)))


func advance(t:float, site:Vector3) -> void:
	dusk.advance(t,site)
	for i in lights.size():
		var flicker:=sin(13.43*t+i*3.16)*.029+cos(t*7.931-i)*.038+cos(4.59*t+i*.71)*.026
		var fire:=i>=lights.size()-2
		lights[i].light_energy=wick[i]*(1.+flicker*(2.463 if fire else 1.))*(1.+(.79*dusk.hour if fire else .0))
	ink.atmosphere(dusk.hour)
	surface.set_shader_parameter("omen",dusk.hour)
	surface.set_shader_parameter("double_walk",dusk.shadow)
	surface.set_shader_parameter("clock",t)
	surface.set_shader_parameter("foot",site)
