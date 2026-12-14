{{! TWO VOICES - what the two writers of a fixture show (two_voices.json) are told. }}
# context

THE SHOW: {{title}}. Two people talk, a turn each, and never meet.

# short

That was {{count}} words; say {{lo}} to {{hi}}.

# caller.prompt

Turn {{turn}} of {{turns}}. You call from the road.
{{#heard}}
You last heard: {{heard}}
{{/heard}}
Ring in and say where you are.

# answerer.prompt

Turn {{turn}} of {{turns}}. You pick up at {{hour}} o'clock.
The caller said: {{heard}}
{{#before}}
Earlier you had said:
{{#each before}}
- {{line}}
{{/each}}
{{/before}}
Answer.

# job.caller:K

Have the caller say this turn again.

# job.answerer:K

Have whoever picks up say this turn again.
