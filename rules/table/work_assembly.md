{{! WHERE THE PIECES WAIT, IN WORDS - what the parts of a thing built on a set (WorkAssembly) say: its plate and its stocks as a
puppeteer reads them among the set's parts (`report`), why a thing holding a stock is not moved, and what of the stocks could not
be stood, each a fault the code fills in with what it found. The puppeteer reads them in its tools' answers, and the person in
the log. The steps, the parts and the model are the assembly's own words (table/assembly).

The set's assembly (WorkAssembly.report): the plate's {{across}} x {{deep}} studs at [{{x}}, {{z}}] cm and its last stud each
way ({{last_x}}, {{last_z}}), its {{colors}}, and `stocks` ({{stock}}, the {{thing}} it is in or the pile's [{{x}}, {{z}}], and
its {{n}} pieces, each). }}
# report

THE ASSEMBLY: a plate of {{across}} x {{deep}} studs at [{{x}}, {{z}}] cm, its studs numbered x 0-{{last_x}}
left to right, z 0-{{last_z}} far to near.

Its colors: {{colors}}.

What the pieces come out of and go back into, with "aside", a small pile beside the plate:
{{#each stocks}}
- "{{stock}}": {{#thing}}in {{thing}}{{/thing}}{{^thing}}a pile at [{{x}}, {{z}}] cm{{/thing}}, {{n}} pieces
to begin with
{{/each}}
Any part you ask for will be there: a stock is never short of one.

{{! Said after a thing's name when an act would move it whole (WorkAssembly.work_keeps_still). }}
# keeps_still

holds the assembly's pieces, which are not its parts: it stays where it stands

{{! A stock that could not be stood (WorkAssembly.stand, _heap_of): its {{name}}, and the {{thing}} it names. }}
# fault_no_inside

the stock "{{name}}": {{thing}}{{^thing}}its place{{/thing}} has no open inside to hold pieces

# fault_no_thing

the stock "{{name}}" names no thing on the table
