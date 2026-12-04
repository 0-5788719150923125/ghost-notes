# The neural voices

**Status.** Built: Kokoro reads (its packs the speakers), blends and moves between readers, inflects from the text, sings,
and is taught a person's voice on the Voice training card; Piper stays for an actor's own voice. Double reads a Kokoro take
twice, the second on the first's plan in a style nudged a hair, its phase held near the first's and its difference to
the dial's width, each mostly in its own ear (hosts/voice/twin.py). The author's ear is still awaited on most of it (Open).

## Next
- Varied sentence ends. Every male pack and Emma end each sentence on one falling curve, often in creak. A rule in
  `hosts/voice/inflection.py`: a seeded fall (gentle or level, a paragraph's last deeper, never above the word's start) with
  the last vowel's energy held so it stays voiced. The prototype awaits the ear.
- Pitch made in the model, not resampled: the Arc and the Tone's pitch as an F0 curve, as inflection already is; the Tone's
  `noise` column as that curve's range and `noise_w` as a seeded jitter of the plan (both do nothing on Kokoro).
- Kokoro's own dwell at a mark measured, and the pause figures (`DWELL`, `PAUSE_AFTER`) made per backend; they are Piper's.
- A floor of two frames on a vowel inside a sentence at a fast Pace: one-frame words ("at", "he", "to") come and go from one
  render to the next. About 2% longer.
- An inflection row on the Voice card, to turn it off or tune it.
- Moving blends keyed to words: an aside toward one reader, emphasis toward another. The moving graph takes them; the line
  has no way to say them.
- Blending further: Piper's libritts readers (its speaker embedding a Gather that can be patched as `rest_floor` was), voice
  arithmetic (A + B - C, an accent moved), and a search from a blend toward a recording.
- Teaching a voice: more of the speaker's ordinary voice; Hear without Whisper's voice-activity filter for a voice alone (it
  drops whole videos; an actor's mouth still needs it); a style per recording; a better aligner than a warp from another
  voice; their own delivery once the data carries it; CTranslate2 on the graphics card in the app. Left to close: the floor
  between words (61 dB down, stock 71) and 2.4-4 kHz about 6 dB short. The card keeps its recipe until the ear judges.
- A taught voice learns on `ids_of`, which carries no dictionary reading, so it learns eSpeak's ɪ where the reading sends the
  happy vowel's i: `utterances.py` needs the dictionary reading too.
- "Ha." alone at Pace 0.85 is still misheard; where Kokoro's silent head comes from is not traced.
- The int8 graph (`model_quantized.onnx`), quicker on a processor, heard before it is used.
- Double's two readings as a choice, not only a mix: each word scored for what goes wrong (a click's high transient, a pitch
  jump, a sound held past the readers' range) and the better reading's kept, at word edges the two already share (twin.py
  lays them on one clock). Read once the doubled voice has been heard.
- On Piper: the comma rest rendered by the model (`rest_floor`) rather than spliced, and a `dur_cap` ceiling per id so the
  blank `_trim_rests` cuts is capped before the audio exists.
- A Chatterbox trial, nothing built: Nano in a script on its own venv, its built-in voice and then ten seconds of the
  speaker, and a Kokoro take re-voiced by S3Gen; measured for speed on this processor, words misheard and word times after
  conversion. Chatterbox reads with no phonemes, plan or timings; only its voice conversion keeps what the reading leans on.

## Open
- "Manzanita (clearest)" and "Manzanita (more of her)" by ear.
- Blends: whether kept full sounds fuller than the mix or only louder, whether Min earns its row, and the Lab with the
  voice's rows beside its readers.
- Moving voices and the Lab's lanes, by hand and ear; inflection on a moving voice, and the `inflect` mark.
- Double by ear: where on the dial one voice turns into two, whether 70/30 is the split, and whether the same second voice
  through a whole reading (one seed) is right or each voice wants its own.
- Whole readings: the last words, the words before a sentence, the shorter rests between sentences, a fast reading's vowels.
- Emma's "Oh" heard as "Low" and "Wow" as "Well": her diphthongs spelled as two symbols fix it, but change every "no",
  "road" and "now" she says.
