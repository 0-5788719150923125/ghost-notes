# The Environment

**Status.** Built: the Environment card lists what is round a scene as elements (light, shafts, colored beams, fog, what
drifts, what is heard), each with properties and Roll, kept in the Dex, refined by a designer who hears a sound, with
versions. The desk, the Letter and the Dispatch desk read it through `EnvironmentRig`; a table show lists its episode's
sound and air there. Nearly all of it awaits the author's eye and ear.

## Next
- A prop's own properties: the lit and heard shares move onto the prop (a lamp's, a receiver's) once a prop's properties
  have a home in its note, as `PropSection` row `fields` already allow.
- A roll constrained by the person: a property set to a range (`0.3..0.6`, which `SchemaForm.parse_num` reads) drawn
  inside it by the element's number; `Roll.drawn` knows only a field's own `roll` bounds.
- Shafts and colored beams at a table: a table show's light stays the set dresser's (`Lights`) and the table is no
  `EnvironmentRig` host yet. A burst and what the wind carries stay its staging, not elements.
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
- The list (its rows, Roll, the drawn pictures), which properties each kind shows and their roll bounds, the insects'
  dials by ear, and whether other sounds want more (distance for the insects, gusts for the wind).
