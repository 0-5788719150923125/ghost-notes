extends RefCounted
class_name SongParts

## SongParts - what a composed Sound is made of, as rows (next/music.md): its parts ([constant PARTS]: a
## drum kit, a bass, keys, a pad, a guitar, a lead, bells, a voice), the patterns each can play ([constant PATTERNS]),
## the progressions its harmony walks ([constant PROGRESSIONS]) and the kinds of section a song has
## ([constant SECTIONS]: who plays in each). The composer ([Composer]) reads them; the Sound card offers them.
##
## A drum pattern is a bar of sixteenths a hit (`X` accented, `x` played, `o` soft, `.` rest). A pattern of any part
## named `reference` takes the part from the song a Sound imported ([member Composer] reads the reference).
##
## A PITCHED PATTERN IS LANES ([class Lane], played by [method Composer._lanes]), each over its part's `lane` (what every lane
## of the part is unless it says otherwise):
##   `on`      the rhythm: a bar's sixteenths (`x` a hit, `?` a hit by the lane's `chance`, `.` none), `start` (the section's
##             first step), `change` (a beat a chord begins on), a list of those together, `spread` (the even spread the
##             part or the pattern draws once a song: `spread` {hits: [one drawn], turn: the most it is turned}), or `kick`
##             (where the kick hits; `else` the bar where a section has none)
##   `pitch`   one rule a hit, in turn: semitones over the chord's root (a list of them struck together), `third` (the
##             chord's third), {tone: k, near: semitones} (the chord's tone k nearest there over the root), `approach` (the
##             next beat's root from a half step above or below, drawn), or {is, or, chance} (`or` now and then: a chance,
##             or `lift`, the part's drawn once a song); a lane of `voices` picks tones of the chord voiced (an index past
##             them an octave up), every tone where it names none
##   `root`    where the chord's root is played nearest, over the part's lowest note
##   `voices`  the chord voiced in that many tones: `led` moving as little as it can from the part's last voicing, inside
##             its register narrowed by `lo` and `hi`; else laid up from the root raised by `lo`, up to the register's top
##             and `hi`; `strum` beats between its tones
##   `len`     beats (one a hit, in turn), `chord` (to the chord's end, `within` the section or the bar) or `next` (to the
##             lane's next hit), less `less`, never under `least`
##   `vel`     one a hit, in turn; `vary` added at most, drawn a note; `energy` the share of it the section's energy scales
##   `count`   `chord`: a hit's turn counted from where its chord began, not the section
## A section with under half the energy plays the pattern's `quiet` pattern (else its part's). A pattern that needs more than
## lanes names its `play` ([constant PLAYS]), and may write over that play's settings on its own row.
##
## THE BEAT LEADS: a pattern, an instrument ([Instruments]) and a progression name the `styles` they belong to, and a
## roll favors the rows that share one with the drums' pattern - so a song drawn hangs together, and pinning the beat
## steers the rest. A drum pattern also names its `tempo` range (what a roll draws the tempo in), its feel (`swing`,
## where the song's eighths fall, or `straight`; `swing16`, its own sixteenths' lilt), how hard its kick pumps the pad
## and bass (`duck`), whether its hats roll (`rolls`) and whether it plays its steps alone, no fill, crash, ghost note
## or roll (`plain`). A pattern that is `snappy` plays its instrument with a quick attack and release. A progression
## names the `modes` it is written for (none: any), a `quality` every chord takes, `sevenths`, and `bars` a chord where
## its rhythm is fixed.

## A SONG HAS UP TO VOICES_MOST VOICES, each a part of its own (`vocal`, `vocal_2`...: [method voice_keys]): each sings
## the song's one tune or a harmony to it ([constant SINGS]) in the sections of the words it is given - [method
## Composer._voices]. The first voice's pattern is how the tune is made.
##
## The parts: the instrument and pattern each starts with, its register (MIDI, low to high), its level (dB) and pan,
## its effects (the music host's: hosts/music/render.py), and what its patterns' lanes share: their `lane`, what it draws
## once a song (`lift`, how often its lanes' `lift` comes up; `spread`) and its `quiet` pattern.
const PARTS := {
	"drums": {"label": "Drums", "blurb": "A drum kit: kick, snare, hats, toms and cymbals.", "instrument": "kit_band",
		"pattern": "backbeat", "register": [0, 0], "level": -2.0, "pan": 0.0, "fx": {"reverb": 0.08}},
	"bass": {"label": "Bass", "blurb": "The low line under the chords: their roots, and the notes between.",
		"instrument": "synth_bass",
		"pattern": "root_eighths", "register": [28, 52], "level": -4.0, "pan": 0.0, "fx": {},
		"lane": {"root": 8}, "lift": [0.2, 0.9], "quiet": "drone"},
	"keys": {"label": "Keys", "blurb": "The chords played in a rhythm: a piano, an organ, a synth, a bell.",
		"instrument": "epiano",
		"pattern": "offbeat_stabs", "register": [55, 79], "level": -9.0, "pan": -0.25, "fx": {"reverb": 0.25},
		"lane": {"voices": 3, "led": true, "lo": 3, "hi": -3, "vel": 0.7, "energy": 0.3},
		"spread": {"hits": [3, 5, 5, 7], "turn": 3}, "quiet": "block"},
	"pad": {"label": "Pad", "blurb": "The chords held long and soft under everything, gliding from one to the next.",
		"instrument": "warm_pad", "pattern": "held", "register": [52, 76], "level": -13.0, "pan": 0.0,
		"fx": {"reverb": 0.4, "chorus": 0.4}, "lane": {"voices": 4, "led": true, "lo": 3, "hi": -3}},
	"guitar": {"label": "Guitar", "blurb": "A guitar: power chords driven through an amp, a clean strum, a riff.",
		"instrument": "drive_guitar", "pattern": "power_eighths", "register": [40, 64], "level": -11.0, "pan": 0.3,
		"fx": {"reverb": 0.12}, "lane": {"root": 6}},
	"lead": {"label": "Lead", "blurb": "A melody of its own where nobody sings: a motif, a riff, an arpeggio.",
		"instrument": "saw_lead",
		"pattern": "motif", "register": [64, 88], "level": -10.0, "pan": 0.1,
		"fx": {"reverb": 0.3, "delay": {"beats": 0.75, "feedback": 0.3, "mix": 0.2}}},
	"bells": {"label": "Bells", "blurb": "A few struck notes with long tails, here and there.", "instrument": "bell",
		"pattern": "sparse", "register": [72, 96], "level": -18.0, "pan": -0.4, "fx": {"reverb": 0.5}},
	"vocal": {"label": "Voice", "blurb": "The note's words sung, by one voice: the tune, or a harmony to it, in the sections it is given. A song may have four.",
		"instrument": "", "pattern": "reference", "register": [48, 76], "level": 0.0, "pan": 0.0,
		"fx": {"reverb": 0.18, "delay": {"beats": 0.5, "feedback": 0.2, "mix": 0.08}}},
}

## How many voices a song may have.
const VOICES_MOST := 4
## The most parts of one instrument a song may have ([method keys_of]): the first and its copies.
const COPIES_MOST := 4

## What a voice sings: the song's tune, in the octave nearest where its singer sits (two voices on the tune are a
## unison, or a gang an octave apart), or a harmony to it. `styles` steer a roll between them, as a pattern's do.
const SINGS := {
	"tune": {"label": "The tune", "blurb": "The song's melody, in the octave nearest where this singer sits: the lead, a duet's other half, or a gang singing it together.",
		"styles": ["rock", "hiphop", "edm"]},
	"harmony": {"label": "A harmony", "blurb": "A tone of each chord the tune and the other harmonies leave free, moving as little as it can, held through a note the tune passes on; a voice sitting low sings each chord's root.",
		"styles": ["pop", "ballad", "folk", "blues", "funk", "latin"]},
}

const PATTERNS := {
	# drums
	"backbeat": {"label": "Backbeat", "part": "drums",
		"blurb": "Rock and pop's beat: the kick on one and three, the snare on two and four.",
		"steps": {"kick": "X.......x.x.....", "snare": "....X.......X...", "hat": "x.x.x.x.x.x.x.x."},
		"styles": ["rock", "pop"], "tempo": [86, 132]},
	"four_floor": {"label": "Four on the floor", "part": "drums",
		"blurb": "House and disco: a kick every beat, the clap on two and four, open hats between.",
		"steps": {"kick": "X...X...X...X...", "clap": "....X.......X...", "open_hat": "..x...x...x...x.",
			"hat": "o.o.o.o.o.o.o.o."},
		"styles": ["edm", "funk", "pop"], "tempo": [118, 130], "straight": true, "duck": 0.55},
	"half_time": {"label": "Half time", "part": "drums",
		"blurb": "The snare on three alone: everything feels twice as slow and heavy.",
		"steps": {"kick": "X.........x.....", "snare": "........X.......", "hat": "x.x.x.x.x.x.x.x."},
		"styles": ["ballad", "hiphop", "rock"], "tempo": [64, 88]},
	"motorik": {"label": "Motorik", "part": "drums",
		"blurb": "Krautrock's endless road: a steady kick, a snare on the backbeat, a hat every sixteenth.",
		"steps": {"kick": "X...x...X...x...", "snare": "....X.......X...", "hat": "xoxoxoxoxoxoxoxo"},
		"styles": ["rock", "edm"], "tempo": [112, 140], "straight": true},
	"boom_bap": {"label": "Boom bap", "part": "drums",
		"blurb": "Hip hop's swung beat: the kick skipping, the snare hard on two and four.",
		"steps": {"kick": "X......x..x.....", "snare": "....X.......X...", "hat": "x.x.x.x.x.x.x.x."}, "swing16": 0.58,
		"styles": ["hiphop"], "tempo": [84, 98]},
	"pop_sixteenths": {"label": "Pop sixteenths", "part": "drums",
		"blurb": "Pop's busy beat: the kick on one, the and of two and three, the snare on two and four, a hat every sixteenth.",
		"steps": {"kick": "X.....x.X.......", "snare": "....X.......X...", "hat": "xoxoxoxoxoxoxoxo"},
		"styles": ["pop", "funk"], "tempo": [96, 124], "straight": true},
	"rock_drive": {"label": "Driving rock", "part": "drums",
		"blurb": "The kick pushing on the eighths, the snare hard on two and four, the hats accented on the beat: arena rock.",
		"steps": {"kick": "X.x...x.X.x...x.", "snare": "....X.......X...", "hat": "X.x.X.x.X.x.X.x."},
		"styles": ["rock"], "tempo": [118, 152], "straight": true},
	"punk": {"label": "Punk", "part": "drums",
		"blurb": "The kick on every beat, the snare on every offbeat, flat out: punk's two-beat.",
		"steps": {"kick": "X...X...X...X...", "snare": "..X...X...X...X.", "hat": "x.x.x.x.x.x.x.x."},
		"styles": ["rock"], "tempo": [160, 196], "straight": true},
	"shuffle": {"label": "Shuffle", "part": "drums",
		"blurb": "Blues and boogie's lilt: the ride long-short in triplets, the snare on two and four, the hat's foot with it.",
		"steps": {"kick": "X.....x.X.....x.", "snare": "....X.......X...", "ride": "x.x.x.x.x.x.x.x.", "hat": "....o.......o..."},
		"swing": 0.67, "styles": ["blues", "rock"], "tempo": [84, 128]},
	"trap": {"label": "Trap", "part": "drums",
		"blurb": "The clap on three, the kick skipping like an 808, the hats in sixteenths breaking into rolls.",
		"steps": {"kick": "X......X..X.....", "clap": "........X.......", "hat": "x.x.x.x.xxx.x.xx"},
		"styles": ["hiphop"], "tempo": [130, 150], "straight": true, "rolls": true, "duck": 0.35},
	"two_step": {"label": "Two-step", "part": "drums",
		"blurb": "Drum and bass's break: the kick on one and the and of three, the snare on two and four, fast.",
		"steps": {"kick": "X.........X.....", "snare": "....X.......X...", "hat": "x.x.x.x.x.x.x.x."},
		"styles": ["edm"], "tempo": [164, 178], "straight": true},
	"dembow": {"label": "Dembow", "part": "drums",
		"blurb": "Reggaeton's beat: the kick on every beat, the snare tumbling three, three and two against it.",
		"steps": {"kick": "X...X...X...X...", "snare": "...X..X....X..X.", "hat": "x.x.x.x.x.x.x.x."},
		"styles": ["latin", "pop"], "tempo": [88, 102], "straight": true},
	"funk": {"label": "Funk", "part": "drums",
		"blurb": "The one hit hard, the kick syncopated, ghost notes on the snare between the backbeats, hats in sixteenths.",
		"steps": {"kick": "X.....X...X.x...", "snare": "....X..o.o..X..o", "hat": "xoxoxoxoxoxoxoxo"},
		"styles": ["funk"], "tempo": [92, 116]},
	"disco": {"label": "Disco", "part": "drums",
		"blurb": "The kick on every beat, the snare on two and four, the hat opening on every offbeat: the seventies' floor.",
		"steps": {"kick": "X...X...X...X...", "snare": "....X.......X...", "open_hat": "..x...x...x...x.",
			"hat": "xoxoxoxoxoxoxoxo"},
		"styles": ["funk", "edm", "pop"], "tempo": [112, 126], "straight": true, "duck": 0.45},
	"breakbeat": {"label": "Breakbeat", "part": "drums",
		"blurb": "A broken beat: the kick off the grid, the snare on two and four with a skip between: big beat, breaks.",
		"steps": {"kick": "X.........X.X...", "snare": "....X..x.x..X...", "hat": "x.x.x.x.x.x.x.x."},
		"styles": ["edm", "hiphop"], "tempo": [124, 140]},
	"ballad": {"label": "Ballad", "part": "drums",
		"blurb": "Sparse and soft: the kick on one and three, a rim click on two and four, the hats on the beat.",
		"steps": {"kick": "X.......X.......", "rim": "....x.......x...", "hat": "o...o...o...o..."},
		"styles": ["ballad", "pop", "folk"], "tempo": [62, 84]},
	"train": {"label": "Train beat", "part": "drums",
		"blurb": "Country's train: the snare in sixteenths, accented on two and four, the kick on one and three.",
		"steps": {"kick": "X.......X.......", "snare": "ooxoXoxoooxoXoxo", "hat": "....x.......x..."},
		"styles": ["folk"], "tempo": [104, 144], "straight": true},
	"heartbeat": {"label": "Heartbeat", "part": "drums",
		"blurb": "A hand drum's heartbeat: a strong stroke and a soft one close behind it, twice a bar, and nothing else.",
		"steps": {"frame": "Xo......Xo......"}, "styles": ["ambient", "folk"], "tempo": [56, 72], "straight": true,
		"plain": true},
	"washboard_shuffle": {"label": "Washboard shuffle", "part": "drums",
		"blurb": "Jug band's lilt on a washboard: a scrape down on every beat, harder on two and four, and back up on each swung offbeat.",
		"steps": {"scrape": "x...X...x...X...", "scrape_up": "..o...o...o...o."}, "swing": 0.64, "styles": ["folk", "blues"],
		"tempo": [92, 150], "plain": true},
	"rubboard": {"label": "Rubboard", "part": "drums",
		"blurb": "Zydeco's rub: thimbles down and up the board on every sixteenth, leaning on two and four, a tap to close the bar.",
		"steps": {"scrape": "x.x.X.x.x.x.X...", "scrape_up": ".o.o.o.o.o.o.o.o", "tap": "..............x."},
		"styles": ["folk", "blues"], "tempo": [108, 144], "straight": true, "plain": true},
	"skiffle": {"label": "Skiffle", "part": "drums",
		"blurb": "Skiffle's rush on a washboard: a scrape every eighth, a thimble tap cracking on two and four, a knock on the frame into the next bar.",
		"steps": {"scrape": "x.x.x.x.x.x.x...", "tap": "....X.......X...", "knock": "..............x."},
		"styles": ["folk", "blues"], "tempo": [128, 176], "straight": true, "plain": true},
	"reference": {"label": "From the reference", "part": "",
		"blurb": "Taken from the song imported: its drum pattern, its bass, its melody."},
	# bass
	"root_eighths": {"label": "Root eighths", "part": "bass",
		"blurb": "The chord's root on every eighth note, jumping an octave now and then: driving.",
		"styles": ["rock", "pop", "edm"], "lanes": [{"on": "x.x.x.x.x.x.x.x.", "len": 0.42, "vel": [0.9, 0.75],
			"pitch": [0, 0, 0, 0, 0, 0, 0, {"is": 0, "or": 12, "chance": "lift"}]}]},
	"root_fifth": {"label": "Root and fifth", "part": "bass",
		"blurb": "The root on one, the fifth on three: country, folk, a march.",
		"styles": ["folk", "latin", "pop"], "lanes": [{"on": "x.......x.......", "pitch": [0, 7], "len": 1.7, "vel": 0.85}]},
	"follow_kick": {"label": "With the kick", "part": "bass", "blurb": "A note wherever the kick drum hits: locked to the beat.",
		"styles": ["pop", "hiphop", "funk", "rock"], "lanes": [{"on": "kick", "len": 0.45, "vel": 0.9}]},
	"walking": {"label": "Walking", "part": "bass",
		"blurb": "A note every beat, chord tones and the step leading to the next chord: jazz.",
		"styles": ["jazz", "blues"], "lanes": [{"on": "x...x...x...x...", "len": 0.9, "vel": 0.8,
			"pitch": [0, {"tone": 1, "near": 3}, {"tone": 2, "near": 7}, "approach"]}]},
	"drone": {"label": "Drone", "part": "bass", "blurb": "Each chord's root held as long as it lasts.",
		"styles": ["ballad", "edm"], "lanes": [{"on": ["start", "change"], "len": "chord", "within": "section",
			"less": 0.1, "least": 0.5, "vel": 0.75}]},
	"octaves": {"label": "Octaves", "part": "bass",
		"blurb": "The root and its octave in turn on the eighths: disco's and house's bounce.",
		"styles": ["funk", "edm", "pop"],
		"lanes": [{"on": "x.x.x.x.x.x.x.x.", "root": 5, "pitch": [0, 12], "len": 0.4, "vel": [0.9, 0.8]}]},
	"offbeat": {"label": "Offbeat", "part": "bass",
		"blurb": "A note on every offbeat, between the kicks: house and trance's pump.",
		"styles": ["edm"], "lanes": [{"on": "..x...x...x...x.", "len": 0.4, "vel": 0.9}]},
	"boogie": {"label": "Boogie", "part": "bass", "blurb": "Up the chord and back on the eighths - root, third, fifth, sixth, flat seventh: boogie-woogie, blues, rock and roll.",
		"styles": ["blues", "rock"], "lanes": [{"on": "x.x.x.x.x.x.x.x.", "root": 5, "count": "chord",
			"pitch": [0, "third", 7, 9, 10, 9, 7, "third"], "len": 0.42, "vel": [0.9, 0.75]}]},
	"gallop": {"label": "Gallop", "part": "bass",
		"blurb": "An eighth and two sixteenths on every beat, on the root: a charge, metal's gallop.",
		"styles": ["rock"], "lanes": [{"on": "x.xxx.xxx.xxx.xx", "root": 5, "len": [0.45, 0.2, 0.2],
			"vel": [0.95, 0.75, 0.75]}]},
	"slap": {"label": "Slap", "part": "bass",
		"blurb": "Funk's line: the root on the one, octaves popped on the sixteenths between, the fifth now and then.",
		"styles": ["funk"], "lanes": [{"on": "x..xx..x..xx..x.", "root": 5, "pitch": [0, 0, 12, 0, 12, 7, 0], "len": 0.2,
			"vel": [0.95, 0.7, 0.85, 0.75, 0.85, 0.7, 0.8]}]},
	"glide": {"label": "808 glide", "part": "bass", "blurb": "Long notes on the kick, sliding into each other: trap's 808.",
		"styles": ["hiphop"], "lanes": [{"on": "kick", "else": "x.......x.......", "root": 3,
			"pitch": [0, 0, 0, {"is": 0, "or": 12, "chance": 0.35}], "len": "next", "less": 0.05, "least": 0.3, "vel": 0.95}]},
	"rolling": {"label": "Rolling", "part": "bass",
		"blurb": "The root on every sixteenth, the beats accented: drum and bass, trance.",
		"styles": ["edm"], "lanes": [{"on": "xxxxxxxxxxxxxxxx", "root": 5, "len": 0.2,
			"vel": [0.95, 0.65, 0.65, 0.65]}]},
	# keys
	"offbeat_stabs": {"label": "Offbeat stabs", "part": "keys", "blurb": "Short chords on the offbeats: ska, reggae, funk.",
		"styles": ["reggae", "funk", "edm"], "lanes": [{"on": "..x...x...x...x.", "len": 0.3}]},
	"block": {"label": "Block chords", "part": "keys", "blurb": "Each chord struck once and held: hymns, ballads.",
		"styles": ["ballad", "pop", "rock"],
		"lanes": [{"on": ["start", "change"], "len": "chord", "less": 0.1, "least": 0.5}]},
	"syncopated": {"label": "Syncopated", "part": "keys",
		"blurb": "Chords on an even spread of the bar's sixteenths (a Euclidean rhythm): tresillo, cinquillo.",
		"styles": ["latin", "funk"], "lanes": [{"on": "spread", "len": 0.4}]},
	"arpeggio": {"label": "Arpeggio", "part": "keys", "blurb": "The chord's notes one at a time, up and down, on the sixteenths.",
		"styles": ["edm", "ballad"], "lanes": [{"on": "xxxxxxxxxxxxxxxx", "pitch": [0, 1, 2, 1, 3, 4, 5, 4], "len": 0.3,
			"vel": 0.65, "energy": 0.0}]},
	"pounding": {"label": "Quarter chords", "part": "keys",
		"blurb": "A chord on every beat, struck hard: pop piano, a rock song's drive.",
		"styles": ["pop", "rock"], "lanes": [{"on": "x...x...x...x...", "len": 0.8}]},
	"anthem": {"label": "Anthem", "part": "keys",
		"blurb": "Chords in three, three and two across each half bar: a dance anthem's stabs.",
		"styles": ["edm", "pop"], "snappy": true, "lanes": [{"on": "x..x..x.x..x..x.", "len": 0.35}]},
	"broken": {"label": "Broken chords", "part": "keys",
		"blurb": "The root low, then the chord's notes rising and falling in eighths: a ballad's piano.",
		"styles": ["ballad", "pop", "folk"],
		"lanes": [{"on": "change", "voices": 0, "root": -6, "len": "chord", "less": 0.1, "least": 0.5,
			"energy": 0.0}, {"on": "x.x.x.x.x.x.x.x.", "pitch": [0, 1, 2, 1], "len": 0.9, "vel": 0.6, "energy": 0.0}]},
	"comp": {"label": "Shuffle comp", "part": "keys",
		"blurb": "Short chords on the and of two and four, swung: blues and jazz comping.",
		"styles": ["blues", "jazz"], "lanes": [{"on": "?.....x.......x.", "chance": 0.3, "len": 0.3}]},
	# pad
	"held": {"label": "Held chords", "part": "pad",
		"blurb": "Each chord held for as long as it lasts, its voices moving as little as they can.",
		"styles": ["ballad", "pop", "rock", "folk", "blues", "jazz"],
		"lanes": [{"on": ["start", "change"], "len": "chord", "within": "section", "less": 0.05, "least": 0.5, "vel": 0.55,
			"vary": 0.1}]},
	"open_drone": {"label": "Drone", "part": "pad",
		"blurb": "The key's root and the fifth above it, each held a breath long and breathed again, never both at once.",
		"styles": ["ambient", "folk"], "play": "drone"},
	"gated": {"label": "Gated", "part": "pad", "blurb": "The chord chopped into sixteenths in a pattern: trance's gate.",
		"styles": ["edm"], "snappy": true, "spread": {"hits": [5, 7, 9, 11], "turn": 3}, "quiet": "held",
		"lanes": [{"on": "spread", "len": 0.2, "vel": 0.6}]},
	# guitar
	"power_eighths": {"label": "Power eighths", "part": "guitar",
		"blurb": "A root, fifth and octave on every eighth note, damped short: rock's engine.",
		"styles": ["rock", "pop"], "lanes": [{"on": "x.x.x.x.x.x.x.x.", "pitch": [[0, 7, 12]], "len": 0.38,
			"vel": [0.85, 0.7, 0.7, 0.7]}]},
	"strum": {"label": "Strum", "part": "guitar", "blurb": "Chords strummed down and up in a folk pattern.",
		"styles": ["folk", "pop", "latin"], "lanes": [{"on": "x.x..x.xx.x..x.x", "voices": 5, "strum": 0.02, "len": 0.45,
			"vel": 0.6, "vary": 0.2}]},
	"palm_mute": {"label": "Palm-muted", "part": "guitar",
		"blurb": "Power chords chugged in sixteenths, the palm on the strings, the beats accented: punk and metal.",
		"styles": ["rock"], "lanes": [{"on": "xxxxxxxxxxxxxxxx", "pitch": [[0, 7]], "len": [0.2, 0.12, 0.12, 0.12],
			"vel": [0.85, 0.6, 0.6, 0.6]}]},
	"power_held": {"label": "Held power chords", "part": "guitar",
		"blurb": "Each chord's power chord struck and left ringing: a big chorus.",
		"styles": ["rock", "pop"], "lanes": [{"on": ["x...............", "change"], "pitch": [[0, 7, 12]], "len": "chord",
			"within": "bar", "less": 0.05, "least": 0.4, "vel": 0.9}]},
	"shuffle_riff": {"label": "Shuffle riff", "part": "guitar",
		"blurb": "The root and fifth, then the root and sixth, rocking on the eighths: the blues' and rock and roll's riff.",
		"styles": ["blues", "rock"], "lanes": [{"on": "x.x.x.x.x.x.x.x.", "len": 0.4, "vel": [0.85, 0.7],
			"pitch": [[0, 7], [0, 7], [0, 9], [0, 9], [0, 7], [0, 7], [0, 9], {"is": [0, 9], "or": [0, 10], "chance": 0.4}]}]},
	"scratch": {"label": "Funk scratch", "part": "guitar",
		"blurb": "Muted strings scratched in sixteenths, the chord struck on the offbeats between: funk's rhythm guitar.",
		"styles": ["funk"], "lanes": [{"on": "...x..x....x..x.", "voices": 3, "lo": 12, "hi": 6, "len": 0.14, "vel": 0.8},
			{"on": "???.??.????.??.?", "chance": 0.7, "pitch": [12], "len": 0.04, "vel": 0.3}]},
	"picked": {"label": "Picked", "part": "guitar",
		"blurb": "The chord's notes picked one at a time on the eighths, left ringing: a ballad's guitar.",
		"styles": ["ballad", "folk", "pop"], "lanes": [{"on": "x.x.x.x.x.x.x.x.", "voices": 4, "hi": 5,
			"pitch": [0, 2, 1, 3, 2, 1, 3, 2], "len": 1.2, "vel": 0.65, "vary": 0.1}]},
	"skank": {"label": "Skank", "part": "guitar", "blurb": "Short chords on every offbeat, the upstroke: reggae and ska.",
		"styles": ["reggae"], "lanes": [{"on": "..x...x...x...x.", "voices": 3, "lo": 12, "hi": 6, "strum": 0.008, "len": 0.15,
			"vel": 0.75}]},
	# lead
	"motif": {"label": "Motif", "part": "lead",
		"blurb": "A short tune of its own, repeated and varied: moved up, turned over, answered.", "play": "motif"},
	"riff": {"label": "Riff", "part": "lead",
		"blurb": "A one-bar riff on the pentatonic, moved with the chords and repeated: rock, blues, funk.",
		"styles": ["rock", "blues", "funk"], "play": "riff"},
	"arp_lead": {"label": "Arpeggiator", "part": "lead",
		"blurb": "The chord's notes in sixteenths, up two octaves and over: trance and synth-pop.",
		"styles": ["edm", "pop"], "snappy": true, "lanes": [{"on": "xxxxxxxxxxxxxxxx", "voices": 3, "led": true, "hi": -12,
			"pitch": [0, 1, 2, 3, 4, 5, 4, 3], "len": 0.2, "vel": [0.8, 0.6, 0.6, 0.6]}]},
	"flute_song": {"label": "Flute song", "part": "lead",
		"blurb": "Breath-long phrases out of time: a long note swelling into vibrato, grace notes flicked, cascaded and trilled around it, a fall where the breath ends, a rest between; each phrase lower than the last, home at the end.",
		"styles": ["ambient", "folk"], "play": "flute"},
	"flute_echo": {"label": "Echo song", "part": "lead",
		"blurb": "The flute song with each phrase answered by its own echo, softer and as often as not a step lower, as if from across a canyon.",
		"styles": ["ambient", "folk"], "play": "flute", "echo": true, "hold": 0.8},
	"flute_lament": {"label": "Lament", "part": "lead",
		"blurb": "The flute song kept low, under the octave: longer notes, slides between them where the others flick, few grace notes.",
		"styles": ["ambient", "folk"], "play": "flute", "top": 3, "hold": 1.4, "flicks": 0.3},
	# bells
	"sparse": {"label": "Sparse", "part": "bells", "blurb": "A chord tone now and then, left to ring.", "play": "sparse"},
	# vocal
	"composed": {"label": "Composed", "part": "vocal", "blurb": "A melody made for the words: stressed syllables on strong beats, chord tones there, a contour each line, answering lines."},
	"recite": {"label": "Recited", "part": "vocal",
		"blurb": "A psalm tone: the words recited on one note, turning at the end of each line."},
}

## What a pattern plays that lanes cannot say, each a method of the composer's, and its settings (a pattern naming it
## may write over any on its own row, [method setting]). The flute's: where its root sits (MIDI, F#4: a mid flute), the
## highest step of the five a phrase dwells on (`top`: the octave; a grace note goes one above), how long its long notes
## are (`hold`) and how often it ornaments (`flicks`) against its own, whether each phrase has its echo (`echo`), a grace
## note's and a trill's note (seconds), the chance a long note has a finger lifted once (`mordent`), how long a slide
## takes, the rest between phrases (seconds) and how many times longer it is after a phrase that comes home
## (`home_rest`), the time a walk home is left where the flute stops (`home`), how loud an echo is against its phrase
## (`softer`) and the least time a phrase is begun in (`least`). The drone's: where its root sits (MIDI), how many bars a
## breath holds and the breath between (seconds).
const PLAYS := {
	"motif": {"label": "Motif",
		"blurb": "Two bars of rhythm and contour drawn once, on each chord's tones, repeated and varied."},
	"riff": {"label": "Riff", "blurb": "A bar on the key's five notes drawn once, moved with each bar's chord and repeated."},
	"flute": {"label": "Flute song", "blurb": "Breath-long phrases out of time on the key's five notes, ornamented.",
		"root": 66, "top": 5, "hold": 1.0, "flicks": 1.0, "echo": false, "grace": 0.055, "trill": 0.07, "mordent": 0.35,
		"slide": 0.18, "rest": [1.4, 3.2], "home_rest": 1.8, "home": 10.0, "softer": 0.62, "least": 5.0},
	"drone": {"label": "Drone", "blurb": "The key's root and its fifth, each held a breath long and breathed again.",
		"root": 54, "breath": 2, "gap": 0.4},
	"sparse": {"label": "Sparse", "blurb": "Now and then a bar's chord tone struck somewhere in it, left to ring."},
}

## Progressions as scale degrees (0 the tonic), a chord a bar.
const PROGRESSIONS := {
	"pop": {"label": "I-V-vi-IV", "degrees": [0, 4, 5, 3], "blurb": "The four chords of a thousand pop songs.",
		"modes": ["major", "mixolydian", "lydian"], "styles": ["pop", "edm", "rock", "ballad"]},
	"sensitive": {"label": "vi-IV-I-V", "degrees": [5, 3, 0, 4], "blurb": "The same four turned to start on the minor: wistful.",
		"modes": ["major"], "styles": ["pop", "edm", "ballad"]},
	"fifties": {"label": "I-vi-IV-V", "degrees": [0, 5, 3, 4], "blurb": "Doo-wop's turnaround.", "modes": ["major"],
		"styles": ["ballad", "pop"]},
	"plagal": {"label": "I-IV", "degrees": [0, 3], "blurb": "Two chords swaying: gospel, a hymn's amen.",
		"styles": ["folk", "rock", "ballad"]},
	"dorian_vamp": {"label": "i-IV", "degrees": [0, 3],
		"blurb": "A minor chord and the major chord a fourth up: funk and soul's vamp.",
		"modes": ["dorian"], "styles": ["funk", "latin"]},
	"andalusian": {"label": "i-VII-VI-V", "degrees": [0, 6, 5, 4], "blurb": "Flamenco's descent.", "modes": ["minor"],
		"styles": ["latin", "rock"]},
	"pedal": {"label": "One chord", "degrees": [0], "blurb": "The tonic alone: a drone, a vamp, a trance.",
		"styles": ["edm", "funk", "ambient"]},
	"rock": {"label": "I-IV-V-IV", "degrees": [0, 3, 4, 3], "blurb": "Three chords and the truth: rock and roll, country, punk.",
		"modes": ["major", "mixolydian"], "styles": ["rock", "folk", "blues"]},
	"mixolydian": {"label": "I-bVII-IV-I", "degrees": [0, 6, 3, 0],
		"blurb": "The flat seventh's chord on the way down: classic rock's swagger.",
		"modes": ["mixolydian"], "styles": ["rock"]},
	"epic": {"label": "i-VI-III-VII", "degrees": [0, 5, 2, 6], "blurb": "The minor loop of trance, film and stadium anthems.",
		"modes": ["minor"], "styles": ["edm", "pop", "rock"]},
	"minor_rise": {"label": "i-VI-VII", "degrees": [0, 5, 6, 6],
		"blurb": "Up from the minor in two steps, held on the last: rock's and dance music's climb.",
		"modes": ["minor"], "styles": ["rock", "edm", "pop"]},
	"descent": {"label": "i-VII-VI-VII", "degrees": [0, 6, 5, 6],
		"blurb": "A step down and back up, again and again: dark and driving.",
		"modes": ["minor"], "styles": ["edm", "rock"]},
	"minor_sway": {"label": "i-VI", "degrees": [0, 5],
		"blurb": "The minor and the chord a third below it, swaying: hip hop, a slow dance.",
		"modes": ["minor"], "styles": ["hiphop", "edm", "ballad"]},
	"twelve_bar": {"label": "Twelve-bar blues", "degrees": [0, 0, 0, 0, 3, 3, 0, 0, 4, 3, 0, 4], "quality": "7", "bars": 1,
		"blurb": "Four bars home, two away, two home, the turn and back: every chord a dominant seventh.",
		"modes": ["major", "mixolydian"], "styles": ["blues", "rock"]},
	"minor_blues": {"label": "Minor blues", "degrees": [0, 0, 0, 0, 3, 3, 0, 0, 4, 3, 0, 4], "quality": "m7", "bars": 1,
		"blurb": "The twelve bars in minor, every chord a minor seventh: slow and late.", "modes": ["minor"],
			"styles": ["blues", "jazz"]},
	"two_five": {"label": "ii-V-I", "degrees": [1, 4, 0, 0], "sevenths": true,
		"blurb": "Jazz's cadence, in sevenths: the step home.",
		"modes": ["major"], "styles": ["jazz", "funk"]},
	"royal": {"label": "IV-V-iii-vi", "degrees": [3, 4, 2, 5],
		"blurb": "The royal road: a climb that never lands, pop's and anime's lift.",
		"modes": ["major"], "styles": ["pop", "edm", "ballad"]},
	"circle": {"label": "vi-ii-V-I", "degrees": [5, 1, 4, 0], "sevenths": true,
		"blurb": "Round the circle of fifths to home: standards and soul.",
		"modes": ["major"], "styles": ["jazz", "pop", "ballad"]},
	"funk_vamp": {"label": "I7", "degrees": [0], "quality": "7", "blurb": "One dominant seventh, played forever: funk's vamp.",
		"modes": ["mixolydian"], "styles": ["funk"]},
}

## The kinds of section, and who plays in each (a part not listed rests there).
const SECTIONS := {
	"intro": {"label": "Intro", "blurb": "Before the voice: the place set.", "parts": ["pad", "keys", "bells", "drums"],
		"energy": 0.4},
	"verse": {"label": "Verse", "blurb": "The story told: the band settled under the voice.",
		"parts": ["drums", "bass", "keys", "pad", "vocal"], "energy": 0.6},
	"chorus": {"label": "Chorus", "blurb": "The refrain: everything in, the guitar too.",
		"parts": ["drums", "bass", "keys", "pad", "guitar", "vocal"], "energy": 1.0},
	"bridge": {"label": "Bridge", "blurb": "Somewhere else for a while.", "parts": ["bass", "pad", "keys", "vocal", "drums"],
		"energy": 0.7},
	"break": {"label": "Break", "blurb": "Between the voice's sections: the lead takes the melody.",
		"parts": ["drums", "bass", "keys", "pad", "guitar", "lead"], "energy": 0.8},
	"outro": {"label": "Outro", "blurb": "After the voice: the band thins away.", "parts": ["pad", "keys", "bass", "bells"],
		"energy": 0.4},
}


## The keys a song's voices take, in order: `vocal`, `vocal_2`... up to VOICES_MOST.
static func voice_keys() -> Array:
	var out: Array = ["vocal"]
	for i in range(2, VOICES_MOST + 1):
		out.append("vocal_%d" % i)
	return out


## Whether part key [param key] is a voice.
static func is_voice(key: String) -> bool:
	return voice_keys().has(key)


## The kind of part key [param key] is (a [constant PARTS] key): every voice's is `vocal`, a copy's its kind's (`guitar_2` is
## a guitar).
static func kind_of(key: String) -> String:
	if is_voice(key):
		return "vocal"
	var cut := key.rfind("_")
	if cut > 0 and key.substr(cut + 1).is_valid_int() and PARTS.has(key.substr(0, cut)):
		return key.substr(0, cut)
	return key


## Which of its kind part key [param key] is: 1 the first, 2 its first copy (`guitar_2`).
static func number_of(key: String) -> int:
	var cut := key.rfind("_")
	return int(key.substr(cut + 1)) if cut > 0 and key.substr(cut + 1).is_valid_int() and kind_of(key) != key else 1


## Every key a part of [param kind] can have, the first first: a voice's [method voice_keys]; an instrument's itself and its
## copies, up to COPIES_MOST of a kind (`drums`, `drums_2` ...), each its own part with its own pattern, sound and sections.
static func keys_of(kind: String) -> Array:
	if kind == "vocal":
		return voice_keys()
	var out: Array = [kind]
	for i in range(2, COPIES_MOST + 1):
		out.append("%s_%d" % [kind, i])
	return out


## The next part of [param kind] a song with parts [param have] can take: its first key not there, "" when it has them all.
static func next_key(kind: String, have: Array) -> String:
	for k: Variant in keys_of(kind):
		if not have.has(k):
			return k
	return ""


## Part keys [param keys] in the order the card and the mix stand them: by kind as [constant PARTS] lists them, each kind's
## first before its copies.
static func ordered(keys: Array) -> Array:
	var order: Array = PARTS.keys()
	var out := keys.duplicate()
	out.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ka := order.find(kind_of(String(a)))
		var kb := order.find(kind_of(String(b)))
		return ka < kb if ka != kb else number_of(String(a)) < number_of(String(b)))
	return out


## A part's name on the card: its row's label, a voice after the first or a copy numbered ("Voice 2", "Guitar 2").
static func label_of(key: String) -> String:
	var label := Registry.label(PARTS, kind_of(key))
	var n := number_of(key) if not key.begins_with("vocal_") else int(key.trim_prefix("vocal_"))
	return label + (" %d" % n if n > 1 else "")


## The patterns part [param part] may play, `reference` first where [param has_reference].
static func patterns_for(part: String, has_reference := false) -> Array:
	var out: Array = []
	if has_reference and part in ["drums", "bass", "vocal"]:
		out.append("reference")
	for k: Variant in PATTERNS:
		if String(PATTERNS[k]["part"]) == part:
			out.append(k)
	return out


## The progressions written for mode [param scale] (a progression naming no `modes` suits any).
static func progressions_for(scale: String) -> Array:
	return PROGRESSIONS.keys().filter(func(k: String) -> bool:
		var modes: Array = Registry.field(PROGRESSIONS, k, "modes", [])
		return modes.is_empty() or modes.has(scale))


## The hits of a drum pattern row, `{hit: [velocity a sixteenth, 0 for none]}`.
static func drum_steps(pattern: String) -> Dictionary:
	var out := {}
	var steps: Dictionary = Registry.field(PATTERNS, pattern, "steps", {})
	for hit: Variant in steps:
		var row: Array = []
		for ch in String(steps[hit]):
			row.append({"X": 1.0, "x": 0.8, "o": 0.45}.get(ch, 0.0))
		out[hit] = row
	return out


## The pattern part [param kind] plays for [param pattern]: the pattern where it is one of the part's, else the part's own.
static func played(kind: String, pattern: String) -> String:
	return pattern if String(Registry.field(PATTERNS, pattern, "part", "")) == kind \
		else String(Registry.field(PARTS, kind, "pattern", ""))


## Setting [param name] of what pattern [param pattern] plays: the pattern's own where it writes one, else its play's.
static func setting(pattern: String, name: String) -> Variant:
	var own := Registry.row(PATTERNS, pattern)
	return own[name] if own.has(name) else Registry.field(PLAYS, String(own.get("play", "")), name)


## Pattern [param pattern]'s lanes as part [param kind] plays them, each over the part's `lane`.
static func lanes_of(kind: String, pattern: String) -> Array[Lane]:
	var out: Array[Lane] = []
	var base: Dictionary = Registry.field(PARTS, kind, "lane", {})
	for row: Variant in Registry.field(PATTERNS, pattern, "lanes", []):
		out.append(Lane.new(base.merged(row, true)))
	return out


## The words a lane's rhythm, pitch and length may be besides a bar, a number or a rule ([class Lane]).
const LANE_FIELDS := ["on", "else", "chance", "count", "pitch", "root", "voices", "led", "lo", "hi", "strum", "len", "within",
	"less", "least", "vel", "vary", "energy"]
const LANE_ONS := ["start", "change", "kick", "spread"]


## WHAT IS WRONG with the pitched patterns of [param patterns] (parts [param parts]): a lane writing a field no lane reads, a
## rhythm neither a bar of `x`, `?` and `.` nor a word the lanes know, a `?` with no `chance`, a pitch rule or a length no lane
## plays, a `spread` or a `lift` nothing draws, a kick lane beside another, a `quiet` pattern of another part; a pattern with
## neither lanes nor a play, or a play there is no row of. [] where all is well.
static func pattern_problems(patterns: Dictionary = PATTERNS, parts: Dictionary = PARTS) -> Array:
	var out: Array = []
	for name: Variant in patterns:
		var row: Dictionary = patterns[name]
		var kind := String(row.get("part", ""))
		if kind in ["", "drums", "vocal"]:
			continue
		var part: Dictionary = parts.get(kind, {})
		var lanes: Array = row.get("lanes", [])
		if row.has("play") or lanes.is_empty():
			if not PLAYS.has(String(row.get("play", ""))):
				out.append("%s: no lanes, and no play PLAYS has" % name)
			continue
		var quiet := String(row.get("quiet", part.get("quiet", name)))
		if String(Registry.field(patterns, quiet, "part", "")) != kind:
			out.append("%s: its quiet pattern `%s` is not the %s's" % [name, quiet, kind])
		for lane: Dictionary in lanes:
			var d: Dictionary = (part.get("lane", {}) as Dictionary).merged(lane, true)
			var wrong := lane.keys().filter(func(k: String) -> bool: return not LANE_FIELDS.has(k))
			var ons: Array = d["on"] if d.get("on") is Array else [d.get("on", "")]
			if d.has("else"):
				ons.append(String(d["else"]))
			var bar := RegEx.create_from_string("^[x?.]{16}$")
			wrong += ons.filter(func(o: Variant) -> bool: return not LANE_ONS.has(o) and bar.search(String(o)) == null)
			if ons.any(func(o: Variant) -> bool: return String(o).contains("?")) and not d.has("chance"):
				wrong.append("? with no chance")
			if ons.has("kick") and lanes.size() > 1:
				wrong.append("kick beside another lane")
			if ons.has("spread") and not part.has("spread") and not row.has("spread"):
				wrong.append("spread nothing draws")
			for p: Variant in d.get("pitch", []):
				if not _pitch_ok(p, part, int(d.get("voices", 0)) > 0):
					wrong.append("pitch %s" % str(p))
			var l: Variant = d.get("len", 0.25)
			if not (typeof(l) in [TYPE_INT, TYPE_FLOAT] or l is Array or String(l) in ["chord", "next"]) \
				or String(d.get("within", "section")) not in ["section", "bar"] or String(d.get("count", "chord")) != "chord":
				wrong.append("len %s" % str(l))
			if not wrong.is_empty():
				out.append("%s: %s" % [name, ", ".join(wrong.map(func(w: Variant) -> String: return str(w)))])
	return out


static func _pitch_ok(p: Variant, part: Dictionary, voiced: bool) -> bool:
	if typeof(p) == TYPE_INT:
		return true
	if voiced:
		return false
	if p is Array:
		return (p as Array).all(func(i: Variant) -> bool: return typeof(i) == TYPE_INT)
	if p is Dictionary:
		var d: Dictionary = p
		if d.has("tone"):
			return d.keys() == ["tone", "near"] or d.keys() == ["near", "tone"]
		return d.has("is") and d.has("or") and _pitch_ok(d["is"], part, false) and _pitch_ok(d["or"], part, false) \
			and (typeof(d.get("chance")) == TYPE_FLOAT or (String(d.get("chance")) == "lift" and part.has("lift")))
	return String(p) in ["third", "approach"]


## A LANE of a pitched pattern, its row over its part's `lane` read once (the header has the words): its rhythm (`grid`, a
## bar's sixteenths, and the hits `start`, `change`, `kick` and `spread` add), its pitch rules and how its chord is voiced,
## its length (`lengths` in turn, or `to` the chord's end or the next hit) and its weight.
class Lane:
	var grid := ""
	var start := false
	var change := false
	var kick := false
	var spread := false
	var chance := 1.0
	var by_chord := false
	var pitch: Array = []
	var root := 0
	var voices := 0
	var led := false
	var lo := 0
	var hi := 0
	var strum := 0.0
	var lengths: Array = []
	var to := ""
	var within := ""
	var less := 0.0
	var least := 0.0
	var vels: Array = []
	var vary := 0.0
	var energy := 0.0

	func _init(row: Dictionary) -> void:
		var ons: Array = row["on"] if row.get("on") is Array else [row.get("on", "")]
		start = ons.has("start")
		change = ons.has("change")
		kick = ons.has("kick")
		spread = ons.has("spread")
		for o: Variant in ons:
			grid = grid if LANE_ONS.has(o) else String(o)
		grid = String(row.get("else", grid))
		chance = float(row.get("chance", 1.0))
		by_chord = String(row.get("count", "")) == "chord"
		voices = int(row.get("voices", 0))
		pitch = row.get("pitch", [] if voices > 0 else [0])
		root = int(row.get("root", 0))
		led = bool(row.get("led", false))
		lo = int(row.get("lo", 0))
		hi = int(row.get("hi", 0))
		strum = float(row.get("strum", 0.0))
		var l: Variant = row.get("len", 0.25)
		if l is String:
			to = String(l)
		else:
			lengths = l if l is Array else [l]
		within = String(row.get("within", ""))
		less = float(row.get("less", 0.0))
		least = float(row.get("least", 0.0))
		var v: Variant = row.get("vel", 0.8)
		vels = v if v is Array else [v]
		vary = float(row.get("vary", 0.0))
		energy = float(row.get("energy", 0.0))
