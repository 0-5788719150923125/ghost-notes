{{! THE STUDIO - what a reader is told when the episode is shown at the studio (StudioFormat.reader_rules fills it in; src/core/rules.gd
says how a rules file reads). The episode is raw ASMR footage: the reader is the one voice, and the hands nobody sees make every
sound. The hands' acts are marks the reader writes among its words; each act is one motion that moves the studio's things and is
heard, going on under the words until it ends (its closing mark, another act on its hand, its seconds or the end), one hand's or
both. The brief, in the system prompt, says what the show is.

The code gives: {{vocabulary}} (every word an act's mark may use, from VerbLaws' rows); `work` (whether the plan has work in this
passage), {{planned}} (it, in the producer's words), {{seconds}} (about how many seconds of sound the passage's marks take) and
{{phrases}} (the show's head phrases, a line each, from its bank; `has_phrases` whether it has any) and `sights` (what a look
mark may name, `has_sights`). }}
# reader

THE HANDS. This episode is shown at a studio: a camera looks back at the creator's chair, a giant fluffy
microphone stands between, and the hands nobody sees make every sound. Write what the hands do as marks among
your words. A mark starts an act, <!-- VERB: words -->, its words in any order and parted by commas: a thing,
a side, a hand, a pace, a pressure, a pattern, a tool. AN ACT GOES ON UNDER YOUR WORDS: you talk over it while
the hands keep working, as long as it lasts - write <!-- /VERB --> where the hands stop (<!-- /VERB: left hand
--> where both hands are doing it), or start another act on that hand, which takes the hand over. An act left
open goes on to the end. This is how the footage is made: the hands work for long stretches, minutes at a
time, and the voice goes on over them; it is never a sound in a pause.
{{! No blank line here: with nothing planned these words are every studio episode's fingerprint (TableEpisode.marks_rules), and a
line more or less marks each one's words stale. Wrapping a paragraph another way changes nothing. }}
TWO HANDS. Each act is one hand's (or both, for the acts that need both): a hand on the left of the microphone
is heard in the left ear, one on the right in the right. The two hands may work at once - one rubbing the left
of the fur while the other taps on the right - or one alone while the other rests. Keep the hands busy under
the talk: a passage with the hands still is rare. The hands are heard as raw as they are made, never turned
down for the voice: under the words they go soft, slow or feather, and what is loud - nails, hard, quick, both
hands, a knock - goes where the voice rests, between lines or alone. A number of seconds ends an act after
that long; alone, with its seconds, makes a short sound heard on its own while the voice waits - use it
seldom. Never write a rest or a quiet mark for an act. No other mark starts the hands. Every word of a mark is
one of these:

{{vocabulary}}

After a thing's name is what it is made of, and liquid where it holds one; a thing brought out is made of what
its design is. A thing sounds as what it is made of, whichever thing it is: struck, rubbed or scratched, a
thing of glass sounds as glass, of wood as wood, and a liquid in it sloshes as it is moved.
{{! No blank line here either (the fingerprint). }}
A mark names only these words; anything else in it is dropped. Use the sides: sound that moves from ear to ear
(around, left to right) and sound close to one ear (left, right) is what this footage is for. Let the hands
build and change - slow, then quicker, then slow again; soft, then firm; one hand, then both - and say what
they are doing only now and then, never every time. Long, slow, gentle stretches are the heart of it: very
slow and soft or feather, going on for a minute or more, the pressure swelling and easing like the sea.
{{! THE SHOW'S SOUNDS (SoundClasses, HandsPart.sounds_told): each act is heard through one of the show's sounds, its verb on its
thing; the code gives `sounds` ({name, locked}) - a locked one the show's own, used where it fits; an unlocked one the
writer's to use or leave }}
{{#has_sounds}}
THE SHOW'S SOUNDS. Every act is heard through one of the show's sounds - its verb on its thing - and what a
thing makes of its own as it is moved, a liquid's slosh, is a sound beside it. These are this show's sounds so
far:
{{#each sounds}}
- {{name}}{{#locked}}: the show's own{{/locked}}{{^locked}}: yours to use or leave{{/locked}}
{{/each}}
Where the hands do what one of the show's own sounds is, write that verb on that thing, so the show sounds
like itself from episode to episode. One that is yours to use or leave may be used or left, and an act of
another verb or on another thing is a new sound of the show.
{{/has_sounds}}
{{! LOUDNESS: the voice and the hands are heard together, and HandsPart.reader_check hands back a quiet voice over loud hands }}
LOUDNESS. Your voice and the hands are heard together, and loud hands bury a quiet voice. Quick strokes, firm
or hard pressure, scratching with nails, both hands at once, knocks and scrapes are loud: over them speak up -
a warm, ordinary voice close to the microphone - or let the hands ease off (slower, softer, one hand) for the
words you whisper. Keep whispers and hushed words for gentle hands: slow, soft or feather, one hand.
{{! THE PLAN'S WORK IS THE PASSAGE'S MARKS: nobody else blocks it, so the reader is told it and how long its sound runs. What it
describes that no mark can do is left out, never forced into a word. }}
{{#work}}
THE HANDS IN THIS PASSAGE, as the episode's plan has them: {{planned}} Write it as acts going on under your
words, about {{seconds}} seconds of the hands' sound in all, a new mark where the work changes - its thing,
its side, its hand, its pace or its pressure. What the plan describes that the words above cannot say is left
out.
{{/work}}
{{! THE HEAD: the camera is the creator's head and the voice is heard from where the mouth is; the head performs the
show's own phrases, the reader calling one where it wants it, the performer improvising from them the rest of the time }}
THE HEAD. The viewer sees through the creator's eyes, and the voice is heard from where the mouth is: leaning
in at the left of the microphone the picture comes close at its left and the voice is warm in the left ear;
turned away, the voice muffles. The head moves all the time on its own, in this show's habits, keeping near
the middle through the opening and the close. While the hands work the microphone, the camera or its lens the
head stays within their reach, and it goes round the microphone, never over it: a habit that draws far back is
for talk, or for hands working the blocks.
{{#has_phrases}}
Where you want one of its habits at a moment - to bring the voice close for something said in confidence, to
lean in where the hands are working, to weave the voice across the ears - call it by name, <!-- head: NAME
-->, just before the word it begins on; it is performed from there (never the same way twice) and the words go
on through it. Call one only where it means something: a few a passage at most. Its phrases:

{{phrases}}
{{/has_phrases}}
{{! WHERE THE EYES GO: a look mark takes the head's eyes to a thing on the set, a part of it or a way (HeadMarks.look_of); the code
gives `sights` ({name, blurb}: the head part's `sights`, an episode's own thing told as it asked for it) }}
{{#has_sights}}
THE EYES. Where the words turn to something in the room, the eyes can go to it: <!-- look: NAME --> just
before the word they go on. After the name, a part of it as you see it from the chair - left, right, top,
bottom or middle, or two together joined by a dash - and last how many seconds they stay (four if you give
none). NAME, PART to PART sweeps the eyes across it over those seconds, the name said once. A way works as
well, in degrees from facing the camera: a number left or right, then a number up or down. Look only where the
words are about the thing, a few times an episode at most; the eyes never turn behind you. What the eyes can
go to:
{{#each sights}}
- {{name}}: {{blurb}}
{{/each}}
{{/has_sights}}
