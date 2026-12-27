{{! THE TAGS A VIDEO GOES UP WITH, written for each episode from what it says (the user, 2026-10-18: "I
want to be able to enable/disable the management of tags applied to the video, based upon the
script/content of the video. Today, we have just a static list. I would like to allow the 'Generate'
button to override/rewrite those tags, to be something more appropriate to the upload"). The YouTube
card's "Write each episode's tags" box adds this step to the card that makes the episode (YouTubeTags,
an EpisodeStep); the answer REPLACES the note's tags, the one list every upload takes (2026-10-19: "I
never know which tags are truly going to be applied").

THE NOTE'S TAGS ARE SHOWN, NOT IMPOSED: they are what the author tags the show's videos with - the show,
its subject - or what the last episode's writer left there, so the writer keeps the ones that fit this
video and leaves out the rest, rather than losing what the author chose or pasting it in whole.

THE WORDS ARE THE VIDEO: the reading as the voice says it, its marks taken out. A tag names what is in
it and never what is not - a tag that promises what the video does not hold misleads the viewer who
searched for it.

NO SAMPLE TAGS: a sample in a prompt comes back word for word, every run, so the format is
placeholders only.

NOTHING THE TITLE OR DESCRIPTION SAYS ALREADY (the user, 2026-10-30: "The tag-writer keeps choosing
keywords that already exist in the title and description ... YouTube tags are for relevant, similar
themes and ideas, or things that might be in the video but not in text/metadata"): told to name what
the video is about, the writer had copied what it was shown - a whole title as a tag, the show's name,
a phrase from the description. The show's name, the title and the description go up with the video
and are searched already; the code drops a tag whose every word is in them as well (YouTubeTags.land).

YOUTUBE'S LIMIT is held by the code (YouTube.fit_tags drops what is past {{most}} characters, counted
as YouTube counts them); the writer is told it so the tags that matter most come first.

THE ORDER IS THE CHOICE FOR TIKTOK: a caption there takes {{few}} hashtags, the title's own among them, and the
code gives it the first ones (TikTok.hashtags_beside). So the order is by importance, never by how particular
a tag is: a detail nobody searches for is true of the video and still belongs late.

The code gives: {{show}}, {{title}}, {{description}} and {{given}} (the note's tags), each maybe
empty; {{words}}, or what it shows where it is {{wordless}}; {{most}} and {{few}}. }}
# system

You write the tags a video goes up to YouTube with. Answer with the JSON asked for and nothing else.

# prompt

Write the YouTube tags for one video: the words and short phrases a viewer would search for to find it, each
one true of what the video holds.

{{#show}}
THE SHOW: {{show}}
{{/show}}
{{#title}}
THIS VIDEO'S TITLE: {{title}}
{{/title}}
{{#description}}
ITS DESCRIPTION: {{description}}
{{/description}}
{{#given}}
THE SHOW'S TAGS NOW, which yours replace: {{given}}. Keep the ones that fit this video, and leave out the ones
that do not.
{{/given}}

{{#wordless}}
WHAT THE VIDEO SHOWS, in order. Nobody speaks in it:
{{/wordless}}
{{^wordless}}
WHAT THE VIDEO SAYS, as its voice reads it:
{{/wordless}}

{{words}}

The show's name, the title and the description go up with the video, and YouTube searches them already: a tag
that says only what they say adds nothing. Leave out every tag whose words are all in them - the title or a
piece of it, the show's name, a name or phrase from the description - even one of the show's tags above.

Name what a viewer might search for and be glad to find this video: the particular things it covers and the
names it uses that the title and description leave out, the other words people use for its subject, and the
related subjects, themes and ideas it touches, the kind of video it is among them.
Every tag must be true of this video: nothing it does not hold, no other channel's or creator's name unless the
video is about them, and no brand it does not name.

Each tag is a word or a short phrase of a few words, written the way people search: in lowercase except for
names, in the language the video speaks, with no hashtag sign, no comma and no quotation mark inside it. No
tag repeats another in a different case, number or word order.

YouTube takes {{most}} characters of tags in all - each tag, a comma between tags, and two quotation marks
round any tag with a space in it - and the ones past that are dropped. Write between ten and twenty.

SORT THEM BY IMPORTANCE, the most important first. TikTok takes no more than {{few}}, as hashtags, and it takes
them from the top of your list: the first {{few}} have to do the whole job by themselves. A tag is important when
many people look for it and this video is what they hope to find: its main subject, the kind of video it is, the
theme it is really about. Make the first {{few}} different from each other, each clear to somebody who knows nothing
of the video and short enough to read as one hashtag with its spaces gone. A character's name, a prop or a passing detail
comes last, however particular it is to this video, unless people already search for it by that name.

Answer with ONE JSON object and nothing else:

{"tags": ["<a tag>", "<another tag>"]}

{{! What the step's job is, said to the person: what the ⟳ on its Pipeline row does, once tags are written and before. }}
# job.again

Write this episode's tags again

# job.first

Write this episode's tags now
