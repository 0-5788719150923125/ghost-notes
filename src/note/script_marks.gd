extends RefCounted
class_name ScriptMarks

## ScriptMarks - every authoring mark a script may carry, registered with what it does.
##
## A script is plain Markdown, and ghost reads more out of it than the words: speaker cues, hesitations, picture
## markers, inline pronunciations, template macros, emphasis. This is the one list: the [ScriptWriter] palette is built
## from it, [ScriptHighlighter] colors a script with its patterns, and docs.py writes docs/script.md from it.
##
## An entry does not implement its mark. The parsers of record stay where they are ([Manuscript] for cues, rests and
## pictures; [TextNorm] and [Phonemes] for the rest), and `tests/note/script_marks_unit.gd` inserts every entry's
## example and asks those parsers what they make of it, so an entry that drifts from what the reader does fails
## there, and a new entry without a check fails too.
##
## EVERY MARK A READER ACTS ON IS HERE: one that is not is colored as a note to self and offered nowhere, so whoever meets it in a
## script cannot tell what it is. script_marks_unit reads the patterns out of the code and fails for one missing.
##
## A table brief is not a script, and has marks of its own: a show's document is the brief its agents work from,
## never read aloud, so a mark in it does something only where the code reads it out of the brief or an agent is told
## to honor it. Those are offered ("table" in `modes`), each saying what it does there (`blurbs`): a speaker cue gives
## the show another voice, a `## Cards` section is its deck, a macro reads as its default and a note to self is taken
## out before any agent sees the brief ([method EpisodePlan.brief]), and a hesitation, a delivery or a stressed word
## stands in a line the brief gives the host word for word (rules/table/reader.md, `spoken`), and a `say:` mark is the
## show's own pronunciations, read off the brief by every episode's reading ([method ReadingPanel._plan_ask]) and shown to no
## agent. The marks of a page or a tablet (pictures, scene lines, web pages) are not offered: the table is the only format
## there. A reader's passage keeps no bracket but a word said a way's, a letter's name and a word's phonemes ([method
## PassageText.clean_spoken]).

## Fields of an entry:
##   label    the palette button
##   group    a key of [constant GROUPS]
##   blurb    what it does, for the palette and the docs (one or two sentences)
##   before / fill / after   the text inserted. A selection replaces `fill`, and whatever
##            ends up in the fill is left selected so typing replaces it.
##   line     "own": the mark goes on a line of its own; "start": at the head of the line;
##            "" anywhere
##   modes    where it is offered: the workspace's mode ([method Components.script_mode]: "generative", "table"), "song" - a
##            note with a Sound, whose words are its lyrics ([Lyrics]) - "book", a book's brief, "paper", a document's own words,
##            "chapter", what a book prints, or "script", the words of an episode as they are said ([MadeText])
##   parts    optional: the parts of a format ([Format]) that read it, where only a show with one of them does
##   stands   optional, true: the show writes it, and it is told of and never inserted
##   blurbs   optional, {mode: blurb}: what it does in a panel where that differs ([method blurb])
##   within   optional, a key of [constant REGIONS]: colored only inside that section of the script
##   pattern  how [ScriptHighlighter] finds it. Registry ORDER is highlight priority: a span
##            claimed by an earlier entry is not recolored by a later one.

## The heading that opens a show's deck in a table brief: `## Cards` or `## The Cards` ([Listed] reads the deck under
## it).
const DECK_HEADING := "(?i)^(#{1,6})\\s*(?:the\\s+)?cards\\s*:?\\s*$"

## The regions a mark can be `within`: a section of the script, named, with the pattern of the heading that opens it
## ([method Manuscript.section_span] finds where it is).
const REGIONS := {"deck": DECK_HEADING}
## The dates a note's words carry ([method Macros.dated]): the date mark's pattern.
const Macros := preload("res://src/core/macros.gd")

const REGISTRY := {
	"section": {
		"label": "Song section",
		"group": "song",
		"blurb": "Where a section of the song begins - verse, chorus or bridge (a pre-chorus plays as a bridge, a hook or refrain as a chorus) - on a line of its own; the lines under it are sung in it. Sections of a kind share their chords and their tune; a chorus lands hardest. With no lines under it, the last section of its kind is sung again (a chorus written once).",
		"before": "<!-- ", "fill": "chorus", "after": " -->", "line": "own",
		"modes": ["song"],
		"pattern": "(?mi)^[ \\t]*<!--\\s*(?:verse|chorus|bridge|pre-?chorus|hook|refrain)\\s*-->[ \\t]*$",
	},
	"instrumental": {
		"label": "Instrumental section",
		"group": "song",
		"blurb": "A section with no words, this many bars long, where it is written: intro, break (a solo, interlude or instrumental plays as a break - the lead takes the melody) or ending; bare, four bars. None of a kind written is drawn by the roll. Over a reference's form, its own bars between the sung sections stand instead.",
		"before": "<!-- break: ", "fill": "8", "after": " -->", "line": "own",
		"modes": ["song"],
		"pattern": "(?mi)^[ \\t]*<!--\\s*(?:intro|break|solo|interlude|instrumental|ending)\\s*(?::\\s*\\d+)?\\s*-->[ \\t]*$",
	},
	"repeat": {
		"label": "Repeat",
		"group": "song",
		"blurb": "The section so far sung again, on a line of its own: bare, twice in all; repeat: 3, three times in all.",
		"before": "<!-- repeat: ", "fill": "2", "after": " -->", "line": "own",
		"modes": ["song"],
		"pattern": "(?mi)^[ \\t]*<!--\\s*repeat\\s*(?::\\s*\\d+)?\\s*-->[ \\t]*$",
	},
	"speaker": {
		"label": "Speaker cue",
		"group": "voices",
		"blurb": "Hands everything after it to the named voice, until the next cue. The panel's voices list follows the names the script uses. Must be a line of its own, or it is only a note.",
		"before": "<!-- speaker: ", "fill": "Name", "after": " -->", "line": "own",
		"modes": ["generative", "table", "script"],
		"blurbs": {"script": "Hands everything after it to the named voice, until the next cue. A line of its own.",
			"table": "Gives the show another voice by this name: a tab of its own on the Voice card, and the reader writes its lines and hands them over. Say in the brief who it is and when it speaks. Must be a line of its own."},
		"pattern": "(?m)^[ \\t]*(?:<!--\\s*speaker\\s*:\\s*.+?\\s*-->|\\[\\s*speaker\\s*:\\s*[^\\]]+?\\s*\\])[ \\t]*$",
	},
	"over": {
		"label": "Talk over",
		"group": "voices",
		"blurb": "At the top of a speaker's turn: this turn comes in before the last one has ended, on its last words, by a third of a second or the seconds given. Each voice stays where it sits, and both are heard.",
		"before": "<!-- over: ", "fill": "0.6", "after": " -->", "line": "own",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "In a line the brief gives word for word, on the line after a speaker's cue: this turn comes in over the last. Elsewhere a game's master writes these with its tools."},
		"pattern": "(?m)^[ \\t]*<!--\\s*over\\s*(?::\\s*[0-9.]+\\s*(?:s|secs?|seconds)?)?\\s*-->[ \\t]*$",
	},
	"together": {
		"label": "All at once",
		"group": "voices",
		"blurb": "At the top of a speaker's turn: this turn comes in with the last one, just after it began, as a table reacts as one. Several in a row all come in together.",
		"before": "<!-- together -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "In a line the brief gives word for word, on the line after a speaker's cue: this turn comes in with the last. Elsewhere a game's master writes these with its tools."},
		"pattern": "(?m)^[ \\t]*<!--\\s*together\\s*-->[ \\t]*$",
	},
	"heard": {
		"label": "Heard through",
		"group": "voices",
		"blurb": "On the line after a speaker's cue: this whole turn is heard through something - phone (held to the ear), desk (a phone lying on the desk), far (a voice in the caller's room, through their phone), radio (a two-way radio under crackling static, its squelch hissing as the voice keys up and off), receiver (a shortwave receiver: a voice from very far off inside the signal, sinking into its hiss and crackle as the signal fades) tablet (a tablet's small speaker lying on the desk, brighter than a phone, no line's hiss), tv (a small old television, boxy and dull), hall (a large empty room, a clear tail behind every phrase) or cavern (somewhere enormous and dark, ringing on for seconds: leave quiet after it). The band, the grit and the line's static are the voice's; a turn with none is heard in the room. A dispatch desk writes these itself; one written there wins.",
		"before": "<!-- heard: ", "fill": "radio", "after": " -->", "line": "own",
		"modes": ["generative", "script"],
		"blurbs": {"script": "On the line after a speaker's cue: this whole turn is heard through something - a phone, desk (a phone lying on it), far (the caller's room), radio, receiver (shortwave), tablet or tv - or somewhere: hall (large and empty) or cavern (enormous and dark, ringing on for seconds: leave quiet after it). A turn with none is heard in the room."},
		"pattern": "(?m)^[ \\t]*<!--\\s*heard\\s*:\\s*[A-Za-z_]+\\s*-->[ \\t]*$",
	},
	"head": {
		"label": "Head",
		"group": "voices",
		"blurb": "One of the show's head phrases, by name, performed from the word after it - never the same way twice (its habits are the show's own, designed by an agent: the Pipeline card's head row). The head moves on its own between, so call one only where it means something. The voice is heard from where the mouth is - close at the left is warm in the left ear, turned away muffled - and a show whose camera is the head (the Studio) is seen from there.",
		"before": "<!-- head: ", "fill": "lean in close", "after": " -->", "line": "",
		"modes": ["generative", "table", "script"], "parts": ["head"],
		"pattern": "<!--\\s*head\\s*:[^>]*-->",
	},
	"act": {
		"label": "Act",
		"group": "voices",
		"blurb": "A 3D figure plays one of its kept actions (the figure's view, the Dex's Actions) from the word after it: whoever says that word, or `NAME, ACTION` for another of the cast - in a voiced cartoon whose Format card draws its cast as figures. Each act is a new take, eased in from how the voices move it and back; its mouth stays on its voice. An action there is none of, or a name not in the cast, is said and left out.",
		"before": "<!-- act: ", "fill": "wave", "after": " -->", "line": "",
		"modes": ["generative", "script"], "parts": ["work"],
		"blurbs": {"script": "Starts one of this beat's acts, by its name, as the word after it is said."},
		"pattern": "<!--\\s*act\\s*:[^>]*-->",
	},
	"shot": {
		"label": "Shot",
		"group": "voices",
		"blurb": "In a voiced cartoon, the camera from the word after it: close on one of the cast by name, or `wide` for the scene's home shot - held until the next speaker's turn begins, cut to just ahead of their first word, then the camera covers the talk on its own again. A name not in the cast is said and left out.",
		"before": "<!-- shot: ", "fill": "wide", "after": " -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*shot\\s*:[^>]*-->",
	},
	"hesitation": {
		"label": "Hesitation",
		"group": "timing",
		"blurb": "A longer rest at exactly this point, mid-sentence included. Its length is the speaking voice's Hesitations (in its Lab): 0 reads straight through it.",
		"before": "<!-- hesitation -->", "fill": "", "after": "", "line": "",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "In a line the brief gives the host to say word for word, a rest at exactly this point; its length is the speaking voice's Hesitations. Everywhere else the reader places its own."},
		"pattern": Manuscript.HESITATION,
	},
	"delivery": {
		"label": "Delivery",
		"group": "timing",
		"blurb": "How the words from here are said, in the delivery bank's terms (docs/delivery.md): an expression (excited, sarcastic, shouting, sports commentator), a step on one axis (faster, flatter, breathier), a ramp (speeding up, rising, dying away) or a shape (building, fading, sudden), each with a degree (a little, very, or 0-2). On a line of its own, the paragraph under it, eased in and out; inline, from that word to the paragraph's end; with <!-- /delivery --> after it, exactly up to there. A line naming one (giddy = excited, speeding up) says how a name is said. steady is the voice's own.",
		"before": "<!-- delivery: ", "fill": "excited, building", "after": " -->", "line": "own",
		"modes": ["generative", "table", "script"],
		"blurbs": {"script": "How the words from here are said: an expression (excited, sarcastic, shouting), a step (faster, flatter, breathier), a ramp (speeding up, dying away) or a shape (building, fading), each with a degree (a little, very). On a line of its own, the paragraph under it; inline, from that word on; with <!-- /delivery --> after it, exactly up to there.",
			"table": "On a line of its own before words the brief gives the host to say word for word: how they are said, in the delivery bank's terms - an expression (excited, sarcastic, shouting), an axis (faster, flatter, breathier), a ramp (speeding up, dying away) or a shape (building, fading), with a degree. Everywhere else the reader chooses its own."},
		"pattern": "<!--\\s*/?\\s*delivery\\b[^>]*-->",
	},
	"delivered": {
		"label": "Said a way",
		"group": "timing",
		"blurb": "The bracketed words said as the braces say, in the delivery bank's terms: an act on the last word (drawn, rise, fall-rise, contrast, held, cut off), or anything a delivery takes (shouting, whispered, faster). Shown and captioned as the words alone.",
		"before": "[", "fill": "and", "after": "]{drawn, held}", "line": "",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "In a line the brief gives the host to say word for word: the bracketed words said as the braces say - an act (drawn, rise, contrast, held) or a delivery (shouting, whispered). Everywhere else the reader chooses its own."},
		"pattern": Manuscript.DELIVERED,
	},
	"inflect": {
		"label": "Inflection",
		"group": "timing",
		"blurb": "How the words it wraps are inflected: none says them with no inflection the text would give (a question's rise at its end, an italic word's accent), rise gives their last word a question's rise whatever the sentence is (a wh-question that should rise). The same as [words]{none} and [words]{rise}. Kokoro voices.",
		"before": "<!-- inflect: none -->", "fill": "Am I fired?", "after": "<!-- /inflect -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*inflect\\s*:\\s*[A-Za-z]+\\s*-->[\\s\\S]*?<!--\\s*/\\s*inflect\\s*-->",
	},
	"hesitation_timed": {
		"label": "Timed hesitation",
		"group": "timing",
		"blurb": "A rest of exactly this many seconds, whatever the voice's Hesitations says.",
		"before": "<!-- hesitation: ", "fill": "2.5", "after": " -->", "line": "",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "In a line the brief gives the host to say word for word, a rest of exactly this many seconds."},
		"pattern": Manuscript.HESITATION,
	},
	"quiet": {
		"label": "Quiet",
		"group": "timing",
		"blurb": "Nobody speaks for this many seconds, and the show goes on: the picture, the hands and the music carry it. Exactly as long as it says, whatever the voice's Hesitations. On a line of its own between two things said, or inside a paragraph.",
		"before": "<!-- quiet: ", "fill": "2.0", "after": " -->", "line": "own",
		"modes": ["script"],
		"pattern": Manuscript.QUIET,
	},
	"timestamp": {
		"label": "Log-entry time",
		"group": "timing",
		"blurb": "A time opening a paragraph is read as its heading, with a hesitation after it. The Notebook sets it in the margin.",
		"before": "", "fill": "21:40", "after": " ", "line": "start",
		"modes": ["generative"],
		"pattern": Manuscript.TIMESTAMP_LEAD,
	},
	"hum": {
		"label": "Thinking hum",
		"group": "timing",
		"blurb": "Hm, Hmm, Mmm as a sentence of their own are held to most of a second, settling and falling in pitch, instead of read as a clipped syllable; more m's hold longer (Hmmmmm).",
		"before": "", "fill": "Hmm.", "after": "", "line": "",
		"modes": ["generative"],
		"pattern": "(?<![\\w'])(?:[Hh]m{1,3}|[Mm]{2,3})[.!?…]",
	},
	"image": {
		"label": "Picture",
		"group": "pictures",
		"blurb": "An illustration, described, placed where it sits: a full page when it opens the chapter or a scene, beside the text otherwise. Painted on the Pictures card, or with the rest by the Pipeline card's Generate.",
		"before": "<!-- image: ", "fill": "what the picture shows", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"image_full": {
		"label": "Full-page picture",
		"group": "pictures",
		"blurb": "A picture pinned to a page of its own, wherever it sits.",
		"before": "<!-- image (full): ", "fill": "what the picture shows", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"image_left": {
		"label": "Picture, left edge",
		"group": "pictures",
		"blurb": "A picture beside the text, pinned to the left edge. (right) and (inline) pin it the other ways.",
		"before": "<!-- image (left): ", "fill": "what the picture shows", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"image_cover": {
		"label": "Cover picture",
		"group": "pictures",
		"blurb": "The book's front cover, painted: a novel, a notebook or a pop-up book lays it on its front board and sets the note's title (its `book`), `subtitle` and `author` over it. Printed on no page.",
		"before": "<!-- image (cover): ", "fill": "what the cover shows", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"sketch": {
		"label": "Sketch",
		"group": "pictures",
		"blurb": "A drawing made on the page in the writer's own ink, black on white, without the book's style or references.",
		"before": "<!-- sketch: ", "fill": "a wiring diagram", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"popup": {
		"label": "Pop-up",
		"group": "pictures",
		"blurb": "A picture painted on a flat ground and cut out of it: in a pop-up book it stands up off the spread as the page opens, folded flat as it turns (the first beside the words is the farthest back); any other page prints it as a picture.",
		"before": "<!-- popup: ", "fill": "a lighthouse on a rock", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"spread": {
		"label": "Pop-up spread",
		"group": "pictures",
		"blurb": "What a pop-up book's spread shows, said for its paper engineer: it makes the spread in layers of its own (scenery, cut-outs, a floor), each painted and looked at, guided by these words but free to depart from them. Never painted as written in a pop-up book; any other page prints it as a picture.",
		"before": "<!-- spread: ", "fill": "a harbor at dawn, a lighthouse in front", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"phonetic": {
		"label": "Pronunciation",
		"group": "pronunciation",
		"blurb": "Spells a word in ARPAbet phonemes, read exactly as written. For a name the voice gets wrong.",
		"before": "[", "fill": "K AE T", "after": "]", "line": "",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "A word spelled in ARPAbet phonemes, in a line the brief gives the host word for word: said exactly so in the episode. It is shown as its phonemes too: for a word that should be shown as written, the show's `say:` mark."},
		"pattern": "\\[[A-Za-z]{1,2}[0-2]?(?:\\s+[A-Za-z]{1,2}[0-2]?)*\\]",
	},
	"say": {
		"label": "Say as",
		"group": "pronunciation",
		"blurb": "How words are said, in ARPAbet (a vowel's stress its digit), wherever they come in the note - each still shown as written. For a name every voice gets wrong; a stretched spelling (sooo) needs none. IPA between slashes after it (`Gödel = G ER1 D AH0 L /ɡˈøːdl̩/`) is what a neural voice says instead, for a sound ARPAbet cannot spell.",
		"before": "<!-- say: ", "fill": "Io-A = AY1 OW0 EY1", "after": " -->", "line": "own",
		"modes": ["generative", "table", "song", "script"],
		"blurbs": {"script": "How words are said wherever they come in this episode, in ARPAbet (a vowel's stress its digit; `Io-A = AY1 OW0 EY1; bae = B EY1`) - each still shown as written. IPA between slashes after it is what a neural voice says instead.",
			"table": "How words are said in every episode of the show, in ARPAbet (a vowel's stress its digit; `Io-A = AY1 OW0 EY1; bae = B EY1`), on a line of its own. In the brief it holds for every episode of the show, and no writer has to do anything: they go on spelling the word as it reads. In an episode's script it holds for that episode, wherever in the script it stands. The voice says each word so wherever it comes, its plural and possessive too, and the subtitles show it as written. For a word the voice gets wrong, never one spelled stretched (sooo, Heeeey): that is said as its plain word and held by itself. IPA between slashes after it is what a neural voice says instead, for a sound ARPAbet cannot spell.",
			"song": "How a word is sung, in ARPAbet (a vowel's stress its digit), wherever it comes in the song - still shown as written; its syllables and stress are the ones the tune is set to. IPA between slashes after it is what the voice sings instead, for a sound ARPAbet cannot spell."},
		"pattern": Manuscript.SAY,
	},
	"always": {
		"label": "Always said",
		"group": "pronunciation",
		"blurb": "Words said one way wherever they come in the note, in the delivery bank's terms: hit is the stress of an italic word, and a delivery of your own works too. A word written with a capital (He, Him, His) is found only inside a sentence, where the capital means something; written in lower case it is found everywhere. He's and He'll go with He. A mark on the word itself wins: [He]{none} is plain.",
		"before": "<!-- always: ", "fill": "He, Him, His = hit", "after": " -->", "line": "own",
		"modes": ["generative", "table", "script"],
		"blurbs": {"script": "Words said one way wherever they come in this episode, in the delivery bank's terms (`He, Him, His = hit; fam = drawn`). One written with a capital is found only inside a sentence. A mark on the word itself wins: [He]{none} is plain.",
			"table": "Words said one way wherever they come in every episode of the show, in the delivery bank's terms (`He, Him, His = hit; fam = drawn`), on a line of its own. In the brief it holds for every episode; in an episode's script, for that episode. The writers are told of it and go on writing the words alone. A word written with a capital is found only inside a sentence, never opening one, where every word has a capital: there the writer marks it ([He]{hit}) where it is meant. Written in lower case it is found everywhere."},
		"pattern": Manuscript.ALWAYS,
	},
	"stretched": {
		"label": "Stretched word",
		"group": "pronunciation",
		"blurb": "A word spelled with a letter three times or more in a row is held on that vowel, and the more letters, the longer the hold: sooo a short one, sooooooo a long one. It is said as its plain word (sooo is so, guuuys is guys) and shown as it is spelled, so it needs no pronunciation of its own.",
		"before": "", "fill": "sooo", "after": "", "line": "",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "In a line the brief gives the host to say word for word, a word spelled with a letter three times or more in a row is held on that vowel, and the more letters, the longer the hold: Heeey a short one, Heeeeeeey a long one. It is said as its plain word and shown as it is spelled, so it needs no `say:` mark."},
		"pattern": "(?i)\\b(?=[a-z']*[aeiouy])(?=[a-z']*([a-z])\\1\\1)[a-z']+\\b",
	},
	"letter": {
		"label": "Letter",
		"group": "pronunciation",
		"blurb": "A letter that names something - a number, a point, a case - said by its name and shown as the letter: [a] is \"ay\", where a bare a is read as the word a.",
		"before": "[", "fill": "a", "after": "]", "line": "",
		"modes": ["generative", "table", "script"],
		"blurbs": {"table": "A letter that names something, in a line the brief gives the host word for word: said by its name in the episode and shown as the letter - [a] is \"ay\", where a bare a is read as the word a."},
		"pattern": "\\[[A-Za-z]\\]",
	},
	"macro": {
		"label": "Template macro",
		"group": "text",
		"blurb": "A placeholder for a fact only the book's build knows. Ghost Notes reads the default after the colon, never the macro itself; one with no default is skipped and named in the panel.",
		"before": "${", "fill": "CHAPTERS_BEFORE:twenty-one", "after": "}", "line": "",
		"modes": ["generative", "table", "chapter"],
		"blurbs": {"chapter": "A number the book keeps of itself, written out in words as it is printed: WORD_COUNT_IN_WORDS, how many words the chapters have, and NOTE_POSITION_IN_WORDS, how many come before the first quotation in square brackets. Any other name prints what follows its colon.",
			"table": "A placeholder for a fact only the build knows. The agents are handed the default after the colon, never the macro itself; one with no default is left out."},
		"pattern": "\\$\\{[A-Za-z_][A-Za-z0-9_.]*(?::(?:[^{}]|\\{[^{}]*\\})*)?\\}",
	},
	"date": {
		"label": "Date",
		"group": "text",
		"blurb": "The night it is made on, filled wherever the words are read or shown: %tonight% is the evening the night began (the day before until noon), %date% today's date. A form after the name writes it so (YYYY, YY, MM, DD, MON for NOV); %nights since 2019-11-20% (or %days since ...) counts up to it, written 2,557.",
		"before": "%", "fill": "tonight MM/DD/YYYY", "after": "%", "line": "",
		"modes": ["generative"],
		"pattern": Macros.DATES,
	},
	"deck": {
		"label": "The deck",
		"group": "deck",
		"blurb": "Opens the show's own deck: every list item under this heading, down to the next heading of its level, is a card, and each episode's cards are a seeded shuffle of them. A brief with no such section leaves each episode's cards to the producer.",
		"before": "## Cards", "fill": "", "after": "", "line": "own",
		"modes": ["table"],
		"pattern": "(?im)^#{1,6}[ \\t]*(?:the[ \\t]+)?cards[ \\t]*:?[ \\t]*$",
	},
	"suit": {
		"label": "A suit",
		"group": "deck",
		"blurb": "Inside the deck: names the group the cards listed under it belong to - a suit, an arcana, a team.",
		"before": "### ", "fill": "Major Arcana", "after": "", "line": "start",
		"modes": ["table"], "within": "deck",
		"pattern": "(?m)^#{1,6}[ \\t]+.+$",
	},
	"card": {
		"label": "A card",
		"group": "deck",
		"blurb": "Inside the deck: one card - its name, then what it means after a colon. A numeral may lead it (XVI. The Tower). A writer is handed a card's meaning only once that card is drawn.",
		"before": "- ", "fill": "The Tower: sudden upheaval, a structure that was never sound", "after": "", "line": "start",
		"modes": ["table"], "within": "deck",
		"pattern": "(?m)^[ \\t]*(?:[-*+]|\\d+[.)])[ \\t]+.+$",
	},
	"quote": {
		"label": "Quotation",
		"group": "typography",
		"blurb": "A line set apart from the words round it, in italics and in from both margins; lines following one another each keep their own line: a letter, a verse, an inscription.",
		"before": "> ", "fill": "what is quoted", "after": "", "line": "start",
		"modes": ["chapter", "paper"],
		"blurbs": {"paper": "A passage set apart from the words round it, in from the margin: a long quotation. Lines following one another are one passage."},
		"pattern": "(?m)^[ \\t]*>.*$",
	},
	"heading": {
		"label": "Heading",
		"group": "typography",
		"blurb": "Spoken like any line, set as a heading on the page. The frontmatter's title is read first on its own.",
		"before": "# ", "fill": "Heading", "after": "", "line": "start",
		"modes": ["generative", "table", "song", "book", "chapter", "paper"],
		"blurbs": {"paper": "A heading; ## and ### are smaller ones under it. One that says References, Works Cited or Bibliography begins the list of them on a page of its own, and one that begins with Appendix an appendix.",
			"table": "A section of the brief, for the agents to find their way by. One heading is read by Ghost Notes itself: Cards, the show's deck.",
			"book": "A section of the book's brief, to find your way by.",
			"chapter": "A heading inside the chapter. The chapter's own is its name, set on the Chapters card.",
			"song": "A heading, for the words' reader: never sung."},
		"pattern": "(?m)^#{1,6}[ \\t].*$",
	},
	"scene_line": {
		"label": "Scene line",
		"group": "typography",
		"blurb": "A short paragraph entirely in italics announces a change of time or place; a picture just before it gets a full page.",
		"before": "*", "fill": "Nine-thirty. Orientation.", "after": "*", "line": "own",
		"modes": ["generative"],
		"pattern": "(?m)^[ \\t]*\\*[^*\\n]{1,158}\\*[ \\t]*$",
	},
	"thought": {
		"label": "Thought",
		"group": "letter",
		"blurb": "Letter: a paragraph in italics, whole, is a thought - said, and never written: the writer stops and thinks it, the pen lifted.",
		"before": "*", "fill": "She is always fine.", "after": "*", "line": "own",
		"modes": ["generative"],
		"pattern": "(?m)^[ \\t]*(?:<!--[^\\n]*?-->[ \\t]*)?\\*[^*\\n]+\\*[ \\t]*$",
	},
	"italic": {
		"label": "Italic",
		"group": "typography",
		"blurb": "Shown in italics in the subtitles and on the page, and a word or a few so marked is hit: held longer and said louder. A longer run is typography, said plainly. The asterisks are never spoken.",
		"before": "*", "fill": "emphasized", "after": "*", "line": "",
		"modes": ["generative", "table", "book", "chapter", "paper", "script"],
		"blurbs": {"paper": "Set in italics: the title of a work, a word leaned on.",
			"book": "Emphasis for whoever reads the brief.", "chapter": "Set in italics in the book.",
			"table": "In a line the brief gives the host to say word for word, the word the voice hits, shown in italics in the subtitle. Anywhere else it is emphasis for the agents reading the brief."},
		"pattern": "(?<![*\\w])\\*(?![*\\s])[^*\\n]*?[^*\\s]\\*(?![*\\w])|(?<![*\\w])\\*[^*\\s]\\*(?![*\\w])",
	},
	"bold": {
		"label": "Bold",
		"group": "typography",
		"blurb": "Shown in bold in the subtitles and on the page, and a word or a few so marked is hit harder than an italic one. The asterisks are never spoken.",
		"before": "**", "fill": "strong", "after": "**", "line": "",
		"modes": ["generative", "table", "book", "chapter", "paper", "script"],
		"blurbs": {"paper": "Set in bold.", "book": "Strong emphasis for whoever reads the brief.",
			"chapter": "Set in bold in the book.",
			"table": "In a line the brief gives the host to say word for word, the word the voice hits hardest, shown in bold in the subtitle. Anywhere else it is emphasis for the agents reading the brief."},
		"pattern": "\\*\\*(?![*\\s])[^*\\n]*?\\*\\*",
	},
	"rule": {
		"label": "Scene break",
		"group": "typography",
		"blurb": "A rule across the page between two scenes. Silent.",
		"before": "* * *", "fill": "", "after": "", "line": "own",
		"modes": ["generative", "chapter", "paper"],
		"blurbs": {"paper": "A line across the page between two parts.",
			"chapter": "A break between two scenes: stars, a space or nothing, as the Book card says."},
		"pattern": "(?m)^[ \\t]*(?:\\* \\* \\*|\\*\\*\\*|---)[ \\t]*$",
	},
	"outro": {
		"label": "Outro starts here",
		"group": "timing",
		"blurb": "The end begins at this point: the reading carries on but fades out - voice and picture together, over the Outro setting - and whatever text is left is cut. Own line or mid-sentence; the first one counts.",
		"before": "<!-- outro -->", "fill": "", "after": "", "line": "",
		"modes": ["generative"],
		"pattern": Manuscript.OUTRO,
	},
	"unread": {
		"label": "Printed, not read",
		"group": "timing",
		"blurb": "A line of its own: everything after it is printed and never read - a paper's references, a book's credits. A page sets it as back matter; a source cited in parentheses, (Author, 2015), is never read wherever it sits, and printed as the Format card's Citations says (as written, a footnote, or not at all).",
		"before": "<!-- unread -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*unread\\s*-->",
	},
	"url": {
		"label": "Web page",
		"group": "tablet",
		"blurb": "Tablet: the page below lives at this address. How it is reached is worked out - a link on the page on screen is tapped, anything else is typed in. With nothing written under it, it is the REAL page there, captured from the web.",
		"before": "<!-- url: ", "fill": "www.example.com", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*url\\s*:[^>]*-->",
	},
	"search": {
		"label": "Search",
		"group": "tablet",
		"blurb": "Tablet: type this into a search box - the page's own, on a search engine, else the address bar (a blank tab's too) - and the results page follows.",
		"before": "<!-- search: ", "fill": "what is the 7th realm", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*search\\s*:[^>]*-->",
	},
	"new_tab": {
		"label": "New tab",
		"group": "tablet",
		"blurb": "Tablet: a pause to think, then a blank tab; the next web page is typed into it. A dispatch desk's tablet takes it too, between its page fences while it is up.",
		"before": "<!-- new tab -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*new tab\\s*-->",
	},
	"back": {
		"label": "Back",
		"group": "tablet",
		"blurb": "Tablet: back to the page before, scrolled where it was left. An unread page is glanced down first. Follow it with a mark, not text. A dispatch desk's tablet takes it too, between its page fences while it is up, and the room may talk over the page come back to.",
		"before": "<!-- back -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*back\\s*-->",
	},
	"redirect": {
		"label": "Redirect",
		"group": "tablet",
		"blurb": "Tablet: put it before a url - the tap (or typed address) that reaches that page is sent through a chain of redirects the reader never asked for, the address bar jumping through them on its own. Bare: six hops made up from the page's own site, a scam's funnel. Or name them, comma-separated.",
		"before": "<!-- redirect", "fill": "", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*redirect\\s*(?::[^>]*)?-->",
	},
	"notify": {
		"label": "Notification",
		"group": "tablet",
		"blurb": "Tablet: a notification banner drops from the top of the screen a moment after the reading reaches this point - mid-paragraph or on a line of its own - holds a few seconds and slides away: an email arriving. Sender | subject | preview. Not read aloud; the voice does not wait for it.",
		"before": "<!-- notify: ", "fill": "Sender | Subject | A line of the message", "after": " -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*notify\\s*:[^>]*-->",
	},
	"landscape": {
		"label": "Landscape",
		"group": "tablet",
		"blurb": "Tablet: turn to landscape. The camera turns; the tablet stays where it lies.",
		"before": "<!-- landscape -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*landscape\\s*-->",
	},
	"portrait": {
		"label": "Portrait",
		"group": "tablet",
		"blurb": "Tablet: turn back to portrait.",
		"before": "<!-- portrait -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*portrait\\s*-->",
	},
	"rotate": {
		"label": "Turn it",
		"group": "tablet",
		"blurb": "Tablet: turn it the other way, to landscape from portrait or back.",
		"before": "<!-- rotate -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*rotate\\s*-->",
	},
	"page_said": {
		"label": "Said over a page",
		"group": "tablet",
		"blurb": "In a page written out in the script, on a line of its own: the page is brought to this place as these words are said in the room.",
		"before": "<!-- said: ", "fill": "look at the third one", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "(?m)^[ \\t]*<!--\\s*said\\s*:[^>]*-->[ \\t]*$",
	},
	"skip": {
		"label": "Skip",
		"group": "tablet",
		"blurb": "Tablet: shown, not read. Mid-paragraph, the rest of it from the end of that sentence; on its own line, the whole paragraph below.",
		"before": "<!-- skip -->", "fill": "", "after": "", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*skip\\s*-->",
	},
	"filler": {
		"label": "Placeholder stories",
		"group": "tablet",
		"blurb": "Tablet: this many placeholder stories - squiggles where writing would be - on the page here. The dispatch desk's tablet draws no placeholders.",
		"before": "<!-- filler: ", "fill": "3", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*filler\\s*(?::[^>]*)?-->",
	},
	"post": {
		"label": "Forum post",
		"group": "tablet",
		"blurb": "Tablet: a forum post on the page - who wrote it, what the forum says of them (parted by ·), and when. What follows is its body, until the next post, a heading, a rule or the page's end: set beside the author's column with a drawn avatar. A > line in it is a quote.",
		"before": "<!-- post: ", "fill": "nightlog | Member · 1,204 posts | Tue, 22:14", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*post\\s*:[^>]*-->",
	},
	"nav": {
		"label": "Site menu",
		"group": "tablet",
		"blurb": "Tablet: after a page's url, the site's menu in the row under its name, parted by |; later pages of the site keep it. On a dispatch page, a nav: line after its url: line.",
		"before": "<!-- nav: ", "fill": "Forums | New posts | Members | Rules", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*nav\\s*:[^>]*-->",
	},
	"pager": {
		"label": "Pager",
		"group": "tablet",
		"blurb": "Tablet: Back (grayed), the page numbers up to this one with the first marked, and Next, here on the page: the first page of a long listing, as a forum board's threads are.",
		"before": "<!-- pager: ", "fill": "245", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*pager\\s*(?::[^>]*)?-->",
	},
	"strike": {
		"label": "Strike",
		"group": "letter",
		"blurb": "Letter: the writer stops to decide, then the pen crosses out the paragraph it last wrote, every line of it. The pause is about 3 seconds; strike: 5 makes it 5. At the dispatch desk, after a typed block, it is backspaced off the terminal.",
		"before": "<!-- strike -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*strike\\s*(?::[^>]*)?-->",
	},
	"struck": {
		"label": "Struck words",
		"group": "letter",
		"blurb": "Letter: inside a written line, these words are written and said first - then the writer stops to decide, crosses out just these words, and writes the words after the mark beside them.",
		"before": "<!-- struck: ", "fill": "morning", "after": " -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*struck\\s*:[^>]*-->",
	},
	"color": {
		"label": "Ink",
		"group": "letter",
		"blurb": "Letter: the pen's ink from here on - red, blue, green, purple, brown, black, a hex color, or default for the desk's own. Each ink is a pen of its own lying by the pad; the writer puts one down and picks up the other, and inside a written line goes on beside where it stopped.",
		"before": "<!-- color: ", "fill": "red", "after": " -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*color\\s*:[^>]*-->",
	},
	"unspoken": {
		"label": "Written, not said",
		"group": "letter",
		"blurb": "Letter: the pen writes this and the voice does not say it - it waits while it is written. On a line of its own, a line; inside a written line, words in it (a correction beside struck words).",
		"before": "<!-- unspoken: ", "fill": "Dear Ink,", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*unspoken\\s*:[^>]*-->",
	},
	"sketch_timed": {
		"label": "Timed sketch",
		"group": "letter",
		"blurb": "Letter: a sketch drawn in at most this many seconds, the pen paced to take that long - without a time a big one is dashed off in about 5. One with less ink is drawn at the hand's own pace.",
		"before": "<!-- sketch (10s): ", "fill": "a tree of small dots", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": Manuscript.IMAGE,
	},
	"point": {
		"label": "Point",
		"group": "letter",
		"blurb": "Letter: inside what is said, at the next word the pen points at the last sketch - or at the part of it so described - until the sentence ends. point: camera lifts the pen to whoever is watching.",
		"before": "<!-- point: ", "fill": "sketch, the dot", "after": " -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*point\\s*:[^>]*-->",
	},
	"tap": {
		"label": "Tap",
		"group": "letter",
		"blurb": "Letter: the pen is turned over and its top tapped on the pad - tap: desk, on the desk beside it - while the writer thinks. The voice waits a moment; the taps run on under the next words.",
		"before": "<!-- tap", "fill": "", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*tap\\s*(?::[^>]*)?-->",
	},
	"image_end": {
		"label": "Picture ends",
		"group": "letter",
		"blurb": "Letter: ends the passage a picture is shown over - from its image mark to here the picture fills the screen, slowly moving, while the voice reads on and the pen writes on unseen; then the desk comes back. An image mark straight after it, or before it, dissolves into its own picture instead, the page never seen between.",
		"before": "<!-- /image -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*/\\s*image\\s*-->",
	},
	"still": {
		"label": "Hold still",
		"group": "letter",
		"blurb": "Letter: from here to the next written line the camera holds dead still on the last sketch, and the pen is taken off the page - for something the viewer does on the screen.",
		"before": "<!-- still -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*still\\s*-->",
	},
	"new_page": {
		"label": "New page",
		"group": "letter",
		"blurb": "Letter: the next writing starts a page of its own (a page also turns by itself once it is full).",
		"before": "<!-- new page -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*new\\s+page\\s*-->",
	},
	"call": {
		"label": "Call",
		"group": "dispatch",
		"blurb": "Dispatch desk: the phone with this label lifts out of its row and flips open - speed-dialed (held up, 1 and Send) and to the ear, ringing twice before anyone answers; answered at once if it was ringing, picked back up if it lay open. Another in hand is laid down open on the desk first (on hold). Every voice but the room's is heard through a phone.",
		"before": "<!-- call: ", "fill": "AISLE", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*call\\s*:[^>]*-->",
	},
	"hang_up": {
		"label": "Hang up",
		"group": "dispatch",
		"blurb": "Dispatch desk: the phone in hand snaps shut and goes back to its row; /call: VAN hangs up one lying open on the desk.",
		"before": "<!-- /call -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*/\\s*call\\s*(?::[^>]*)?-->",
	},
	"ring": {
		"label": "Ring",
		"group": "dispatch",
		"blurb": "Dispatch desk: that phone buzzes and rattles against its neighbors. A call to it straight after answers it; with none, it rings out.",
		"before": "<!-- ring: ", "fill": "LIGHTS", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*ring\\s*:[^>]*-->",
	},
	"text_msg": {
		"label": "Text",
		"group": "dispatch",
		"blurb": "Dispatch desk: a chime and a buzz, and that phone comes up out of its row, flips open and is held up to be read - the words on its screen, never said and never captioned. The voice waits long enough to read it; the phone goes home after, unless it texts again in a moment.",
		"before": "<!-- text: ", "fill": "AISLE | He looked at me", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*text\\s*:[^>]*-->",
	},
	"reply": {
		"label": "Reply",
		"group": "dispatch",
		"blurb": "Dispatch desk: the room's next words are typed into the phone that texted last (or the one named) as they are said, a key at a time under its message, and sent - the voice still says them. reply: tablet types them into the message box at the foot of the tablet's page, and sends them.",
		"before": "<!-- reply -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*reply\\s*(?::[^>]*)?-->",
	},
	"ping": {
		"label": "Ping",
		"group": "dispatch",
		"blurb": "Dispatch desk: the target comes to this place on the radar - a sonar ping, his coordinates beside the blip (hidden over the frame) and the place held in a readout at the scope's foot (the first ping: the radar finds him there). After the bar, where a radar reports a contact: its bearing in degrees clockwise from the scope's top, and its range in range rings out from the desk (the scope's edge the last ring). He goes there along a track while the voice goes on, the sweep painting him a step further each round, never a jump - from where a Moving mark set him off, else over the moments before. A place named again bare is the same spot.",
		"before": "<!-- ping: ", "fill": "the stairwell | 210, 0.7", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*ping\\s*:[^>]*-->",
	},
	"moving": {
		"label": "Moving",
		"group": "dispatch",
		"blurb": "Dispatch desk: the target sets off from where he is toward the next ping's place - the radar sounds its alarm and the camera turns to it. The voice goes on while he goes: write what is said over the walk between this and the ping where he arrives.",
		"before": "<!-- moving -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*moving\\s*-->",
	},
	"plane": {
		"label": "Plane",
		"group": "dispatch",
		"blurb": "Dispatch desk: an aircraft comes in over the radar's edge here and drifts slowly across, as the ones passing now and then do. The voice goes on and the camera stays where it is: a Look at the radar just before it sees it come in.",
		"before": "<!-- plane -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*plane\\s*-->",
	},
	"desk_sound": {
		"label": "Sound",
		"group": "dispatch",
		"blurb": "Dispatch desk: a sound in the room or outside it, named by a word among these the desk knows (a jet passing over); the voice waits for it.",
		"before": "<!-- sound: ", "fill": "a jet passes low over the building", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*sound\\s*:[^>]*-->",
	},
	"static": {
		"label": "Static",
		"group": "dispatch",
		"blurb": "Dispatch desk: the receiver opens up for that many seconds, its needle swinging and the scope's trace jumping - Jupiter's crackle; static: 5, surf is its sea; static: 5, surf, unwatched is heard with the camera left where it is. The voice waits.",
		"before": "<!-- static: ", "fill": "5", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*static\\s*(?::[^>]*)?-->",
	},
	"print": {
		"label": "Print",
		"group": "dispatch",
		"blurb": "Dispatch desk: the printer prints what was typed since it last printed (with nothing typed, the panel up), with its screech, the paper feeding off the desk to the heap. The voice waits.",
		"before": "<!-- print -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*print\\s*-->",
	},
	"sleep": {
		"label": "Screen saver",
		"group": "dispatch",
		"blurb": "Dispatch desk: the terminal's screen goes dark. The next terminal block wakes it.",
		"before": "<!-- sleep -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*sleep\\s*-->",
	},
	"bell": {
		"label": "Bell",
		"group": "dispatch",
		"blurb": "Dispatch desk: the terminal's bell, one short beep, as an old terminal gives for an alert or a refused entry - it sounds as the block after it goes up, and the voice waits half a beat.",
		"before": "<!-- bell -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*bell\\s*-->",
	},
	"screen_off": {
		"label": "Screen off",
		"group": "dispatch",
		"blurb": "Dispatch desk: that screen goes dark - tv, feed or satellite.",
		"before": "<!-- off: ", "fill": "tv", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*off\\s*:[^>]*-->",
	},
	"look": {
		"label": "Look",
		"group": "dispatch",
		"blurb": "Dispatch desk: the camera turns to that thing on the desk - phones, terminal, radar, receiver, printer, chart, handbook, switch, mug, feed, satellite, tv, clock, tablet, or home - and stays until something else is active.",
		"before": "<!-- look: ", "fill": "radar", "after": " -->", "line": "own",
		"modes": ["generative", "table", "script"], "parts": ["head"],
		"blurbs": {"script": "Where the head's eyes go from the word after it: a thing on the set by name and a part of it as seen from the chair (dressing, top-left), a way in degrees from facing the camera (30 left, 20 up), or one to another (dressing, top-left to top-right) - for a number of seconds (4 if none).",
			"table": "Where the head's eyes go from the word after it, in a show whose camera is the head (the Studio): a thing on the set by name and a part of it as seen from the chair (dressing, top-left), a way in degrees from facing the camera (30 left, 20 up), or one to another, the eyes sweeping across (dressing, top-left to top-right) - for a number of seconds (4 if none), never behind the chair. The reader writes these where its words turn to a thing; in a line the brief gives word for word it stands as written."},
		"pattern": "<!--\\s*look\\s*:[^>]*-->",
	},
	"gain": {
		"label": "Gain",
		"group": "dispatch",
		"blurb": "Dispatch desk: the radar's gain knob is turned to that number, one to ten, a click a step (it starts at three, where only the target is painted). Above three the scope paints clutter - the people round him as faint blips with no name, more the higher it goes, most of them still, and from nine one more on the desk at its middle, the chair's own; turned back down, they fade over a sweep or two. The camera stays on the radar, and the voice waits a beat.",
		"before": "<!-- gain: ", "fill": "9", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*gain\\s*:[^>]*-->",
	},
	"lift": {
		"label": "Lift",
		"group": "dispatch",
		"blurb": "Dispatch desk: a thing on the desk (the mug) is lifted toward the chair, held a moment, and set back down where it stood.",
		"before": "<!-- lift: ", "fill": "mug", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*lift\\s*:[^>]*-->",
	},
	"switch": {
		"label": "Switch",
		"group": "dispatch",
		"blurb": "Dispatch desk: the switch box's toggle is thrown to that side, GOOD (up) or BAD (down).",
		"before": "<!-- switch: ", "fill": "BAD", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*switch\\s*:[^>]*-->",
	},
	"lamp": {
		"label": "Lamp",
		"group": "dispatch",
		"blurb": "Dispatch desk: the gooseneck lamp is switched off (or on), with a click, and the desk is left to the light of its screens. The camera takes in the whole desk.",
		"before": "<!-- lamp: ", "fill": "off", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*lamp\\s*:[^>]*-->",
	},
	"power": {
		"label": "Power",
		"group": "dispatch",
		"blurb": "Dispatch desk: the grid goes down (or comes back) - every thing on the desk that runs on it goes dark at once, the lamp, the terminal and every screen collapsing to its dot, the radar, the receiver and every little light, with a thunk; the phones and the tablet run on their batteries. A film played after it lights its screen all the same.",
		"before": "<!-- power: ", "fill": "off", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*power\\s*:[^>]*-->",
	},
	"environment_switch": {
		"label": "Environment on or off",
		"group": "dispatch",
		"blurb": "Dispatch desk: elements of the Environment card switched on or off here, each named by its kind or the name it was kept under, a bare number the seconds it takes. An element a mark names is the other way until its first mark: beams on keeps the beams off until then; shafts with none on the card is the hollow's own.",
		"before": "<!-- environment: ", "fill": "shafts off, beams on", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*environment\\s*:[^>]*-->",
	},
	"play_screen": {
		"label": "A note or a video on a screen",
		"group": "dispatch",
		"blurb": "Dispatch desk: a film on one of the desk's screens - terminal, feed, satellite or tv: another note by its title, its own show played live inside the desk (its scenes, its song), or a video by its file's path or its address (a page's on YouTube and the many sites like it, fetched once and kept) - its picture on the glass and its sound in the room. Marks after it in the same silence happen while it plays, and the voice waits for the rest of it. (terminal, mono) shows it in the screen's own phosphor.",
		"before": "<!-- play (terminal): ", "fill": "ERROR ME FOUND", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*play\\s*\\(\\s*(?:terminal|feed|satellite|tv)\\s*(?:,[^)]*)?\\)\\s*:[^>]*-->",
	},
	"live": {
		"label": "Live picture",
		"group": "dispatch",
		"blurb": "Dispatch desk: that screen shows this desk, live, seen from just behind the empty chair - whatever lies on it; live: tablet plays it into the player on the tablet's page. Words after a comma say so for whoever reads the note.",
		"before": "<!-- live: ", "fill": "tv", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*live\\s*:[^>]*-->",
	},
	"image_screen": {
		"label": "Picture on a screen",
		"group": "dispatch",
		"blurb": "Dispatch desk: a picture on one of the desk's screens - feed, satellite or tv - until the next picture there or off, the camera turning to it. Painted by the Illustrations library from its words. image (feed, unwatched) lands it with the camera left on what it was on.",
		"before": "<!-- image (feed): ", "fill": "what the picture shows", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*image\\s*\\(\\s*(?:feed|satellite|tv)\\s*(?:,[^)]*)?\\)\\s*:[^>]*-->",
	},
	"video_screen": {
		"label": "Clip on a screen",
		"group": "dispatch",
		"blurb": "Dispatch desk: a moving picture on one of the desk's screens - feed, satellite or tv - looping under the screen's snow until the next picture there or off: the clip imported on the Pictures card for these words (the file name says which for the author). The screen's static until one is imported.",
		"before": "<!-- video (tv): ", "fill": "dog.webm | a small dog spinning after its own tail", "after": " -->",
			"line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*video\\s*\\(\\s*(?:feed|satellite|tv)\\s*(?:,[^)]*)?\\)\\s*:[^>]*-->",
	},
	"terminal": {
		"label": "Terminal",
		"group": "dispatch",
		"blurb": "Dispatch desk: the terminal's one program on a fixed screen, worked line by line, silent with the voice waiting: > a command typed on the command line (it opens the panel written next, else its key's); panel: id = NAME | LEFT | RIGHT a panel kept by its id and opened again as it last stood; keys:, type: (typed and said behind the keys; type (Name): in that voice; lines in a row one passage), read: (the other side's typing, read aloud behind the keys, never printed), key: (typed, never said; the block's last ones, where the paragraph after says them, typed ahead of its words), show:, set: (a row changed in place; straight after its panel is come back to, there as it is drawn), wait:, alert:, crash: (the program dies: the glass its color edge to edge, the words black at its middle; crash (Name): said over it), print, strike, clear, any desk mark; any other line a body line, {2} holding it part-drawn. The note's terminal: block gives its title, width and keys.",
		"before": "```terminal\n", "fill": "> 3\npanel: assets = ASSETS | 12 ON THE BOOKS\nAISLE ...... AISLE SEVEN\nkeys: X MENU\ntype: 22:54. Watcher in place.", "after": "\n```", "line": "own",
		"modes": ["generative"],
		"pattern": "(?m)^[ \\t]*```[ \\t]*terminal[ \\t]*\\n[\\s\\S]*?\\n[ \\t]*```[ \\t]*$",
	},
	"fade": {
		"label": "Fade",
		"group": "dispatch",
		"blurb": "Dispatch desk: to-black takes the picture down over two seconds (or the seconds given), the voice waiting; in the black the desk is still heard, and what is marked there happens unseen and at once. from-black brings it back up, on a time on the desk's flip clock, its cards turning over to it and held a beat, then the camera eases to the desk; the clock runs on a minute a minute. A note may open on one.",
		"before": "<!-- fade: ", "fill": "from-black, 01:14", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*fade\\s*:[^>]*-->",
	},
	"tablet": {
		"label": "Tablet",
		"group": "dispatch",
		"blurb": "Dispatch desk: the tablet on the desk is picked up and held before the eye, its screen waking, until /tablet lays it back down, its screen left lit until it locks itself half a minute on. Its pages are page fences between the two.",
		"before": "<!-- tablet -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*tablet\\s*-->",
	},
	"tablet_end": {
		"label": "Put down",
		"group": "dispatch",
		"blurb": "Dispatch desk: the tablet is laid back down on the desk, its screen left lit on its page until it locks itself half a minute on.",
		"before": "<!-- /tablet -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*/\\s*tablet\\s*-->",
	},
	"page": {
		"label": "Page",
		"group": "dispatch",
		"blurb": "Dispatch desk: a web page on the tablet while it is up, in the tablet's own markdown, its first line url: (or search:), then any nav: line (the site's menu). Browsed as the tablet browses: a page the one up links to is tapped, any other address typed into the bar; a search is typed into a search engine's own box, else into the bar; the address of the page up again reloads it. Shown and never said: it scrolls to what the room reads off it, else eases slowly down, never past its writing; nothing nobody wrote is drawn. A forum is written with post marks and > quotes.",
		"before": "```page\nurl: ", "fill": "notalone.board",
			"after": "\n\n# Not Alone\n\nA forum for people who are being followed.\n```", "line": "own",
		"modes": ["generative"],
		"pattern": "(?m)^[ \\t]*```[ \\t]*page[ \\t]*\\n[\\s\\S]*?\\n[ \\t]*```[ \\t]*$",
	},
	"player": {
		"label": "Player",
		"group": "dispatch",
		"blurb": "Dispatch desk: on a tablet's page, a video player at that point, dark until live: tablet plays the desk into it.",
		"before": "<!-- player -->", "fill": "", "after": "", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*player\\s*-->",
	},
	"replay": {
		"label": "Replay",
		"group": "dispatch",
		"blurb": "Dispatch desk: the room's own earlier words said again through the tablet's small speaker, the voice's take of them as the video's soundtrack, while the room waits.",
		"before": "<!-- replay: tablet | ", "fill": "The night begins.", "after": " -->", "line": "own",
		"modes": ["generative"],
		"pattern": "<!--\\s*replay\\s*:[^>]*-->",
	},
	"redact": {
		"label": "Redacted",
		"group": "dispatch",
		"blurb": "Dispatch desk: on a line of a terminal block, these words are on the glass as written but hidden over the picture, as an editor hides a name in a video: a box that follows them, cracked into large flat shards, each the average color of what lies under it. Typed in a command, the box goes up whole at the first key. Not on a type: line, which is said aloud.",
		"before": "<!-- redact: ", "fill": "DOE, JANE", "after": " -->", "line": "",
		"modes": ["generative"],
		"pattern": "<!--\\s*redact\\s*:[^>]*-->",
	},
	"chapter": {
		"label": "Chapter",
		"group": "show",
		"blurb": "A chapter of the video begins at the word after it, by this name: listed under the video where it is uploaded.",
		"before": "<!-- chapter: ", "fill": "The way down", "after": " -->", "line": "own",
		"modes": ["script"],
		"pattern": "<!--\\s*chapter\\s*:\\s*[\\s\\S]*?\\s*-->",
	},
	"move": {
		"label": "The show moves on",
		"group": "show",
		"blurb": "Where the show goes to its next beat, card or throw (work 3, draw 2, spread), under the words after it. The show writes these as it is made, and each stands where it is.",
		"before": "<!-- table: ", "fill": "work 3", "after": " -->", "line": "own",
		"modes": ["script"], "stands": true,
		"pattern": "<!--\\s*table\\s*:[^>]*-->",
	},
	"hands": {
		"label": "What the hands do",
		"group": "show",
		"blurb": "The hands rub, brush, scratch, tap, scrape, knock, cup, show or swirl something, beginning at the word after it: what (a thing on the set), where round the listener (left, right, front, back), then how - slow or fast, soft or firm, which hand, a tool, and for how many seconds.",
		"before": "<!-- ", "fill": "brush: lens, front, slow, soft, 14", "after": " -->", "line": "",
		"modes": ["script"], "parts": ["hands"],
		"pattern": "<!--\\s*(?:rub|brush|scratch|tap|scrape|knock|cup|show|swirl)\\s*:[^>]*-->",
	},
	"passage": {
		"label": "Read from the book",
		"group": "show",
		"blurb": "What the reader does with the book: open turns to a passage, read begins reading it aloud and /read ends that, turn goes a leaf forward or back, mark leaves a mark at it.",
		"before": "<!-- open: ", "fill": "Psalms 55:16-18", "after": " -->", "line": "own",
		"modes": ["script"], "parts": ["passages"],
		"pattern": "<!--\\s*/?\\s*(?:open|read|turn|mark)\\b[^>]*-->",
	},
	"note": {
		"label": "Note to self",
		"group": "notes",
		"blurb": "Any other HTML comment is an authoring note: never spoken, never printed.",
		"before": "<!-- ", "fill": "a note to yourself", "after": " -->", "line": "",
		"modes": ["generative", "table", "song", "book", "chapter", "paper", "script"],
		"blurbs": {"paper": "Any other HTML comment is a note to yourself: never printed, and no word of the count.",
			"book": "Any other HTML comment is a note to yourself: the book never prints the brief, nor this.",
			"chapter": "Any other HTML comment is a note to yourself: never printed.",
			"table": "Any other HTML comment is a note to yourself: taken out of the brief before any agent is handed it.",
			"song": "Any other HTML comment is a note to yourself: never sung, however many lines it runs over."},
		"pattern": Manuscript.COMMENT,
	},
}

## Palette sections, in order, with the color [ScriptHighlighter] gives their marks.
const GROUPS := {
	"voices": {"label": "Voices", "color": Color(0.98, 0.72, 0.35)},
	"timing": {"label": "Timing", "color": Color(0.55, 0.85, 0.95)},
	"pictures": {"label": "Pictures", "color": Color(0.75, 0.62, 1.0)},
	"pronunciation": {"label": "Pronunciation", "color": Color(0.55, 0.95, 0.6)},
	"text": {"label": "Text", "color": Color(1.0, 0.6, 0.75)},
	"typography": {"label": "Typography", "color": Color(0.95, 0.9, 0.6)},
	"show": {"label": "The show", "color": Color(0.62, 0.78, 1.0)},
	"tablet": {"label": "Tablet", "color": Color(0.5, 0.75, 1.0)},
	"deck": {"label": "The deck", "color": Color(0.98, 0.62, 0.5)},
	"letter": {"label": "Letter", "color": Color(0.72, 0.9, 0.55)},
	"dispatch": {"label": "Dispatch desk", "color": Color(0.5, 0.95, 0.72)},
	"notes": {"label": "Notes", "color": Color(0.6, 0.6, 0.66)},
	"song": {"label": "Song", "color": Color(0.95, 0.55, 0.85)},
}


## The keys a panel honors, in registry order. [param parts], where given (an Array): the parts of the format it is shown in, and
## a mark only other parts read is left out.
static func for_mode(mode: String, parts: Variant = null) -> PackedStringArray:
	var out := PackedStringArray()
	for k: Variant in REGISTRY:
		var row: Dictionary = REGISTRY[k]
		if not (row["modes"] as Array).has(mode):
			continue
		var by: Array = row.get("parts", []) if mode == "script" else []
		if by.is_empty() or parts == null or by.any(func(p: String) -> bool: return (parts as Array).has(p)):
			out.append(k)
	return out


## What a mark does in the panel [param mode]: its own words for that panel (`blurbs`) where the
## mark means something else there, the registry's otherwise.
static func blurb(key: String, mode := "") -> String:
	var e: Dictionary = REGISTRY[key]
	return String((e.get("blurbs", {}) as Dictionary).get(mode, e["blurb"]))


## The highlight color of a mark.
static func color_of(key: String) -> Color:
	return GROUPS[REGISTRY[key]["group"]]["color"]


## The mark's text with [param fill] (the example when empty).
static func example(key: String, fill := "") -> String:
	var e: Dictionary = REGISTRY[key]
	return String(e["before"]) + (fill if not fill.is_empty() else String(e["fill"])) \
		+ String(e["after"])


## Insert a mark at the caret of [param te], as the palette does. A selection becomes the fill (select a name and press
## Speaker cue, and it is that speaker's cue), except for a mark with no fill, which goes after the selection. Whatever
## ends up in the fill is left selected, so the example is replaced by typing. One undo step. [param value] fills the
## mark outright (a known speaker's name), and is then left unselected.
static func insert(te: TextEdit, key: String, value := "") -> void:
	var e: Dictionary = REGISTRY[key]
	var before := String(e["before"])
	var after := String(e["after"])
	var fill := String(e["fill"]) if value.is_empty() else value
	var where := String(e["line"])
	te.begin_complex_operation()
	if te.has_selection():
		var sel := te.get_selected_text()
		if fill.is_empty() or not value.is_empty() or sel.contains("\n"):
			te.set_caret_line(te.get_selection_to_line())
			te.set_caret_column(te.get_selection_to_column())
			te.deselect()
		else:
			fill = sel
			te.delete_selection()
	var line := te.get_caret_line()
	var col := te.get_caret_column()
	var text := te.get_line(line)
	if where == "start":
		col = 0
	elif where == "own":
		if not text.substr(0, col).strip_edges().is_empty():
			before = "\n" + before
		if not text.substr(col).strip_edges().is_empty():
			after += "\n"
	te.set_caret_line(line)
	te.set_caret_column(col)
	te.insert_text_at_caret(before)
	var l0 := te.get_caret_line()
	var c0 := te.get_caret_column()
	te.insert_text_at_caret(fill)
	var l1 := te.get_caret_line()
	var c1 := te.get_caret_column()
	te.insert_text_at_caret(after)
	if not fill.is_empty() and value.is_empty():
		te.select(l0, c0, l1, c1)
	te.end_complex_operation()
