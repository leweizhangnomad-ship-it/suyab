extends RefCounted
## Local desk-approved sources and pinned review stems. See tools/ember/soundscape.py.
const LOOPS := ["wind","crossing","drums"]
const SOUNDS := ["step","grit","tread","pass","roll","hit","hook","weight","hurt",
	"stone","sweep","clear","seal","pair","charge","gale","signal","win","lost"]


func build() -> Dictionary:
	var bank := {}
	for key: String in LOOPS+SOUNDS:
		var stream: AudioStreamWAV = load("res://inputs/"+key+".wav")
		assert(stream and stream.stereo and stream.mix_rate==48000 and stream.format==AudioStreamWAV.FORMAT_16_BITS)
		if key in LOOPS:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length()*stream.mix_rate)
		bank[key] = stream
	return bank
