extends RefCounted
## People are placed in world coordinates, in metres. Radians start at south.
const Pose=preload("res://quarter/pose.gd")
const Life=preload("res://quarter/wander.gd")
const Day=preload("res://quarter/day.gd")
const Travel=preload("res://combat/travel.gd")
const Survey=preload("res://quarter/lanes.gd")
const ART="res://quarter/art/"
const HERD={
	"camel":[-31.747,13.176,-1.583,1.013],
	"horse":[-48.137,31.849,.489,.991],
	"sheep":[-25.682,14.204,1.215,.93],
}
const START={
	"fruiter":[-41.349,26.48,-1.571,.986],
	"lodger":[-57.441,20.721,-2.614,1.043],
	"cook":[-54.96,27.031,-.053,.956],
	"porter":[-44.528,27.73,.116,1.036],
	"clothier":[-47.722,16.37,-1.661,.948],
	"groom":[-29.479,12.825,-1.633,.979],
	"water":[-21.325,12.082,-.387,.918],
	"master":[-37.02,-10.041,.264,1.041],
	"weaver":[-30.311,-21.261,1.521,.949],
	"guard":[-8.538,6.248,-1.428,1.029],
	"scribe":[16.364,8.151,-.257,.971],
	"merchant":[-27.944,7.874,-2.886,1.044],
	"tiler":[32.228,-14.104,3.14159,.987],
	"monk":[20.682,-18.649,.774,.967],
	"errand":[13.283,-3.507,.832,.944],
}
var roster:Dictionary={}
var pack:Dictionary={}
var cloth:ShaderMaterial
var grid:Survey
var stage:Node3D
var people:Array[Life]=[]
var by_role:Dictionary={}
var pause:=.0
var speaker:Life
var census:=0
var name:=""
var words:=""
var length:=.0
var fade:=.0


func setup(town)->void:
	grid=town.world
	stage=town
	cloth=town.surface.duplicate()
	cloth.set_shader_parameter("living",true)
	for id:String in START.keys()+HERD.keys():
		var row:Array=START[id] if id in START else HERD[id]
		var model:Node3D=load(ART+id+".glb").instantiate()
		town.adorn(model)
		town.add_child(model)
		var actor:=Pose.new(model,id,row[3],roster.size()*1.4812)
		actor.skin.material_override=cloth
		model.position=Vector3(row[0],.027 if grid.inside(Survey.point(row))!="" else .0,row[1])
		model.rotation.y=row[2]
		if id in START:
			roster[id]=actor
			var walker:=Life.new(id,row,people.size(),grid,actor)
			people.append(walker)
			by_role[id]=walker
		else: pack[id]=actor


func within_earshot(npc:Life,player:Vector2)->bool:
	# Don't send a line through the inn wall or around the blind bend.
	if grid.inside(npc.position)!=grid.inside(player): return false
	var a:=Travel.world(player,1.516)
	var b:=Travel.world(npc.position,1.518)
	for i:int in grid.air.get(Survey.region(player),[]):
		var kind:String=grid.map.blocks[i][6]
		if kind not in ["house","wall","jamb","column","inn","post","sanctuary"]: continue
		if grid.blocks[i].intersects_segment(a,b)!=null: return false
	return true


func address(npc:Life)->void:
	var options:Array=Day.LINES[npc.id]
	speaker=npc
	name=options[0]
	words=options[npc.line%(options.size()-1)+1]
	npc.line+=1
	npc.seen=true
	npc.wait=21.
	npc.recognition=2.046 if npc.id in ["monk","guard","fruiter","clothier"] else 1.535
	length=1.31+words.length()*.111
	npc.speech=length
	pause=maxf(5.1,length+2.743)
	census+=1


func step(site:Vector2,speed:Vector2,angle:float,closeup:=false)->void:
	var pick:Life
	var best:=.0
	var front:=Travel.ahead(angle)
	pause=maxf(.0,pause-1./60.)
	for walker in people:
		var near:=walker.position.distance_squared_to(site)<32. and within_earshot(walker,site)
		walker.move(site,speed,people,near)
		if walker.wait>.0 or walker.seen or pause>.0: continue
		var p:=walker.position-site
		var reach:float=Day.RANGE.get(walker.id,3.371)
		if p.length_squared()>reach*reach: continue
		var dot:=front.dot(p.normalized())
		if dot<(.813 if closeup else -.137) or not near: continue
		var interest:=(.386+.926*maxf(dot,.0)*maxf(dot,.0))/(p.length()+.763)
		if interest>best:
			best=interest
			pick=walker
	if pick!=null: address(pick)
	if speaker:
		if grid.inside(site)!=grid.inside(speaker.position) or speaker.position.distance_squared_to(site)>75.69:
			speaker.speech=minf(.448,speaker.speech)
		fade=smoothstep(.0,.247,length-speaker.speech)*smoothstep(.0,.448,speaker.speech)
		if speaker.speech<=.0: speaker=null


func reset_for_still()->void:
	speaker=null
	pause=.0
	fade=.0
	people.clear()
	for id:String in roster:
		var walker:=Life.new(id,START[id],people.size(),grid,roster[id])
		people.append(walker)
		by_role[id]=walker


func draw(time:float,site:Vector3,eye:Vector3,f:float)->void:
	cloth.set_shader_parameter("clock",time)
	cloth.set_shader_parameter("omen",stage.dusk.hour)
	cloth.set_shader_parameter("foot",site)
	for walker in people: walker.draw(time,eye,f)
	for animal:Pose in pack.values():
		animal.root.visible=animal.root.position.distance_squared_to(eye)<48.*48.
		if animal.root.visible: animal.animal(time,site)


func portrait(key:String,camera:Camera3D,closeup:bool)->void:
	for id:String in roster.keys()+pack.keys():
		var avatar:Pose=roster[id] if id in roster else pack[id]
		avatar.root.visible=(id==key)
		if id!=key: continue
		avatar.root.rotation.y=-.251 if id in roster else 1.183
		avatar.root.position=Vector3(-46.,.0,27.7)
		if id in pack:
			var h:float={"camel":1.141,"horse":1.033,"sheep":.469}[id]
			var to:=avatar.root.position+Vector3(.184,h,.0)
			camera.global_position=to+Vector3(.0,h*.471,h*3.65)
			camera.look_at(to)
			camera.fov=41.5
			continue
		avatar.animate(1.36,.0,.0,.19,.457,.0)
		var target:=avatar.root.position+Vector3.UP*(1.574 if closeup else 1.)*avatar.scale_factor
		camera.global_position=target+Vector3(.0,.041 if closeup else .386,.743 if closeup else 3.174)
		camera.look_at(target)
		camera.fov=36. if closeup else 39.
