extends Format
class_name FullFormat

## FullFormat - one scene, filling the frame: the identity format.
##
## A real object rather than an `if format == null` branch: every one of the [Director]'s four vetoes
## returns its argument unchanged here. It draws nothing; scenes are added straight to the stage
## SubViewport and composite themselves.


func host_for(_incoming: GhostScene) -> Node:
	return stage
