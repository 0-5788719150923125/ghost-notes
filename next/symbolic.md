# Symbolic rules, and tests that don't make us wait

**Status.** A report and an opinion. Built of it: the runner behind the work (`scripts/green.py`), earlier passes kept (`test_cache.py`, `PAST`), and the laws made plain (docs/laws.md).

**Next.** The longest tests in pieces ("Tests", step 3).

**For the author to judge.** Whether docs/laws.md makes the rules easier to follow, and whether to try a shorter set dresser's prompt on a few episodes.

## The idea studied

An app is split into thin ends and a middle that holds all the state. At every moment the middle sends two things: the **context** (what is so now) and the **actions** (the only things that can be done now). One action comes back, and a new context and a new set of actions follow. The screen knows nothing of the app, and the storage is one tree walked the same way: next, enter, insert, update. In symbols, `A = α(S)` gives the actions a state allows and `S' = σ(S, a)` gives the state after one.

It is a design so far. There are worked examples, but no running version, measurements or comparison, and it says itself that it is unproven in practice and may not make an app simpler overall. Its relatives are state machines, web services that send their own next links, and model checkers.

**What is strong.** The legal actions are data. An action that isn't offered can't be taken by mistake, and a small machine's every state can be walked, so a property is proved for all of them and not sampled.

**What is weak, for us.** A screen of plain text and a tree walked one step at a time don't suit a 3D show, its sound or its timing. The number of states grows too fast to walk once there are numbers and time in them.

## Should we convert?

**The app: no.** Formats, laws, acts and types are already data, and the rest is geometry, sound and frames.

**The rules: partly.** `rules/` is 84 files and about 137,000 words, with 1,455 conditional tags and some 530 uses of "must", "never", "at most" and the like. It is hard to read because three things are mixed: taste, facts and limits. Nothing shows which limits apply now, which the code enforces, or which disagree. A symbolic language for all of it would be worse: taste has no symbols, and an agent reads plain words best.

- **A limit becomes a law**: a row with a name, when it holds, the check that decides it, and the words said when it is broken. The prompt's sentence is written from the row, so the two can't drift apart.
- **What can be done now becomes the tools offered.** `AgentToolset` has this: a row's `when` offers a tool only when it is legal. Five tools use it. Each "never do X before Y" that moves there is a sentence gone from a prompt.
- **Taste stays prose**, shorter and easier to read for it.

**The laws were there already, unseen.** The toolsets in `data/toolsets/` hold nearly a hundred: each a name, a formula for when it is broken and the words said then. docs/laws.md lists them all. No new notation is needed.

**The trial is `rules/table/set_dresser.md`**, the longest. A comment over a passage says what holds it (`{{! HELD BY: idle }}`), which no agent reads and the docs check keeps true. What is left is about 20 sentences that set a limit nothing is said to hold.

**A limit is measured before it becomes a law.** The three that a number could decide were tried on the 48 tables kept from real episodes:

- *Flames behind the middle*: of 22 set at a written spot, none is in front of it.
- *Nothing floats*: of 63 things sampled and built, none has a part clear of the rest (boxes 2 mm apart or less count as touching, so a small gap inside a box is missed).
- *A game's table is large enough*: `SetPart.kept` enlarges one that isn't, so it was held already.

None earns a law: a check that never fires is one more thing to keep. One is added when a real episode breaks a limit. The rest is taste, or needs an eye.

**What is worth trying is cutting.** Where code holds a limit, the prose may be shortened. That changes what an agent is told, so it is judged on episodes: the file clearly shorter, and the tables made from it no worse.

## Tests

The cache already skips a test while nothing it read has changed. What was measured:

- 386 tests with records take 2.4 hours run one at a time. Half take 9 seconds or less; the ten longest are over a third of it.
- The median script is read by 2 tests, but 15 of the last 25 commits made all but two tests stale.
- Leaving out the files most tests read, those commits still cost about 100 minutes or more, with one exception. Lowering the cache's floor is not the answer by itself.
- Ignoring comments saves almost nothing: 7 of 332 changed scripts differed only there.
- A test loads far more than it uses. `transport_check` loads 587 scripts holding 12,674 functions and was seen to call 998. Replayed over those commits, it is stale for 23 by file, 15 by function called, and 20 if any change outside a function counts too. One test, and the profiler misses what runs before the first frame, so this is a hint and not a result.

So a large batch truly does need most of the suite, and no cache changes that. What can change is who waits. A compiler is quick because it checks each piece against its contract and runs nothing.

**What a proof can be.** A recorded pass says that this test passed on these exact bytes. It is a receipt, not a proof that the code is right. A hash is enough for our own receipts; a signature matters only for one made on another machine. Cryptographic proof that a program ran costs far more than running it again.

In order:

1. **Nobody waits** (built: `scripts/green.py`). A runner in the background works through the stale tests at low priority on a frozen copy of the tree. An edit answers at once with `compile_check`, the units and the five narrowest tests; the rest arrive as receipts, and only a failure interrupts. The frozen copy matters by itself: a pass is thrown away when another session edits a file mid-run. It yields to the app and to exports.
2. **Receipts by content** (built on this machine: a test keeps its last five passes). A change undone or a branch returned to costs nothing. Left: let CI, which starts with none, carry its own from run to run. Sharing them with the desktop waits until a receipt names everything of the machine it depends on.
3. **The longest tests in pieces.** `paint_check`, `table_place_check`, `world_units_check` and `dispatch_check` are nearly a quarter of the time, and one edit reruns each whole. A receipt for each group inside them.
4. **Receipts by function**, if a trial on twenty tests shows the gain. It needs a true record of the functions called, which the profiler can't give, and must count constants and declarations.
5. **Small machines proved.** Where the state is small and whole - the Pipeline button, locks and carry-over, which tools are offered - walk every state in one quick unit, and retire the scenario tests it covers. This is where the idea above helps tests.

A full run stays, nightly and before a release, as the check on the receipts themselves.
