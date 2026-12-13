extends FormatPart

## What a note sets of a watchmaker's bench (tests/fixtures/layouts/watch_bench.json): a test's part of rows alone.

const FIELDS := {
	"seed": {"label": "Seed", "type": "seed", "default": 0, "note": true},
	"things": {"label": "Played by", "type": "map", "of": {"type": "map"}, "default": {}, "note": true},
	"brass": {"label": "The clocks", "type": "map", "default": {}, "note": true},
}
