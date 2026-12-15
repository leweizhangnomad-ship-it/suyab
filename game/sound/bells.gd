extends "res://sound/court_mix.gd"
## 十二门风起. The original emitter still owns every cue, sound level and
## combat interaction. Only the two music players are attenuated here.
const EMPHASIS := [.62, .49, .51, .47]
var headroom := 1.
var hold := .0
var approach := .0


func cancel() -> void:
	super.cancel()
	hold = .0
	headroom = 1.


func respond(matchup:Bout) -> void:
	super.respond(matchup)
	if &"tell" in matchup.signals:
		# Work from the same emitted signal, never from a future input or tape.
		# Godot ramps player gains inside the audio buffer.
		headroom = minf(headroom,EMPHASIS[matchup.boss.move_id])
		hold = .215


func balance(fight:Bout, title:bool, delta:float) -> void:
	super.balance(fight,title,delta)
	if muted: return
	var opening := title and not paused
	approach = lerpf(approach,1. if opening else 0.,1.-exp(-8.2*delta))
	if not paused:
		if hold>0.:
			hold -= delta
		else:
			headroom = lerpf(headroom,1.,1.-exp(-5.45*delta))
	var melody := current.y*headroom
	var pulse := (current.z+.223*approach)*pow(headroom,1.45)
	bed[1].volume_db = linear_to_db(maxf(.00001,melody))
	bed[2].volume_db = linear_to_db(maxf(.00001,pulse))
