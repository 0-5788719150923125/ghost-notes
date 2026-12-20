# One Day: a series nobody writes

**Status.** An idea, worth doing; nothing is built. A note whose episodes are rolled and not written: each day's number draws the place, the
hour, the weather, what goes on and what is said, the show is rendered by the build machines, and the latest few are what the README
and the project's page show. The same rolls, played live and not rendered, are a game: everyone who opens it on one day is in the
same place.

It is the opposite end of the app from a show an agent writes, and the test of the same claim: that what upstream keeps - engines,
laws, draws - is enough. Whatever such an episode lacks is a rule somebody still carries in their head.

## What there is for it

- A show from a seed: `Storyboard` draws one for a song, `data/draws/` draws a place's air, land, sky, sounds and crowd, a Routine
  says what goes on, a city grows its own streets.
- An app that is whole with no agent in it (design.md, "The framework runs with no agent"), a voice that runs on a processor, songs
  composed from a seed (`Composer`).
- A shelf of shipped props, palettes, climates and figures, every one of them free to use again.
- Exports that run on a display of their own, and a build that already publishes three releases and takes down the older ones.

What is missing is the top: nothing draws the PLACE. An agent writes a city's rows today, and a script its words.

## The shape of it

1. **A day is a number.** The date (UTC) is the seed, and nothing else is: no clock, no machine, no network. Each thing drawn takes
   its own salt, so a new draw never moves the ones before it.
2. **A place is drawn from kinds of place.** `data/places/`: each file rows with their numbers left as ranges, and what may go with
   what - a harbor has a coast, a desert no snow. Begun from the places already drawn by hand, one at a time.
3. **The words are drawn too.** Short ones: a grammar over lines people wrote, or none at all. A day with only its weather and its
   sounds is a good day.
4. **A day keeps the rules it was made by.** The rules change and an old day must not: a day names the version of `data/` it was
   rolled with, and a rule added today begins tomorrow.
5. **What is bad is thrown back.** A roll is measured before it is kept - how much of the frame is empty, how many things stand, how
   dark it is, whether anything moves, how long it runs - and a day that fails takes its next number. What no measure catches is the
   next measure.

## Where an agent is, and is not

None makes an episode, and none runs on a day's path: a day with no key, no network and nobody paying is the same day. An agent's work
is the RULES. Now and then (by hand at first, weekly at the most) one is run in CI over the last days' frames and measures, and what it
gives back is a pull request - a range, a kind of place, a measure - which a person takes or leaves. Its key is a secret of the
repository, with a spending limit of its own, in a workflow no pull request from outside can start, and it never pushes or merges.

## Where the episodes go

A workflow's artifacts need a login to download and are deleted after a while, so they cannot be linked from a README. The episodes
go to a release of their own (`one-day`, the last seven, older ones taken down as `publish_release.sh` does with builds) or to the
project's page, with a small looping picture of the newest for the README to show and link. Never into the repository: a video a day is
the repository's size in a month.

## What is hard

- **Pictures without a graphics card.** GitHub's ordinary machines draw in software. A city at full size may take hours there. To
  measure before anything else: one frame of each shipped place, 360 by 640. If it is too slow: a smaller kind of show (a visualizer, a
  letter at a desk), twenty seconds and not ninety, or the author's own machine as a runner at night - for this repository's own
  workflow alone, since a public repository's pull requests must never reach it.
- **The same everywhere.** What is DRAWN must be the same on every machine: whole numbers and the app's own rolls, never a physics
  result or a frame's time. How it looks may differ in the last digit, and does. A test holds it: one day's place hashed on Linux,
  Windows and macOS, which the build already starts on.
- **Sameness.** A hundred rolls of one set of rules look like one roll. The measure is a sheet of thirty days side by side: if two look
  like the same place, the ranges are wrong.

## The game

One Day, live: the app with one button, no account, nothing fetched but the rules. Everyone's today is the same place, it is gone at
midnight, and yesterday can be walked to by its number. What a person DOES there is undecided, and is the whole question of whether it
is a game or a window; the smallest thing that makes it one is something to find that everybody is looking for.

Its name belongs to somebody: a friend of the author's has a game of theirs called The One Day. Ask them before anything public carries it.

## Next

1. Measure: one frame of each shipped place in software on a build machine, and how long it took.
2. A day's number into an existing show, with no new rules: a visualizer or one shipped place with its sky, air, sounds and crowd
   drawn from the date. Thirty of them as one sheet, looked at.
3. The workflow: rendered daily, published, the last seven kept, the newest on the README.
4. `data/places/`: the first kind of place with its numbers as ranges, and the measures that throw a bad roll back.
5. The agent that proposes rules, when there are thirty days to look at.
6. The game, when step 4's sheet is worth walking into.

## To judge

- Whether a rolled place holds up beside a written one for twenty seconds. If it never does, this is a test of the build and not a series.
- Whether the series speaks, or is only seen and heard.
- What there is to do in a day.
