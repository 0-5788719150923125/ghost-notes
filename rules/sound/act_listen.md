{{! A SOUND HEARD - the tool one of a show's sounds' Refine hears it by (data/toolsets/act_sound.json, beside the text's own tools): the acts that
call it made again with its knobs as they stand, the first windows of its calls made by the music host
(hosts/music/contact.py) and told back as numbers, the whole sound's and each layer's (every contact of one kind, or every
hit).

A SOUND IS HEARD, NEVER GUESSED: the writer listens before and after a change and says what it heard. }}
# tools.listen.label

Listen

# tools.listen.blurb

Hear the sound as its knobs stand now, in the acts that call it: it is made again where the knobs changed
(this can take a minute), then told as numbers - the whole sound's loudness, and each layer's loudness,
loudest moment, brightness, the band most of it lies in, and how far it is under the loudest layer.

{{! What listening adds to the text's own tools' instructions. }}
# instructions

listen makes the sound as its knobs stand and tells you what it sounds like, layer by layer; listen before a
change to hear how it stands and after it to hear what changed.

{{! What the tool answers. }}
# replies.closed

No act calls the sound now: the author has left it, or the episode no longer calls it. Stop here.

# replies.unmade

The sound could not be made: {{why}}

# replies.slow

The sound is still being made. Listen again in a moment.

{{! WHAT A SOUND SOUNDS LIKE, as `listen` tells it (ContactSounds.told): {{seconds}} (how much of it was heard),
{{windows}} (of how many seconds in all), {{average}} and {{loudest}} (dBFS), and the list `layers` ({layer, db, loudest,
bright, lo, hi, under}: dBFS, Hz, and dB under the loudest layer). }}
# heard

heard {{seconds}} s of the sound ({{windows}} s of its calls in all): on average {{average}} dB, loudest
{{loudest}} dB (full scale 0)

its layers, each as made before the mix's gentle squeeze and room:
{{#each layers}}
- {{layer}}: {{db}} dB on average, loudest {{loudest}} dB, brightness {{bright}} Hz, most of it {{lo}}-{{hi}}
Hz, {{under}} dB under the loudest layer
{{/each}}
