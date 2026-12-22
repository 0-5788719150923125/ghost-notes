{{! WHAT EVERY SHOW'S EPISODE IS CALLED - one rule for every producer that names an episode: Cards'
producer (rules/table/producer.md) includes it - as Proof's framer did until Proof became a table show
(the user, 2026-10-15, asking Proof for "a proper episode name" the way Cards makes one). The code
gives {{uploads_as}}: the YouTube card's template with the show's name in it and the episode's place
marked (YouTube.title_shape), or nothing when the line is the episode's title alone.

THE EPISODE'S TITLE. Asked for "the video's title, as it appears on YouTube", a producer wrote a whole
one, the genre's keyword heading and all - "Yes Or No Tarot: Ask As Many Times As It Takes", for a show
that uploads as "%title%: %episode%": two colons and "Tarot" twice (the user, 2026-10-11). It is shown
the line its title goes up in ({{uploads_as}}: the YouTube card's template with the show's name in it,
YouTube.title_shape - nothing when the line is the episode's title alone) and writes for the whole of it.
THE CAPITALS were the agents' own as well - no code touches a title: every one came back with a capital
on every word, the genre's habit, and each is read back to the next producer among the earlier
episodes. It is asked for title case in so many words, and given no sample title to copy. }}
# title

THE TITLE, `episode_title`, is set in title case, the way an editor sets a headline: its main words
capitalized, and the small words inside it - articles, short prepositions, short conjunctions - left in
lowercase. A capital on every word is the mistake to avoid.
{{#uploads_as}}
The video goes up as "{{uploads_as}}": `episode_title` is only the part marked there, and the rest is printed
round it every time. Write it for that whole line, as a viewer meets it in a list of videos. The line already
says the show's name, so the episode's part says neither the name nor the words in it again. The line already
has its own break, so a second one inside the episode's part - a colon, a dash, a bar - makes it read as three
headings: keep the episode's part one phrase.
{{/uploads_as}}

{{! THE EPISODE'S HOOK, `hook`: what its video says of itself on a short-video feed, apart from its title (which is also the line
under the show's name on its title screen). The code gives {{hooks_as}}: the Upload card's template with the hook's place marked
(ShowPublish.hook_shape), or nothing when the line names no hook. }}
# hook

HOOK. The `hook` is what the video says of itself to someone scrolling a short-video feed, the moment before they decide to stay.
It says what is happening in this episode, or where: the place, the hour, who is there and what hangs on it - in plain words, as
one line of at most a dozen words, in sentence case. It promises the episode and never gives away how it turns or ends. No
hashtags, no emoji, no quotation marks, and not the show's name.
{{#hooks_as}}
The video goes up as "{{hooks_as}}": the hook is only the part marked [hook], and the rest is printed round it every time, so
it says none of that again.
{{/hooks_as}}

{{! What an episode's step does, said to the person on its Pipeline row (EpisodeSteps): its own words ({{again}}), while the episode
has no words yet to make it from. }}
# job.wordless

{{again}} - once there are words to make it from

{{! What an episode's rows say of any show made in steps (EpisodeRows): its ⟳s, and what a step came to. }}
# job.group

Make everything in {{group}} again

# job.group_asks

{{n}} steps go a version back and are made again, and then everything made from them, in order - but those
changed by hand.

# job.again_any

Make {{name}} again

# job.locked_stale

Changed by hand, and older than what it is made from: Generate leaves it as the hand left it - ⟳ makes it again from them,
the hand's version kept a version back

# job.updates

Changed by hand, and older than what it is made from: Generate brings it up to date, changing only what those need and keeping
the hand's changes

# job.hand_stale

Changed by hand, and older than what it is made from: Generate leaves it as the hand left it - ⟳ makes it again from them,
the hand's version kept a version back

# job.update

Update: bring it up to what it is made from now, changing only what that needs and keeping the hand's changes

# job.queue_after

{{again}} - queue after its inputs are ready

# job.once_made

{{again}} - once what it is made from is made

# job.remakes

Nothing is thrown away - what stands goes a version back - and everything made from it is made again after it,
in order, unless a hand changed it (that stops it there): {{named}}{{#more}} and {{more}} more{{/more}}.

# job.by_hand

Nobody here makes this: it goes on once its file is written - {{file}}

# job.resume

Continue the saved draft with its remaining looks and completed observations. It spends the writer's quota.

# job.restarts

This starts over and replaces the interrupted step's saved progress.
{{#asks}}
{{asks}}
{{/asks}}

# came_to.words

{{#n}}{{n}} words{{/n}}

# came_to.cards

{{n}} card{{#many}}s{{/many}}

# draw_unplanned

the plan has no spread

# draw_short

the deck has {{has}} cards and this spread needs {{needs}} (the plan was made for a bigger deck: New episode)

# came_to.parts

{{name}}, {{n}} parts

# came_to.elements

{{name}}, {{n}} elements

# came_to.things

{{n}} thing{{#many}}s{{/many}}

# came_to.acts

{{n}} act{{#many}}s{{/many}}

# changed.script

Edit the whole script: the words between its marks go back to their passages, each kept as yours.

# changed.words

Edit these words by hand: kept as yours, the script put together again from them.

# changed.data

Edit what was made, as JSON: taken back if it is still a map, kept as yours, what stood a version back.

# changed.picture

Use a picture of your own instead: imported over this one, kept as yours, what stood a version back.

{{! What a writer asked again is told where its last answer could not be kept ({{reply}}, {{why}}), after the same question. }}
# standing

THIS STANDS ALREADY, and a hand has changed it since it was made. What it is made from has changed since too: {{changed}}.
Bring it up to date: answer as you would make it, but starting from it as it stands below, and change only what the changed
{{changed}} needs. Everything else stays exactly as it is, and what the hand changed most of all.

<as_it_stands>
{{standing}}
</as_it_stands>

# unkept

YOU HAVE ANSWERED THIS ONCE ALREADY, and the answer could not be kept. It was:

<your_last_answer>
{{reply}}
</your_last_answer>

WHY: {{why}}

Put right what that says, and anything else of the same kind, and give the whole answer again with the rest as it was.
