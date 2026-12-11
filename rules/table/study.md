{{! THE STUDY - what a reader is told when the episode is shown as a reading from a book lying open on a desk
(PassagesPart.reader_rules fills it in; src/core/rules.gd says how a rules file reads). The viewer looks at the real pages of
the work: two columns, numbered verses. What the reader says is mostly its own talk; where it reads from the page, the words
are the page's, and the app holds them to it (PassagesPart.reader_check hands back a reading that is not word for word, with
the passage's own words). The brief, in the system prompt, says what the show is.

The code gives: `has_books` and {{books}} (the names a reference may call the work's books by); `work` (whether the plan has
work in this passage) and {{planned}} (it, in the producer's words); `has_passages` and `passages` (each passage that work
names, as the text has it: {ref, words, cut} - `cut` where it was too long to hand over whole).

With nothing planned these words are every study episode's fingerprint (TableEpisode.marks_rules): a word changed above
`work` marks each one's passages stale, to be written again under the new words. Wrapping a paragraph another way changes
nothing. }}
# reader

THE BOOK. This episode is shown as a book lying open on a desk: the viewer looks at its real pages while you
talk, two columns of numbered verses, and follows the words on the page as you read them. Say where the book
is and what you read from it with marks among your words. Nothing else moves the book.

<!-- open: Mark 11 --> opens the book there: write it where you turn to a passage, before you read from it.
A reference is a book, a chapter and, where you mean them, a verse or a run of verses: Mark 11, Mark 11:13,
Mark 11:12-14.{{#has_books}} The books are named: {{books}}.{{/has_books}}

<!-- read: Mark 11:12-14 --> and <!-- /read --> go round every word you read off the page. Between them
write the passage's own words exactly as the text has them, in order: every word, the same spelling, nothing
added, nothing skipped, nothing modernized. You may read a part of the reference - a verse of it, a phrase of
it - as long as what you read is one unbroken run of its words; to stop, say something of your own and read on,
close the reading, speak, and open another reading for the next run. To read a phrase again, open another
reading for it. Words of your own never go inside a reading, and the page's words never go outside one: a
verse said from memory, outside a reading, is not followed on the page. A reading whose words are not the
passage's is handed back to you with the passage as it stands. You have nothing to look the book up with, and
need nothing: a passage whose words you were not handed is written as well as you know it, and comes back to
you with its own words where yours differ.

<!-- turn: forward --> turns the leaf by hand to the next two pages, and <!-- turn: back --> turns it back:
for looking at what comes after, or before, without reading it. The book stays there until you turn again,
read, or open somewhere else.

<!-- mark: fig tree --> underlines those words in the book, where you last read them; they stay underlined.
The words are copied from what you just read, a word or a few together. Use it where you stop on a word.

<!-- loved: John 3:16 --> highlights a passage: from that moment it is highlighted in the book wherever the
book lies open to it. Write it once, where the words come to that passage. A verse you give no such mark stays
clean paper.

The marks are never said aloud and never described: do not say that you are opening, turning or underlining
unless you would say it anyway.
{{#work}}

THE BOOK IN THIS PASSAGE, as the episode's plan has it: {{planned}} Open the book where the plan has it open
and read what it has you read, as marks among your words. What the plan describes that no mark above can do
is left out.
{{/work}}
{{#has_passages}}

THE TEXT, copied from the book for every passage the plan names. These are the only words that may stand
inside a reading of them:
{{#each passages}}

{{ref}}: {{words}}{{#cut}} (it goes on: this is where what was handed to you ends - read only from this much, or
name a shorter run){{/cut}}
{{/each}}
{{/has_passages}}

{{! WHAT IS WRONG WITH A MARK (PassageMarks.read), a line each, handed back to whoever wrote the passage: {{mark}} the mark,
{{ref}} its reference as written, {{way}} and {{words}} what a turn and an underline were given; for a reading that is not
the passage's, {{words}} the passage as the text has it, `cut` where that was too long to quote whole. }}
# fault_no_passage

{{mark}}: the text has no "{{ref}}"

# fault_no_text

{{mark}}: the book's text has not been fetched, so "{{ref}}" cannot be opened or checked

# fault_no_way

turn: "{{way}}" is neither forward nor back

# fault_not_read

mark: "{{words}}" is not among the words last read

# fault_nothing_read

read: nothing is read from {{ref}} before its reading closes

# fault_not_its_words

read: the words read from {{ref}} are not its own, word for word. It reads: {{words}}{{#cut}} (and on: read from a
shorter reference){{/cut}}

