extends EpisodePace
class_name ReadPace

## ReadPace - a book's pen as it is read (the pen part's `read`, the notebook's): each line on its way to its words as an
## episode's pen at the desk ([EpisodePace]), its hand returning to the margin as a running hand does ([method
## PenPlan.hand_reach]), a page turned and a sketch drawn as the voice rests for them ([method BookHandPart.voiced] sizes those
## rests by the same reach).
##
## Test: tests/format/notebook_check.gd.


func travel(px: float) -> float:
	return PenPlan.hand_reach(px)
