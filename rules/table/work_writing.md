{{! THE WRITING, IN WORDS - what the writing on a set's sheets (WorkWriting) says of what it could not write or point at, each a
fault the code fills in with what it found. The puppeteer reads them among the work's notes in its tools' answers, and the person
in the log.

A sheet's writes that could not all be laid out (WorkWriting._order_writing), said after the {{sheet}}'s name: a line crossed out
naming no earlier write, its {{strike}} and the {{writes}} there are; {{unset}} of its {{n}} writes TeX refused; its {{n}} writes
more than the sheet holds. }}
# fault_strike

{{sheet}}: nothing written on it before is called "{{strike}}", so nothing is crossed out (its writes:
{{writes}})

# fault_unset

{{sheet}}: TeX could not set {{unset}} of its {{n}} writes, so they are left blank - write them so they set

# fault_shrunk

{{sheet}}: its {{n}} writes run off the sheet, so they are written smaller to fit - write the rest on another
sheet

{{! A point that finds nothing to point at (WorkWriting._find_pointed): what it is {{on}}, the name it points {{at}}, and the
{{names}} that can be pointed at there. }}
# fault_point_thing

it points at "{{on}}", and no thing in the set is called that

# fault_point_unwritten

it points at "{{on}}", where nothing is written by then

# fault_point_name

nothing written on "{{on}}" is called "{{at}}" (what can be pointed at there: {{names}}{{^names}}nothing
yet{{/names}})

{{! A write's pen that cannot be found (WorkWriting._pen_track): the {{act}}, and {{why}}. }}
# fault_pen

{{act}}: its pen - {{why}}
