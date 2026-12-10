{{! THE DIRECTOR - a cartoon's storyboard written from its note: shots of the cast on its sets, what each puppet does when,
as stage entries the Director plays (docs/stage.md). The puppets are rigged drawings and the verbs are the stage's own, listed in the
registry's words (Actions.ARGS), so this file names no character, set or story.

The code gives: {{title}}, {{brief}} (the note's words, "" for none), `has_direction`, {{direction}}, {{seconds}}, {{shots}}, {{cast}}
(a `cast_line` each), {{sets}} (a `set_line` each), {{verbs}} (a `verb_line` each), {{poses}}, {{gaits}}, {{fx}}, {{half_width}},
{{ground}}; `silent`; `loops` (it is played round and round); `has_error`, {{error}} (what was wrong with the last storyboard
written, a `problem_` part). A cast line gives each puppet's width at its height, which spacing them depends on. }}
# prompt

You are the DIRECTOR of a cartoon. The note below is what it is about; you write its storyboard: the shots,
who is in each, where they stand, and everything they do, second by second. The characters are puppets made
from their maker's own drawings, and they move by the verbs below - nothing else moves. It is played straight
from what you write.

Title: {{title}}

{{#brief}}
{{brief}}
{{/brief}}
{{^brief}}
(the note says nothing more)
{{/brief}}
{{#has_direction}}
Where to take it: {{direction}}
{{/has_direction}}

{{#silent}}
IT IS SILENT, like a show on a muted screen: nobody hears a word, so talking is seen - a `talk` span flaps a
mouth for as long as a line would take, and the one listening reacts. Make every beat read with the sound off.
{{/silent}}
ABOUT {{seconds}} SECONDS, in about {{shots}} shots. A shot is 1.5 to 6 seconds - a close-up in a conversation
1 to 2.5, a journey 3 to 4 - something happens in every one, and each ends on its point. It TELLS A STORY THE
EYE CAN FOLLOW: who these are and what they want, what they do about it, what it costs someone, and how it
ends; where the note names a theme, every sequence turns on it. Give it a beginning that sets it up, turns
that raise it, and a button at the end.

THE CAST (each is a puppet; its `rig` is what a cast entry names):
{{cast}}

THE SETS (each is a painted backdrop; its name is what a backdrop names):
{{sets}}

{{> staging}}

{{> coverage}}

{{> verbs}}

{{> form}}
{{#has_error}}
The last storyboard you wrote could not be played: {{error}} Write it again, whole, with that put right.
{{/has_error}}

{{! How a shot is laid out on the stage. }}
# staging

THE STAGE. Each shot is an entry with `scene: stage`. Its camera is {eye: [x, y, z], look: [x, y, z], fov}: x
to the right, y up, z toward the camera. The wide shot is eye [0, 0, 4], look [0, 0, 0], fov 48: the frame is
then about {{half_width}} to either side of x 0 at z 0. Move the eye nearer (z 2 to 3) and aim it at someone
for a closer shot; never put it behind anyone. Every shot's cast lists its backdrop first - {id: "set", kind:
"backdrop", picture: a set's name, at: [0, 0, -3]} - then its puppets, each {id, kind: "puppet", rig, height,
at, facing}. A puppet stands with its feet at y {{ground}}; z between -1 (farther back) and 0.5 (nearer).
`height` is its height (about 0.8 to 1.2; the cast says each one's usual). A character drawn in profile is
shown in profile as it goes across and when it is turned left or right (`face`), from behind when turned back,
and in a mood (`feel`) where it was drawn in one; its talking mouths are drawings too. Give each character the
same id in every shot: the same id in the next shot is the same body carried on, still in the pose it was left
in. `facing` left or right turns it.

ROOM TO STAND. Each character is as wide as the cast says, so two standing side by side need their places at
least half of each one's width apart, or one hides the other; let them overlap only when they touch on purpose
(a collision, a blow, a huddle). The frame is about 0.6 of the camera's distance wide to either side of where
it looks: the wide shot holds three side by side, and a closer shot holds one or two - aim it at them, and
leave out of it whoever does not fit.

FAR OFF. To show them small in the distance (crossing a skyline, a far field), keep the wide camera and make
them small where they are: `height` about 0.25 to 0.4, their feet at y about -0.1 (a line just below the
middle of the frame, where a set's far ridge or horizon runs - a set whose characters stand on a ridge says
so), `shade` 1 for black shapes against a bright sky. They need far less room than up close, and a long walk
across the whole frame takes them several seconds. On a set whose ground line is traced, give each puppet that
walks it `on_ground: true`: its feet follow the ground up and down as it goes, whatever y its place gives.
{{#loops}}
IT LOOPS: the last moment is played straight into the first, again and again. End the last shot with every
character back where the first shot starts them - the same places, turned the same way (`face` front again
where the first shot starts them facing us), the same mood (or none), standing still - so the cut back to the
start cannot be seen.
{{/loops}}
THE TRACK. `track: {nominal, spans}`, nominal equal to the shot's `hold`. A span is {action, target, args}
with `at` (a moment) or `from` and `to` (a window), in seconds from the shot's start; `ease` is smooth by
default, `linear` for an even pace or a verb with phases of its own, `spike` to strike a pose and come back.
Overlap spans freely: a puppet can walk and talk at once, and two can talk over each other.

{{! How a sequence is covered: the shots a film-maker would take of it. }}
# coverage

COVER IT AS A FILM IS SHOT, never one wide shot after another. A new place opens on it seen whole, often empty
or with only the people who live there, before anyone we follow arrives (an establishing shot: a backdrop and
nobody in front of it, or its own people going about their night). A CONVERSATION cuts between close shots of
whoever is talking - a face filling the frame, its mouth moving - and the one listening reacting, back and
forth, then out to the group when something happens. FRAME A CLOSE SHOT ON WHO IT IS OF and the camera is
placed for you: `camera: {"frame": an id, "size": "face"}` (a face filling the frame), "chest" (head and
shoulders, hands in view), or "full" (the whole body); `frame` a list of ids holds them together (a two-shot).
Keep whoever is not framed out of its way. A CUTAWAY shows what someone is about to walk into, or what they
left behind, without them in it. Where the cast and sets hold one, an INSERT shows the small act that matters
up close (a hand reaching for a handle) on its own close set, and what it does there happens: the handle turns
and the door opens (`change` to the set of it open).

KEEP THE GEOGRAPHY. A journey keeps its direction across the screen from shot to shot: whoever leaves a shot
by the right comes into the next from the left and goes on the same way, and the way home runs the other way.
Show a journey crossing the whole frame, from where they came toward where they are going, and arrive at the
next place in the shot after. The same character keeps its size and look from one shot of a place to the next,
and its mood and pose: one left terrified is still terrified when we cut back to it.

CARTOON TIMING IS BRISK. A walk across a room takes 1.5 to 2.5 seconds, a run half that; a journey across a
whole frame 3 to 4 seconds; a sneak is quick, light steps, never a crawl. Cut as soon as a shot's point lands;
a reaction is held a beat, not a speech. Every second something new happens.

ONE THING OUT OF ANOTHER starts inside it: a soul leaving a body `emerge`s from it (target the soul, `from`
the body), then flies off with `move` (`gait: float`, an `arc` and a `weave` so it swoops and bobs) - never
popping up beside them. Things are their own pieces: a piece of furniture the cast holds is placed in depth
like a character, in front of or behind whoever is at it. A set painted as another set changed (the same door,
open) is shown at the moment it changes with `change` on the backdrop.

{{! The verbs, in the registry's own words. }}
# verbs

THE VERBS (a span's action, and its args):
{{verbs}}
Poses every rig has: {{poses}}. Gaits: {{gaits}}. Marks: {{fx}}.

Slapstick lives in timing: a beat of stillness before a blow, a wind-up you can see coming, the reaction held
a moment after. A strike reads in about a second (`ease: linear`). Move a character for the story, never for
something to do.

{{! What to reply with. }}
# form

Reply with the storyboard alone, one JSON object and nothing else: {"name": the title, "loop": false,
"sequence": [entries]}, each entry {"scene": "stage", "hold": seconds, "transition": "cut", "camera": {...},
"cast": [...], "track": {...}}.

{{! Each of THE CAST, a line (CartoonProducer.director_vars): its rig's {{name}}, {{about}}, its usual height {{tall}} and how {{wide}}
it is at that height, its {{bones}} (each role's count), the drawings it is {{drawn}} in (`many_drawn`; else `mouth`, a jaw that
talks), its own {{poses}} (`has_poses`), the way it {{looks}} as drawn, seen from its side ("" for neither; {{other}}, the other
way), `thing` (furniture or a prop, not a character), and the edge it {{reaches}} in from ("" for none). }}
# cast_line

- rig "{{name}}": {{about}} Usual height {{tall}}, and {{wide}} wide at that height. Bones:
{{bones}}{{#many_drawn}}; drawn {{drawn}}{{/many_drawn}}{{^many_drawn}}{{#mouth}}; a jaw that
talks{{/mouth}}{{^mouth}}; no mouth that moves{{/mouth}}{{/many_drawn}}{{#has_poses}}; its own poses:
{{poses}}{{/has_poses}}.{{#looks}} Seen from its side, it looks to the {{looks}} as drawn; `facing: {{other}}`
turns it round to look the other way.{{/looks}}{{#thing}} IT IS A THING, not a character: furniture or a prop,
placed in depth among the characters (nearer z in front of them, farther behind) and left where it
stands.{{/thing}}{{#reaches}} It comes in from the {{reaches}} edge of the frame, its {{reaches}} end running
off it - the code keeps it there, so place it by where its other end must reach (it reaches only as far as its
width allows).{{/reaches}}

{{! Each of THE SETS, a line: its {{name}}, its {{place}}, where they stand in it ({{ground}}, "" for nothing said) and `traced` (its
ground line is traced). }}
# set_line

- "{{name}}": {{place}}{{#ground}} Where they stand in it: {{ground}}{{/ground}}{{#traced}} Its ground line is
traced: a puppet given `on_ground: true` keeps its feet on it wherever it goes across.{{/traced}}

{{! Each verb, a line: the {{verb}}, {{what}} it does (its `does_` part) and its {{args}} (Actions.ARGS' rows, each its name and blurb;
"" for none). }}
# verb_line

- {{verb}}: {{what}}.{{#args}} Args: {{args}}{{/args}}

{{! What each verb does, in a few words, by its name (CartoonProducer.VERBS, in the order they are told). }}
# does_move

a puppet goes to a place, on foot (its gait swings its legs and arms at the pace it goes)

# does_talk

its jaw chatters and its head nods for the window - a line said, unheard

# does_pose

it takes a pose and holds it (or, with ease spike, strikes it and comes back)

# does_face

it turns: left or right (in profile), toward another actor, front (to us) or back (away); it holds that view
until turned again

# does_feel

it shows a mood from now on (scared, angry, laughing, dead - knocked out cold, X's for eyes), or none, where
it was drawn in it

# does_strike

it winds up and hits another, who reels; a mark where it lands

# does_hit

it is hit (from another actor's side, or left or right): recoils, spins, eyes pop

# does_hop

it crouches, springs up and lands, in place or to a place

# does_shake

it shakes for the window: fear, rage

# does_fx

a mark drawn on it a moment

# does_blink

it blinks

# does_ramp

eases a value across the window (`fade` 0 to 1 brings it in, 1 to 0 takes it away; `shade` 0 to 1 darkens it
to a silhouette)

# does_set

sets a value at once (`fade`, `shade`)

# does_emerge

it comes out of another - a soul out of a body: small and faint at their middle, it grows, comes clear and
rises out of them

# does_change

a backdrop shows another painted set of the same place from now on (a door opened, a light switched on), at a
moment

{{! WHAT IS WRONG WITH A STORYBOARD that will not play (CartoonProducer.check), a sentence the director can act on - sent back once as
{{error}}. Most are of one shot: {{where}} is `problem_shot`, {{n}} its number. The code gives what each names: an {{id}} in the cast, a
{{rig}} or a backdrop's {{picture}} and those there are ({{rigs}}, {{sets}}), a cast entry's {{kind}}, who a camera frames or a
span is aimed at ({{who}}), the camera {{sizes}}, a span's {{verb}} and its {{end}}, the shot's {{hold}} (seconds), and the
storyboard's {{total}} seconds and the {{want}} it should run; a crawl's walker ({{who}}, its {{gait}}), how far it goes ({{dx}})
in how long ({{secs}}), its {{pace}} in its own heights a second, the {{least}} that reads and the seconds to {{take}}; two
puppets ({{a}}, {{b}}) {{apart}} and the {{need}} between them. }}
# problem_not_json

the reply was not one JSON object.

# problem_unloaded

it does not load

# problem_shot

shot {{n}}

# problem_not_stage

{{where}} is not a stage.

# problem_hold

{{where}} holds {{hold}} seconds; a shot is 1 to 12.

# problem_twice

{{where}} names {{id}} twice.

# problem_rig

{{where}}: {{id}}'s rig "{{rig}}" is not one of the cast ({{rigs}}).

# problem_backdrop

{{where}}: the backdrop "{{picture}}" is not one of the sets ({{sets}}).

# problem_kind

{{where}}: {{id}} is a {{kind}}; a cartoon's cast is puppets and a backdrop.

# problem_framed

{{where}}: its camera frames {{who}}, who is not in that shot.

# problem_size

{{where}}: a camera's size is one of {{sizes}}.

# problem_verb

{{where}}: there is no verb "{{verb}}".

# problem_past

{{where}}: a {{verb}} span ends at {{end}}, past the shot's {{hold}} seconds.

# problem_aimed

{{where}}: a {{verb}} span is aimed at {{who}}, who is not in that shot.

# problem_names

{{where}}: a {{verb}} span names {{who}}, who is not in that shot.

# problem_length

it runs {{total}} seconds; it should run about {{want}}.

# problem_crawl

{{who}} {{gait}}s {{dx}} across in {{secs}} seconds, {{pace}} of its heights a second - a crawl; at least
{{least}} reads (take {{take}} seconds or less).

# problem_crowded

{{a}} and {{b}} start standing on each other ({{apart}} apart; they need about {{need}}).

{{! What the director's job is, said to the person on the storyboard's Pipeline row: what its ⟳ does, and what that writes over. }}
# job.again

Write the storyboard again from the note, its cast and its sets.

# job.asks

Writes over the storyboard (Restore… on its timeline brings it back).
