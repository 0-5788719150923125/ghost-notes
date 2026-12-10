{{! WHAT A SOUND MEASURES, AS AN AGENT READS IT - a stretch of sound told as numbers instead of heard (SoundMeasure.text; the
designer of a sound round a scene hears it so, rules/sound/environment.md): the whole first, then its frames over time.

The code gives every number as it is said, rounded: {{seconds}}, {{peak}}, {{db}}, {{quiet}} and {{loud}} (its quietest and
loudest tenth of frames), {{swing}}, {{bright}} (Hz), {{low}}, {{mid}} and {{high}} (percents of its power) split at {{low_hz}}
and {{high_hz}}, `even` (neither side louder) or {{lean}} dB louder on one side (`right`), {{events}} (sudden rises a second),
and the list `frames` ({t, db, bright, events}; `lit`: bright enough to tell). }}
# silent

{{seconds}} s heard: silent.

# told

{{seconds}} s heard; its peak {{peak}} dB

loudness {{db}} dB on the whole, from {{quiet}} (its quietest tenth) to {{loud}} (its loudest tenth): it
swings {{swing}} dB

brightness about {{bright}} Hz (the typical frequency of its power: higher is brighter, lower darker)

its power: {{low}}% low (under {{low_hz}} Hz), {{mid}}% middle, {{high}}% high (over {{high_hz}} Hz)
{{#even}}
balance: even
{{/even}}
{{^even}}
balance: {{lean}} dB louder on the {{#right}}right{{/right}}{{^right}}left{{/right}}
{{/even}}
sudden rises (a drop, a crackle, a chirp, a slap): {{events}} a second

over time (s: loudness dB, brightness Hz, sudden rises):
{{#each frames}}
{{t}}: {{db}} dB, {{#lit}}{{bright}} Hz{{/lit}}{{^lit}}-{{/lit}}, {{events}}
{{/each}}
