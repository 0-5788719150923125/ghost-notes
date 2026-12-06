# The Environment

**Status.** Built: the Environment card lists what is round a scene as elements (light, shafts, colored beams, fog, what
drifts, what is heard), each with properties and Roll, kept in the Dex, refined by a designer who hears a sound, with
versions. The desk, the Letter and the Dispatch desk read it through `EnvironmentRig`; a table show lists its episode's
sound and air there. In a show whose episodes keep their own things (the studio, the desk) each episode keeps its own elements,
each padlocked: a new episode keeps a locked one and draws an unlocked one again; a lit or heard thing shows its Props padlock. The wind is one element, heard and felt: its Strength, Gusts and Lulls shape what is heard, and its
Draft is how much of it leans a desk's flames. A burning thing's light flickers and strays with its flame, by its Flicker
beside its light on the card; a desk's flame stands in the world and throws its own light, as tall as its part's `flame`
says (a candle's to a fire's), the taller the brighter. A part close under its flame throws no shadow from it (`Flame.under`).
One dial says how loud a sound is, its Level. Nearly all of it awaits the author's eye and ear.

## Next
- A prop's own properties: the lit and heard shares move onto the prop (a lamp's, a receiver's) once a prop's properties
  have a home in its note, as `PropSection` row `fields` already allow.
- A roll constrained by the person: a property set to a range (`0.3..0.6`, which `SchemaForm.parse_num` reads) drawn
  inside it by the element's number; `Roll.drawn` knows only a field's own `roll` bounds.
- Shafts and colored beams at a table: a table show's light stays the set dresser's (`Lights`) and the table is no
  `EnvironmentRig` host yet. A burst and what the wind carries stay its staging, not elements.
- The wind past a desk's flames: a desk's motes and fog carried by it; a table's flames lean in its light's wind (the set
  dresser's) and never by the element's Draft.
- A table's flames as a desk's (`DeskLight`): a light to each flame and a body that stands in the world - a table's thing
  has one light and a card upright across the lens - and a table's candles on the card's list of lights.
- Seen on the Dex: every element any episode's table has, read once each, kept from there as Seen props are.
- An agent choosing the environment: a plan's `environment` the producer writes from the brief, the card a person's
  change over it, and the set dresser reaching kept elements as its `library` reaches kept props.
- Export and Import of a kept element (`.env.json`), as a prop and a voice are handed on.
- More properties where a designer's ask needs them (a rain's drop size apart from its surface, a fire's crackle rate, a
  stream's babble apart from its size), never a patch beside the properties.

## Open
- Whether the seeded show's scenes read the Environment; a scene's look is its own now.
- Refine… on a sound: whether the changes are heard as asked, whether the numbers are enough to judge by (and how long it
  listens, 20 s by default), the Version picker, and Tone by ear across the sounds.
- A table show's card: its sounds and air listed, Test as the table hears it, a change kept as a version of the table,
  Keep, and an element added from the Dex.
- The fog on the Dispatch desk and a desk: the Ground fog look first, each activation, Chaos at its default, whether
  Sway reads as waves or as the whole fog sliding, Glow at night. A layer under 15 cm is soft (the froxel grid is coarse
  at the floor).
- The colored beams on the Dispatch desk's ending: how many, how they move, how long they keep their colors, the strobe
  (bursts at 5 a second by default - mind photosensitive viewers), and the looks.
- The shafts on the Dispatch desk and a Letter desk: how thin, how many inside each beam, the patches, the streaks, how
  bright looking toward the light.
- Flames by eye: how far a shadow moves at a Flicker of 1 (`Flame.STRAY`), whether a thin thing's shadow crawls as its
  light strays, a flame's body from the side and from above, and what three lights to a candle cost a full desk.
- A tall flame by eye: one drop drawn larger, or a fire of several tongues (`wicks` with a tall `flame`); how much brighter
  it is (`Flame.BRIGHTEST`); and whether the dark under a candlestick is missed, now its cup and pan throw none
  (`Flame.THROWN_MOST`).
- Dust round the camera by eye (`Effects.AROUND`): how full the picture is close to a page against far from it, how large a
  mote passing the lens is drawn, how far a gust carries it against the breeze (`Effects.DRAFT_GUST`, `DRAFT_STEADY`) and how long a room's air takes to pick up and to settle (`Winds.STIR_RISE`, `STIR_SETTLE`), and whether it should be lit by the
  scene's lights. Motes in a place of the scene (pixies, fireflies, embers, snow) have no Draft: they ride only a scene's
  own wind.
- The lit words on a page by eye (`BookPagePart`'s `glow`): the fresh letters against paper in a bright pool and in shadow,
  and the trail as it cools.
- A fire in the room by eye: its color against the candles' (`Lights.LAMPS`), how high it stands (40 cm over the table),
  whether its shadows turn with From, its Strength from 0 to 1 (`Lights.lamp_fitted`), and how far its shadows stir
  (`Lights.JITTER_RISE`).
- The wind by ear: its Lulls from a constant wind to one that dies away, and how often it gusts (every 30 s, no dial).
- The list (its rows, Roll, the drawn pictures), which properties each kind shows and their roll bounds, the insects'
  dials by ear, and whether other sounds want more (distance for the insects, gusts for the wind).
