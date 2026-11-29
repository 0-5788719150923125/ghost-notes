# The formant voice

**Status.** Built: Ghost Notes' own source-filter synthesizer is one of the Voice card's voices (`FormantVoice`), bred and
caught in its Lab's fishing game (`VoiceFishing`), echoed from a recording and singing a score. Still awaited: the author's
ear on a reading in a bred voice beside the neural ones.

## Next
- Sampled sources: a pitched, harmonically rich sample (a cello note, a pad) pitch-tracked and looped as the glottal source
  in place of the pulse train.
- The population: the script rendered by many sampled voices at once and auditioned side by side.
- Disfluency: word repeats and false starts beside the hesitations.
- The room in the voice: a caught voice that carries where it is (the echo's one tap grown to a small cloud of taps), and a
  crowd - two or three quieter voices reading other parts of the same text, low-passed and out of step.
- Landmarks: a few typed pressure points planted on a reading's opening (lean here, let this pause breathe), a small model
  learning from their context where they fire, and re-firing over the rest unlabeled, judged A/B against the unlabeled
  reading. This tests whether sparse labels generalize; if they do not, landmarks are planted by hand along the whole reading.

## Decided
- Nothing pretrained and nothing trained on other people's voices goes into this synthesizer; every part stays procedural
  and inspectable.
- The target is alive and unmistakably synthetic, never a cloned human.
- No per-experiment tuning: the only signals are the script, the harmonic context and the author's labels.

## Open
- A bred voice's reading beside Kokoro's, by ear; the vowels by ear.
