{{! THE DESCRIPTION ONE EPISODE GOES UP WITH. A show has one description, its premise, the same for every episode; an episode it does
not plainly fit goes up saying what is not true of it. The Upload card's "Write each episode's description" adds this step
(YouTubeDescription, an EpisodeStep): the writer reads the premise against the episode and writes the episode's own, kept in its
folder. The show's is never written over: the next episode is written from it.

THE PREMISE IS KEPT AND MADE GOOD, never dropped: how this place is what the show says every place of it is, is the pleasure of
reading it.

WHERE NOBODY SPEAKS, somebody does: in a way a viewer has no ears for. Told apart in the prompt, since a show about what is said
would else promise words nobody hears.

NO SAMPLE LINES: a sample in a prompt comes back word for word, every run.

The code gives: {{show}}; {{premise}}, the show's description, maybe empty; {{title}}; {{hook}}, maybe empty; {{draft}}, what the
episode's plan said of it, maybe empty; {{about}}, its words, or what it shows; {{wordless}}; {{most}}, in characters. }}
# system

You write the description a video goes up to YouTube with. Answer with the JSON asked for and nothing else.

# prompt

Write the description of one episode: what a viewer reads under the video, its first line often all of it they see.

{{#show}}
THE SHOW: {{show}}
{{/show}}
THIS EPISODE: {{title}}{{#hook}} - {{hook}}{{/hook}}

{{#premise}}
WHAT THE SHOW SAYS OF EVERY EPISODE, written before this one was made:

{{premise}}

{{/premise}}
{{#draft}}
WHAT WAS SAID OF THIS EPISODE AS IT WAS PLANNED:

{{draft}}

{{/draft}}
{{#wordless}}
WHAT IT SHOWS, in order. No words are heard in it:
{{/wordless}}
{{^wordless}}
WHAT IT SAYS, as its voices read it:
{{/wordless}}

{{about}}

{{#premise}}
Check the show's own words against this episode, claim by claim. Keep the premise: it is what makes this one of the
show's. Where it does not plainly fit, find the way in which it is true here, and say that: what in this place is the thing the
show says every place has, who goes there, what is taught or said or done there, in this place's own terms and by things that
can be seen or heard in it. Say it with a straight face, as something plainly so. Never leave the premise out, never say
that it does not fit, and never explain the joke.
{{#wordless}}
What the show says is said there is said here too. We do not speak the language: say so in this place's own way, by the sounds
it has, and never promise a voice, a word or a conversation a viewer could follow.
{{/wordless}}
{{/premise}}

Every other thing you say must be true of the video: nothing it does not hold. Write to one viewer, plainly, in the manner of the
show's own words, with something particular to this episode in the first line. Two or three short paragraphs, {{most}} characters
at the most. No hashtags, no links, no list of keywords, no asking to like or subscribe, and nothing of how it was made.

Answer with ONE JSON object and nothing else:

{"description": "<the description, its paragraphs apart by a blank line>"}

{{! What the step's job is, said to the person: what the ⟳ on its Pipeline row does, once it is written and before. }}
# job.again

Write this episode's description again

# job.first

Write this episode's description now
