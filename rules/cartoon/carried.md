{{! WHAT A CHARACTER CARRIES - read from what is written of a character, so every guide painted over its stand-in shows each thing
it carries or wears where it is, on its side and pointing its way (CarriedKit, data/figures/carried.json).

`read` is the writer's. The code gives {{name}}, {{words}}, {{things}} (the list: each thing's key and its `what`), {{heads}}
and {{most}}. `what` and `told` say each data/figures/carried.json row, the one its key flags: `what` the writer is told it
is, `told` how a painter is told it is worn, with {{side}} (left or right) and {{head}}. `guide` is said to every painter whose guide carries them, with
{{carried}} the kit as `told` says each, a line a thing; `turnaround` is what a character's turnaround is told of the guide
attached last (TurnaroundPainter, StandInGuide), `guide` after it where it carries anything. `read` asks for its `build` too
(FigureFit.written), which the stand-in is built to. }}
# read_who

You read character descriptions for an animation studio and note how each character is built and what it
carries or wears on its body.

# read

Below is how a character is written. Note each thing on THE LIST that it carries or wears on its body - only
what its words give it, or what they plainly mean it has - at most {{most}}. Nothing is in its hands: a thing
it would hold is noted where it keeps it while its hands are free. Its clothes, hair and markings are not
noted: the painter draws those from the words. Where nothing on the list fits, note nothing.

THE CHARACTER: {{name}}

<<<
{{words}}
>>>

THE LIST (the key, then what it is):
{{things}}
`side` is which side of its own body the thing is on, as the character itself would say it: the hip it hangs
at, the shoulder the top of a thing on its back shows over, the shoulder a strap hangs from, the arm a shield
is on, the ear or the eye. Where the words do not say, it is worn as a right-handed person would wear it, to
be drawn with the right hand. `head` is only for a long weapon on the back: what tops it, one of {{heads}}.

Note too how it is BUILT, for the plain figure every drawing of it is painted over: `heads`, how many of its
own head's heights tall it stands, chin to crown; `legs`, the share of its height its legs are, from the hip
to the floor; `wide`, how broad it is against most people of its own height, 1 for as broad. Take them from
its words, and where they leave one out, the one its kind and its words plainly mean: a grown person stands
about 7 heads tall on legs about half its height, a child or a small, big-headed creature far fewer heads on
shorter legs, and a heavy brawler is wider than most.

Reply with JSON only, nothing before or after it: {"carries": [{"thing": "<a key from the list>", "side":
"left or right", "head": "<only for a long weapon on the back>"}], "build": {"heads": <a number>, "legs": <a
share of 1>, "wide": <a number>}} - an empty list where it carries nothing on the list.

# what

{{#long_back}}
a long-handled weapon or tool slung across the back, its top over one shoulder
{{/long_back}}
{{#sword_back}}
a sword in its scabbard across the back, its hilt over one shoulder
{{/sword_back}}
{{#sword_hip}}
a sword in its scabbard hung at one hip
{{/sword_hip}}
{{#dagger_hip}}
a dagger or knife in its sheath at one hip
{{/dagger_hip}}
{{#shield_arm}}
a shield strapped to one forearm
{{/shield_arm}}
{{#shield_back}}
a shield slung on the back
{{/shield_back}}
{{#strap}}
a strap, baldric or bandolier from one shoulder across the chest and back to the other hip
{{/strap}}
{{#belt}}
a belt round the waist, worn over the clothes
{{/belt}}
{{#pack}}
a pack, satchel or bedroll carried on the back
{{/pack}}
{{#bag_hip}}
a bag, purse or pouch hung at one hip
{{/bag_hip}}
{{#book_hip}}
a book, ledger or scroll case hung at one hip
{{/book_hip}}
{{#bow_back}}
a bow slung across the back
{{/bow_back}}
{{#quiver}}
a quiver on the back
{{/quiver}}
{{#shoulder_creature}}
a small creature that rides on one shoulder
{{/shoulder_creature}}
{{#earring}}
an earring or other ornament at one ear only
{{/earring}}
{{#eyepatch}}
a patch over one eye
{{/eyepatch}}

# told

{{#long_back}}
a long-handled {{head}} slung across its back, its top over its {{side}} shoulder
{{/long_back}}
{{#sword_back}}
a sword in its scabbard across its back, the hilt over its {{side}} shoulder
{{/sword_back}}
{{#sword_hip}}
a sword in its scabbard at its {{side}} hip, the hilt forward and up
{{/sword_hip}}
{{#dagger_hip}}
a dagger in its sheath at its {{side}} hip
{{/dagger_hip}}
{{#shield_arm}}
a shield strapped to its {{side}} forearm, its face outward
{{/shield_arm}}
{{#shield_back}}
a shield slung on its back
{{/shield_back}}
{{#strap}}
a strap from its {{side}} shoulder across its chest and back to the other hip
{{/strap}}
{{#belt}}
a belt round its waist
{{/belt}}
{{#pack}}
a pack on its back
{{/pack}}
{{#bag_hip}}
a bag at its {{side}} hip
{{/bag_hip}}
{{#book_hip}}
a book at its {{side}} hip
{{/book_hip}}
{{#bow_back}}
a bow slung across its back, its upper end over its {{side}} shoulder
{{/bow_back}}
{{#quiver}}
a quiver on its back, its mouth over its {{side}} shoulder
{{/quiver}}
{{#shoulder_creature}}
a small creature riding on its {{side}} shoulder
{{/shoulder_creature}}
{{#earring}}
an ornament at its {{side}} ear
{{/earring}}
{{#eyepatch}}
a patch over its {{side}} eye
{{/eyepatch}}

# guide

WHAT IT CARRIES: the darker gray shapes on the plain figure are the things it carries or wears:
{{carried}}
Each shape stands where a body of ordinary build would wear it, round the figure's thin limbs: the character
wears it on its own body, as its build has it.

Paint each thing over its shape, as the character's own words and drawing describe it, in that place, on that
side of its body and pointing the way its shape points, in every drawing: a thing on its left is on its left
whether it is seen from the front, the side or behind. Where a shape is hidden behind the body, so is the
thing.

# turnaround

A guide drawn for this sheet: the character's plain stand-in five times in a row, seen from the front,
three-quarter front, the side, three-quarter back and the back. Draw each of the five drawings over one
figure, where it stands and turned exactly as it is turned. The stand-in is a stick figure - thin limbs, a
small oval for the ribs and one for the hips - set to the character's proportions as its words give them, as
many heads tall, its legs as long, as broad: a guess, which may be off. It shows each drawing's height, where
its head is and how it turns, never its body: draw the character's own body and shape over it as its words
describe them, its bulk and breadth its own, correcting what the figure gets wrong, every drawing the same
size, the feet on one level line. The guide's plain look, its colors and its gray ground are never copied: the
sheet's ground is white.
