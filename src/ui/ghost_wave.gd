extends RefCounted
class_name GhostWave

## GhostWave - the wave of fading that runs along a live line now and then, left to right, to show it is live
## (shaders/ghost_wave.gdshader): a line being made says so this way, never by flashing.
##
## Use: GhostWave.on(label, live) as the line's state changes; off, the label has no material.

const SHADER := preload("res://shaders/ghost_wave.gdshader")


## [param c] waving while [param live], still otherwise.
static func on(c: Control, live: bool) -> void:
	var has := c.material is ShaderMaterial and (c.material as ShaderMaterial).shader == SHADER
	if live == has:
		return
	if not live:
		c.material = null
		return
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("width", c.size.x)
	c.material = m
	if not c.resized.is_connected(_fit.bind(c)):
		c.resized.connect(_fit.bind(c))


static func _fit(c: Control) -> void:
	if c.material is ShaderMaterial:
		(c.material as ShaderMaterial).set_shader_parameter("width", c.size.x)
