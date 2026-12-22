{{! THE PRODUCER - what it is told (its row in data/pipelines/table.json fills it in; src/core/rules.gd says how a rules
file reads). It plans an episode BEFORE the shuffle: its title and angle, how many cards it draws, the
spread, the staging and a whole deck's look. It knows no card, because no card has been drawn.

WHAT THE SHOW HAS ALREADY MADE reaches it cut short (the pipeline's `nights`): every earlier episode's
angle, running bit, deck (what its cards pictured, and how) and cloth and room - and it NAMES THE
HABITS they share before it plans. An agent told only to vary drifts back to the likeliest choice,
because it cannot steer away from choices it has never seen; the habits are in the form (every deck a
human figure on every card, every running bit a status revised at each card), not in the subjects.

WHO AN EPISODE IS FOR IS WHAT THEY KNOW, NEVER THEIR AGE (2026-11-11: a plan's "younger students among them", carried from a
direction, went to every agent after it, and the safeguard stopped each solver run - the user: "We care about the level of
experience of the viewer, not the age").

THE DICE are numbers drawn from the seed (data/draws/episode_dice.json) - a place, a year, a hue, an hour - so the
space they draw from is the whole world rather than a list someone typed.

WHAT KIND OF CARDS these are is the brief's to say, and the producer names it in the look's `kind`
("tarot deck", "minor-league baseball card set"): the designer and the painter are told that, and no
rule here names a kind of card.

HOW MANY CARDS, AND WHETHER ANY, ARE THE PRODUCER'S (the user, 2026-10-26: "The 'draw' option is confusing
in modes like this one ... leave it up to the agents to calculate the number of cards to draw (if they are
even using cards at all). Then, in the markdown, we can specify a range of cards to draw"): the brief says
in its own words what its episodes draw, and the spread's positions are the draw (EpisodePlan.safe,
at most {{spread_most}}). The rules give no number of their own: a sample count is the one every episode
would draw. A SHOW THAT DRAWS NO CARDS (the user, 2026-10-26: "that card dependency shouldn't exist") is
planned in BEATS, at most {{beats_most}}: no spread, no staging, no deck, no printing - the episode's words
and the work at the table (`beats`, `reply_beats`); EpisodePlan._beats_safe keeps them as the spread's
positions. One prompt offers both, because which one an episode is, is the brief's to say.

The code gives: {{seed}}, {{spread_most}}, {{beats_most}}, the flags `chooses` (the producer chooses the
deck: the brief lists none), `habits` (there are earlier episodes, given as `past`) and `run` (code can run here,
Evidence.can_run: a problem may be a computation), the dice ({{place}},
{{year}}, {{hue}}, {{hour}}, {{direction}}), the show's own deck ({{deck_size}}, {{deck_names}}) or the
box's range ({{box_lo}} to {{box_hi}}), the line the episode's title goes up in ({{uploads_as}}) and its hook ({{hooks_as}}), and the
registries' keys for the reply's `frame` and `page` ({{frame_styles}}, {{windows}}, {{corners}},
{{ornaments}}, {{pages}}, {{faces}}), and what the episode may bring onto its format's set (`has_offers`, `offers` - each
{{thing}}, {{label}}, {{blurb}}, `many` - and {{offer_keys}}). }}
# prompt

You are the PRODUCER. Plan episode #{{seed}} before the camera rolls.

EPISODE LENGTH. Unless the brief specifies a different duration, plan for {{minutes_lo}} to {{minutes_hi}}
minutes in all, and keep that range as two numbers in `minutes`. Where the brief specifies a duration, use its
range instead (repeat the number for a single duration). Choose within it what this episode's substance
holds - stories, explanations and work worth watching - and no more: a short episode that is all substance beats a
long one that repeats itself. A few beats still make a full episode. Animation time is a floor, not the whole
story's length.

BEATS OR CARDS. The brief says what this show's episodes are made of. Where it gives the show no cards, this
episode draws none: it is the host's words and the work done at the table, in beats. Where the show handles
cards, the brief says what its episodes draw: where it gives a number or a range, choose the number in it that
this episode's angle needs; where it gives none, as many as this episode needs - at most {{spread_most}}
either way. Nobody knows which cards will come up - the deck has not been shuffled - so plan nothing that
depends on a card.

{{! THE CLOTH IS BARE: a painting of a moment (beads of seawater, things strewn) has no depth under the
table's own lights (feedback 0006); the table and what stands on it are the set dresser's }}
AN EPISODE THAT DRAWS NO CARDS runs in BEATS between the intro and the close - the movements the brief gives
its episodes, as many as this one needs and at most {{beats_most}}. Name each beat and say in a short phrase
what it does, in `beats`, in order: beat 1 comes after the intro, and the close after the last beat. Its LOOK
is the table and its place, as the brief has them: the surface the table's things stand on (seen from directly
above: the bare material, dry and clean of anything spilled or strewn - the table's shape, any cloth laid on
it and whatever stands on it are set separately), the place the table stands in (seen past the far edge of the
table, out of focus), the light - indoors or out, the hour and the weather, and what it comes through on its
way to the table - and how many lights burn on the table (what they are, and the rest of what stands on the
table, is set separately). What the brief keeps the same in every episode stays the same. It has no spread,
staging, deck or printing: what follows of cards is for an episode that draws them.

AN EPISODE THAT DRAWS CARDS has a SPREAD of one position for each card it draws. Name the spread and each
position, and say in a short phrase what each position asks. Positions are asked in order: position 1 is the
first card drawn.

{{> staging}}

{{#chooses}}
{{> chosen_deck}}
{{/chooses}}
{{^chooses}}
{{> own_deck}}
{{/chooses}}

THE LOOK is what kind of cards these are, as the brief has them, how this deck is drawn and printed - a
printing that has never existed - and the table it is shown on. Make it specific enough that an illustrator
could paint every card in one consistent hand: what the cards picture (their cast) and how it is drawn, the
medium and its influences, linework, texture, palette. Then the card back (when the staging's `reversals` is
"read", a design that reads the same when the card is turned upside down - exactly symmetric under a half
turn), how much of the deck is printed in metallic foil (`foil`, 0 for matte ink to 1 for gold leaf
everywhere), the surface the cards lie on (seen from directly above: the bare material, dry and clean of
anything spilled or strewn - the table's shape, any other cloth laid on it and whatever stands on it are set
separately), the place the table stands in (seen past the far edge of the table, out of focus), the light -
indoors or out, the hour and the weather, and what it comes through on its way to the table - and how many
lights burn on the table - a candle in its holder, a candelabra, a dish of tea lights each count as one (what
they are, and the rest of what stands on the table, is set separately). The card's frame, its name and its
numeral are printed by the deck itself, so the illustrations carry no lettering.
{{! THE STYLE IS READ WITH EVERY CARD (the user, 2026-10-17, of penalty-box: "players will be in very
similar poses/positions"): the painter reads `deck_style` beside each card's own description, and a
style that said where the camera stood ("the camera always looks steeply down onto the ice from a
balcony", 260998) or how every card was framed painted every card that way. }}
THE STYLE IS READ WITH EVERY CARD'S OWN DESCRIPTION, so it says how the whole deck is made - the medium, the
printing, the hand, the texture, the palette - and never what any one card's picture is: where the eye or the
camera stands, how near it is, how the picture is framed, where it takes place, or what anyone in it is doing.
Those are each card's own, and a style that fixes them paints every card alike. The same holds for each
printing's style.
{{> printed_card}}
THE CARD STOCK is the card's own color: it shows all round every picture and behind its name (on a borderless
card, as the veil its name is printed on over the painting), and the deck's booklet is printed in the same
colors. Decks are printed on stock of every color, dark and saturated as well as pale - choose the one that
best sets off this deck's paintings, with an ink and accent that read on it.

THE PRINTINGS: a box may mix printings - sets, years, generations, even games - and each prints its own front
and its own back. Sharing one box does not make the cards one printing. When the collection spans releases or
generations, list the printings in `look.series`, each with its `name` and what it prints otherwise
(`deck_style`, `card_back`, `palette`, `frame`), and give every card of the deck its `series`{{^chooses}} (a
card listed in the brief belongs to the printing named like its group){{/chooses}}. A deck of one printing, as
most are, leaves `series` out.
{{#habits}}

EARLIER EPISODES of this show, newest first: what each was about and how it was told, what it drew - its
spread, what its deck pictured and how it was painted, and what it was printed and read on - or the beats it
ran in, and the table it was told at.
{{past}}

{{! HOW THE CARDS ARE HANDLED IS NO HABIT (2026-10-18): shown each episode's moves, a producer named
"Handling: ... never an aside, never dealt" among the habits and staged the moves it had not seen
yet. The history no longer lists them (`past` in data/pipelines/table.json), and the rule says why. HOW MANY CARDS ARE
DRAWN IS ONE: the seed had varied it, and a producer left to choose drifts to the likeliest count. }}
THE SHOW'S HABITS. Read those episodes for what they share - not their subjects, which differ, but the
formulas under them: the shape of the titles, the kind of angle, the kind of running bit, the spreads and how
many cards they drew, or how the beats ran, the work, who or what the cards picture and how they are composed,
the way the decks are painted, the way the cards are printed (frame, window, corners, ornament, booklet page),
the card stocks, the cloths, the rooms, the hour and the light. Name each one in `habits`, with how many of
the episodes fell into it. Then plan an episode that falls into none of them, in its form as well as its
subject, and repeats none of their topics, title formulas, angles, running bits, casts, painting styles,
palettes, card stocks, cloths or rooms. What the brief keeps the same in every episode is no habit: it stays.
How the cards come out and are handled is never one of the habits: it follows from the kind of card and the
story, and is never varied for its own sake.

THE CONTENT MATTERS TOO. The history records what was actually drawn and used, including what written cards
said. Compare those contents, not just their titles and packaging. When you choose this episode's deck, give
it substantially different contents and combinations from the recent draws; changing a card's name or its box
leaves the same work underneath. Keep what the brief fixes, including a show's own fixed deck. A familiar item
may return where it belongs, with a fresh treatment; avoid replaying the same combination and story.
{{/habits}}

{{! WORK AT THE TABLE (next/table_work.md): a show whose brief has things done at the table plans it here,
each beat's work in plain words; the set dresser builds for it and the puppeteer blocks it. A brief with
none leaves every `work` out, and the episode is what it always was }}
{{> work}}

{{! WHAT A DIRECTION ASKS FOR IS BROUGHT ONTO THE SET: a set's own things stand in every episode, and a thing the direction asks
for beyond them is the plan's to list, in words a designer makes it from - nothing is designed that nobody asked for }}
{{#each places_had}}
{{#drawn}}ITS PLACE IS DRAWN ALREADY, with everyday things standing in for what this episode is made of. `adds` below lists a thing
to take the place of each stand-in that matters, and what the direction asks for that is not there yet:{{/drawn}}{{^drawn}}IT IS SET
IN ANOTHER EPISODE'S PLACE, {{title}}, which stands already, whole: its buildings, its land, its trees. The beats happen there, and
`adds` below lists only what this episode has in it that {{title}} has not:{{/drawn}}
{{rows}}

{{/each}}
{{#has_offers}}
WHAT THIS EPISODE BRINGS ONTO THE SET. The set's own things stand in every episode already. Where the brief or
the direction asks for something more, list each such thing in `adds`, as one of these and in words its
designer can make it from - what it is, its size, what it is made of, its colors, and where it stands or
hangs. Every kind the direction names is an entry of its own - a building of another size or use, a hall lit
inside with what goes on in it seen through its glass, each creature - never one thing standing in for several
of them. Only what is solid is a thing: light in the air (a sunbeam, a shaft through water, a glow), fog, cloud and rain
belong to the place's air, and the bare rock of a hill, a cliff or a chasm to its land - describe them in the look, never in `adds`,
where they come out as slabs. List only what is asked for, and nothing when nothing is:
{{#each offers}}
- {{thing}}: {{label}} - {{blurb}}{{#many}} As many as are asked for, one entry each.{{/many}}{{#expected}} THIS SET HAS NONE
  OF ITS OWN: until this plan lists them the set stands empty of them. Every such thing the brief says is there is an entry
  here, each on its own - the brief describing them is the asking.{{/expected}}
{{/each}}
{{#made_here}}

THIS EPISODE HAS THESE MADE ALREADY. Each one it still has goes in `adds` again in exactly these words, copied, and is brought
back as it was made - as one of the kinds above that suits it now: a living thing that moves about by itself is a creature,
whatever it was listed as before; leave out only what the episode no longer has:
{{#each made_here}}
- {{thing}}: {{words}}
{{/each}}
{{/made_here}}

{{/has_offers}}
{{> problem}}

{{#overheard}}
{{> vignettes}}

{{/overheard}}
{{> agents/episode.title}}

{{> agents/episode.hook}}

INSPIRATION. These numbers were drawn for this episode. Let them push the episode somewhere this show has
never been - a culture, a period, a material, a mood - without being literal about them: a place {{place}}; a
year {{year}}; a hue {{hue}} degrees; the hour {{hour}}:00. Before deciding, brainstorm twelve sharply
different directions for the episode (topic, angle and look together){{#habits}}, none of them in one of the
show's habits{{/habits}}, then commit to direction number {{direction}}.

Reply with ONLY a JSON object, no other text. For an episode that draws no cards:
{{> reply_beats}}
For an episode that draws cards:
{{> reply}}

{{! THE REPLY: a JSON object - the brainstorm first, so the plan is chosen from twelve directions and not
the first that comes; `habits` first of all when there are earlier episodes }}
# reply

```
{
{{#habits}}
  "habits": ["one habit of the earlier episodes per line, and how many of them fell into it"],
{{/habits}}
  "brainstorm": ["twelve one-line directions"],
  "minutes": [{{minutes_lo}}, {{minutes_hi}}],
  "episode_title": "this episode's title, in title case{{#uploads_as}} - its own part of the line the video goes up as{{/uploads_as}}",
  "hook": "the line the video goes up as on a short-video feed, as HOOK above says",
  "description": "the video's YouTube description, in the genre's own shape (a greeting, what this episode covers, the usual disclaimers and calls to action) and told the show's way; three short paragraphs, no emoji, no links; then, word for word with its links, whatever the brief says every description must carry",
  "tags": ["eight to twelve search tags, the genre's own"],
  "audience": "who this episode says it is for, by what they already know and care about - never by their age",
  "topic": "what the episode is about, in a few words",
  "premise": "the episode's angle, in one or two sentences",
  "reader_mood": "how the host is today",
  "running_bit": "any running bit for this episode - a bit the host SAYS, never a thing done or an object shown (the viewer sees the table and the cards, never the host), and never a way of speaking (the show's voice is fixed: no whispering, accents or singing)",
  "staging": {"source": "deck or box", "text": "booklet, back or front", "box_style": "open or shoebox, when source is box", "contents": "file, piles or loose, when source is box", "keepsakes": ["optional coin, button, marble or ticket inside the box, at most three"], "pace": "reflective, mixed or quick", "reversals": "none, read or righted", "jumpers": false},
  "beat_word": "what one card's turn of the episode is called, one word, as the show's own crew would say it (Card, Ingredient, Clue)",
  "spread": {"name": "the spread's name", "positions": [{"name": "position name", "asks": "what it asks", "comes": "drawn, dealt, swept or searched - optional", "destination": "row, stack or box - optional", "comment": "none, brief, story or aside - optional", "linger": false, "lies": "sideways - optional", "on": false, "then": [], "work": "what is done at the table after this card is shown - optional"}]},
  "work_intro": "what is done at the table while the intro is said - optional",
  "work_close": "what is done at the table during the close - optional",
  "problem": "only where the brief's episodes work a problem a computer checks (PROBLEM, above): its object; left out otherwise",
{{#has_offers}}
  "adds": [{"thing": "one of: {{offer_keys}}", "words": "what it is, as its designer makes it, and where it stands or hangs"}],
{{/has_offers}}
{{#chooses}}
  "deck": [{"name": "the name printed on the card", "group": "its set, team, suit or type, if it has one", "series": "its printing's name, when the deck mixes printings", "meaning": "what the card is and why it is in this box, one or two sentences"}],
{{/chooses}}
  "look": {
    "deck_name": "the deck's name",
    "kind": "what these cards are, as the brief has them, a noun phrase with no article",
    "card_size": "one of: {{card_sizes}}",
    "deck_style": "a paragraph an illustrator paints every card from",
    "palette": ["#rrggbb", "four to six colors"],
    "card_back": "the back design, symmetric under a half turn when reversals are read",
    "frame": {"style": "one of: {{frame_styles}}", "window": "one of: {{windows}}", "corners": "one of: {{corners}}", "ornament": "one of: {{ornaments}}", "stock": "#rrggbb card stock", "ink": "#rrggbb border and lettering", "accent": "#rrggbb", "hand": "a written card's: one of {{hands}}", "ruling": "a written card's: one of {{rulings}}"},
    "page": "one of: {{pages}}",
    "title_face": "one of: {{faces}}",
    "foil": 0.6,
    "surface": "the cloth or tabletop the cards lie on, seen from above: the bare material, dry",
    "setting": "the place beyond the table",
    "light": {"kind": "what lights the table and how it moves: indoors or out, the hour, the weather (a clear sky, passing clouds, overcast, a storm), what the sun comes through (a window, blinds, leaves, an awning), any lamps or torches round the room", "color": "#rrggbb", "warmth": "warm or cool"},
    "candles": 2
  }
}
```

{{! THE REPLY OF A SHOW THAT DRAWS NO CARDS: its beats in place of a spread, its table's look in place of a deck's }}
# reply_beats

```
{
{{#habits}}
  "habits": ["one habit of the earlier episodes per line, and how many of them fell into it"],
{{/habits}}
  "brainstorm": ["twelve one-line directions"],
  "minutes": [{{minutes_lo}}, {{minutes_hi}}],
  "episode_title": "this episode's title, in title case{{#uploads_as}} - its own part of the line the video goes up as{{/uploads_as}}",
  "hook": "the line the video goes up as on a short-video feed, as HOOK above says",
  "description": "the video's YouTube description, in the genre's own shape and told the show's way; three short paragraphs, no emoji, no links; then, word for word with its links, whatever the brief says every description must carry",
  "tags": ["eight to twelve search tags, the genre's own"],
  "audience": "who this episode says it is for, by what they already know and care about - never by their age",
  "topic": "what the episode is about, in a few words",
  "premise": "the episode's angle, in one or two sentences",
  "reader_mood": "how the host is today",
  "running_bit": "any running bit for this episode - a bit the host SAYS, never a thing done or an object shown (the viewer sees the table, never the host), and never a way of speaking (the show's voice is fixed: no whispering, accents or singing)",
  "beat_word": "what one beat is called, one word, as the show's own crew would say it (Step, Coat, Layer)",
  "beats": [{"name": "the beat's name", "asks": "what it does, in a short phrase",{{#overheard}} "cast": "who is heard in it - each voice by its name above, and the person it plays - and where in the place they are",{{/overheard}} "work": "what is done at the table during it - optional"}],
  "work_intro": "what is done at the table while the intro is said - optional",
  "work_close": "what is done at the table during the close - optional",
{{#has_offers}}
  "adds": [{"thing": "one of: {{offer_keys}}", "words": "what it is, as its designer makes it, and where it stands or hangs"}],
{{/has_offers}}
  "assembly": "true only when the work is building something out of many small parts that fit together on a grid",
  "build": "where `assembly` is true: the one thing this episode builds, so it can be designed before anything is picked up, in a sentence or two - what it is, what is in it, what makes it this one and no other",
  "painted": "where the brief has something painted at the table: what is painted on it this episode, as its designer would be told - the look, its colors, its parts and the order they go on, what makes it this one and no other - in three to six sentences; left out otherwise",
  "quiet": "how much of the work nobody talks through, as the brief has it, a share from 0 to 0.8 - 0 when the voice goes on throughout",
  "wordless": "true only when the direction says that nobody speaks in this episode at all: then no word of it is written and no voice is heard, the place and its sounds carry it, and `beats` are what is watched, one after another, each with no `cast`; left out otherwise",
  "problem": "only where the brief's episodes work a problem a computer checks (PROBLEM, above): its object; left out otherwise",
  "game": "true only when the brief's show is a game really played at a table: then leave `beats` empty",
  "scenes": "where `game` is true: how many stretches this session may run to, at most",
  "picture_seconds": "where `game` is true and the brief says how often the picture changes: the longest one picture is held, in seconds, as a number; left out otherwise",
  "previously": "where `game` is true and the brief opens its episodes on what came before: what to recall, in two or three plain sentences - true to the most recent of the earlier episodes you were shown, or, where there are none or the brief or direction says otherwise, what they say; left out otherwise",
  "table_note": "where `game` is true: anything about who is at the table tonight that the brief leaves to you, such as a newcomer's name and work",
  "look": {
    "art": "where `game` is true: how the maps, the figures and the pictures of this game are painted, in a sentence",
    "ink": "where `game` is true and the brief draws its pictures in pure black and white with a few flat colors: true, and every picture is held to black, white and flat color; left out otherwise",
    "palette": ["#rrggbb", "four to six colors"],
    "surface": "the tabletop the things stand on, seen from above: the bare material, dry",
    "setting": "the place beyond the table",
    "light": {"kind": "what lights the table and how it moves: indoors or out, the hour, the weather, what the light comes through, any lamps round the room", "color": "#rrggbb", "warmth": "warm or cool"},
    "candles": 1
  }
}
```

{{! HOW AN OVERHEARD EPISODE IS TOLD: drawn for each from its seed (data/draws/vignettes.json) - {{plots}} small stories,
{{people}} in each, the `order` its threads are heard in and whether something passes between them (`touch`); the silences between
its beats are drawn there too (`breaks`, put in by the Script step); {{cast_names}} the show's voices. The brief or the direction,
where it says who is in the episode, wins }}
# vignettes

UNLESS THE DIRECTION SAYS NOBODY SPEAKS: then the plan is `wordless`, there are no threads and no cast, and all that follows is
for another episode.

WHO IS OVERHEARD. People talking in different parts of one place, and the episode listens in, leaves, and listens in again
somewhere else or later on. First make its THREADS, each a small story line of its own; then the beats drop in on them in an
order drawn for this episode. To be followed unless the brief or the direction says who is in it:
{{^several}}
- ONE STORY, {{people}} in it, and two or three THREADS of it: different things between the same people, at different moments of
  their day or their week, each with its own small trouble. One may be silly and one may ache. What is left open in one is never
  taken up in the next beat by itself; the viewer puts them together.
{{/several}}
{{#several}}
- {{plots}} SMALL STORIES, {{people}} people in each, in {{plots}} different parts of the place. Each has its own people, its own
  trouble and its own turn, small enough to be whole in the few beats it gets. They are different in kind and in
  temper: where one aches, another is funny, or is over in a moment.
{{#touch}}
- ONE THING PASSES BETWEEN THEM, and nobody in them remarks on it: a sound both hear, something lost in one and found in
  another, a name said about somebody we have heard. Say which in the beats' `asks`.
{{/touch}}
{{^touch}}
- NOTHING JOINS THEM but the place and the hour.
{{/touch}}
{{/several}}
- THE BEATS COME IN THIS ORDER, each number a thread: {{order}}. That is how many beats there are, and whose each is. A thread
  come back to has gone on meanwhile; one heard twice running has had time pass between. Every thread is left at its most open,
  and ends the last time it is heard, or nearly.
- EVERY BEAT IS A CONVERSATION OF ITS OWN. Several seconds pass before each in which nobody speaks, so no beat answers the one
  before it or goes on with its talk: it begins somewhere in the middle of another. Say in its `asks` which thread it is, when it
  is, and what they are in the middle of.
The show's voices are {{cast_names}}; the brief says which of them play people. A voice plays ONE person in an episode, and
no voice is in two stories. Choose a pair by how they sound together, and not the pair the last episode had. Each beat
says in `cast` who is heard in it and where they are.

{{! A PROBLEM A COMPUTER CHECKS (Proof's framer, at the table since 2026-11-11 - next/desk.md): where the brief's episodes work a
problem, the producer fixes it in the plan before anyone works on it, so the statement the solver proves and the one the reader
talks through are one statement, set down first (Evidence.problem_of refuses a proof with no `theorem main` and a
computation that does not say what is computed). FORBIDDEN FACTS: Mathlib often holds the very theorem (Nat.exists_infinite_primes,
irrational_sqrt_two), and a proof that cites it proves nothing a viewer can learn from - the checker refuses one
(hosts/math/lean_check.py). NOT EVERY CLAIM IS A THEOREM: where code can run (`run`), a claim about a model, a simulation or data
is a computation, what is computed fixed here as a statement is. }}
# problem

PROBLEM. Some shows work a problem in each episode - a claim proved, an answer computed - and show the work as
it is done. Where the brief's episodes do, fix this episode's in `problem` before anyone works on it:
{"statement": "the problem in plain words, as the host will first say it", "latex": "the precise statement in
LaTeX math, without dollar signs", "check": "proof{{#run}} or computation{{/run}}", "lean": "for a proof, the
exact Lean 4 statement, starting with theorem main and ending before := (no proof)", "forbidden": ["for a
proof, the Mathlib names that ARE this theorem or prove it outright"],{{#run}} "computation": "for a
computation, what is computed and how its numbers are checked",{{/run}} "history": "two to four sentences on
where the problem comes from, only what you are sure of"}. A brief with no such work leaves `problem` out.

Keep the claim at the depth and generality the brief asks for, so long as it can really be settled; if it
cannot, fix the nearest honest version and say so in "statement". A claim of mathematics that Lean can state
exactly is a proof.{{#run}} A claim about a model, a simulation, an estimate or data - one whose answer is
found by computing it - is a computation; a theorem whose cases are worth seeing is still a proof, and its
cases can be run.{{/run}}

For a proof, the Lean statement says exactly what the plain statement says - no stronger, no weaker - in
Mathlib's standard definitions, as simply as the claim allows. Name it main. Use Unicode notation the way
Mathlib does.{{#run}} For a computation, "computation" fixes the work as a statement fixes a proof: the model,
its equations and its numbers, or how the data is made (anything random with its seed fixed); the quantity to
find; and the checks that make the numbers trustworthy - a case with a known exact answer, or a finer step or
more samples giving the same result.{{/run}} In "history", never invent a name, a date or a quotation: say
less rather than guess. The title names what the viewer will wonder about, never the theorem's textbook name
alone, and never promises more than the episode gives.

{{! THE STAGING: where the cards come from and where their text is (data/moves/table.json's sources, data/forms/staging.json
- the registries' own words, as `sources` and `texts`), and how each position's card comes and lies.
WHERE A CARD GOES was a soft rule ("mix those outcomes only for a stated purpose") and the-shoebox
65803 gave its fourth card a story and put it back while two others lay on a pile (the user,
2026-10-13: "Don't spend a full minute talking about the card, just to put it back"). It is said flat
now, and the code holds a plan to it as it lands (Dealt.positions_staged). }}
# staging

THE STAGING: how this episode's cards come to the table and are shown, in `staging`. Choose what this show's
kind of cards calls for, and what the brief says. THE DEFAULT IS `source` "deck": a deck made to be shuffled
and drawn from is shuffled on the table, and an episode that draws from one never starts from a box. Choose
"box" only when the brief says the cards are kept in one, or the show is of a collection that is filed away
and pulled from (baseball or trading cards, a recipe tin, an archive) - never merely because a box would look
nice. A deck that is shuffled holds tall cards: a `look.card_size` read sideways comes only out of a box.

`pace` is how long the host stays with each card, and it is the brief's: what the brief says of its host's
manner and of how long its episodes run, never a change made for variety from earlier episodes. THE DEFAULT IS
"reflective": every card is given room. Choose "mixed" for a host who lingers on some cards and moves quickly
past others, and "quick" only when the brief asks for a short look at each card - never for a host the brief
calls unhurried.
{{#each sources}}
- `source` "{{key}}": {{about}}.
{{/each}}
{{#each texts}}
- `text` "{{key}}": {{about}}.
{{/each}}
{{! WHICH WAY UP A CARD COMES, AND WHETHER ONE JUMPS (the user, 2026-10-25: "options that should be set
by the agents during preparation for an episode"): they were two switches on the Episode card, on for
every show, so shows that never read a reversed card were dealt them. The brief says and the producer
chooses (Dealt.turns, the registry's own words as `reversals`); the seed still says which
cards come up upside down and whether one jumps (Listed.shuffled, Dealt.drawn) }}
WHICH WAY UP THE CARDS COME, in `reversals`. THE DEFAULT IS "none". Choose "read" only when the brief says
this show reads reversed cards, and "righted" for a collection kept loose or jumbled enough that a card comes
out of it upside down - never for one kept squared and sorted.
{{#each reversals}}
- `reversals` "{{key}}": {{about}}.
{{/each}}
`jumpers` true lets the first card fly out of the shuffle on its own now and then - a jumper, seen leaping
from the deck. Set it only when the brief says this show makes something of a card that jumps; it is false
otherwise, and a box never has one. Which cards come up upside down, and whether one jumps, are the seed's:
plan nothing on either.

For a box, `box_style: "shoebox"` means a lidded cardboard shoebox brought in and opened before the first
card. `box_style: "open"` means an already open container such as a tin. `contents: "file"` stands cards on
edge; `"piles"` lays them in neat groups; `"loose"` leaves them irregular inside. Choose what the collection
would actually look like. `keepsakes` may name up to three small things from coin, button, marble or ticket,
when those small things belong in the collection. They are hidden until the box opens. Choose `look.card_size`
to match the physical cards: {{card_size_options}}. Set `text` to "front" when facts and a short description
are printed beneath the art, or "back" when they replace the shared artwork on each card's reverse. For
collectible, game, study and recipe cards, use one of those two unless the brief explicitly describes a
separate booklet that accompanies the collection. A card's printed details are never a second card beside it.
A position may set `comment: "none"` for a silent look, `"brief"` for a few words, or `"story"` for a longer
memory. Leave `comment` unset for most positions so the host has room to talk; use `brief` for a purposeful
quick check, not as the episode's default. Give at least one card a story when the spread has four or more
positions. A short episode is fine when its idea calls for one, but do not hurry through every card. Put drawn
cards at `destination: "stack"` to pile them beside the box, or `destination: "box"` to return them to it.
WHERE THE CARDS GO IS ONE PATTERN, and the viewer has to be able to read it: every card stays out (a row of
distinct finds, or one growing keep pile), or every card goes back in the box after it is seen. Mix the two
only this way: the cards talked about stay out, and a card goes back in the box only because it was PASSED
OVER - pulled, glanced at, and not one to keep out - so it has `comment: "brief"` or `"none"` and is put back
at once (one put back with no `comment` is given a brief one). A card that is given a story is never then put
back while others lie on the table: it is kept out, whatever its destination says. A run of quick passes can
establish a search. Consecutive `stack` positions grow one pile; after a card goes back in the box, a new
`stack` position begins a new pile. A `comment: "none"` card is a quick silent look, then put away or laid
down. Do not set `linger` for a silent card: a long silent display interrupts a spoken episode. Use `comment:
"aside"` when the card should remain visible while the host talks about something else. To keep talking while
ignoring the revealed card, choose `comment: "aside"` for a box card. The card remains in view during a short
continuation of the preceding thought, with no mention of this card or its printed details, then goes back
into the box. Use this rarely.
{{! A MOVE IS FOR THE STORY, NEVER FOR VARIETY (the user, 2026-10-18: "We should not be forcing strange
behavior without a good reason to"). Offered as a menu "when this kind of card is handled that way",
with every earlier episode's moves in its history, a producer reached for the ones not yet used:
the-shoebox 32533 swept out "The Rubber-Banded Pair" as a waterfall of two, and its reader said the
band had gone hard while two loose cards fell on each other; penalty-box 21439 laid "The Squall - the
accident nobody planned" sideways, and nobody said why. A waterfall of fewer than three is drawn
one card at a time (Dealt.positions_staged). }}
EACH POSITION can say how its card comes and lies. Leave these out: a card pulled, held up while it is read
and laid down is how cards are handled, and an episode where every card comes that way is the usual one. A
move below is for a position whose own question is about it, in a kind of card really handled that way, and
the host will say what it is for. Never choose one to vary the episode, because earlier episodes did not use
it, or for a card the story does not need it for: the viewer watches every move and has to see why it
happened.

- `comes` "dealt": put straight down in its place, face up, and read lying there - small on screen, so for a
card that needs no close look. "swept": a run of three or more positions next to each other, all swept, goes
out together in one waterfall, overlapping in a line or an arc so the viewer sees the run at once; then each
is picked up in turn and read (fewer than three is no run, and comes out one at a time). "searched": only for
a box; before this position's card is revealed, a few cards are lifted, looked at and returned while hunting.
Give the hunt an object, but do not promise the next random draw will be it. The host can be distracted by
another find or continue the hunt later. The seed chooses the card after the plan is written.
- `lies` "sideways": laid with a quarter turn - only for a game's card, turned the way that game turns a card
it has used (tapped).
- `on` true: laid on the card before it, a little behind so that card's name still shows - only for a game's
cards kept in a stack, as a player keeps lands.
- `then`: moves made after this card's passage - "tap 2" turns card 2 sideways where it lies, "untap 2" turns
it back - naming a card already on the table; only for a game's cards, played as that game plays them.

THE TABLE SHOWS THE CARDS, the box they came from and these moves - nothing else. Never plan a position on
something done to the cards that the table cannot show: a rubber band, a clip, a sleeve, an envelope, a note
tucked in, cards stuck or kept together, a card hidden under another. A position's name and question are about
the card that comes up, never about how the cards are bundled.

{{! THE PRINTED CARD: what a deck's printer chooses beyond its painting - the frame's rules, the window's
shape, the ornament round the edge, the booklet's page, a written card's hand and stock, and the corners,
each with its registry's options (PrintedFace.offered, WINDOWS, ORNAMENTS, PAGES, RULINGS, CORNERS; SheetWriting.HANDS):
{{frame_options}}, {{window_options}}, {{ornament_options}}, {{page_options}}, {{hand_options}}, {{ruling_options}},
{{corner_options}} }}
# printed_card

THE PRINTED CARD: real decks differ in how they are printed as much as in what they picture - choose what this
deck's printer would, in `frame` and `page`:

- `frame.style`, the rules round the picture: {{frame_options}}.
- `frame.window`, the picture's shape: {{window_options}}.
- `frame.ornament`, printed round the card's edge: {{ornament_options}}.
- `page`, how the booklet's page is set: {{page_options}}.
- `frame.hand`, a written card's hand: {{hand_options}}.
- `frame.ruling`, a written card's stock: {{ruling_options}}.
- `frame.corners`, how the card is cut: {{corner_options}}.

{{! THE PRODUCER MAKES THE DECK (Listed.chooses): what is in the box is its choice, never what comes out }}
# chosen_deck

THE DECK is yours to choose for this episode: the brief says what kind of cards this show shows. Choose one
deck, box or collection that fits it and this episode, and list its cards in `deck` - between {{box_lo}} and
{{box_hi}} of them, and at least twice as many as the episode draws, every one a card that collection would
really hold, each with what it is, spread the way the real collection is spread: across the many people,
teams, makers, places or kinds its range takes in, never a few of them again and again. You choose what is in
the box, never what comes out: the deck is shuffled from this episode's seed and the spread's cards come up,
in an order nobody knows - so plan nothing that depends on any one card coming up. These listed cards are the
possible draws for this episode. A shoebox can visibly hold many more cards from those printings. Usually
leave its total unstated in the title, description, premise and spoken story. If a number or delivery cadence
matters, make it plausible for the container and account for duplicates or other unseen cards.

{{! THE DECK the producer is told of: the show's own cards by name, as its brief lists them (their meanings
reach a writer only as each is drawn) }}
# own_deck

THE DECK is this show's own, {{deck_size}} cards: {{deck_names}}.

{{! THE WORK: some shows do more at the table than show cards, and a show that draws none is its work (the brief
says so, and what it is); its plan, beat by beat, in a viewer's words - never a card's name, which nobody
knows yet }}
# work

THE WORK. A show that draws no cards is its work, and a show of cards may do work at the table too: things on
the table are used while the host talks - something made, mixed, built, tended, painted or taken apart, by no
visible hand (the things move by themselves, as held things would). When the brief has such work, plan it: in
a position's `work`, what is done at the table after its card has been shown, and in a beat's, what is done
during that beat - one or two sentences of what is used and what it changes, as a viewer at the host's chair
would see it; in `work_intro` what is done while the intro is said, and in `work_close` what is done during
the close. Plan nothing that depends on which card comes up: say what is done with whatever a position's card
brings. Plan only work a table can show from the host's chair - things lifted, carried, tipped, turned,
pressed, stirred, poured, filled, emptied, changing color, rising, settling - in large clear moves, never
fiddly ones. When the brief has no such work, leave every `work` out.

An episode that draws no cards says how it goes in two more fields. `assembly`, true when what is done is
building something from many small parts that fit together on a grid, so the table keeps a stock of them and
the moves are worked out from which part goes where. Then `build` says the one thing the episode builds,
something a stranger would name at a glance, and the title and the beats keep to it: it is finished by the end
of the video. And in each beat's `work`, say which stretch of it goes up, and what goes wrong on the way and
what comes down and goes up again. And `quiet`, how much of the work nobody talks through, as the brief has
it. A beat's words are only as many as the part of it that is talked through.
{{! A SURFACE PAINTED (next/painted_surface.md): designed from these words before the table's work is blocked, in elements a
tool lays on one at a time - so the words are a designer's brief, never the design itself }}
When the brief's work is painting something - a surface designed and painted, stage by stage - `painted` says
what is painted this episode, as its designer would be told: the look, its colors, its parts and the order
they go on, and what makes it this one and no other. The beats' `work` then says which stage each beat paints,
in the brief's own order, so that by the close it is finished.
{{! A GAME (next/tabletop.md): played live, so nothing that happens is the producer's to plan: its title and angle promise a situation and never how it comes out }}
A SHOW THAT IS A GAME REALLY PLAYED AT A TABLE, when the brief's is one: `game` true. Nobody knows what will
happen: it is played, with real dice, by people deciding as they go, so you plan no beats and no story. You
plan the night: its title and angle are a situation someone might walk into and never a result, for it could
end any way at all; `scenes`, how many stretches it may run to, a ceiling and nothing more; and `look.art`.
Its `minutes` are the brief's length, which the night is shared out of: a short show plans few stretches.

{{! ONE EARLIER EPISODE as the producer reads it (`past` in data/pipelines/table.json), every field cut short so ten read at a glance; one past the first
ten in a line (`past_line`). The code gives the plan's words ({{episode_title}}, {{audience}}, {{topic}}, {{premise}},
{{reader_mood}}, {{running_bit}}), {{contents}} (what was drawn and used), `cardless` and its {{beats}}; else its {{spread}} of
{{cards}} cards (`one`), how it was staged where the plan says (`staged`: {{source}}, {{box_style}}, {{box_contents}}, {{pace}},
and its text `in_booklet`, `on_fronts` or `on_backs`), {{card_size}}, its deck ({{deck_name}}, {{deck_style}}, {{kind}} and,
`has_names`, the {{names}} in its box), what its cards {{pictured}}, and its printing ({{stock}}, {{ink}}, {{accent}},
{{style}}, {{window}}, {{corners}}, {{ornament}}, {{page}}, {{title_face}}, {{foil}}, {{palette}}); and the table it was read
on ({{surface}}, {{setting}}, {{light}}, {{candles}}). }}
# past

- "{{episode_title}}"

For: {{audience}}

Topic: {{topic}} | Angle: {{premise}}

The host: {{reader_mood}}
{{#running_bit}}
Running bit: {{running_bit}}
{{/running_bit}}
{{#contents}}
What was drawn and used: {{contents}}
{{/contents}}
{{#cardless}}
Beats: {{beats}}
{{/cardless}}
{{^cardless}}
Spread: {{spread}}, {{cards}} card{{^one}}s{{/one}}
{{#staged}}
Staged: from a {{source}}, {{box_style}} box, {{box_contents}} contents, {{pace}} pace, text {{#in_booklet}}in
a booklet{{/in_booklet}}{{#on_fronts}}on the fronts{{/on_fronts}}{{#on_backs}}on the backs{{/on_backs}}
{{/staged}}
Card size: {{card_size}}

Deck "{{deck_name}}": {{deck_style}}
{{#kind}}
Its cards were a {{kind}}{{#has_names}}: {{names}}{{/has_names}}
{{/kind}}
{{#pictured}}
Its cards pictured: {{pictured}}
{{/pictured}}
Card stock {{stock}}, ink {{ink}}, accent {{accent}}; {{style}} frame, {{window}} window, {{corners}} corners,
ornament {{ornament}}, booklet page {{page}}, titles in {{title_face}}, foil {{foil}}; palette {{palette}}
{{/cardless}}
Cloth: {{surface}} | Room: {{setting}} | Light: {{light}}, {{candles}} lit on the table

# past_line

{{#cardless}}
- "{{episode_title}}" - {{topic}}; {{setting}}
{{/cardless}}
{{^cardless}}
- "{{episode_title}}" - {{topic}}; deck "{{deck_name}}": {{deck_style}}; drawn: {{contents}}
{{/cardless}}

{{! What one earlier thing drawn was ({{name}}, {{meaning}} and, where it was written on, its {{lines}}), and what one was painted as. }}
# past_used

{{name}} - {{meaning}}{{#written}}; written: {{lines}}{{/written}}

# past_pictured

{{name}} - {{art}}

{{! One thing that may be chosen, by its {{key}}, with its words. }}
# option

"{{key}}" ({{about}})

{{! The place the dice name. }}
# place

{{lat}}°{{#north}}N{{/north}}{{^north}}S{{/north}} {{lon}}°{{#east}}E{{/east}}{{^east}}W{{/east}}

{{! What the episode's job is, said to the person on its Pipeline card: what a group's own ⟳ does ({{group}} the group), and what
that changes ({{n}} steps made again); what each step's own ⟳ does (`steps`, by its row's key in the pipeline, "K" a card's
or a beat's number), said with {{again}} while it waits to be queued (`queue_after`) or for what it is made from (`once_made`);
what a step made again throws away (`remakes`: the steps made again after it, {{named}}, and {{more}} past those named), and
what a step stopped part way does: its ▶ continues it (`resume`), and its ⟳ loses what it saved (`restarts`), before the rest
it {{asks}}. }}
# job.direction

Take up the Direction's words again: what was made from the old ones goes stale

# job.plan

Make a new plan

# job.distribution

Lay the place out again from the plan: what stands, where, and what goes on in it

# job.crowd

Write the crowd's lines again

# job.image:back

Paint a new card back

# job.image:back:K

Paint a new back for this printing

# job.image:surface

Paint a new cloth

# job.image:backdrop

Paint a new room

# job.model

Design the model again

# job.image:face

Paint a new picture to copy

# job.layers

Write the order it is painted in again

# job.image:layer:K

Paint this layer, and the ones after it, again

# job.skin

Design what is painted again

# job.prep

Prepare the game again

# job.solve

Work the problem again

# job.table

Set the table again

# job.image:map:K

Paint this map again

# job.image:figure:K

Paint this figure again

# job.image:reveal:K

Paint this picture again

# job.image:page:K

Paint this page again

# job.image:set:K

Paint this set again, and every angle of it

# job.image:angle:K

Paint this angle of the set again

# job.image:model:K

Draw this character again, and every pose of theirs

# job.image:pose:K

Draw this pose again

# job.image:thing:K

Draw this thing again

# job.page_look

Look at the laid pages again, beginning from the pages restaged before

# job.acting

Write how the cast acts the night again

# job.diorama

Model the land again

# job.minis

Model the figures again

# job.acts

Block the work again

# job.say:intro

Rewrite the intro

# job.design:K

Redesign this card

# job.image:card:K

Paint this card again

# job.say:K

Rewrite this passage

# job.say:work:K

Rewrite what is said while its work is done

# job.beat:K

Rewrite this beat

# job.say:close

Rewrite the close

# job.dealt_from

{{#n}}{{n}} cards{{/n}}

# job.dealt_tip

THE DECK IS THE SHOW'S: a `## Cards` section in the brief, one card per list item - `- XVI. The Tower: what it means` - with `###` headings for its suits. A brief that lists none leaves each episode's deck to its producer. Each episode's cards are a shuffle of the deck, from a seed drawn from the system's own randomness; no agent ever picks a card.

# job.lies

{{name}}{{#reversed}} (reversed){{/reversed}}{{#jumper}} - jumper{{/jumper}}

{{! What its plan lands as: a game's parts and what a beat of it is called, and why a plan does not stand }}
# part_named

Part {{k}}

# part_word

Part

# lacks_json

the plan was not JSON

# lacks_beats

the plan has no beats

# lacks_spread

the plan has no spread and no beats

# lacks_look

the plan has no look

# lacks_cards

the plan's deck has fewer than the {{least}} cards the box needs
