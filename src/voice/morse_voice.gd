class_name MorseVoice
extends RefCounted

## MorseVoice - a script read out in Morse: a voice the Voice card lists, whose every word is keyed ([MorseCode]).
##
## Made here, on a worker, and answered as the voice host answers for a neural voice ([VoiceHost]), each word with when it is
## sent: subtitles, the room, an echo and an export are any voice's. The Tone and the Pace set the note and the speed; a
## sentence's marks are sent as the code has them.
##
## Test: tests/voice/morse_voice_unit.gd.

const ID := "morse"
const RATE := 22050
## The voice list's row, shaped as the host lists a voice ([method ReadingCast.fill_voices]).
const ROW := {"id": ID, "name": "Morse (the words keyed)", "backend": "morse", "installed": true, "speakers": 1,
	"license": "Ghost Notes' own: International Morse, no model and no recordings"}
## Words a minute at pace 1, and the note its key makes (Hz).
const SPEED := 20.0
const PITCH := 600.0
## Quiet left at the end of a take (s).
const TAIL := 0.08


## Make one request: [param tokens] keyed as [param args] ([method Delivery.request_args]) ask, written to [param out] (absolute).
## Answers `{ok, wav, sample_rate, duration, tokens, phones, aligned}`, each token's span `{index, t0, t1, rest}`, `rest` the
## middle of the quiet after it.
static func say(tokens: Array, args: Dictionary, out: String) -> Dictionary:
	var words := PackedStringArray()
	var of := PackedInt32Array()
	for i in tokens.size():
		var t: Dictionary = tokens[i]
		var said := (String(t.get("cased", t.get("text", ""))) + String(t.get("punct", ""))).replace(" ", "")
		if not said.is_empty():
			words.append(said)
			of.append(i)
	var message := MorseCode.keyed(" ".join(words))
	if message.begins.is_empty():
		return {"ok": false, "error": "nothing Morse has a sign for"}
	var ratio := maxf(float(args.get("play_ratio", 1.0)), 0.25)
	var one := MorseCode.dot(SPEED * ratio / maxf(float(args.get("length_scale", ratio)), 0.05))
	var n := int((message.length * one + TAIL) * RATE)
	var tone := MorseCode.tone(message, one, PITCH * ratio, 0.0, n, RATE)
	var frames := PackedVector2Array()
	frames.resize(n)
	for i in n:
		frames[i] = Vector2.ONE * tone[i] * FormantVoice.TARGET * sqrt(2.0)
	var wav := Splice.write_wav(out, frames, 1, RATE)
	if wav.is_empty():
		return {"ok": false, "error": "could not write " + out}
	var spans: Array = []
	for k in of.size():
		var word := message.words[k] * one
		spans.append({"index": of[k], "t0": word.x, "t1": word.y,
			"rest": (word.y + (message.words[k + 1].x * one if k + 1 < of.size() else word.y + TAIL)) * 0.5})
	return {"ok": true, "wav": wav, "sample_rate": RATE, "duration": float(n) / RATE, "tokens": spans, "phones": [],
		"aligned": true}
