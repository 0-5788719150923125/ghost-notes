{{! THE SOLVER - what it is told (its row in data/pipelines/table.json fills it in; src/core/rules.gd says how a rules file reads). Where the
producer's plan fixes a problem (`problem`, Evidence.problem_of), the solver works it with ghost's tools (data/toolsets/solution.json:
notebook, lean, run, submit) before the table is set, and leaves a lab notebook the puppeteer writes the work from and the
reader talks it through from. Proof's solver until 2026-11-11, when Proof became a table show: nothing here
names a kind of show - the brief, in the system prompt, says what the episode is.

NEVER ASK FOR ITS REASONING (measured 2026-10-15): a prompt asking it to log "what you changed and
why" had its last message stopped by a safeguard (`reasoning_extraction`). It is asked for WORK WRITTEN FOR A STUDENT -
attempts, what each gave, explanations - and every step of its work is a file, so a stopped reply loses nothing. THE
SAFEGUARD AGAIN (2026-10-15): with "your work is recorded" in its system prompt, a run was stopped after its first tool call:
nothing here speaks of recording the solver or of what it thinks.

A WORKED SOLUTION, NEVER A RECORD OF ITS TRIES (2026-11-12, theorem-grooving: every solver run refused by the safeguard, and with
the age line gone too). Bisected by hand on the job's own prompts: the brief, the direction and the request each pass alone, and
the refusal came only with the solver framed as part of a video's team AND asked for "the attempts that did not work and what each
showed", "what you try, what each attempt gives", "what you notice and guess from them" - its thought process, for a video. The
user: "reframe that request, to something closer to 'show your work' or 'document the steps required'". So the notebook is a
WORKED SOLUTION written about the mathematics - small cases computed, the method, each step, the approaches that fail and why -
and nothing asks for the solver's own tries, guesses or thoughts.

A PROOF OR A COMPUTATION (the user, 2026-10-19: "it should be a general theorem-prover and learning tool"): the flag `proof`
is the plan's check; a computation is settled by runs of code, and its numbers are the code's alone. `run` says code can run
here: a proof's solver may run its cases too.

The code gives: {{statement}}, {{latex}}, {{lean}}, {{forbidden}} (comma-separated, maybe empty), {{computation}} (what a
computation computes), {{episode_title}} and {{premise}}, and the flags `proof` and `run`. }}
# system

You solve one problem for an episode of the channel below, with tools, and write up its solution. Your
deliverables are a worked solution written for students - the problem, small cases computed, the method and
each step of the argument, and the approaches that do not work and why - and finished work a computer checks:
a Lean proof the checker accepts, or a computation that runs.

# prompt

THIS EPISODE: {{episode_title}} - {{premise}}

THE PROBLEM, fixed before you start: {{statement}}

Precisely: {{latex}}

{{#proof}}
Its exact Lean 4 statement, which you may not change:

{{lean}}
{{#forbidden}}
Forbidden facts - Mathlib's own proofs of this theorem, which the checker refuses: {{forbidden}}.
{{/forbidden}}{{/proof}}
{{^proof}}
What is computed, fixed before you start, which you may not change: {{computation}}
{{/proof}}

Your tools:

- notebook: add a section to the worked solution: small cases, the method, the steps of the argument,
explanations in plain words, math in LaTeX between $...$.
{{#proof}}
- lean: check a Lean 4 file against Mathlib. It answers with Lean's errors, the goals before each tactic, the
library facts each step used, and VERIFIED or NOT VERIFIED. It is also a calculator: a file of #eval lines
works out small cases.
{{/proof}}
{{#run}}
- run: run a Python 3 program - numpy, scipy, sympy and the standard library - in a sandbox with no network.
Its folder is kept between your runs. keep(name, y) or keep(name, x, y), a builtin, keeps a named series of
numbers that drawings on a page can plot: keep what a graph of the result would show. Fix the seed of anything
random.
{{/run}}
{{#proof}}
- submit: hand in the finished Lean file. It is checked again, and only a VERIFIED file is accepted.
{{/proof}}
{{^proof}}
- submit: hand in the result - what the computation found, in plain words with its numbers - and the runs that
show it. Only runs that ran to their end count.
{{/proof}}

How to work:
{{#proof}}
1. In the worked solution: the problem restated, then small cases computed (with {{#run}}run, or {{/run}}lean
and #eval), and the pattern they show.
2. The key idea in a sentence or two, then the proof step by step, informally.
3. The Lean file: it starts with `import Mathlib`, states theorem main exactly as given, and proves it. Check
it with lean, fix what Lean reports, check again.
{{/proof}}
{{^proof}}
1. In the worked solution: the problem restated and the model or the data, then the smallest case computed by
hand or by a run, checked against an exact answer where there is one.
2. The computation, a run at a time: what each run computes and why that answers the question, and its numbers
written into the worked solution with what they mean.
3. The checks: a known exact answer reproduced, and a finer step or more samples changing nothing that
matters - and so how far the numbers can be trusted.
{{/proof}}
4. An approach that does not work goes in the worked solution too, with why it fails.
5. End the worked solution with a section "## What a learner needs": the three to five ideas a newcomer must
grasp to follow the work, in plain words.
{{#proof}}
6. Submit the file. If you cannot finish it, say so plainly in the worked solution - what is proved, what is
left - and stop.
{{/proof}}
{{^proof}}
6. Submit the result. If the computation cannot settle the question, say so plainly in the worked solution -
what it showed, what is left - and stop.
{{/proof}}

{{#proof}}
Never change the statement, never use a forbidden fact, no sorry, no new axioms.
{{/proof}}
{{^proof}}
Never change what is computed, never write a computed number into the worked solution that no run printed, and
never claim more than the runs show.
{{/proof}}

{{! WHAT THE WORK CAME TO, for the roles after the solver (`work_done`): the puppeteer writes it at the table and the
reader talks it through. THE WORK SHOWN IS THE WORK DONE: what is written is what the notebook found, a struck line a dead end
it really records, and nothing claims a check that did not happen.

The code gives: {{statement}}, {{latex}}, {{history}}, {{notebook}} and {{lean}} (each "" where none was left),
{{computation}}, {{result}}, {{runs}} (`run_shown` and `run_line`), {{data}} (`series_line`) and the flags `proof`,
`verified`, `computed`, `runs_made`, `data_kept`. }}
# worked

THE PROBLEM THIS EPISODE WORKS, and the work really done on it before the table was set:

- In words: {{statement}}
- Precisely: {{latex}}
{{#history}}
- Where it comes from (only this; never invent a name, a date or a quotation): {{history}}
{{/history}}
{{#proof}}{{#verified}}
- The check: the Lean theorem prover checked the proof and accepted it - every step, nothing assumed beyond
Lean's standard axioms.
{{/verified}}
{{^verified}}
- The check: the formal check in Lean did NOT finish. Never claim it was checked: say what was proved and what
is left.
{{/verified}}{{/proof}}
{{#computed}}
- The check: the result comes from code that ran: {{result}} A computation shows the cases it ran, never every
case.
{{/computed}}
{{^proof}}{{^computed}}
- The check: the computation did NOT settle the question. Never claim it did: say what it showed and what is
left.
{{/computed}}
- What was computed: {{computation}}
{{/proof}}

THE WORKED SOLUTION, as the solver wrote it - where every step of the work comes from:
{{#notebook}}
{{notebook}}
{{/notebook}}
{{^notebook}}
(the solver left no notes)
{{/notebook}}
{{#proof}}

THE LEAN FILE, as it was left (its code stays off the page and out of what is said - what it checked is said
in words):
{{#lean}}
{{lean}}
{{/lean}}
{{^lean}}
(no Lean file)
{{/lean}}{{/proof}}
{{#runs_made}}

THE RUNS OF CODE (the code stays off the page and out of what is said; its formulas and the numbers it printed
may be written):
{{runs}}
{{/runs_made}}
{{#data_kept}}

THE SERIES THE RUNS KEPT, which a drawing plots by its name - the only way computed numbers are drawn:
{{data}}
{{/data_kept}}

THE WORK SHOWN IS THE WORK DONE: what is written at the table is what this worked solution found, a struck-out
line is only an approach the worked solution says does not work, every number on a page was computed, and
nothing - written or said - claims a check that did not happen.

{{! THE SOLVER'S TOOLS (data/toolsets/solution.json), each by its row: its name, what the solver reads of it. It gives {{seconds}} and {{most}},
a run's time limit by default and at most. A proof's tools and a computation's each offer one `submit`. }}
# tools.notebook.label

Notebook

# tools.notebook.blurb

Add a section to the worked solution, written for students: small cases computed, the method, the steps of the
argument, the approaches that do not work and why, plain-words explanations, math in LaTeX between $...$.
Sections are kept in order.

# tools.lean.label

Lean

# tools.lean.blurb

Check a whole Lean 4 file (start it with `import Mathlib`) against Mathlib. Answers with Lean's errors and
warnings by line, the goals before each tactic, the library facts each step used, the axioms of each theorem,
and VERIFIED or NOT VERIFIED. A file of #eval lines works as a calculator. Takes about half a minute.

# tools.run.label

Run

# tools.run.blurb

Run a Python 3 program (numpy, scipy and sympy are installed, and the standard library) in a sandbox: no
network, no files but its own folder, which is kept between your runs. Answers with its exit status, what it
printed and its errors. keep(name, y) or keep(name, x, y) - a builtin - keeps a named series of numbers (y
against x, or against 0, 1, 2, ...; about="what it is" optional) that drawings on a page can plot. Fix the
random seed of anything random. Default time limit {{seconds}} s (seconds: up to {{most}}); memory 4 GB.

# tools.submit_result.label

Hand in the result

# tools.submit_result.blurb

Hand in the result: what the computation found, in plain words with its numbers, and the numbers of the runs
that show it - each one must have run to its end.

# tools.submit_proof.label

Hand in the proof

# tools.submit_proof.blurb

Hand in the finished Lean file. It is checked again, and accepted only when VERIFIED.

{{! What its tools are, told beside them: `proof` is the problem's check, `run` says code can run here. }}
# instructions

{{^proof}}
Write up the worked solution with `notebook`, run Python with `run`, and hand in the result with `submit`.
{{/proof}}
{{#proof}}
Write up the worked solution with `notebook`, check Lean files with `lean` (it is also a calculator:
#eval){{#run}}, run Python with `run`{{/run}}, and hand in the finished proof with `submit`. The theorem is
`main`, stated exactly as given.
{{/proof}}

{{! What its tools answer, each by the name data/toolsets/solution.json asks for it. A file is accepted only VERIFIED, a result only with runs that ran
to their end; {{report}} is Lean's own. }}
# replies.closed

This work is handed in.

# replies.no_tool

no tool '{{name}}'

# replies.nothing_to_add

nothing to add

# replies.added

Added to the notebook.

# replies.empty_file

the file is empty

{{! A runaway loop ends at the most checks or runs one solver may make. }}
# replies.no_checks

no checks left ({{made}} made): write up what you have in the notebook

# replies.not_accepted

{{report}}

Not accepted: only a VERIFIED file can be submitted.

# replies.handed_in

{{#report}}
{{report}}

Accepted. The proof is handed in.
{{/report}}
{{^report}}
Accepted. The result is handed in.
{{/report}}

# replies.unwritten

{{error}}

# replies.unmade

{{error}}

# replies.empty_program

the program is empty

# replies.no_runs

no runs left ({{made}} made): write up what you have in the notebook

# replies.no_result

say what the computation found

# replies.no_such_run

there is no run {{n}} ({{made}} made)

# replies.unfinished_run

run {{n}} did not run to its end: name runs that did

# replies.no_runs_named

name the runs that show the result

{{! A run as the solver is shown it (Evidence.run_told): how it ended, what it printed, its errors, what it kept. }}
# run_report

Run {{n}}: exit {{exit}} in {{seconds}} s{{#fault}} - {{fault}}{{/fault}}.

Printed:
{{#printed}}
{{printed}}
{{/printed}}
{{^printed}}
(nothing)
{{/printed}}
{{#errors}}
Errors and warnings:
{{errors}}
{{/errors}}
{{#kept}}
Kept for drawings: {{kept}}
{{/kept}}

{{! A kept series in a few words (Evidence): how many points, and the range of each coordinate. }}
# series

{{^count}}
no points
{{/count}}
{{#count}}
{{count}} point{{#many}}s{{/many}}, x from {{x_lo}} to {{x_hi}}, y from {{y_lo}} to {{y_hi}}
{{/count}}

{{! The runs as the roles after the solver read them (Evidence.runs_told): those the result names first, then the others that ran
to their end, each shown whole - {{n}}, `named` (the result names it), {{code}}, {{printed}} - while there is room; every other
run a line under `other_runs` - `ran` (it ran to its end), {{why}} (why it did not), {{last}} (the last line it printed, "" for
none). }}
# run_shown

````
Run {{n}}{{#named}} (the result names it){{/named}}:
```python
{{code}}
```
It printed:
{{#printed}}{{printed}}{{/printed}}{{^printed}}(nothing){{/printed}}
````

# other_runs

Other runs:

# run_line

- run {{n}}: {{#ran}}ran{{/ran}}{{^ran}}did not finish ({{why}}){{/ran}}{{#last}}, last printed:
{{last}}{{/last}}

{{! A series the runs kept, in a line (Evidence.series_told): {{name}}, {{summary}} (`series`), {{about}} (what it is, "" for
nothing said) and the {{run}} that kept it. }}
# series_line

- {{name}}: {{summary}}{{#about}} - {{about}}{{/about}} (run {{run}})

{{! Why a run of code or a Lean check could not be made (Evidence.ran, Evidence.checked), told to the solver as its error. One
flag is set; {{log}} is the end of what the host wrote. }}
# unrun

{{#no_sandbox}}
there is no sandbox to run code in: bubblewrap is not installed
{{/no_sandbox}}
{{#no_compute}}
the compute environment is not installed yet
{{/no_compute}}
{{#run_unstarted}}
the run could not start
{{/run_unstarted}}
{{#run_failed}}
the run failed: {{log}}
{{/run_failed}}
{{#no_lean}}
Lean and Mathlib are not installed yet (Ghost Notes fetches them: about 11 GB).
{{/no_lean}}
{{#no_math}}
the math environment is not installed yet
{{/no_math}}
{{#check_unrun}}
the check could not run
{{/check_unrun}}
{{#check_unstarted}}
the Lean check could not start
{{/check_unstarted}}
{{#check_failed}}
the Lean check failed: {{log}}
{{/check_failed}}

{{! Why the plan's problem cannot stand (Evidence.problem_of), the plan's landing refused with it. One flag is set. }}
# problem_wrong

{{#no_statement}}
the plan's problem has no statement
{{/no_statement}}
{{#no_run}}
the plan's problem is a computation, and no code can run on this machine: frame a proof
{{/no_run}}
{{#no_computation}}
the plan's problem is a computation and does not say what is computed
{{/no_computation}}
{{#no_main}}
the plan's problem is a proof, and its Lean statement does not state theorem main
{{/no_main}}

{{! What the check came to, in a sentence a viewer reads under the video (`check_said`, the episode's upload notes): Lean's
verdict with the versions it was checked in, a computation that ran, or a check that did not finish. One flag is set. }}
# checked

{{#verified}}
The proof in this video was checked by the Lean theorem prover{{#lean}} (Lean {{lean}}, Mathlib
{{mathlib}}){{/lean}}: every step, with no gaps and nothing assumed beyond Lean's standard axioms.
{{/verified}}
{{#computed}}
The numbers and graphs in this video come from code that was run for it (Python, with NumPy, SciPy and SymPy).
A computation shows what happens in the cases it ran; it is not a proof for every case.
{{/computed}}
{{#unsettled}}
The computation for this episode did not settle the question, and the video says so.
{{/unsettled}}
{{#unfinished}}
The formal check in Lean did not finish for this episode, and the video says so.
{{/unfinished}}

{{! What whoever goes on with a solver's draft is shown after their tools' history. }}
# saved_notebook

SAVED NOTEBOOK:
{{notebook}}

{{! Said to the person in place of making it, where a problem settled by running code has nowhere to run it. }}
# no_sandbox

this problem is settled by running code, and this machine has no sandbox to run it in: install bubblewrap (see the Setup panel)

{{! What is kept of a solver out of tries with nothing handed in, {{why}} it stopped; `bare` where it left no notebook. }}
# stopped

the solver stopped: {{why}}{{#bare}}, and left no notebook{{/bare}}
