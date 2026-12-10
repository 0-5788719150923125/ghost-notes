{{! WHAT IS IN THINGS, IN WORDS - what the physics of a set's work (WorkPhysics) says to whoever writes its acts: what is in each
thing and what a loose part does (in the set's parts), what the physics did over an act, a thing an act leaves in the air or a
sprinkle falling far from what holds it (in an act's check), and what it could not lay or leaves to itself, each filled in by the
code with what it found. The puppeteer reads them in its prompt and its tools' answers, and the person in the log.

What is in a thing as it stands (WorkPhysics.contents_of): a liquid by its {{name}}, its {{ml}} in an inside of {{full}} ml;
grains by their {{name}}, the {{n}} of them, loose `inside` it or in a heap; and the {{names}} of its loose things. }}
# liquid

its {{name}}: a liquid, {{ml}} ml in an inside of {{full}} ml - it pours over the rim when tipped far enough

# grains

its {{name}}: grains ({{n}}), loose in {{#inside}}its inside{{/inside}}{{^inside}}a heap{{/inside}} - they
spill when it is tipped

# loose

loose (they slide, tumble and fall when what holds them tips, and a pestle breaks them): {{names}}

{{! What the physics does to a loose part (WorkPhysics.work_part_said). }}
# part_cut

soft: a blade cuts it

# part_breaks

it breaks: a tool's point pressed down onto it (`press`), going round over it, grinds it to pieces and powder

{{! What the physics did over an act (WorkPhysics.report), a line each, under `did`: a liquid by its {{name}}, the {{ml}} that left
over its rim and where it {{went}} ({{ml}} into what, spilled or still falling); one tipped {{degrees}} that poured nothing, and
why (`stoppered`, or the degrees it is tipped `past` before it reaches its rim); the {{ml}} more in one; grains by their {{name}},
the {{n}} of them, how many {{moved}} and where they {{went}}, and {{n}} dissolved; a loose thing by its {{name}}, cut or broken
(`now`, this act) into {{n}} pieces, {{fine}} of them ground, and where they {{lie}}; where it is {{now}}; a part let go, standing
{{in}} a vessel or come to rest {{cm}} from where its act left it, {{where}}; and one held back {{by}} what, {{cm}} short and
{{secs}} into the act. }}
# did

WHAT THE PHYSICS DID (liquids pour where they stand above a rim, loose things fall and tumble, a pestle
pressed into them crushes them):

# poured

- {{name}}: {{ml}} ml poured out over its rim - {{went}}.

# poured_into

{{ml}} ml into {{into}}

# poured_spilled

{{ml}} ml SPILLED (it missed: bring the lip over what catches it)

# poured_falling

{{ml}} ml still falling

# not_poured

- {{name}}: tipped {{degrees}} degrees, and NOTHING POURED - {{#stoppered}}it is
stoppered{{/stoppered}}{{^stoppered}}{{#past}}it reaches its rim only past {{past}}
degrees{{/past}}{{^past}}it never reaches its rim{{/past}}{{/stoppered}}.

# more_in

- {{name}}: {{ml}} ml more in it by the end.

# grains_moved

- the {{name}} ({{n}} grains): {{moved}} moved - {{went}}.

# dissolved

{{n}} dissolved

# cut

- {{name}}: CUT into {{n}} pieces - {{lie}}.

# broken

- {{name}}: {{#now}}BROKEN{{/now}}{{^now}}broken{{/now}} into {{n}} pieces, {{fine}} of them ground to
powder - {{lie}}.

# now

- {{name}}: now {{where}}.

# leans

- {{name}}: left standing in {{in}}, it leans there as the hand let it go, {{cm}} cm from where the act left
it.

# let_go

- {{name}}: let go, it came to rest {{cm}} cm from where the act left it - now {{where}}. Set it `down` where
it can rest, turned the way it stands there.

# held_back

- {{name}}: HELD BACK by {{by}} - it stopped {{cm}} cm short of where the act takes it, {{secs}} s in. Nothing
an act moves passes through anything: lift it over what is in its way, or bring it round.

{{! A pour judged by where what left its vessel went (WorkPhysics._pour_said): what poured by its {{label}}, the name it was poured
{{into}}, the {{ml}} that went in and the {{in}} of the {{out}} pieces that left it, each with where the rest {{missed}} it (into
what, spilled, still falling); the {{bits}} said, `missed` where any missed. }}
# pour

- POUR of {{label}}{{^label}}it{{/label}} into "{{into}}": {{#missed}}MISSED - {{/missed}}{{bits}}.

# pour_none

- POUR of {{label}}{{^label}}it{{/label}} into "{{into}}": NOTHING LEFT IT - tip it further (`tip`), or give
it longer.

# pour_unnamed

- POUR of {{label}}{{^label}}it{{/label}} into "{{into}}" (nothing of that name holds anything): {{bits}}.

# pour_went

{{ml}} ml went in{{#missed}}, {{missed}}{{/missed}}

# pour_pieces

{{in}} of the {{out}} pieces that left it went in{{#missed}}, {{missed}}{{/missed}}

# missed_into

into {{into}}

# missed_spilled

spilled

# missed_falling

still falling

{{! Where something is, in words the puppeteer can act on (WorkPhysics._where, _solid_label, _liquid_label): in a {{liquid}}, in the
inside of a {{solid}}, on one, on the table or in the air; the table's top, the loose things under a body, and an inside with no
liquid of its name. }}
# in_liquid

in {{liquid}}

# in_inside

in the inside of {{solid}}

# on_solid

on {{solid}}

# on_table

on the table

# in_air

in the air

# table_top

the table's top

# loose_under

the loose things under it

# inside_of

the inside of {{solid}}

{{! What goes wrong in an act's moves (WorkPhysics.work_said_moves): a thing by its {{name}} left {{cm}} over what is under it, a
hand holding it only {{secs}} for its next move; a sprinkle of its {{material}} falling from [{{x}}, {{y}}, {{z}}] cm, {{cm}} from
the {{thing}} the act holds it in. }}
# aloft

- {{name}} ENDS IN THE AIR, {{cm}} cm over what is under it: a hand holds it there only if its next move
follows at once (within {{secs}} s) - a live reading places a move only when its words come, so otherwise it
is set down where it is first, and its next move takes it up from there. End the move set `down` where it
rests (or in the vessel it works in), unless the next act takes it straight on.

# sprinkle

- THE SPRINKLE OF {{material}}{{^material}}grains{{/material}} falls from [{{x}}, {{y}}, {{z}}] cm, {{cm}} cm
from "{{thing}}" as this act holds it then: what falls out of a thing falls from it. Bring "{{thing}}" over
where it should go and tip it there - what is in it pours by itself - or let the pinch fall from a point of
it.

{{! ...what a sprinkle lets fall, named by its {{material}} (WorkPhysics._find_sprinkles). }}
# let_fall

{{material}}{{^material}}grains{{/material}} let fall

{{! What the physics could not lay or leaves to itself, among the work's notes (WorkPhysics._make_liquids, _find_swings): a liquid
in a {{thing}} that no inside holds; a part by its {{part}} an {{act}} turns, which swings by itself. }}
# fault_no_vessel

the liquid in "{{thing}}" is in no vessel's inside: it stays as it was drawn

# fault_swings

{{act}}: {{part}} swings by its own weight and what is laid on it - no act turns it
