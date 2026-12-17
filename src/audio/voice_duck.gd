extends RefCounted
class_name VoiceDuck

## VoiceDuck - a sound kept behind the voices it is heard under: the voice followed by its peaks, and the sound let down by
## [member by] while it speaks, back up as it pauses - down quickly, up slowly, so the breath between two words lifts nothing.
## What a crowd ([ChorusBed]) and a song heard in it ([member SongBed.duck]) are mixed at, frame by frame.
##
## Use: [method ready] with the rate before each block, then [method gain] for each frame with the voice's peak there.
## Test: tests/audio/chorus_bed_unit.gd.

## How far it goes down while the voice speaks (dB), and between what levels of that voice (its peaks followed, dB) it goes from
## not speaking to speaking.
const DUCK := 7.0
const SPEAKS_FROM := -50.0
const SPEAKS_AT := -34.0
## How quickly the voice's level is followed up and down, and how quickly the sound goes down and comes back up (seconds).
const FOLLOW_UP := 0.02
const FOLLOW_DOWN := 0.35
const DUCK_IN := 0.15
const DUCK_OUT := 0.9

## How far it goes down under a voice speaking (dB; 0 not at all), read at each [method ready].
var by := DUCK

var _heard := 0.0                 # the voice's level, followed
var _down := 1.0                  # what the sound is heard at, from 1 down to its least
var _sr := 0
var _up := 0.0
var _fall := 0.0
var _dip := 0.0
var _rise := 0.0
var _least := 1.0
var _from := db_to_linear(SPEAKS_FROM)
var _to := db_to_linear(SPEAKS_AT)


## Set for a block at [param sample_rate]: its rates worked out where the rate is another, its least from [member by].
func ready(sample_rate: int) -> void:
	_least = db_to_linear(-maxf(by, 0.0))
	if sample_rate == _sr:
		return
	_sr = maxi(sample_rate, 1)
	var sr := float(_sr)
	_up = 1.0 - exp(-1.0 / (FOLLOW_UP * sr))
	_fall = 1.0 - exp(-1.0 / (FOLLOW_DOWN * sr))
	_dip = 1.0 - exp(-1.0 / (DUCK_IN * sr))
	_rise = 1.0 - exp(-1.0 / (DUCK_OUT * sr))


## What the sound is heard at this frame (1 whole, down to its least), the voice's peak [param peak] there.
func gain(peak: float) -> float:
	_heard += (peak - _heard) * (_up if peak > _heard else _fall)
	var want := 1.0 - (1.0 - _least) * smoothstep(_from, _to, _heard)
	_down += (want - _down) * (_dip if want < _down else _rise)
	return _down
