extends RefCounted
## The street is a horizontal walk plane. Narrow-phase circle tests keep the player
## and corners rounded. Tall volumes and overhead beams are also camera obstacles.
const GRID := 6.0
var map: Dictionary
var blocks: Array[AABB] = []
var low: Array[Rect2] = []
var ground := {}
var air := {}
var origin: Vector2
var door: Vector2
var radius: float


static func point(p: Array) -> Vector2:
	return Vector2(p[0], p[1])


static func extent(b: Array) -> Rect2:
	return Rect2(b[0], b[1], b[2]-b[0], b[3]-b[1])


static func region(p: Vector2) -> Vector2i:
	return Vector2i((p/GRID).floor())


static func occupy(index: Dictionary, box: Rect2, item: int) -> void:
	var a := region(box.position)
	var b := region(box.end)
	for x in range(a.x, b.x+1):
		for z in range(a.y, b.y+1):
			var slot := Vector2i(x,z)
			if not index.has(slot): index[slot] = []
			index[slot].append(item)


func _init() -> void:
	map = JSON.parse_string(FileAccess.get_file_as_string("res://quarter/survey.json"))
	origin = point(map.start)
	door = point(map.end)
	radius = map.radius
	for b in map.blocks:
		var rect := extent(b)
		var volume := AABB(Vector3(b[0], b[4], b[1]), Vector3(rect.size.x, b[5]-b[4], rect.size.y))
		occupy(air, rect.grow(6.85), blocks.size())
		blocks.append(volume.grow(.187))
		if b[4] > 1.94: continue
		occupy(ground, rect.grow(1.3), low.size())
		low.append(rect)


func inside(p: Vector2) -> String:
	for key: String in map.rooms:
		if extent(map.rooms[key]).has_point(p): return key
	return ""


func district(p: Vector2) -> String:
	var room := inside(p)
	if room != "":
		return {"inn":"客舍", "house":"商宅 · 彩绘厅", "post":"门下值房", "sanctuary":"大云寺 · 殿中"}[room]
	if p.x < -7.5:
		if p.y < 4.3 and p.x < -20.1: return "商宅院"
		if p.x < -17.5: return "旧市口"
		return "折门外"
	if p.x < 7.5: return "折门"
	if p.y < -9.6: return "大云寺 · 前廊"
	if p.x < 34.8: return "镇城东街"
	if p.y < 10.: return "长街尽处"
	return "花石庭外"


func clear(p: Vector2, size: float) -> bool:
	for i: int in ground.get(region(p), []):
		var r := low[i]
		if p.distance_squared_to(p.clamp(r.position, r.end)) < size*size-0.00001: return false
	return true


func resolve(p: Vector2, travel: Vector2, size: float) -> Vector2:
	var dest := p + travel
	var test: Array = ground.get(region(dest), [])
	for loop in 5:
		var changed := false
		for i: int in test:
			var r := low[i]
			var offset := dest - dest.clamp(r.position, r.end)
			if offset.length_squared() >= size*size: continue
			if offset.length_squared() < .00000001: return p
			dest += offset.normalized() * (size-offset.length()+.00001)
			changed = true
		if not changed: break
	return dest if clear(dest,size) else p


func sweep(p: Vector2, travel: Vector2, size: float) -> Vector2:
	var n := maxi(1,ceili(travel.length()/(size*.42)))
	for j in n: p = resolve(p,travel/n,size)
	return p


func reach(p: Vector3, to: Vector3) -> float:
	var limit := p.distance_to(to)
	for i: int in air.get(region(Vector2(p.x,p.z)), []):
		var hit: Variant = blocks[i].intersects_segment(p,to)
		if hit != null: limit = minf(limit, maxf(.0,p.distance_to(hit)-.036))
	if to.y < .26 and p.y > to.y:
		limit = minf(limit, p.distance_to(to)*(p.y-.26)/(p.y-to.y))
	return limit
