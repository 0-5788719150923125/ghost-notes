{{! A THUMBNAIL PAINTED FOR EACH EPISODE. The YouTube card's Thumbnail, Painted, adds this step to the card that makes the
episode (YouTubeThumbnail, an EpisodeStep): the writer reads the episode and designs the thumbnail - what is painted, the words on
it and how they are lettered - the painter paints it, and the code cuts it to YouTube's shape (1280x720).

TRUE OF THE VIDEO: a thumbnail that promises what the video does not hold misleads the viewer who clicks it - and YouTube counts
it as misleading - so the writer shows something the video holds, and its words are a hook the video pays off.

MADE TO BE CLICKED: a thumbnail is seen no bigger than a stamp among a dozen others, so it shows the moment that raises a question,
close and bold, and leaves room for its words. THE WORDS ARE DESIGNED, NOT JUST CHOSEN: left to itself an image model sets plain
white block capitals in the middle, too large, so the writer says how they are lettered and where they sit (`lettering`), and the
painter letters them so. The lower right is never used: YouTube prints the video's length there.

THE EPISODE'S OWN PICTURES (a show's paintings, a letter's or a book's pictures), when it has any and the card's "Match the
video's pictures" is ticked, are shown to the writer, who names the ones the painter is handed to paint after - and naming none,
the code hands it a few spread through them. The thumbnail is one more of them: the writer designs a picture of their world in
their medium and colors, and the painter paints as they are painted.

NO SAMPLE BRIEF, PHRASE OR TYPEFACE: a sample in a prompt comes back word for word, every run, so the format is placeholders only
and the lettering is described by what it does, never by a named face.

ANOTHER IS ANOTHER: every thumbnail painted is kept for the author to pick between, so the writer is shown the ones already kept -
their briefs, words and lettering - and told to make one unlike them.

The code gives: {{show}}, {{title}}, {{description}}, each maybe empty; {{words}}, or what it shows where it is {{wordless}}; {{pictures}} (how many pictures the writer is
shown, 0 for none); {{earlier}}, the thumbnails already kept for the video, each its {{n}}, its {{brief}}, its {{said}} (its
words, maybe empty) and its {{look}} (how they were lettered, maybe empty), none the first time. The painter's part: {{picture}},
{{words}} (maybe empty), {{lettering}} (maybe empty), {{refs}} (whether it is handed pictures to follow) and {{portrait}} (a
portrait video's thumbnail).

A THUMBNAIL REFINED (the card's Refine…, YouTubeThumbnail.refine): one that is mostly right is handed back to a painter with only
what the author asks changed, and everything else kept as it is, its words and their lettering included unless the ask is about
them. The code gives {{direction}} (the author's ask, as written), {{picture}} (the brief it was painted from), {{words}} and
{{lettering}} (maybe empty) and {{portrait}}. }}
# system

You design the thumbnail a video goes up to YouTube with: the picture, the words on it and how they are
lettered. Answer with the JSON asked for and nothing else.

# prompt

Design the thumbnail for one video: the picture a viewer sees before choosing to watch it, often no bigger
than a stamp in a list on a phone, among a dozen others. Its one job is to make that viewer stop and want to
know more.

{{#show}}
THE SHOW: {{show}}
{{/show}}
{{#title}}
THIS VIDEO'S TITLE, printed under the thumbnail: {{title}}
{{/title}}
{{#description}}
ITS DESCRIPTION: {{description}}
{{/description}}

{{#wordless}}
WHAT THE VIDEO SHOWS, in order. Nobody speaks in it:
{{/wordless}}
{{^wordless}}
WHAT THE VIDEO SAYS, as its voice reads it:
{{/wordless}}

{{words}}

{{#pictures}}
THE VIDEO'S OWN PICTURES are attached, numbered 1 to {{pictures}} in the order the video shows them. The
thumbnail must look like one more of them, as if it came from the same video: the painter is handed the ones
you name - naming none, a few of them - and paints in their look. So design a picture of their world, the same
kind of picture in their medium, their style and their colors, and name the ones whose look comes closest to
what you design.
{{/pictures}}
THE PICTURE: show the moment of this video that raises a question - something strange, tense, funny or at
stake, caught at its height - rather than a calm view of everything in it. One clear subject, close and large,
cropped boldly, with strong light and dark{{^pictures}} and colors that stand apart{{/pictures}}{{#pictures}},
in the pictures' own colors{{/pictures}}, on a ground plain enough to read at a glance. Set the subject to one
side, leaving the other side free for the words if it has any. Nothing the video does not hold: no scene,
promise or person that is not in it.

THE WORDS are your choice: none, or two to four that the title does not already say - a hook the video pays
off, never a summary of the title and never a promise it does not keep. No logo, no watermark, no border, and
no channel's name unless the title says it.

THEIR LETTERING is yours to design, as a designer would for this one video - never plain white block capitals
set in the middle. Lettering with character that belongs to the video's world and mood; one word set apart
from the rest, larger or in another color; a color that stands out from what lies behind it and an edge that
keeps it readable over anything - an outline, a shadow or a band behind it. Its largest word about a fifth to
a quarter of the frame's height, no larger unless the words are the whole picture. Set in the part of the
frame the subject leaves free, never over the subject's face, and never in the lower right corner, where
YouTube prints the video's length. Or let the words stand in the picture itself, written on something in it,
as they would be there.

Write for the painter everything it must paint: the subject, where it is, the light, the colors and how it is
framed. The painter sees only what you write{{#pictures}} and the pictures you hand it{{/pictures}}. Say how
the words are lettered and where they sit in `lettering`, apart from the picture.

{{#earlier}}
THUMBNAILS ALREADY PAINTED FOR THIS VIDEO, as their briefs were written. The author keeps every one and has
asked for another to choose from, so one like these is wasted: show another subject or moment of the video,
framed another way, in other colors, with other words or none - never the words of one of these - lettered
another way.
{{/earlier}}
{{#each earlier}}
{{n}}. {{brief}}{{#said}} Its words: "{{said}}".{{/said}}{{^said}} No words on it.{{/said}}{{#look}} Lettered:
{{look}}{{/look}}
{{/each}}
{{#earlier}}

{{/earlier}}
Answer with ONE JSON object and nothing else:

{{#pictures}}
{"picture": "<what the painter paints>", "words": "<the words on it, or empty>", "lettering": "<how they are
lettered and where they sit, or empty>", "after": [<the numbers of the pictures the painter is handed, or
none>]}
{{/pictures}}
{{^pictures}}
{"picture": "<what the painter paints>", "words": "<the words on it, or empty>", "lettering": "<how they are
lettered and where they sit, or empty>"}
{{/pictures}}

# painter

Paint the thumbnail of a YouTube video.

{{picture}}

{{#words}}
THE WORDS ON IT, exactly these and no others, every letter spelled as given: "{{words}}".{{#lettering}} Letter
them so: {{lettering}}{{/lettering}}{{^lettering}} Letter them with character, in a style that belongs to the
picture's world, one word set apart, with an edge that keeps them readable over anything - never plain white
block capitals in the middle.{{/lettering}} Readable at the size of a stamp, over nothing that matters, and
clear of the lower right corner.
{{/words}}
{{^words}}
No text, letters or numbers anywhere in it.
{{/words}}
{{#refs}}
The attached pictures are frames of the video itself. Paint the thumbnail as one more of them, so it looks as
if it came from the same video: their medium and how they are painted or drawn, their colors, their light and
their world - never another style. Never copy one whole.
{{/refs}}
FORMAT: {{#portrait}}PORTRAIT 9:16{{/portrait}}{{^portrait}}LANDSCAPE 16:9{{/portrait}}. It is cut to exactly
that shape from whatever size is painted, so keep everything that matters away from the edges. No border, no
frame, no watermark, no signature.

# refine

The attached image is the thumbnail of a YouTube video, right in almost every way. Paint it again with ONLY
the change asked below: the same thumbnail, edited where it is asked and nowhere else.

WHAT TO CHANGE, as the author asks:

<direction>
{{direction}}
</direction>

What it was painted from, for what each thing in it is:

<description>
{{picture}}
</description>

{{#words}}
THE WORDS ON IT are "{{words}}"{{#lettering}}, lettered so: {{lettering}}{{/lettering}}. Keep them exactly as
they are - every letter, its lettering and its place - unless the author asks to change them; where the ask
changes them, spell every letter as the ask gives it, readable at the size of a stamp and clear of the lower
right corner.
{{/words}}
{{^words}}
It has no words on it: add none unless the author asks for them.
{{/words}}
Change what the author asks, and only what that change needs to look right where it meets the rest. Everything
else stays exactly as it is in the attached image: the composition and framing, the light, every color, the
style and its texture, and every person and thing the ask does not name, in the same place and pose. Where
people are in it, each has the anatomy a person has unless the description says otherwise.

FORMAT: {{#portrait}}PORTRAIT 9:16{{/portrait}}{{^portrait}}LANDSCAPE 16:9{{/portrait}}, the attached image's
own shape. It is cut to exactly that shape from whatever size is painted, so keep everything that matters away
from the edges. No border, no frame, no watermark, no signature.

{{! What the step's job is, said to the person: what the ⟳ on its Pipeline row does, once a thumbnail is painted and before. }}
# job.again

Paint another thumbnail for this episode, unlike the ones before - they are kept, and the Upload card steps
between them

# job.first

Paint this episode's thumbnail now
