extends MeshInstance3D
## Three woven ends from the same knot. The edge seams follow the same centreline as the silk.

var panels := ImmediateMesh.new()
var pigments := {}
const SEGMENTS := 28
const Streamer = preload("res://stage/streamer.gd")
const WIDTHS := [.075,.041,.012]
var ribbons := [Streamer.new(),Streamer.new(),Streamer.new()]
var actor_id := -1
var serial := 0


func _init() -> void:
	mesh = panels
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-10,-2,-10),Vector3(20,6,20))


func materialize(materials: Dictionary) -> void:
	pigments=materials


func strip(path: PackedVector3Array, normals: PackedVector3Array, width: PackedVector3Array,
		low: float, high: float, key: String) -> void:
	panels.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,pigments[key])
	for j in path.size():
		for offset in [low,high]:
			var pt := path[j]+width[j]*float(offset)
			if key == "Gold":
				pt += .0023*normals[j]
			panels.surface_set_uv(Vector2(float(j)/SEGMENTS,float(offset)))
			panels.surface_set_normal(normals[j])
			panels.surface_add_vertex(pt)
	panels.surface_end()


func advance(time: float, rig, rush:float, travel: Vector3) -> void:
	if actor_id==rig.owner_id and serial==rig.last_serial: return
	actor_id = rig.owner_id
	serial = rig.last_serial
	var phase := time*TAU/12.0
	var tie: Vector3 = rig.point("SilkTie")
	var basis: Basis = rig.root.global_basis
	var draught := basis*Vector3(.88,0,-.53)
	draught = draught.lerp(-travel.normalized(),clampf(travel.length()*.081,0.,.87))
	for j in 3:
		var path := PackedVector3Array()
		var length: float = [1.73,1.31,1.93][j]
		var width: float = WIDTHS[j]
		var seed := .82*j
		for k in SEGMENTS+1:
			var u := float(k)/SEGMENTS
			var gust := phase*6.0-7*u+seed
			var v := u*length
			var lat := draught+basis*Vector3(.17*rush,.35*sin(gust)*u-.082*j-.12,-.17*cos(gust*.5))
			lat=lerp(basis*Vector3(.34,.11,-.82),lat,smoothstep(0.,.355,u))
			var pt := tie+v*lat
			pt.y += .087*sin((11.0/6.0)*gust+.8*u)*u + .057*sin(2.0*phase+u)*u
			pt.y += .57*rush*sin(u*PI) - .059*u*u
			pt.z += sin(phase*4.0-9.0*u+.84*j)*.091*u
			pt.y = maxf(.068,pt.y)
			path.append(pt)
		ribbons[j].push(actor_id,serial,path,length*1.23,width,rig.point("Ribs"),.367)


func draw(time:float,rig,frac:float) -> void:
	panels.clear_surfaces()
	var phase := time*TAU/12.
	var basis: Basis = rig.root.global_basis
	for j in 3:
		var curve: Streamer = ribbons[j]
		var path := curve.interpolate(rig.point("SilkTie"),frac)
		var normal := PackedVector3Array()
		var sizes := PackedVector3Array()
		var up := Vector3.UP
		var width: float = WIDTHS[j]
		for k in SEGMENTS+1:
			var u := float(k)/SEGMENTS
			var gust := phase*6.0-7*u+.82*j
			var turn := .93*sin(gust+.74)+.38
			var lay := basis*Vector3(.15*cos(gust),cos(turn),sin(turn))
			up = curve.frame_at(k,lay,up)
			var lat := path[mini(k+1,SEGMENTS)]-path[maxi(0,k-1)]
			normal.append(up.cross(lat).normalized())
			sizes.append(up*width*(1.0-.9*pow(u,8.0)))
		strip(path,normal,sizes,-1,1,"Knot" if j==1 else "Silk")
		if j == 0:
			strip(path,normal,sizes,.62,.72,"Gold")
