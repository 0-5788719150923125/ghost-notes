{{! THE HANDS - the Studio's acts performed (HandsWork, Gesture): each act one motion the hands nobody sees make, heard from that
motion (ContactSounds), a take of its own. No agent makes a take; the reader writes the acts as marks among its words.

What another performance of one of the show's sounds does (WorldRows.another_sound), said to the person on its Pipeline row. }}
# job.again

Another performance: this sound played with another seed, heard in every act that calls it. The one before is
kept in the library.

{{! What one of the show's sounds' padlock says on the Sound card (WorldRows.Heard.lock_tip): the code gives `locked`. }}
# sound_lock

{{#locked}}
Locked: the next episode keeps this sound as it is, and its writer uses it wherever the hands do what it is.
{{/locked}}
{{^locked}}
Unlocked: the next episode's writer may use it or leave it - Generate makes another of it where an act still
calls it, and takes it off where none does.
{{/locked}}

{{! What one of the show's sounds' × says (WorldRows.Heard.remove_tip). }}
# sound_remove

Take it off this episode: every act that calls it is silent here. It stays in your library and in every other
episode that has it - "+ Add from the Dex…" brings it back.

{{! What is wrong with the marks a reader wrote in a passage (HandsPart.reader_check): each a fault, the code parting them by
semicolons, told to the reader when it is asked again (table/show.sent_back). The code gives {{words}} (each word no list has,
quoted, or a head's `fault_no_phrase` or a look's `fault_no_sight`), a head phrase's or a look's {{name}}, {{marks}} (each closing mark that ends nothing), the {{made}}
seconds of sound the marks give where about {{asked}} were asked for, and {{where}} (each stretch said quietly over loud hands, a
`fault_buried_at`: its first {{words}}, {{how}} they are said and the {{acts}} going on under them). }}
# fault_unknown

these words are in no list a mark may use: {{words}}

# fault_no_phrase

"{{name}}" (no phrase of the head is called that)

# fault_no_sight

"{{name}}" (nothing a look can name: a thing the eyes can go to, a part of it, or degrees left, right, up or
down)

# fault_stray

these closing marks end nothing open: {{marks}}

# fault_short

its marks give the hands {{made}} seconds of sound where about {{asked}} were asked for

# fault_buried

a quiet voice is buried under loud hands here: {{where}}. Over loud hands speak up - a warm, ordinary voice
close to the microphone - or make the hands gentler while the voice is quiet: slower, softer, one hand

# fault_buried_at

"{{words}}" ({{how}}) over {{acts}}
