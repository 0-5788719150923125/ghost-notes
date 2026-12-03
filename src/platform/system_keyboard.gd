class_name SystemKeyboard

## SystemKeyboard - what a phone's on-screen keyboard covers, and how it is asked to type.
##
## [method cover]: how much of a viewport's bottom the keyboard hides, in the viewport's own units. Android
## never resizes the window for the keyboard; it reports the keyboard's height as it slides
## ([method DisplayServer.virtual_keyboard_get_height], window pixels), so whoever must stay in view above it
## reads this each frame and moves only when it changed. 0 on a desktop.
##
## [method type_like_notes]: Godot asks Android for a plain text field (multiline or not) with no
## capitalization, so the keyboard never starts a sentence with a capital. Godot sets that type again on
## every show of the keyboard, so this is asked after each one: on the UI thread, behind Godot's own show, the
## focused field's type gains [constant NOTE_FLAGS] (setting a field's type restarts the keyboard on it).
## Only a plain text field is touched - never a password, an address or a number. A no-op off Android.

## InputType's TYPE_TEXT_FLAG_CAP_SENTENCES | TYPE_TEXT_FLAG_AUTO_CORRECT: how a phone's notes app types.
const NOTE_FLAGS := 0x4000 | 0x8000
## InputType's class and variation masks, and the plain text class with no variation.
const CLASS_MASK := 0xF
const VARIATION_MASK := 0xFF0
const CLASS_TEXT := 1
## The hidden field Godot's keyboard types into.
const EDIT_CLASS := "org.godotengine.godot.input.GodotEditText"


## How many of [param vp]'s units at its bottom the keyboard covers.
static func cover(vp: Viewport) -> float:
	if vp == null or not DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		return 0.0
	var px := DisplayServer.virtual_keyboard_get_height()
	if px <= 0:
		return 0.0
	var win := float(DisplayServer.window_get_size().y)
	var to_vp := vp.get_final_transform().affine_inverse()
	var bottom := (to_vp * Vector2(0.0, win)).y
	return maxf(bottom - (to_vp * Vector2(0.0, win - float(px))).y, 0.0)


## Ask Android for sentence capitals and autocorrect on the field the keyboard types into now. Call it once
## Godot has shown the keyboard (deferred, after a focus change or a tap).
static func type_like_notes() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var android: Object = Engine.get_singleton("AndroidRuntime")
	var activity: Object = android.call("getActivity")
	if activity == null:
		return
	var retype := func() -> void:
		var view: Object = activity.call("getCurrentFocus")
		if view == null or not view.has_method("get_java_class"):
			return
		var cls: Object = view.call("get_java_class")
		if cls == null or String(cls.call("get_java_class_name")).replace("/", ".") != EDIT_CLASS:
			return
		var t := int(view.call("getInputType"))
		if (t & CLASS_MASK) != CLASS_TEXT or (t & VARIATION_MASK) != 0 or (t & NOTE_FLAGS) == NOTE_FLAGS:
			return
		view.call("setInputType", t | NOTE_FLAGS)
	activity.call("runOnUiThread", android.call("createRunnableFromGodotCallable", retype))
