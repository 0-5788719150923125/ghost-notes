{{! A NOTE'S THINGS - the one toolset over what a note sets on its things (ThingsTools, Things; next/small_core.md, "Agent tools: the
card's operations"), whatever the role: the things the note shows, each described, and its values set through the same operation
a card's control sets them by. Each value set is a step the author's Ctrl+Z takes back. Served beside the tools of the text the
agent works on (TextTools), whose instructions come first.

The code gives, each part's own comment the rest: {{key}} a thing as the store keeps it, {{name}} as a person reads it. }}
# tools.things.label

Things

# tools.things.blurb

The things this note shows that you can set - the note itself among them - each with the facets it carries
(its light, its sound, the note's look, its intro and outro, ...).

# tools.describe.label

Describe

# tools.describe.blurb

One thing whole: each property of each facet it carries, as `facet.property`, with what it is, its bounds and
its value now - set, or as the thing is made.

# tools.describe.args.thing

The thing, as `things` names it.

# tools.set.label

Set

# tools.set.blurb

Set values on one thing, as the author would on its card: `values` maps `facet.property` (as `describe` names
it) to its new value, or to null to leave it as the thing is made. A number past its bounds is held to them.
Each change shows to the author at once and can be taken back.

# tools.set.args.thing

The thing, as `things` names it.

# tools.set.args.values

`facet.property` to its value, null to leave it as made.

{{! What the tools add to the text's own instructions. }}
# instructions

things lists what this note shows that you can set, describe tells you one thing's properties and values, and
set changes them as the author would on its card. Set a thing only when the author asks for it.

{{! What the tools answer. }}
# replies.closed

The note is closed: the author has left it. Stop here.

{{! `things`: each thing ({{facets}} the facets it carries, {{named}} whether a person reads it by another name), then the list. }}
# replies.thing

- {{key}}{{#named}} ({{name}}){{/named}}: {{facets}}

# replies.things

{{list}}

# replies.no_things

This note shows nothing you can set.

{{! A thing the note does not show: {{thing}} as asked, {{things}} the ones it does. }}
# replies.no_thing

There is no thing "{{thing}}" here{{#things}}: the things are {{things}}{{/things}}.

{{! `describe`: each property - {{label}}, {{value}} (as JSON), {{set}} (set by the author or an agent, else as made), {{control}}
(how its card draws it: number, toggle, choice, text, list), {{bounded}} with {{min}} and {{max}}, {{options}} a choice's, and
{{blurb}} what it is. }}
# replies.property

- {{key}} ({{label}}, a {{control}}{{#bounded}} from {{min}} to {{max}}{{/bounded}}{{#options}}:
{{options}}{{/options}}): {{value}}{{#set}}, set{{/set}}{{^set}}, as made{{/set}}. {{blurb}}

# replies.described

{{name}}:
{{properties}}

{{! `set`: each value - set ({{value}} as it is now, as JSON; {{made}} it is as the thing is made) or refused ({{why}}). }}
# replies.was_set

- {{key}} is {{value}}{{#made}} (as made){{/made}}.

# replies.refused

- {{key}} was not set: {{why}}

# replies.not_carried

it carries no {{facet}}

# replies.no_property

{{key}} is none of its properties: describe it to see them

# replies.nothing_set

Nothing to set: `values` maps `facet.property` to a value.
