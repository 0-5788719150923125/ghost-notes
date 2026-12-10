{{! THE PAINTED SURFACES, IN WORDS - what the painter in a set's work (WorkPaint) says to whoever writes its acts: what on the set can
be painted and what paints (`report`), what an act paints and how long it takes (`said`), and what of a paint track could not be
kept, each a fault the code fills in with what it found. The puppeteer reads them in its prompt and its tools' answers, and the
person in the log. A design's words are the painted surface's own (table/skins).

What can be painted, as the set's parts say it (WorkPaint.report): a surface by its {{name}}, with no design yet and its front
{{across}} x {{down}} mm, or with its design of {{n}} elements; each element, its {{id}}, its {{stage}}, its {{kind}} in its
{{paint}} and {{finish}}, {{w}} x {{h}} mm, then for each tool that lays it the {{tool}} and the {{secs}} it takes; and each brush
by its {{part}}, its {{kind}} and how many {{mm}} across. }}
# surface_bare

- "{{name}}" has a surface to paint (its front, {{across}} x {{down}} mm), and no design for it yet

# surface

- "{{name}}" has a surface to paint (`paint` with `on`: "{{name}}"), and its design, {{n}} elements in the
order they go on:

# element

"{{id}}" ({{stage}}{{^stage}}-{{/stage}}): a {{kind}} in {{paint}}, {{finish}}, {{w}} x {{h}} mm

# element_tool

; {{tool}} {{secs}}s

{{! ...the tool, where the element is laid by brush, sponge or puff (a manner of its own, a line or a dab, is said by its name): the
brush the {{mm}} it is drawn with. }}
# tool_brush

a {{mm}} mm brush

# tool_sponge

a sponge

# tool_tool

a puff

# brush

- {{part}} is a {{kind}} brush, {{mm}} mm across: it paints

{{! What an act paints (WorkPaint.said): its {{elements}}, each by its {{id}}, how it is {{done}} and the {{secs}} that takes; the
{{natural}} seconds at a hand's pace, and the seconds it is {{hurried}} into where the act is shorter. }}
# said

it paints: {{elements}} - {{natural}} s at a hand's own pace{{#hurried}} (hurried into {{hurried}}
s){{/hurried}}

# said_element

"{{id}}" {{done}} in {{secs}} s

# done_paint

laid

# done_blend

blended

# done_sweep

swept

{{! ...and the {{ids}} of each design no act paints yet (WorkPaint.work_said_of). }}
# unpainted

No act lays these elements yet: {{ids}}.

{{! What of a paint track could not be kept (WorkPaint.resolve, work_resolved): a part with copies by its {{part}}; what it is {{on}}
and the {{surfaces}} there are; the {{ids}} the design has, or of those named, those it has not. }}
# fault_copies

a part's copies paint nothing together: name one ("{{part}} 1")

# fault_no_surface

nothing called "{{on}}" has a surface to paint ({{surfaces}}{{^surfaces}}no part on this table has a
`skin`{{/surfaces}})

# fault_no_design

"{{on}}" has no design yet, so there is nothing on it to paint (its design is made before the acts, in
`skin.json`)

# fault_no_element

paint on "{{on}}": no element called {{ids}} in its design

# fault_no_elements

it names no element of "{{on}}"'s design ({{ids}})
