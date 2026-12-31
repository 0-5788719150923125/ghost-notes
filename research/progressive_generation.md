# Progressive generation

**Status.** A hypothesis, with the evidence there is so far and what would prove it wrong. Nothing here is measured against
another method yet.

## The claim

There are two usual ways to make a world.

- **Procedural generation.** Rules make everything. It is endless and cheap to extend, and what it makes tends to look alike,
  because nobody chose any of it.
- **Artifacts.** People (or a model) make each thing and keep it. Every piece can be right, and each new one costs as much as
  the last, then has to be maintained ("Artifaxination", in the Platformer notes, is that road's far end).

**Progressive generation** is the interior between them: *a generator whose vocabulary grows each time it fails to say what
someone wanted.*

1. A small set of true algorithms, the **primitives**, is written once: a layout, a law, a land, a wind.
2. Everything else is **rows in registries** that the primitives read. An agent or a person writes rows, never code for one
   piece.
3. Someone **looks**, and says what is wrong.
4. The fix goes **as low as it belongs**: into this piece's rows if it is about this piece, into a primitive if it is about
   every piece. A fix made low is there for everything made after it.
5. **Budget is data too.** Tiers say what is drawn whole, plain or thinned at each distance, so richness and cost are set
   separately.

Step 4 is the method. The other four exist elsewhere.

## What there is so far

From Falling High, whose first two episodes went up as Rising High and whose city engine is dated 2026-12-16:

<!-- portfolio: latest -->

<table>
<tr><th></th><th>Second Six</th><th>U-TOE-PIA</th><th>Substrate</th></tr>
<tr><td valign="top"></td><td valign="top"><a href="progressive_generation/006_second_six.webp"><img src="progressive_generation/006_second_six.webp" width="260" alt="Second Six"></a></td><td valign="top"><a href="progressive_generation/005_u_toe_pia.webp"><img src="progressive_generation/005_u_toe_pia.webp" width="260" alt="U-TOE-PIA"></a></td><td valign="top"><a href="progressive_generation/004_substrate.webp"><img src="progressive_generation/004_substrate.webp" width="260" alt="Substrate"></a></td></tr>
<tr><td valign="top"></td><td valign="top">Follow the little light down. 1:01, seed 764609</td><td valign="top">A toothpaste-tube diner in a country of cheese and mushrooms. 2:20, seed 122446</td><td valign="top">A city on a microchip, under the northern lights. 0:39, seed 521772</td></tr>
<tr><td valign="top">Copies placed</td><td valign="top">about 39,900</td><td valign="top">about 7,100</td><td valign="top">about 21,300</td></tr>
<tr><td valign="top">Rows written</td><td valign="top">173 KB</td><td valign="top">74 KB</td><td valign="top">97 KB</td></tr>
</table>

<!-- /portfolio: latest -->

The three worked on most lately, the most active first, each a frame of its episode as the engine draws it; a click opens one
whole. The rest are at the foot of this paper, in the same order.

<!-- portfolio: compared -->

- One engine, and a file of rows each: Second Six is 114, U-TOE-PIA is 54 and Substrate is 55.
- All three use the layouts `along`, `one` and `on`.
- Second Six and U-TOE-PIA share `scatter` and `walls`.
- Second Six and Substrate share `grid`.
- Only Second Six uses `grown` and `spans`.
- Only Substrate uses `blocks`.
- No two of them place the same shared prop: each has its own things.

<!-- /portfolio: compared -->

What one costs to draw was measured once, on an early build of Dystopia: 11,283 copies were 43 draws and took 5.4 ms of a consumer
graphics card at 1080x1920.

**What does not support it yet.** Engine code has not settled. The lines added to the engine's world code and shaders were about
39,500 from December 16 to 20, 7,100 from the 21st to the 25th and 10,100 from the 26th to the 30th. The claim predicts a fall, and
the first week's is mostly an engine being built at all; the rise after it came with Second Six. The commits hold other work too, so
the figures are loose. Two weeks may be too early, or each episode may be asking for something truly new.

## The hinge

Hinge loss, max(0, 1 - m), charges nothing for what is already right with margin to spare, and charges for the rest. The
boundary is fixed by the few examples on or inside the margin.

Read the engine the same way. A request the registries can already express costs rows and no code. Only a request they cannot
express costs new engine work, and those few requests are what shape the engine: its support vectors. A river that met the
road at the wrong height, a tilted bridge, snow falling at one speed. Each was a single complaint about one scene, and each
became something every later place has.

This is an analogy, not a theorem. It becomes more than that if the cost really behaves this way, which can be measured
(below).

The two ends are the two ways to fail. Put every fix in the primitives and the engine fills with special cases. Put every fix
in the piece and nothing is learned from it.

## What would prove it wrong

1. **Cost per piece.** For each new episode, count the new engine lines and the new rows, in commits that hold nothing else.
   If engine lines per episode do not fall over ten episodes, the vocabulary is not growing in the sense claimed.
2. **Transfer.** Count the fixes made for one episode that a later one uses with no further change. If most are never used
   again, step 4 does nothing.
3. **Looks.** Show people unlabeled frames made this way, by plain procedural generation, and by hand, each with its hours
   and cost. Compare like with like: a fixed camera path seen from above is an easier problem than a game a player walks
   through, so it should not be judged against one.
4. **The human.** Run the loop with an agent's eye in place of the person's. If the results match, the method is the loop. If
   they do not, the method is the loop *and* someone's taste, and it should say so.

Number 4 matters most. The plainest rival explanation for good results is that one person with a strong eye gave a great many
precise corrections.

## Who is nearby

- **SceneCraft** (Hu et al., 2024, arXiv 2403.01248): an agent writes Blender scripts, looks at renders, corrects them, and
  compiles common functions into a reusable library. The closest work, and it has a form of step 4.
- **DreamCoder** (Ellis et al., 2020, arXiv 2006.08381): grows a language of reusable abstractions by solving problems with
  it. The general idea of a vocabulary that grows with use.
- **Infinigen** (Raistrick et al., 2023, arXiv 2306.09310): entirely procedural worlds, the pole at one end.
  **ProcFunc** (2026, arXiv 2604.26943): composable procedural functions that models can write with.
- **WorldCraft** (2025, arXiv 2502.15601) and **WorldClaw** (2026, arXiv 2608.05248): agents that build large worlds, the second
  from coarse to fine with reusable assets.

What may be new here: where a fix belongs is itself the decision being studied; a person's judgment is the signal; budget is
a registry beside the content; and it runs across many unlike works for a long time, not one scene at a time.

## The name

"Progressive generation" is free as a name for this, and not free as a phrase.

- "Progressive Generation of Long Text with Pretrained Language Models" (Tan et al., 2020, arXiv 2006.15720) means coarse to
  fine.
- "Progressive PCG" (Justesen et al.) means game levels that get harder as the player improves.
- "Progressive meshes" (Hoppe, 1996) and "progressive growing" of GANs (Karras et al., 2017) both mean adding detail.

In this field the word usually means *more detail in one piece*. Here it means *a wider vocabulary across pieces*. Whoever
uses it has to say that in the first sentence. "Hinge generation" turned up no earlier use in one search, and says where the
work goes.

## Next

- Record, for each new episode from here on, its engine lines, its rows, and where each fix went (the piece, a registry, a
  primitive). Without this there is no paper.
- Seven places are drawn and waiting to be generated. They are the first test: how much engine each still needs.
- Praxis's paper builder (`praxis/pillars`) writes to its own repository's `research/` folder only. Using it here needs that
  folder, and the outlines and prose beside it, to be settings. Worth doing once there are numbers to print.

## The work

Procedural generation: you just [do the work](https://www.youtube.com/playlist?list=PLo0taTB2jq8PLSv1L6cXMURJ4LeQwaGh9).

That is all a procedure is. The steps, in their order, each one done before the next. The way to good and efficient code is the
same, and it is not a secret. It is hard. What most attempts run out of is not ideas but staying power, and step 4 above is
nothing except going back, again, to where the fix belongs.

<!-- portfolio -->

## Portfolio

<table>
<tr><td valign="top"><a href="progressive_generation/002_arcadia_bay.webp"><img src="progressive_generation/002_arcadia_bay.webp" width="200" alt="Arcadia Bay"></a><br>Arcadia Bay</td><td valign="top"><a href="progressive_generation/003_learning_fields_hypothesis.webp"><img src="progressive_generation/003_learning_fields_hypothesis.webp" width="200" alt="Learning Fields Hypothesis"></a><br>Learning Fields Hypothesis</td><td valign="top"><a href="progressive_generation/001_dystopia.webp"><img src="progressive_generation/001_dystopia.webp" width="200" alt="Dystopia"></a><br>Dystopia</td></tr>
</table>

<!-- /portfolio -->
