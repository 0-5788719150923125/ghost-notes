extends "res://tests/unit_ok_case.gd"

## upright_cards_unit - where folded cards may stand ([UprightCards]), on two rows unlike each other: a pop-up book's page, and a
## greeting card's inside - narrow, tall cards let right up to its edge, a fold of 45 degrees, one place of its own.
##
## Held: a card stands as tall as it asks where there is room, and no taller than keeps every foot on the leaves, back of the
## front and, shut, inside them; a row with more room stands the same card taller; one sized by hand is held by its feet alone
## (control: the same card not sized by hand stands lower); cards made smaller together keep their sizes to each other (control:
## each alone does not), one asking none taking no part; unplaced cards take the row's places, else stand back to front, each
## smaller than the one behind it.

const CARD := {"reach": 0.5, "back": -0.3, "front": 0.3, "shut": [0.5, 0.3], "fold": 45.0,
	"places": [[{"z": 0.0, "height": 0.2, "panel": 0.3}]]}


func _init() -> void:
	var page := UprightCards.new({"front": 0.16})
	var card := UprightCards.new(CARD)
	_ok(is_equal_approx(page.stood(page.one.merged({"z": -0.2, "height": 0.2}), 1.0).height, 0.2),
		"a card with room does not stand as tall as it asks")
	for on: UprightCards in [page, card]:
		for folds: Variant in [[0.5], [0.25, 0.75], [0.2, 0.4, 0.6, 0.8]]:
			for z: Variant in [-0.2, 0.0, 0.1]:
				var got := on.stood({"folds": folds, "turns": [-30.0, 30.0, -30.0, 30.0, -30.0], "z": z, "height": 9.0}, 1.4)
				var k := cos(deg_to_rad(on.fold))
				var s := sin(deg_to_rad(on.fold))
				for f in got.feet:
					if absf(f.x) > on.reach + 1e-4 or f.y < on.back - 1e-4 or f.y > on.front + 1e-4 \
							or absf(f.x) + got.height * k > on.shut.x + 1e-4 or f.y + got.height * s > on.shut.y + 1e-4:
						_ok(false, "a card asked too tall stands past its leaves: %s at %s of %.3f" % [folds, f, got.height])
	var v := page.one.merged({"z": 0.0, "height": 9.0})
	_ok(page.stood(v, 1.0).height > card.stood(v, 1.0).height * 1.2, "a row with more room does not stand a card taller")
	var by_hand := v.merged({"hand": {"size": 3.0}})
	_ok(UprightCards.sized_by_hand(by_hand) and not UprightCards.sized_by_hand(v.merged({"hand": {"x": 0.1}}))
		and page.stood(by_hand, 0.5).height > page.stood(v, 0.5).height * 1.1,
		"one sized by hand is not held by its feet alone, or the control stands as tall")
	var cards := [page.one.merged({"z": -0.2}), page.one.merged({"z": -0.2}), page.one.merged({"z": 0.0})]
	var asks := PackedFloat32Array([0.6, 0.6, -1.0])
	var aspects := PackedFloat32Array([0.4, 3.2, 1.0])
	var h := page.together(cards, asks, aspects)
	_ok(is_equal_approx(h[0], h[1]) and h[0] < 0.6 and h[2] < 0.0, "cards made smaller together do not keep their sizes: %s" % h)
	_ok(page.stood(cards[0].merged({"height": 0.6}), 0.4).height > page.stood(cards[1].merged({"height": 0.6}), 3.2).height
		+ 0.05,
		"control: alone, the two are as tall as each other, so the check holds nothing")
	_ok(is_equal_approx(float(card.place(0, 1, 1.0)["height"]), 0.2) and float(card.place(0, 1, 6.0)["height"]) < 0.11,
		"a card nobody placed does not take the row's place, a wide one lower on it")
	var last := {"z": -9.0, "height": 9.0}
	for i in 5:
		var at := card.place(i, 5, 1.0)
		_ok(float(at["z"]) > float(last["z"]) and float(at["height"]) < float(last["height"]), "five do not stand back to front")
		last = at
	quit(0 if _fails == 0 else 1)
