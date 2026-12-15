extends Node
## A listener at the player's ear keeps the panorama stable when a corner
## pushes the camera in. Only players belonging to this scene are affected.
const Weather=preload("res://quarter/dusk.gd")
const T=preload("res://combat/travel.gd")
const Survey=preload("res://quarter/lanes.gd")
const DIR="res://quarter/art/"
const FIELD={
	"stalls":[-40.3,1.24,17.4,28.3,.446,""],
	"hooves":[-32.,1.22,13.6,19.14,.521,""],
	"well":[-22.86,.86,14.34,10.7,.526,""],
	"kettle":[-54.813,1.31,28.56,14.26,.504,"inn"],
	"shuttle":[-30.1,1.17,-21.54,18.41,.63,"house"],
	"vesper":[25.,4.12,-26.,36.8,.614,"sanctuary"],
	"swifts":[14.9,6.12,-18.27,41.74,.436,""],
}
const BEDS=["wind","passage","trace"]
const SINGLE=["earthen","slab","rush","hinge"]
var grid:Survey
var bank:Dictionary={}
var loops:Dictionary={}
var levels:Dictionary={}
var effects:Array[AudioStreamPlayer]=[]
var ear:=AudioListener3D.new()
var simulate:=false
var muted:=false
var closing:=false
var step_count:=0
var paused:=false
var scene_gain:=1.
var desk:=false
var only:=""
var serial:=-1
var index:=0
var last_kind:=""


# Once on load, dress a private copy of each 425 ms shoe sample. The source
# WAV, the ten continuous tracks and all sounds in the court stay untouched.
# Two cascaded poles soften the bright strike, while the delayed envelope
# favours the shuffle at the end of a step on dry ground.
static func dress_boot(track:AudioStreamWAV,kind:String)->AudioStreamWAV:
	var pcm:=track.data
	var cutoff:float={"earthen":1850., "slab":1220., "rush":1650.}[kind]
	var alpha:=1.-exp(-TAU*cutoff/float(track.mix_rate))
	var energy:=.0
	var after:=.0
	var frames:=pcm.size() >> 2
	var clay:=kind=="earthen"
	var dry:=.18 if clay else .095
	for channel in 2:
		var low:=.0
		var smooth:=.0
		for frame in frames:
			var i:=frame*4+channel*2
			var sample:=float(pcm.decode_s16(i))
			low+=alpha*(sample-low)
			smooth+=alpha*(low-smooth)
			var t:=float(frame)/float(track.mix_rate)
			var weight:=lerpf(.72,1.28,smoothstep(.033,.149,t)) if clay else lerpf(.72,1.,smoothstep(.011,.058,t))
			var y:=lerpf(smooth,sample,dry)*weight
			energy+=sample*sample
			after+=y*y
			pcm.encode_s16(i,roundi(y))
	# Preserve RMS after shaping. The actual reduction lives in landing().
	var gain:=sqrt(energy/maxf(1.,after))
	for i in range(0,pcm.size(),2):
		pcm.encode_s16(i,clampi(roundi(pcm.decode_s16(i)*gain),-32768,32767))
	var shoe:=track.duplicate() as AudioStreamWAV
	shoe.data=pcm
	return shoe


func setup(map:Survey,offline:bool)->void:
	grid=map
	simulate=offline
	add_child(ear)
	ear.make_current()
	for id:String in BEDS+FIELD.keys()+SINGLE:
		var file:=("res://inputs/" if id=="wind" else DIR)+id+".wav"
		var track:AudioStreamWAV=load(file)
		assert(track and track.mix_rate==48000 and track.stereo and track.format==AudioStreamWAV.FORMAT_16_BITS)
		if id in ["earthen","slab","rush"]: track=dress_boot(track,id)
		bank[id]=track
		if id in SINGLE: continue
		track.loop_mode=AudioStreamWAV.LOOP_FORWARD
		track.loop_begin=0
		track.loop_end=roundi(track.get_length()*track.mix_rate)
		if id in FIELD:
			var loc:Array=FIELD[id]
			var local:=AudioStreamPlayer3D.new()
			local.position=Vector3(loc[0],loc[1],loc[2])
			local.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
			local.attenuation_filter_db=.0
			local.panning_strength=.89
			loops[id]=local
		else: loops[id]=AudioStreamPlayer.new()
		var sound=loops[id]
		sound.stream=track
		sound.volume_db=-84.
		add_child(sound)
		levels[id]=.0
		if not simulate: sound.play()
	for i in 7:
		var player:=AudioStreamPlayer.new()
		effects.append(player)
		add_child(player)


func close()->Array[WeakRef]:
	var refs:Array[WeakRef]=[]
	if closing: return refs
	closing=true
	for source in loops.values()+effects:
		if source.has_stream_playback():
			refs.append(weakref(source.get_stream_playback()))
		source.stream_paused=false
		source.stop()
		source.stream=null
	bank.clear()
	return refs


func _exit_tree()->void:
	close()


func silence(value:bool)->void:
	if muted==value: return
	muted=value
	for source in loops.values(): source.stream_paused=value
	if value:
		for player in effects: player.stop()


func cue(key:String,gain:float,pitch:=1.)->void:
	if muted or closing or (paused and key!="hinge") or simulate or (only!="" and only!=key): return
	var player:=effects[index]
	index=(index+1)%effects.size()
	player.stream=bank[key]
	player.pitch_scale=pitch
	player.volume_db=linear_to_db(maxf(gain,.00001))
	player.play()


func floor_at(p:Vector2)->String:
	if grid.inside(p) in ["house","inn","post"]: return "rush"
	if p.x>7. or (p.x>-10.21 and p.y<6.625): return "slab"
	return "earthen"


func landing(hero)->void:
	if serial==hero.steps.serial: return
	serial=hero.steps.serial
	if not hero.steps.contact or paused or muted or closing: return
	step_count+=1
	last_kind=floor_at(hero.person.pos)
	# Drive comes from the planted foot, so analog movement, slowing
	# down and the final settling step also interpolate continuously.
	var stride:=smoothstep(.42,1.,hero.steps.drive)
	var trim:=lerpf(-12.,-8.,stride)
	if grid.inside(hero.person.pos)!="": trim-=2.5
	var k:float=(.137+.174*hero.steps.drive)*db_to_linear(trim)
	var flex:float=.946+.076*sin(step_count*15.63)+.096*hero.steps.drive
	cue(last_kind,k*(1.+.173*sin(step_count*7.84))*scene_gain,flex)


func local_level(key:String,p:Vector2,room:String)->float:
	var source:Array=FIELD[key]
	var dist:=p.distance_to(Vector2(source[0],source[2]))
	var level:float=source[4]*(1.-smoothstep(1.7,source[3],dist))
	if level<=.0: return .0
	if source[5]!=room:
		if key=="vesper" and room=="": level*=.74
		elif room=="": level*=.211
		else: level*=.087
	if key=="stalls" and p.y<4.2: level*=.49
	if key=="swifts" and p.x<4.2: level*=.32
	# An enclosed corner has an open side towards the traveller's own street.
	if key in ["stalls","hooves","well"] and p.x>-7.4: level*=.081
	if key=="vesper" and p.x<7.4: level*=.173
	return level


func mix_for(p:Vector2,voice:float)->Dictionary:
	if desk: p=grid.origin
	var room:=grid.inside(p)
	var dark:=Weather.eerie(p)
	var home:=room!=""
	var human:=1.-.208*voice
	var open:=.537 if home else 1.
	var score:=(.535 if home else .684)*human*(1.-.938*dark)
	var sky:=(.277+.204*dark)*open
	var sound={"passage":score,"wind":sky,"trace":.715*pow(dark,1.42)}
	for id:String in FIELD:
		sound[id]=local_level(id,p,room)*(1.-dark)*(.72 if id=="stalls" and voice>.0 else 1.)
	if desk:
		sound.passage=.741
		sound.wind=.26
		for id:String in FIELD: sound[id]*=.38
	return sound


func blend(hero,voice:float,rest:bool,dt:float)->void:
	if closing: return
	if paused!=rest:
		paused=rest
		if paused:
			for player in effects:
				if player.stream!=bank.hinge: player.stop()
	# A resumed journey can be standing deep inside the last passage.
	# The title still looks out over the inn and should sound like it.
	ear.position=T.world(grid.origin if desk else hero.person.pos,1.591)
	ear.basis=Basis.looking_at(T.world(T.ahead(PI if desk else hero.compass)))
	var goal:=mix_for(hero.person.pos,voice)
	for id:String in loops:
		var target:float=goal[id]*scene_gain*(.312 if rest and not desk else 1.)
		if only!="" and only!=id: target=.0
		var old:float=levels[id]
		var next:=lerpf(old,target,1.-exp(-(9.68 if old>target else 4.261)*dt))
		levels[id]=next
		loops[id].volume_db=linear_to_db(maxf(next,.000001))
