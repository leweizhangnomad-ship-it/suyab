extends RefCounted
## Kept as a switchable QA layer for comparing what is visible and what is solid.
const Survey = preload("res://quarter/lanes.gd")
const COLORS := {"house":"af9070", "post":"a54534", "sanctuary":"894431", "column":"88382a",
	"roof":"4a4851", "awning":"b05232", "lot":"596069", "lintel":"8a6550", "ground":"a2896a"}


static func slab(parent: Node3D, box: AABB, mat: ShaderMaterial) -> void:
	var obj := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	obj.mesh = mesh
	obj.position = box.get_center()
	obj.material_override = mat
	parent.add_child(obj)


static func create(parent: Node3D, survey: Survey, paint) -> void:
	for row in survey.map.blocks:
		var key: String = row[6]
		var volume := AABB(Vector3(row[0], row[4], row[1]), Vector3(row[2]-row[0],row[5]-row[4],row[3]-row[1]))
		slab(parent, volume, paint.mix_paint(key, 0, Color(COLORS.get(key,"bd986c"))))
	slab(parent, AABB(Vector3(-141,-.41,-100),Vector3(282,.41,200)),paint.mix_paint("ground",0,Color("977b64")))
