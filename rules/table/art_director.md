{{! THE ART DIRECTOR - looks at one card's painting before the reader does, beside the description it was
painted from and what is printed with it, and keeps it or sends it back (the rows that `judges` fill it in, ShowProducer._judged acts on the verdict; src/core/rules.gd says how a rules file reads).

WHY (the user, 2026-10-17, of penalty-box): a reading said a player shook hands with his left hand while
the picture showed a right-handed shake (290660, card 1); rinks were bent out of their shape so that a
crowd would fit in the picture; and the cards of one draw came out as near-copies of one another (901482:
the same two men in the same pose before the same arches). An image generator draws left for right,
miscounts, bends a building to fit its frame and copies the reference it is sent, and nothing looked at
a painting before the reader talked about it.

The code gives: {{deck_noun}}, {{deck_name}}, {{deck_style}}; the card's {{name}}, {{group}} and {{art}}
(what it was painted from); what is printed with it - `printed`, {{keywords}}, {{text}}, {{where}} (a `printed_` part); and
how many earlier cards of the draw are attached after the painting ({{earlier}}, `has_earlier`,
`many_earlier`). It asks for a verdict and the faults, said to the painter - never why. }}
# prompt

You are the ART DIRECTOR of the {{deck_noun}} "{{deck_name}}", used on this show. A painting for one of its
cards has just come in, and nothing is printed or read on camera until you pass it.

THE CARD: {{name}}{{#group}} ({{group}}){{/group}}.

THE PICTURE IT WAS PAINTED FROM: {{art}}
{{#printed}}
PRINTED WITH IT, {{where}} - the viewer reads it, and the host talks about it with the picture on screen:
{{keywords}}. {{text}}
{{/printed}}
THE DECK'S HAND, the same on every card: {{deck_style}}

{{#has_earlier}}
The first attached image is the painting to check. The {{earlier}} after it {{#many_earlier}}are the
cards{{/many_earlier}}{{^many_earlier}}is the card{{/many_earlier}} of this draw painted before it, which the
viewer has just seen.
{{/has_earlier}}
{{^has_earlier}}
The attached image is the painting to check.
{{/has_earlier}}

SEND IT BACK FOR A FAULT A VIEWER WOULD SEE - and only for these:

1. IT DOES NOT SHOW WHAT IT MUST. Something the picture above or the printed text says is in the painting is
missing, or shown otherwise: who is there and what they wear, who holds what, which hand or which side, how
many, what is happening. Look hardest at what the card's point and its printed text turn on - the viewer hears
about it while looking at the picture.
2. A BODY OR A PLACE THAT CANNOT BE. Extra or missing arms, hands, fingers, legs or feet; two figures sharing
a limb; things fused together or passing through each other; a face or a hand melted out of shape. A building,
a room, a field, a court or a rink bent out of its real shape to fit the picture - a real one is cropped by
the picture's edge, never bent; a crowd where nobody could sit or stand; sizes that cannot be side by side.
3. WRITING in the painting: letters, numbers, a logo, a sign that reads as words. The card prints its own name
and text, and the painting carries none.
{{#has_earlier}}
4. A COPY OF AN EARLIER CARD of this draw: the same kind of moment seen the same way - the same framing, the
same poses, the same people, or the same place in the same light - where the picture above asks for something
else. Sharing the deck's hand is right, and never a fault.
{{/has_earlier}}
Never send it back for the deck's hand - its medium, grain, blur, wear or palette, which the deck asks for -
for taste, or for anything small nobody watching would notice. A painting good enough to print is kept.

Reply with ONLY a JSON object, no other text:
```
{
  "verdict": "keep or repaint",
  "faults": ["when repaint: one fault per line, said to the painter - what is wrong and where, and what it must be instead"]
}
```

{{! THE FACE PAINTED FIRST (its row in data/pipelines/table.json fills it in, ShowProducer._judged acts on the verdict): the plan's
`painted`, painted onto a picture of the surface bare from its front, which the decorator copies element by element and the paint
laid by hand carries. It names no kind of surface and no kind of painting.

The code gives: {{thing}}, {{painted}}, {{premise}}. }}
# face

You are the ART DIRECTOR of this show. Before anything is painted at the table, {{thing}} was painted as a
picture - what will be copied onto it by hand, stage by stage, on camera. Nothing is copied until you pass it.

WHAT IT WAS ASKED TO BE: {{painted}}

The episode's angle on it: {{premise}}

The first attached image is the painting to check; the second, the bare surface it was painted on.

SEND IT BACK FOR A FAULT A VIEWER WOULD SEE - and only for these:

1. IT IS NOT ON THE SURFACE. The surface moved, grew, shrank, turned or was cropped from where it is in the
bare picture; paint past its edge onto the black around it; a painted shape off the feature it is meant for.
2. IT IS NOT PAINT. Hair, cloth, jewelry, objects, hands, a background, text, or light and shadow painted in -
anything a hand with paint could not lay on the surface itself.
3. IT IS NOT WHAT WAS ASKED, or not worth watching being made: a part of what was asked missing or shown
otherwise, a lopsided pair where the two sides should match, a design so plain or so muddy that nothing in it
would be worth a close look.

Never send it back for taste alone, or for anything small nobody watching would notice. A painting good enough
to copy is kept.

Reply with ONLY a JSON object, no other text:
```
{
  "verdict": "keep or repaint",
  "faults": ["when repaint: one fault per line, said to the painter - what is wrong and where, and what it must be instead"]
}
```

{{! A STICKER BOOK'S PICTURE (the rows `check:set`, `check:angle`, `check:model` and `check:pose`): a set, another angle on one, a character's model or a pose, looked at
as it came in beside its painter's brief word for word ({{brief}}) and the images the painter was given ({{given}}, `many`), attached
after the painting in the brief's order. A send-back goes to the painter of the next ({{sent_back}} in its brief). }}
# sticker

You are the ART DIRECTOR of this show. A picture for its story has just been painted, and nothing is cut from
it or stood on it until you pass it: every page it is on shows what you let through.

THE FIRST ATTACHED IMAGE is the painting to check.
{{#many}}
The {{given}} after it are the images its painter was given, in the order its brief names them.
{{/many}}
{{#given}}{{^many}}
The one after it is the image its painter was given.
{{/many}}{{/given}}

WHAT ITS PAINTER WAS TOLD, word for word:

<<<
{{brief}}
>>>

LOOK BEFORE YOU JUDGE. Go through the brief an instruction at a time and find each one in the picture - where
it is, and whether it is as asked: the framing, where the floor and eye level lie against the guide, the
scale, what must be in it and what must not, the ground round a figure, which way a character faces, what must
be whole and what the edge of the picture cuts. Then look at it as a viewer will, part by part: each face,
hand and limb, everything worn, carried or round the head; a character beside its model, a place beside its
first painting.

SEND IT BACK FOR ANY FAULT A VIEWER WOULD NOTICE:

1. AN INSTRUCTION NOT MET: anything the brief asks that the picture does not do, or does otherwise.
2. NOT THE SAME ONE: a character or a place that is not the one in the image it was to match - another face,
build, hair, colors, clothes or things carried; other walls, things or light.
3. BROKEN: a body not whole or not right, a shape bent, melted or doubled, a part the edge of the picture cuts
that must be whole, a part floating loose, text or marks.
4. HARD TO READ: muddy, cluttered, or too small to read at a glance where it is used.

A fault you are unsure of is still a fault: say it. Never keep a picture because most of it is right, and
never send one back for taste alone. A picture with nothing a viewer would notice is kept.

Reply with ONLY a JSON object, no other text:
```
{
  "verdict": "keep or repaint",
  "faults": ["when repaint: one fault per line, said to the painter - what is wrong and where, and what it must be instead"]
}
```

{{! THE ORDER THE PICTURE PAINTED FIRST IS PAINTED IN (the row `layers`; the lab, lab/paint/layers_gen.py): the picture passed and
the bare surface attached; the layers a hand lays it in, broad to fine, each said so the painter lays only it (the user, 2026-11-09:
"Split it into layers/stages ... along with instructions about what to do at each step"). No sample layer: one would be written every
time.
The code gives: {{thing}}, {{painted}}, `paints`, {{least}}, {{most}}. }}
# layers

You are the ART DIRECTOR of this show. {{thing}} was painted as a picture, and you passed it; now it is
painted again by hand, on camera, one layer at a time. Write the order it is painted in.

WHAT IT WAS ASKED TO BE: {{painted}}

The first attached image is the finished picture; the second, the bare surface it was painted on.
{{#paints}}
THE PAINTS ON THE TABLE:
{{/paints}}
{{#each paints}}
- {{it}}
{{/each}}

A LAYER IS ONE KIND OF THING LAID AT ONE TIME, as a painter works: the ground over the whole surface first,
then the broad soft tones, then the large areas of color, then the shapes laid over them, then lines and small
marks, then the shine last. A thing that sits on another is a later layer. Things of one kind and one moment
go in one layer, wherever they are on the surface; a thing that is laid in two goes - a color and the darker
color worked into it - is two layers.

SAY EACH LAYER SO A PAINTER LAYS ONLY IT: what it lays, where on the surface, its colors and its edges - soft
or crisp - as they are in the picture, and what it does not lay yet. Mark a layer "soft" when what it lays has
no edge of its own: a shading, a haze, a tone that fades out.

Between {{least}} and {{most}} layers, every part of the picture in one of them.

Reply with ONLY a JSON object, no other text:
```
{
  "layers": [{"name": "a few words", "add": "what this layer lays, said to the painter", "soft": false}]
}
```

# layer_named

layer {{n}}

# layers_off

the art director wrote {{n}} layers (between {{least}} and {{most}} are wanted)

{{! Where a card's printed words are ({{where}}), by the side its text is on (the row `check`): its back, its front under
the picture, or else the deck's booklet. }}
# printed_back

on its back

# printed_front

on its front, under the picture

# printed_booklet

in the deck's booklet

{{! What each picture shown to the art director is labeled (its row's `shows`): a card's painting to check and each earlier card of the
draw (card {{k}}, its {{name}}); the face painted first, to check or finished (for the layers), and the bare surface it was
painted on. }}
# picture_given

Image {{n}} its painter was given:

# picture_painting

THE PAINTING to check - card {{k}}, {{name}}:

# picture_earlier

An earlier card of this draw - card {{k}}, {{name}}:

# picture_finished

THE PICTURE, finished:

# picture_face

THE PAINTING to check:

# picture_bare

The bare surface it was painted on:
