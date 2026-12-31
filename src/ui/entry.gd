extends RefCounted
class_name Entry

## Entry - one entry of a card's list as data, drawn by [method EntryCard.of]: its key and words, its picture, its × and padlock,
## and what it shows opened. Make one with its key and words, set what else it has, and hand it to the builder.

var key: String                    # what its list knows it by
var name: String
var line: String                   # under its name
var tip: String                    # on hover
var when := ""                    # when it comes, before all else
var picture: Control = null        # before its name
## Its ×: pressed twice, [member remove] is called; with [member remove_off] said, it stands grayed saying that. Neither, no ×.
var remove := Callable()
var remove_tip := ""
var remove_off := ""
var remove_word := "Remove?"       # what the × says while armed
var locked: Variant = null         # its padlock: null for none, else whether it is locked; pressed, [member lock] is called
var lock := Callable()
var lock_tip := ""
var opens: Array[Control] = []     # what it shows while open
var fixed := false                 # always open


func _init(at: String, called: String, said := "", hover := "") -> void:
	key = at
	name = called
	line = said
	tip = hover
