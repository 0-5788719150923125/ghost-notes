extends LibraryProps
class_name WearShelf

## WearShelf - the Dex opened from a 3D figure's Wears ([FigureViewer]): the props kept in the library, each worn where the figure
## asked (Wear), its picture and 3D view as on the props shelf. What a figure wears is a prop like any other, so the shelf is the
## library's own, with nothing taken out of it for clothes.

## Where it is worn, as the figure's slots say it ([constant FigureWear.SLOTS]: "Head", "Left: foot").
var place := ""
var _worn: Callable              # (name: String) -> String: "" done, else why not


## The library's props, one picked worn at [param where] (its words) by [param worn].
func _init(where: String, worn: Callable) -> void:
	place = where
	_worn = worn


func title() -> String:
	return "Wear: %s" % place.to_lower() if not place.is_empty() else "Wear"


func offers() -> Array:
	var out: Array = []
	for o: Variant in super():
		if String((o as Dictionary).get("shelf", "")) == "kept":
			var m := (o as Dictionary).duplicate()
			m["verbs"] = []
			out.append(m)
	return out


func adds() -> Dictionary:
	return {"label": "Wear", "verb": "Wear", "tip": "Wear it: %s." % place.to_lower()}


func add(key: String) -> String:
	if not key.begins_with("kept:"):
		return "nothing here is called that"
	return String(_worn.call(key.substr(5)))
