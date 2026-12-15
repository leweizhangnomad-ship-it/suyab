extends Node3D
## A closed 360° playing space. All scenery stays outside the combat disk.
const Body = preload("res://actor/body.gd")
const Travel = preload("res://combat/travel.gd")
const Bout = preload("res://combat/bout.gd")
const STAGE_SIZE := Vector2i(1920,1080)
var actors := {}
var hero: Body
var giant: Body
var camera := Camera3D.new()
var courier := preload("res://actor/courier.gd").new()
var warden := preload("res://actor/warden.gd").new()
var wind := preload("res://stage/wind.gd").new()
var scarf := preload("res://stage/silk.gd").new()
var paint := preload("res://stage/paint.gd").new()
var air := preload("res://stage/atmosphere.gd").new()
var caravan := preload("res://stage/pilgrimage.gd").new()
var wake := preload("res://stage/wake.gd").new()
var impact_time := 12.
var target := SubViewport.new()
var display := TextureRect.new()
var light := false


func mount(parent:Node) -> void:
	parent.get_window().min_size = Vector2i(800,450)
	target.size = STAGE_SIZE
	target.own_world_3d = true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	target.msaa_3d = Viewport.MSAA_4X
	target.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	parent.add_child(target)
	target.add_child(self)
	display.texture = target.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func quality(reduced:bool) -> void:
	light = reduced
	target.size = Vector2i(1280,720) if light else STAGE_SIZE
	target.msaa_3d = Viewport.MSAA_DISABLED if light else Viewport.MSAA_4X
	paint.day.directional_shadow_max_distance = 21 if light else 33


func spawn(key:String, site:=Vector3.ZERO, yaw:=.0, scale_xz:=1., scale_y:=1.) -> Node3D:
	var item: Node3D = load("res://inputs/"+key.get_slice("_",0)+".glb").instantiate()
	item.name = key
	add_child(item)
	item.position = site
	item.rotation.y = yaw
	item.scale = Vector3(scale_xz,scale_y,scale_xz)
	actors[key] = item
	return item


func _ready() -> void:
	camera.near = .137
	camera.far = 312.
	add_child(camera)
	camera.make_current()
	var court := spawn("court")
	for piece in court.get_children():
		var enlarge: float = {"Courtyard":1.36,"FlowerPaving":1.432,"Stairs":1.366,"TileFragments":1.692}.get(str(piece.name),1.)
		piece.scale = Vector3(enlarge,1.,enlarge)
	var gate := spawn("station",Vector3(.0,0.,-.682))
	gate.get_node("GateColours").position += Vector3(1.,0.,-3.74)
	spawn("alley",Vector3(-3.163,0.,-1.852))
	spawn("town")
	spawn("plateau")
	spawn("district")
	spawn("vine",Vector3(-10.736,0.,-3.24),-.321)
	spawn("cargo",Vector3(0.,0.,-.72),.0,1.72)
	# A second line of defence to the south and the caravan road to the east.
	spawn("plateau_south",Vector3(1.8,-.5,4.),PI-.043,1.02,1.215)
	spawn("town_south",Vector3(-3.,-.17,1.7),PI-.293,1.13,1.09)
	var terrace := spawn("district_road",Vector3(.89,-.26,1.95),PI+.28,1.19,.955)
	terrace.get_node("CourtFoundation").visible = false
	spawn("alley_stalls",Vector3(4.42,-.37,2.83),PI-.473,1.078,.879)
	spawn("cargo_dropped",Vector3(.0,-.03,2.39),PI-.182,1.69,1.04)
	spawn("beacon",Vector3(18.62,-3.43,15.17),-2.211)
	spawn("bazaar",Vector3(-12.11,-.91,19.64),2.436)
	spawn("chimes",Vector3(11.859,-.191,-2.134),-1.349)
	spawn("chimes_road",Vector3(-10.247,-.392,6.267),2.172,.911,.932)
	add_child(caravan)
	caravan.position = actors.alley.position
	hero = Body.new(spawn("traveller"),false)
	giant = Body.new(spawn("keeper"),true)
	add_child(scarf)
	paint.install(self,camera,actors,scarf)
	add_child(wind)
	wind.prepare(paint)
	add_child(air)
	add_child(wake)


func release(fight:Bout, f:float) -> void:
	var h := fight.hero.location(f)
	var g := fight.boss.location(f)
	var mid := (g+h)*.5
	var yaw := h.direction_to(g)
	var side := Travel.right(yaw)
	var distance := 7.55+.41*maxf(0.,h.distance_to(g)-3.)
	var point := (mid+(side*.936-yaw*.352)*distance).limit_length(10.07)
	var depth := point.distance_to(mid)
	var inward := point.direction_to(mid)
	var eye := Travel.world(point,1.68)
	var win := fight.result==Bout.WON
	var focus := Travel.world(mid-Travel.right(inward)*depth*.163,1.475 if win else 1.857)
	var lens := Basis.looking_at(focus-eye)
	var blend := smoothstep(8.,118.,fight.finish_age+f)
	var extent := maxf(2.566 if win else 2.772,.56*(h.distance_to(g)+2.08))
	camera.fov = lerpf(camera.fov,clampf(rad_to_deg(2.*atan2(extent,depth)),36.8,74.),blend)
	camera.position = camera.position.lerp(eye,blend)
	camera.basis = camera.basis.slerp(lens,blend)


## Capture the intermediate body poses even when a slow presentation frame
## spans multiple simulation ticks. Presenting a cached pose never runs IK twice.
func sample(fight:Bout) -> void:
	if fight.stopped: return
	hero.preview_only = true
	giant.preview_only = true
	var stamp := float(fight.frame)/60.
	courier.animate(hero,fight.hero,fight.steps,stamp,1.,.0)
	warden.animate(giant,fight.boss,fight.treads,stamp,1.,.0)
	fabric(fight,stamp)
	wake.mark(fight,self)
	hero.preview_only = false
	giant.preview_only = false


func fabric(fight:Bout, clock:float) -> void:
	scarf.advance(clock,hero,courier.rush,Travel.world(fight.steps.step_velocity))
	wind.advance(clock,giant,warden.rise,warden.kick)


func pose(fight:Bout, fraction:float, clock:float, shake:=Vector3.ZERO) -> void:
	var f := clampf(fraction,.0,1.)
	if fight.stopped:
		f = 1.
	var sub := f-1.
	fight.view.place(camera,fight.hero,fight.boss,f,shake)
	if fight.result!=Bout.LIVE:
		release(fight,f)
	courier.animate(hero,fight.hero,fight.steps,clock,f,sub)
	warden.animate(giant,fight.boss,fight.treads,clock,f,sub)
	impact_time = warden.ink_time
	fabric(fight,clock)
	scarf.draw(clock,hero,f)
	wind.draw(clock,giant,warden.rise,warden.power,f)
	air.update(clock)
	caravan.draw(fposmod(clock,23.7))
	paint.sync(clock,self,camera,fight)
