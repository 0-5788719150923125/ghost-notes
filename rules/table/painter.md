{{! THE PAINTER - the deck's pictures and the table's, an image agent told in words to make ONE image and
put it at an exact path (ImageGen); never shown the reading (TablePrompts.card_image, back_image,
surface_image, height_image and backdrop_image fill these in; src/core/rules.gd says how a rules file
reads). Every picture's prompt opens with `head`.

The code gives: {{target}}, the path; the look's {{deck_noun}}, {{deck_name}}, {{deck_style}},
{{palette}}, {{card_back}}, {{surface}}, {{setting}}, {{light_kind}}; and for each picture its own. }}
# head

Use your built-in image generation tool to create exactly ONE image, then save it as a PNG at this exact
path: {{target}}

Do not create or modify any other file. Reply with the saved path only.

{{! THE WHOLE DECK IN ONE HAND }}
# style

STYLE (the whole deck is painted in this one hand): {{deck_style}} Palette: {{palette}}.

{{! A CARD'S FACE: its illustration only - the engine prints the frame and the name around it. The
attachments arrive in this order - the back, then the earlier cards ({{chain}} of them) - so each group
is named by its place in it. }}
# card

{{> head}}

THE PICTURE: the illustration for {{name}} in the {{deck_noun}} "{{deck_name}}": {{art}}

{{> style}}
{{! (A WRITTEN CARD, TableLook.FRAMES `written`, is never painted: its writing is all its face is.) }}
FORMAT: PORTRAIT 2:3 (1024x1536). The card's picture only, composed for a tall card and running to every edge:
no border, no frame, no panel, no title, no numbers, no letters or writing of any kind - {{^borderless}}the
frame and the card's name are printed around it{{/borderless}}{{#borderless}}the card's name is printed over
it{{/borderless}} separately. Keep the important things away from the outer tenth on each side.
{{^borderless}}
The engine cuts the picture to the card's window ({{window}}): paint the WHOLE rectangle, the scene running
into every corner - never an arch, oval or panel of your own on a white or blank ground, no white or empty
corners.
{{/borderless}}
{{! A BORDERLESS CARD (TableLook.FRAMES) is its painting to the edge, its type set over it on a veil of
the stock: the veil is planned to read over any painting, so the painter is asked only to keep the
subject out from under the type, never to paint a calm patch for it. }}
{{#borderless}}
THIS DECK IS PRINTED BORDERLESS: the picture is the whole card, to its very edge and into every corner, cut
only to the card's corners - paint the WHOLE rectangle, never a vignette, frame or panel of your own. The
card's name is printed over the bottom of the picture{{#numbered}} and its numeral over the
top{{/numbered}}{{#details}}, and its text over the lower half{{/details}}, each on a soft veil of the card's
stock: {{^details}}keep faces and the subject out of the bottom sixth{{/details}}{{#details}}compose the
subject and every face in the upper half{{/details}}.
{{/borderless}}
{{#has_back}}
THE FIRST ATTACHED IMAGE is the BACK of this deck: match its palette, materials and hand. Do NOT copy its
pattern or its symmetry.
{{/has_back}}
{{#chain}}
{{#has_back}}THE LAST{{/has_back}}{{^has_back}}THE{{/has_back}} {{chain}} ATTACHED IMAGE{{#chain_many}}S
ARE{{/chain_many}}{{^chain_many}} IS{{/chain_many}} {{#chain_many}}earlier
cards{{/chain_many}}{{^chain_many}}an earlier card{{/chain_many}} from this same deck: match the rendering
exactly - medium, palette, linework, texture, level of detail - so every card reads as one artist's. Do NOT
reuse compositions or subjects; the content comes only from THE PICTURE above. Take nothing else from them:
not the camera, the framing, the poses, the people, their clothes or colors, the place or its light. A card
that repeats one of them is sent back.

The earlier cards set the HAND, not the CAST: this card's people and creatures are its own, as the description
gives them - a figure from an earlier card appears again only if the description asks for it.
{{/chain}}
{{! SENT BACK (TableProducer._land_check): what the art director found wrong with this card's last painting }}
{{#sent_back}}
THIS CARD WAS PAINTED BEFORE, and the art director sent it back for:
{{/sent_back}}
{{#each sent_back}}
- {{it}}
{{/each}}
{{#sent_back}}
Paint it again from THE PICTURE above, with every one of these put right.
{{/sent_back}}
Every real animal named is drawn as that animal, with its true anatomy.

Every body is whole - two arms, two hands of five fingers, two legs each - and every place keeps its real
shape: cropped by the edge of the picture, never bent to fit it.

ALWAYS: no text, no captions, no lettering, no numbers, no borders, no watermark, no signature.

{{! THE BACK: the side every card of a printing shows face down - EXACTLY SYMMETRIC under a half turn when
cards come up `reversed` (one upside down must not be told from one the right way up), and, when each
card's text is `printed` over it (TableLook.TEXTS `back`), a design round a plain middle for that text.
A picture is never made symmetric by blending it with its own half turn: asked for an exact symmetry the
generator cannot draw, the painter averaged the picture with its rotated copy and every mark came out
twice, a little apart - "blurry, as if two copies shifted" (feedback 0012, #710606's back.png). }}
# back

{{> head}}

THE PICTURE: the BACK of the {{deck_noun}} "{{deck_name}}" - the side every card shows face
down. {{card_back}}
{{#reversed}}
It must be EXACTLY SYMMETRIC under a half turn (180 degrees), so a card lying upside down cannot be told from
one the right way up. Draw it symmetric about the exact center of the canvas: one simple motif and its
half-turn partners, every mark single and sharp. NEVER make it symmetric by blending, averaging or overlaying
the picture with a rotated or flipped copy of itself - that prints every mark twice, a little apart, and the
back reads as blurred. Save the picture as it was drawn; if it is not quite symmetric, make the bottom half
the half turn of the top half (one half replaces the other, nothing is laid over anything).
{{/reversed}}
{{#printed}}
EACH CARD'S OWN TEXT IS PRINTED OVER THE MIDDLE of this back (its name, its facts, a few lines): keep the
middle three quarters a calm, even field of one tone, the design round it - a border, a band, corner
ornaments, a printer's mark.
{{/printed}}

{{> style}}
{{! "No outer border" here once met a design that named one (true-tarot 279427): the painter went with the design }}
FORMAT: PORTRAIT 2:3 (1024x1536). The ground runs to every edge of the canvas, with no border or frame the
design above does not name ({{^borderless}}the card's frame is printed
separately{{/borderless}}{{#borderless}}the card is printed to its edge{{/borderless}}), no text, no numbers,
no watermark, no signature.
{{! A BACK IS CUT TO THE CARD'S SHAPE, and the painter is told how much (TablePrompts.back_image,
CardFaces.back_cut): the canvas is 2:3 and no card is. Told nothing, a border and corner marks ran past the cut
(true-tarot 279427, 64 pixels off each side of a 70 x 120 card: no border left or right, its corner discs
sliced, the top and bottom whole). A shaped window has its own rule below, which keeps further in than this. }}
{{#cut}}
THE CARD IS NOT THE SHAPE OF THIS CANVAS: the engine cuts {{cut_px}} pixels (about {{cut_percent}}%) off the
canvas's {{cut_where}} and nothing off its {{whole_where}}, so only the middle {{seen}} is ever seen. The
ground runs on past the cut to the canvas's edge, but every mark of the design stays inside what is seen: a
border, a rule, a corner ornament, the tip of a flourish. A border or corner ornament stands the same distance
from the card's final edge all the way round, so it stands further in from the canvas's {{cut_where}} than
from its {{whole_where}}.
{{/cut}}
{{#shaped}}
THE ENGINE CUTS THE BACK TO THE CARD'S WINDOW ({{window}}), and the frame's rules are printed hard against its
edge: the ground runs to every edge, but the design's own marks (wings, leaves, petals, flourishes) stay clear
of the outer sixth of every side and a good deal further in from the corners, where the window cuts the
picture away. A mark that reaches the edge is sliced off by the window and reads as crowded.
{{/shaped}}

{{! THE CLOTH: a texture, not a photograph of a moment - the table under it is lit by the scene's own
lights, so anything the picture carries of light, wet or things lying on it is painted flat onto the
cloth (feedback 0006: seawater beads that "have no depth"). Asked for at its true scale ({{width}} x
{{height}} cm, TableLook.CLOTH_PICTURE), landscape like the cloth. }}
# surface

{{> head}}

THE PICTURE: a photograph looking STRAIGHT DOWN at {{surface}}, laid flat on a table and filling the whole
frame edge to edge. True colors; the texture of the material sharp.

THE SCALE: the frame shows {{width}} cm of the surface from side to side and {{height}} cm from top to
bottom - as wide as the whole table, running on past every edge of the picture - so its weave, grain, boards, knots,
scratches and stains are at their true size for that span, never a close-up.

IT IS A TEXTURE: a 3D table is built under it and lit by the scene's own lamp and candles, so the picture
holds the material and nothing else - lit flat and even from every side, with no reflections, highlights,
glare, sheen, shadows or light falling off toward the edges, even where the material is metal, glass or
polished.

DRY AND BARE, whatever the description says: no water, droplets, beads, puddles, spills or wet patches, and
nothing lying on it - no cards, objects, scraps, crumbs, petals, scales, string, hands or text.

Its colors belong to this palette: {{palette}}.

FORMAT: LANDSCAPE 3:2 (1536x1024). No border, no vignette, no watermark, no text.

{{! WHAT IS PAINTED, PAINTED FIRST AS A PICTURE (feedback 0023): the plan's `painted` put onto the attached
picture of the surface bare from its front (Skins.face_canvas) - which the decorator then copies, and the paint laid on the surface
carries (skin_paint.gdshader). Like `height`, an edit of the attached image in its own frame; Skins.face_fit checks it lies on the
surface. It names no kind of surface and no kind of painting: the plan says what is painted.

The code gives: {{thing}}, {{width_mm}}, {{height_mm}}, {{painted}}, {{premise}}; `sent_back`, a fault each. }}
# face

{{> head}}

THE ATTACHED IMAGE is {{thing}}, bare, seen straight from its front and lit evenly from the front - a surface
{{width_mm}} mm across and {{height_mm}} mm tall, on black. PAINT ON IT what is to be painted on it by hand:
{{painted}}
The episode's angle on it: {{premise}}

PAINTED ON IT, IN ITS OWN FRAME: the same picture with paint on the surface - every feature of the surface
where it is in the attached image, the same size and the same shape, and every painted shape on the feature it
is meant for, following its form. No crop, no zoom, no turn, no flip: laid over the attached image, the
surface's edge falls on its edge.

ONLY THE PAINT IS NEW. Nothing past the surface's edge - the black around it stays black. Nothing on the
surface that is not paint: no hair, no cloth, no jewelry, no objects, no hands, no text, and no light or
shadow beyond the attached image's own soft shading.

PAINT A HAND COULD LAY WITH A SPONGE AND BRUSHES: shapes of flat color with clean edges, crisp lines and dots,
and where something should shine or glint, a highlight as a shape of its own; soft only at an edge a sponge
would soften. A striking, finished design that reads from across a room, with fine work in it that rewards a
close look.
{{#paints}}
THE PAINTS ON THE TABLE are the only colors it is painted with - each as it comes from its pot, or laid thin
over the surface and over another, so a hand there can lay every color in it:
{{/paints}}
{{#each paints}}
- {{it}}
{{/each}}
{{#sent_back}}
IT WAS PAINTED BEFORE, and the art director sent it back for:
{{/sent_back}}
{{#each sent_back}}
- {{it}}
{{/each}}
{{#sent_back}}
Paint it again with every one of these put right.
{{/sent_back}}
FORMAT: the same size and shape as the attached image (PORTRAIT 2:3). No border, no text, no watermark.

{{! ONE LAYER OF THE PICTURE PAINTED FIRST (TableProducer._make_layer; the lab, lab/paint/layers_gen.py): the picture as painted so far and
the finished picture attached, and one more layer laid - only it, exactly as in the finished picture - so what each layer lays is
exactly what changed (the user, 2026-11-09: "generate MULTIPLE images, each one including changes from the last").
The code gives: {{add}} (what the layer lays, as the art director wrote it), {{k}} of {{n}}, and the head's. }}
# layer

{{> head}}

THE FIRST ATTACHED IMAGE is a surface being painted by hand, layer by layer, as it stands now. THE SECOND
ATTACHED IMAGE is the same surface when it is finished.

PAINT LAYER {{k}} OF {{n}} onto the first image: {{add}}

Paint it exactly as it is in the finished picture - the same place, the same shape, the same size, the same
colors - and nothing else from the finished picture: what later layers add is not painted yet.

EVERYTHING ALREADY ON THE FIRST IMAGE STAYS EXACTLY AS IT IS: every pixel that is not part of this layer
unchanged - its colors, its shading, its edges. No crop, no zoom, no turn, no flip: laid over the first image,
the surface's edge falls on its edge. The black around the surface stays black.

FORMAT: the same size and shape as the first attached image (PORTRAIT 2:3). No border, no text, no watermark.

{{! THE PAINTING'S HEIGHT MAP: the same surface redrawn as depth, from the cloth's painting attached - for
the relief the table's light rakes (Tables.height_fit checks it lies under it) }}
# height

{{> head}}

THE ATTACHED IMAGE is a texture photographed straight down: {{surface}}. Make its HEIGHT MAP - the depth map a
3D renderer lays under that texture.

THE SAME IMAGE, REDRAWN AS HEIGHT: every board, seam, thread, knot, crack, stitch, carving and pattern exactly
where it is in the attached image, the same size and the same shape - the frame unmoved: no crop, no zoom, no
turn, no flip, nothing added or left out. Laid over the attached image, every edge must fall on its edge.

GRAY ONLY, and gray means height: white where the surface stands highest, black its deepest hollows (gaps
between boards, cuts, the spaces between threads), middle gray the general surface. A flat print or dye on a
smooth surface has no height and is not drawn. No color, no light, no shadow or shading from any side, no
highlights - height alone.

FORMAT: the same size and shape as the attached image (LANDSCAPE 3:2, 1536x1024). No border, no text, no
watermark.

{{! THE ROOM past the table: from the reader's eye, {{eye_cm}} cm over the floor, through a {{lens}} mm lens tilted down {{tilt}}
degrees (TableLook.backdrop_view) - the camera looks down at the table, and sees only a band of the room past its far edge, out of
focus: from {{band_from}}% to {{band_to}}% of the way down the picture, where the floor is about {{floor_m}} m off. {{horizon}} is
where the level horizon falls, % down from the top. The table projects the picture from the camera's own eye. }}
# backdrop

{{> head}}

THE PICTURE: a photograph of the room or the world the host of a show at a table sits in, taken from the
host's chair: {{setting}}. Lit by {{light_kind}}.

THE CAMERA is at a seated person's eye, {{eye_cm}} cm above the floor, and looks through a wide {{lens}} mm
lens TILTED DOWN {{tilt}} degrees from level - as someone sitting at a table looks across it and down at the
floor past it. The level horizon (the eye's height) runs straight across the picture about {{horizon}}% of the
way down from its top; upright lines lean in a little toward the bottom, as they do in a photograph tilted
down.

ONLY A BAND OF IT WILL BE SEEN, out of focus: a table stands in front of this picture and hides everything
below about {{band_to}}% of the way down, and the top of the frame cuts it at about {{band_from}}%. That band,
across the middle, carries the whole place: the floor or the ground about {{floor_m}} m away and the lower
parts of what stands there - the feet of furniture, low shelves, baskets, a hearth, a doorway's sill, the foot
of a wall, the ground or water running away outdoors - one place, its broad shapes and its light. Keep the
band from being bare floor. Do NOT show a table, cards, hands or people: the table stands in front of this
picture separately.

Its colors belong to this palette: {{palette}}.

FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no watermark, no signature.

{{! WHAT A GAME'S SESSION ASKED TO HAVE PAINTED (next/tabletop.md), painted after it was played, whatever it turned out to need: the table's own grid is drawn over a map by code, so that a square is exact, and none is painted. }}
# game_map

{{> head}}

THE PICTURE: a game map of {{name}}: {{looks}}. Seen from directly above, as a map is, the whole frame filled
edge to edge. Painted by the people who run this game: {{art}}

NO GRID, NO SQUARES, NO LETTERING, no compass, no legend, no border, no people or creatures: a grid is laid
over it and figures stand on it. Clear shapes a person can read from across a table, in big simple areas of
color. Its colors: {{palette}}.

FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no watermark.

# game_figure

{{> head}}

THE PICTURE: a game figure's own picture, of {{name}}: {{looks}}. One figure, whole, head to foot, standing,
facing the viewer, big in the frame. Painted by the people who run this game: {{art}}

{{^own_hand}}A plain pale background. {{/own_hand}}Nothing else in the picture and no ground under it. Bold
shapes and a strong outline: it is also the picture every page of this character is painted from. No text, no
border.

FORMAT: PORTRAIT 2:3 (1024x1536). No text, no watermark.

# game_reveal

{{> head}}

THE PICTURE: what a game master hands across the table: {{name}}: {{looks}}. Painted by the people who run
this game: {{art}}

Fills the whole frame, edge to edge, with what it shows big and central, as a viewer sees it at a glance. Its
colors: {{palette}}. No text, no border, no people at a table.

FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no watermark.

{{! A page of the night's book (GameTools `picture`): the story shown as an illustrated book shows it, full frame over the table. {{shows}} names who and what is in it.

WHAT WENT WRONG BEFORE (the author, 2026-11-23: a soldier with a bloody spear where no fight was taking place; "we kept getting the same character painted into new
pictures, the same themes ... We confused the painters"): five unlabeled references, mostly whatever earlier pages happened to be painted already, under one line that
said whoever is in them looks exactly so - so whatever was in them walked into the next page. Now each attachment is NAMED and told what it is for
(`attached`, TableProducer._page_refs): a figure for how one character looks; an earlier page of the window (TableEpisode.window_of) for only what this page shares with
it, told by name what in it is NOT here. And the painter is told the story round the page (`story_before`, `story_over`, TableProducer.page_story) as context it does
not paint, so it knows what the moment is without inventing one. }}
# game_page

{{> head}}

THE PICTURE: one page of an illustrated book of tonight's story: {{name}}: {{looks}}. Painted by the people
who make this show: {{art}}
{{#has_shows}}
In it: {{shows}}. Nobody and nothing else that has a name in this story.
{{/has_shows}}
ONLY WHAT IS DESCRIBED IS IN THE PICTURE. Paint no person, creature or thing it does not call for, and nothing
it does not say about them: no weapon drawn, no wound, no blood, no fire, no damage and no fight unless the
description says so in words. Where it does not say how someone looks or stands, they look as they always do
and stand at ease.
{{#has_attached}}
THE {{attached_n}} ATTACHED IMAGES, in the order they come. Each is here for one thing only:
{{/has_attached}}
{{#each attached}}
{{#figure}}Image {{n}} is the figure of {{name}}: what {{name}} looks like - face, build, clothes and colors.
Paint {{name}} as this page describes, in its own pose and place, never the figure's
pose.{{/figure}}{{#page}}Image {{n}} is {{#just_before}}the page just before this
one{{/just_before}}{{^just_before}}an earlier page{{/just_before}}, "{{name}}" [{{looks}}]. {{#has_shared}}It
is here only for how these looked there, which this page keeps exactly:
{{shared}}.{{/has_shared}}{{#has_others}} Also in it, and NOT in this page, so left out of it:
{{others}}.{{/has_others}} Do not repeat its composition, its moment or anything that happens in it.{{/page}}
{{/each}}
{{#has_attached}}
Every image is painted in the one hand described above: match it. What happens in this page is only what is
described above.
{{/has_attached}}
{{#has_story}}
THE STORY ROUND THIS PAGE, so you know what is going on. It is being told aloud at a table, by people playing
a game, so it has their jokes and their talk about the game in it. It is context only: do NOT paint anything
from it that the description above does not call for, and never the table or the people at it.
{{#story_before}}
Said just before this page comes up:
{{story_before}}
{{/story_before}}
{{#story_over}}
Said while this page is shown:
{{story_over}}
{{/story_over}}{{/has_story}}
{{^tall}}
A real illustration, composed as a picture book's page is: a scene with depth, what matters big and clear, the
light of the moment. It is shown wider than it is painted, its bottom trimmed: keep every head and face well
clear of the top edge, and nothing that matters in the bottom sixth. It shows the story's own world, never a
table, dice, figures or the people playing. Fills the whole frame, edge to edge.{{^own_hand}} Its colors:
{{palette}}.{{/own_hand}} No text, no lettering, no border, no caption.
{{/tall}}
{{! A portrait show (TikTok, 9:16): the page is painted tall and shown on a phone held upright, a little narrower than painted and pushed in
slowly, so its sides and its bottom are trimmed (WorkGame._page_size, _tick_pages); the subtitles stand over its lower middle and TikTok's buttons and
caption over its right edge and bottom third (Subtitles.SAFE). }}
{{#tall}}
A real illustration, composed for a TALL page, as a phone held upright shows it: one subject, big, and the
scene stacked in depth from the bottom of the page to the top - near things low, far things high - with the
light of the moment. A face or a figure fills the width rather than standing small in a wide view. Faces and
what matters sit in the upper half, a little below the top: words are shown over the lower part, and a phone's
buttons over the right edge. It is shown a little narrower than it is painted, its sides and bottom trimmed:
nothing that matters in the outer eighth at either side or in the bottom third, and every head clear of the
top edge. It shows the story's own world, never a table, dice, figures or the people playing. Fills the whole
frame, edge to edge.{{^own_hand}} Its colors: {{palette}}.{{/own_hand}} No text, no lettering, no border, no
caption.
{{/tall}}
FORMAT: {{#tall}}PORTRAIT 2:3 (1024x1536){{/tall}}{{^tall}}LANDSCAPE 3:2 (1536x1024){{/tall}}. No text, no
watermark.

{{! A STICKER BOOK'S PICTURES (next/tabletop.md): a game told in sticker pages paints each SET once, empty, and each CHARACTER once
as a model, then each of its POSES from that model, and each THING once - all but a set on a flat magenta ground, which the code cuts
away (hosts/puppet/rig.py `sticker`), so each drawing is laid over any set as a cel is over its background. The
code shows the set behind every page there and moves its camera across it, so a set is a wide view with room to stand in. The
hand is the show's ({{art}}); the magenta is no part of it. TablePrompts.sticker_image fills these in: {{name}}, {{looks}},
{{height}} for a character or thing, {{pose}} for a pose (what the painter is told of it, StickerPoses), {{close}} for a close
pose, {{same}} for a pose that is the model with one thing changed (only what changed is kept, laid on the model), {{has_model}}
where a model is attached. }}
# game_set

{{> head}}

THE PICTURE: a SET for the pictures of a story - {{name}}: {{looks}}. Drawn by the people who make this
show: {{art}}

The place itself, EMPTY: nobody in it - no person, no creature, no figure, nothing held - only the place and
what is always in it. Seen as a stage set is seen from the front row, its floor or ground open and clear, so
people can be stood on it near and far; the walls, the furniture and the far distance above and behind that.
Nothing big in the foreground cuts across the picture. Wide, calm and simple enough to be read at a glance
behind people stood in front of it, with its own light. The whole picture, edge to edge.{{^own_hand}} Its
colors: {{palette}}.{{/own_hand}}
{{> stage_guide}}
{{> sent_back}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no lettering, no border, no watermark, no signature.

{{! SENT BACK (TableProducer._land_check): what the art director found wrong with this picture's earlier paintings, each fault once. }}
# sent_back

{{#sent_back}}
THIS PICTURE WAS PAINTED BEFORE, and the art director sent it back for:
{{/sent_back}}
{{#each sent_back}}
- {{it}}
{{/each}}
{{#sent_back}}
Paint it again with every one of these put right, and everything else as asked.
{{/sent_back}}

{{! Where a set's floor lies, as the guide attached last draws it (StickerBook.stage_guide): people are stood on the picture there. }}
# stage_guide

THE LAST ATTACHED IMAGE is a GUIDE to where the camera stands, a plain diagram that is never painted itself:
the gray line across it is eye level ({{eye_level}} of the way down) - where the far floor or ground meets the
walls, the land or the sky; everything shaded below it is floor or ground, and the thin lines on it show it
receding; the dark line ({{stand_line}} of the way down) is where people stand in the middle of the scene, and
a grown person standing on it is {{person_tall}} of the picture's height tall. Paint the place so its floor
lies exactly where the guide shades it and its eye level is exactly on that line, everything in it at that
person's scale - a door as tall as a door is to them. No line, shading or mark of the guide appears in the
picture.

# game_model

{{> head}}

THE PICTURE: the MODEL DRAWING of a character in a story - {{name}}: {{looks}} (about {{height}} cm tall).
Drawn by the people who make this show: {{art}}

ONE character, whole, from the top of its head to its feet, standing as this person stands, turned a little
toward the RIGHT side of the page, {{#carried}}its hands empty{{/carried}}{{^carried}}whatever it always
carries held as it carries it{{/carried}}, its mouth closed and its face in the expression it wears most; big
in the frame, its head near the top and its feet near the bottom. A DESIGNED cartoon character, not a generic
figure: a silhouette nobody else in the show has, shapes and proportions pushed to say who it is (its build,
its posture, its one or two features a person would draw first), and only the detail that reads at a glance.
Every picture of this character is drawn from this one, so it is clear and complete: its face, build, clothes
and colors.
{{#has_model}}
THE ATTACHED IMAGE is this character's sheet as its maker drew it: draw EXACTLY this character from it - the
same face, build, proportions, hair, clothes, colors and things it carries, in the same hand - as the one
drawing above. Where the words and the sheet differ, the sheet is right.
{{/has_model}}
{{#carried}}
WHAT IT CARRIES, worn on its body exactly where and on the side each says (its own left and right), never in a
hand, so every picture of it keeps each thing there:
{{carried}}
{{/carried}}
ON A FLAT MAGENTA GROUND: everything round the character is one flat, even, pure bright magenta (#FF00FF),
edge to edge, like a chroma-key screen - no paper texture, no shadow, no floor, no ground line, no other
thing. The character itself is drawn exactly in the hand above, its own colors and its own paper inside its
outline; only the ground round it is magenta. That magenta appears nowhere in the character itself.
{{> sent_back}}
FORMAT: PORTRAIT 2:3 (1024x1536). No text, no lettering, no border, no watermark, no signature.

# game_pose

{{> head}}

THE PICTURE: the same character as the attached image - {{name}}: {{looks}} - drawn again in one pose:
{{pose}}. Drawn by the people who make this show: {{art}}
{{#same}}
THE ATTACHED IMAGE is this character's model drawing, and this picture is THAT DRAWING, unchanged but for one
thing: the same pose, the same size and the same place on the page, every line, color and shape exactly where
it is. Only the one thing named above changes; everything else is a copy.
{{/same}}
{{#has_model}}{{^same}}
THE ATTACHED IMAGE is this character's model drawing: draw EXACTLY this character - the same face, build,
proportions, hair, clothes, colors and things it carries, in the same hand - changed in its pose alone. Never
copy the model's pose.
{{/same}}{{/has_model}}
{{^close}}{{^same}}
Whole, from the top of its head to its feet, at the same size on the page as the model, its feet near the
bottom; ACTED, as a cartoon's key pose is drawn: one clear line of action through the body, its weight on a
foot, the feeling pushed far enough to read from across a room, readable at a glance as a silhouette, its face
showing what it feels.
{{/same}}{{/close}}
{{#close}}
CLOSE: its head and shoulders fill the page, the face big and clear, the expression plain, readable at a
glance.
{{/close}}
ON A FLAT MAGENTA GROUND: everything round the character is one flat, even, pure bright magenta (#FF00FF),
edge to edge, like a chroma-key screen - no paper texture, no shadow, no floor, no ground line, no other
thing, nothing else in the picture. The character itself is drawn exactly in the hand above, its own colors
and its own paper inside its outline. That magenta appears nowhere in the character itself.
{{> sent_back}}
FORMAT: PORTRAIT 2:3 (1024x1536). No text, no lettering, no border, no watermark, no signature.

# game_thing

{{> head}}

THE PICTURE: one thing that matters in a story - {{name}}: {{looks}} (about {{height}} cm). Drawn by the
people who make this show: {{art}}

The thing alone, whole, big in the frame and seen plainly from the front and a little above, as it would stand
or lie. Nobody holding it, no hands, nothing else.

ON A FLAT MAGENTA GROUND: everything round the thing is one flat, even, pure bright magenta (#FF00FF), edge to
edge, like a chroma-key screen - no paper texture, no shadow, no table, no ground line. The thing itself is
drawn exactly in the hand above, its own colors and its own paper inside its outline. That magenta appears
nowhere in the thing itself.
{{> sent_back}}
FORMAT: SQUARE 1:1 (1024x1024). No text, no lettering, no border, no watermark, no signature.

{{! Another ANGLE of a set (StickerPoses.ANGLES): the same place as its first painting, attached, seen from elsewhere - so a scene is cut
between views of one place as a film's coverage is. {{name}}, {{looks}}: the set's; {{angle}}: what the view is. }}
# game_angle

{{> head}}

THE PICTURE: the same SET as the attached image - {{name}}: {{looks}} - {{angle}}. Drawn by the people who
make this show: {{art}}
{{#has_model}}
THE FIRST ATTACHED IMAGE is this place as it was first painted: keep everything in it exactly - its walls,
floor, things, light, colors and hand - and show it from this other view. Nothing is added that is not in it,
and nothing in it changes.
{{/has_model}}
The place itself, EMPTY: nobody in it - no person, no creature, no figure, nothing held. Its floor or ground
open and clear, so people can be stood on it; nothing big in the foreground cuts across the picture. The whole
picture, edge to edge.{{^own_hand}} Its colors: {{palette}}.{{/own_hand}}
{{> stage_guide}}
{{> sent_back}}
FORMAT: LANDSCAPE 3:2 (1536x1024). No text, no lettering, no border, no watermark, no signature.

{{! The canvas's edges, as a back is told where its cut runs ({{cut_where}}) and which it leaves whole ({{whole_where}};
TablePrompts.back_image): its sides or its ends. }}
# edges_sides

left and right

# edges_ends

top and bottom
