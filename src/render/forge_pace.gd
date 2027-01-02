extends RefCounted
class_name ForgePace

## ForgePace - how often a slow builder rebuilds: a build that kept pace changes nothing, and one slower than
## [constant SLOW_BUILD_MS] earns [constant QUIET_MS] of quiet, during which kicks only store the newest snapshot.
## A builder sampling this way pins no worker: ten backdrops a second at most while slow, every one the newest.
## Light builders never notice, the first packet stays prompt, and an export builds synchronously and never asks.
##
## Pure. Test: tests/render/forge_pace_unit.gd.

## A build this slow (ms) earns quiet: past about two display frames.
const SLOW_BUILD_MS := 34.0
## How long a slow builder rests (ms) before its next build.
const QUIET_MS := 100

## The earliest clock reading a build may start at, 0 where any may.
var quiet_until := 0


## The clock FrameForge stamps builds with (ms). A seam, never overridden outside a test.
static var _clock := Callable()


## Now, in milliseconds.
static func now() -> int:
	return int(_clock.call()) if _clock.is_valid() else Time.get_ticks_msec()


## A build that cost [param build_ms] ending at [param now_ms]: quiet where it was slow, nothing where it kept pace.
func note_build(build_ms: float, now_ms: int) -> void:
	if build_ms >= SLOW_BUILD_MS:
		quiet_until = now_ms + QUIET_MS


## Whether a build may start at [param now_ms].
func ready(now_ms: int) -> bool:
	return now_ms >= quiet_until
