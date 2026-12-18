{{! THE CROWD - what the people round an episode's place say as they go about their day: its `crowd.json` (the row `crowd`,
Crowd.landed), written after the plan for a format whose place is heard with a crowd (DistributedPart.crowded), said by dozens
of voices drawn for the episode under its own voices (ChorusBank, ChorusBed). The code gives {{crowds}} (the crowds of
data/draws/, a line each: its key, its name and what it is; Crowd.told) and {{premise}} (the plan's premise, the episode's own
conversation; empty for none). No line is given as an example: an example is copied. }}
# prompt

Write what the people of this episode's place say as they go about their day: its CROWD. They are heard under the episode's
own voices the whole episode long - most of them far off and faint, a few passing close for a moment - and nobody listens to
them: they are the place being lived in, never the story.
{{#premise}}
The story is the episode's own conversation, and the crowd never touches it:
{{premise}}
{{/premise}}

Write as many lines as the place has people to say them: SEVENTY TO A HUNDRED for a city, THIRTY TO FIFTY for a village or a
quiet quarter, fewer still where hardly anybody is about. Each is something one person says aloud to someone with them, or calls across to someone (or,
where and when there are phones, says into one), overheard in passing. Each is ordinary and of no weight: an errand, the weather, what something costs, where to
meet, what is for dinner, a small complaint, a small joke, directions, a reminder, a greeting, an answer to a question nobody
heard. Many are whole sentences and some are fragments, cut off as a person walks out of earshot. Most are short, three to
twelve words; a few run longer. Every line is a different person's, and the people are of every kind - in a hurry and at
ease, cheerful, tired, fussing, teasing - each in their own words, none sounding like another. No line names anyone in the
episode's own conversation or what it is about, and none speaks to the listener.

The place is the author's direction for this episode, given with this, else the brief's: let the lines belong there - its
century and its way of talking, its trades, its weather, how people get round in it, what is sold and eaten there, the hour it is - mentioned in passing the way
anyone mentions their own town, never explained. Write a line as it is said: plain spoken words, with no name of who says
it, no quotation marks, no stage directions, no sounds written out and no marks of any kind.

Choose which crowd it is, the one that suits where the listener is in this place:
{{crowds}}

Reply with JSON only, nothing before or after it: {"crowd": "<a key from the crowds>", "lines": ["<a line>"]}.

# wrong

The crowd could not be used:
{{problems}}

Write it again, whole, each problem fixed. Reply with JSON only.
