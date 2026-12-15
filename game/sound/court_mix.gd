extends Node
## Wind, plucked strings, drum stem and event pool. The mix is local to this
## scene and never changes system or project audio bus levels.
const Guard = preload("res://combat/keeper.gd")
const Pilot = preload("res://combat/pilgrim.gd")
const Bout = preload("res://combat/bout.gd")
const Reed = preload("res://sound/reed.gd")
var bank := {}
var bed: Array[AudioStreamPlayer] = []
var current := Vector3(.54,.713,.087)
var duck := 0.
var footsteps := 0
var voices: Array[AudioStreamPlayer] = []
var muted := false
var index := 0
var paused := false
var simulate := false
var collect := false
var cues := []
var tick := 0


func _ready() -> void:
	bank = Reed.new().build()
	for key: String in Reed.LOOPS:
		var stem := AudioStreamPlayer.new()
		stem.stream = bank[key]
		stem.volume_db = linear_to_db(current[bed.size()])
		add_child(stem)
		bed.append(stem)
	for i in 19:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	if not simulate:
		for stem in bed: stem.play()


func cancel() -> void:
	for voice in voices:
		voice.stream_paused = false
		voice.stop()
	index = 0
	cues.clear()
	tick = 0
	footsteps = 0
	duck = .0


func close() -> Array[WeakRef]:
	# stop() queues work on the audio thread. A fixed frame count is not a
	# reliable signal that the mixer has finished with a long, looping stream.
	var pending: Array[WeakRef] = []
	for player: AudioStreamPlayer in voices+bed:
		if player.has_stream_playback():
			pending.append(weakref(player.get_stream_playback()))
		player.stream_paused = false
		player.stop()
		player.stream = null
	muted = true
	bank.clear()
	return pending


func silence(value:bool) -> void:
	muted = value
	for stem in bed: stem.stream_paused = value
	if muted:
		for voice in voices: voice.stop()


func resting(value:bool) -> void:
	if value==paused: return
	paused = value
	for voice in voices:
		if voice.playing or voice.stream_paused:
			voice.stream_paused = value


func balance(fight:Bout, title:bool, delta:float) -> void:
	if muted: return
	var health := float(fight.boss.hp)/Guard.LIFE
	var near_end := 1.-smoothstep(.20,.69,health)
	var target := Vector3(.486,.526,.257+.354*near_end)
	if title:
		target = Vector3(.67,.879,.056)
	elif fight.result!=Bout.LIVE:
		target = Vector3(.527,.091,.0)
	elif fight.practice:
		target = Vector3(.417,.324,.055)
	elif fight.boss.action==Guard.CAST:
		# Leave headroom for the commitment and the short impact transient.
		var gap := fight.boss.age-fight.boss.impact_at
		var warning := smoothstep(-28.,-11.,gap)*(1.-smoothstep(0.,11.,gap))
		target.y *= 1.-.36*warning
		target.z *= 1.-.57*warning
	duck *= exp(-3.14*delta)
	target *= 1.-.384*duck
	if paused: target = Vector3(.224,.125,.0)
	for i in bed.size():
		var rate := 13.7 if target[i]<current[i] else 2.33
		current[i] = lerpf(current[i],target[i],1.-exp(-rate*delta))
		bed[i].volume_db = linear_to_db(maxf(.00001,current[i]))


func sound(id:String,pitch:=1.,gain:=1.) -> void:
	if muted or (paused and id!="signal"): return
	if collect: cues.append([tick,id,pitch,gain])
	if simulate: return
	var slot := voices[index]
	index = (index+1)%voices.size()
	slot.stream_paused = false
	slot.stream = bank[id]
	slot.pitch_scale = pitch
	slot.volume_db = linear_to_db(gain)
	slot.play()


func respond(matchup:Bout) -> void:
	tick = matchup.elapsed-1
	var p := matchup.hero
	var g := matchup.boss
	var detail := sin(matchup.frame*27.539)
	if not matchup.stopped and matchup.result==Bout.LIVE:
		if p.action==Pilot.STRIKE and p.age==Pilot.START[p.sequence]-7:
			sound("pass",1.16-p.sequence*.132,.843)
		if g.action==Guard.CAST and g.age==g.impact_at-14:
			sound("sweep",1.41 if g.move_id==Guard.GALE else 1.073,.817)
		if g.action==Guard.CAST and g.move_id==Guard.RUSH and g.age in [45,51,56,61]:
			sound("tread",1.069+detail*.1,.68)
	for msg in matchup.signals:
		match msg:
			&"foot":
				footsteps += 1
				sound("step" if footsteps%2==1 else "grit",1.+.087*detail,.823)
			&"tread": sound("tread",.96+.109*detail)
			&"roll": sound("roll",1.+.096*detail)
			&"evaded": sound("clear",1.038+detail*.053,.82)
			&"hurt":
				duck = 1.
				sound("hurt",.965+detail*.061)
			&"strike":
				duck = .93 if p.sequence==2 else .51
				sound(["hit","hook","weight"][p.sequence],1.03-p.sequence*.033+detail*.046)
			&"tell":
				match g.move_id:
					Guard.SEAL: sound("seal")
					Guard.GALE: sound("gale",.93,.894)
					Guard.PAIR: sound("pair",.762 if g.reply else 1.,.828)
					Guard.RUSH: sound("charge",.894)
			&"land":
				duck = maxf(duck,.59)
				if g.move_id==Guard.SEAL: sound("stone",.944,.898)
				elif g.move_id==Guard.RUSH: sound("stone",1.176,.781)
				else: sound("pass",.833,.745)
			&"victory": sound("win")
			&"defeat": sound("lost")
