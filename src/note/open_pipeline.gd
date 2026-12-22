extends RefCounted
class_name OpenPipeline

## OpenPipeline - the open note's [PipelineCard], for what shows it from elsewhere and is built before any note is: the Agents
## panel and the corner button, which name it here rather than by its class, so the home screen does not compile it.
##
## Asked by name: `roles() -> PackedStringArray`, `list_of(role) -> VBoxContainer`, `rows_of(role) -> Array[PipelineRow]`,
## `bar() -> HBoxContainer`, and `state`, a [PipelineState] or null.

## The colors a state of what is made is said in ([constant PipelineCard.GLYPHS], which reads them from here).
const RUNNING := Color(0.55, 0.75, 1.0)
const QUEUED := Color(0.55, 0.75, 1.0, 0.6)
const FAILED := Color(1.0, 0.5, 0.45)
const STALE := Color(0.95, 0.8, 0.4)
const MADE := Color(0.5, 0.85, 0.55)

## The open note's, or null.
static var card: Control = null
