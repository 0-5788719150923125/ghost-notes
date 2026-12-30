{{! THE CREATURES - how the living things of an episode's place move about it: its `creatures.json` (Creatures.landed), written
after the plan for each thing it lists as a creature, each flown as a small agent of the kind `creature` (PropBody,
SmallAgentsPart). The code gives {{creatures}} (the plan's creatures, a line each: its key and the plan's words;
Creatures.told) and {{values}} (what an agent of the kind may set, a line each: its key, what it is and its bounds;
Creatures.told_values). No value is given as an example: an example is copied. }}
# prompt

Say how the living things of this episode's place move about it: its CREATURES. Each is designed already, from the words beside
it, and is flown through the place by itself - never laid out with it: alone, or many of it together as a school or a flock that
turns as one. Read what the plan says of each - how many go together, where they go, how often they are seen, how they move -
and give it the values that make it so, in true sizes: how long one of it is in life, how fast it goes, how high over the ground
it keeps.

The creatures:
{{creatures}}

What each may set, every length a true one in meters:
{{values}}

Write one agent for each creature, under its key as `thing`, with a `name` that says what it is (a few words, its kind: never a
person's name or a place's). Set only what its words call for and leave the rest to be drawn: a school that swims tight and
quick, a ray that glides slow and low, a turtle seen once or twice in the whole episode. The weights of the routines say how
often it does each - come in and linger, pass through, hang in one place, swirl round with others - 0 never. Something seen
only once in the whole episode, at a moment the plan names, rises once from below at that moment and sinks away: its `once`, as
a share of the episode. A fin that ripples all along itself, as a deep-sea fish's does, is a part named `frill`. How its fins, wings, flippers, tail and arms beat is `beats` and `beat`: a ray's wings slow and wide, a
small fish's fins quick and slight.

One the direction has the camera follow goes where the place's own ways lead it: it is alone (`many` 1), and what matters is its
true length, and fins and a tail that beat at an easy pace. One that shines by itself throws that light on what it passes: how
bright (`bright`), its color (`light`) and how far it goes (`reach`), about fifteen of its lengths. Everything else throws none.

Reply with JSON only, nothing before or after it: {"agents": [{"thing": "<a creature's key>", "name": "<what it is>", ...its
values}]}.

# wrong

The creatures could not be used:
{{problems}}

Write them again, whole, each problem fixed. Reply with JSON only.
