extends RefCounted
class_name PageHands

## PageHands - the hands a page is written in, all OFL, bundled under fonts/hands/ (licenses beside them); one is chosen per
## session. [HandLayout] sets a chapter in one, [Handwriting] traces it, and the Director and the Format card check a name
## against them. Its own script, so what checks a hand's name compiles this alone, never the layout engine.

## Each hand by name: `regular` its font, `bold` a file or empty to thicken the regular one, and `size` the body size that
## fills a rule in that hand (sized for a phone). Keep each under Rule / 0.95 (48) or a line of body text takes two rules.
const ROWS := {
	"caveat": {"regular": "res://fonts/hands/Caveat-Variable.ttf", "bold": "", "size": 48},
	"kalam": {"regular": "res://fonts/hands/Kalam-Regular.ttf",
		"bold": "res://fonts/hands/Kalam-Bold.ttf", "size": 36},
	"patrick": {"regular": "res://fonts/hands/PatrickHand-Regular.ttf", "bold": "", "size": 40},
}
