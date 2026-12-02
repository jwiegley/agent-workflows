# Running the workflows

*Forty-nine rows, grouped by family: what each one is, what it costs, what its
inputs mean, one command line you can type, and the rehearsal that costs
nothing. `README.md` has the general grammar; this page is the per-row
specifics.*

**Every per-row section below is generated.** It is the price `wf list --json`
publishes, rendered in this page's own form, followed by `wf help <row>` — the
same page a terminal prints, from the same text, so the two cannot say different
things. `tools/cookbook-gen.sh` writes them and `ci/cookbook.sh` refuses any
difference; what is between a row's `wf:begin` and `wf:end` markers belongs to
the module that owns the program, and an edit made here is reverted by the next
regeneration. Everything else on this page — the grammar, the family prose, the
transport table, the build instructions — is authored, because no row owns it.

## The grammar, in one paragraph

Price first, then run. `wf plan NAME` and `wf cost NAME` are answered by the
elaborated term alone, before anything is asked of anybody, so the ceiling on
this page is a promise and not an estimate. Then pick one of three transports:
`--scripted` rehearses from the row's own canned table and consults nobody;
`--engine acp --adapter claude` starts an adapter of its own, one fresh session
per question, which is the unattended shape; `--session <agent-deck-pane-id>`
sends every question — model, tool and person alike — into one live pane
somebody is watching. Inputs go in as `--input-arg NAME=VALUE` for a phrase or
`--input-file NAME=PATH` for a file's contents, and a program refuses to `run`
until every one it declares is named. **An empty string is legal**, and it is
what `plan` and `cost` bind for an input nobody gave — so every price quoted
below is the price of the empty invocation, and the row that says otherwise says
so. Four input names are never yours: `run.backends`, `run.engine`,
`run.routes` and `run.sentinel` are *run facts* the runner binds from the run it
is making, and a flag naming one is refused.

Three practical notes that save a first run:

* **`--scratch "$PWD"` under `--engine acp`, whenever the run should touch your
  tree.** Without it the adapter is started in a fresh temporary directory, and
  that directory is where an acting turn works — so a repair loop
  repairs a copy and a report is written somewhere you will not look. That is
  deliberate: a run not given a directory of its own would be authorizing writes
  into whatever directory it was started from. Under `--session` the question
  goes to a pane already sitting in the work, and the flag does not apply.
* **`--require-pinned` before anything else.** It refuses a program whose model
  asks do not name the model that serves them, checked before a plan is printed
  or a token is spent. Recommended on every live line below, and left in them.
* **`changed.txt` is a file list, one path per line**, and
  `git diff --name-only > changed.txt` is the usual way to make one. Every row
  on this page that takes a `paths=` reads it the same way.

The prices below read `level · minFold to maxFold over N paths`. `minFold` is
the cheapest ending — often a refusal — and `maxFold` is the worst case the run
cannot exceed. Nineteen of the forty-nine price *exactly*, min equal to max, and
those are written as a single number.

## `review-heavy`

<!-- wf:begin review-heavy -->

`branch · 3 to 10 over 3 paths`

`skills/heavy-review/SKILL.md` as a program: five independent passes over one
frozen snapshot — the deep pass, Alexey's discipline, abstraction alignment,
dead code and the comment audit — folded into a document whose synthesis
must account for every block it was promised before it may rank anything.

**Inputs.**

* `scope` — what to review: a git ref, a range, or empty for the uncommitted
  changes, staged and unstaged, against `HEAD`. It becomes the *argv* of the snapshot command and not a phrase a
  model interprets, so `HEAD~3..HEAD` means to `git diff` what it means to
  you. The snapshot is bound once and every pass below reads that one
  handle, so no two of them can be looking at different trees.
* `agents` — the skill's `with AGENT...` clause: agent names separated by
  spaces (`rust-pro nix-pro`). Empty runs the deep pass once. Named, the deep
  pass runs once per agent instead, each as its own member `deep-<agent>`
  addressed to a party of that name, so a routing table or a `--route` can
  send it to that agent. It shapes the roster in ordinary Haskell before the
  program exists, so `plan` must be given the same `agents=` the run will use.

**Transport.** An adapter of the run's own, one fresh session per question.
This row reports rather than refuses, and what it reports about itself is
read off `run.engine`: under one shared `--session` the provenance line says
in as many words that the passes were not reached independently, however
clean each block reads. It writes no file of yours, so `--scratch` changes
nothing about what it means.

```sh
wf run review-heavy --engine acp --adapter claude --require-pinned \
   --input-arg scope=origin/main..HEAD --input-arg agents='rust-pro nix-pro'
```

**Rehearsal.** Both inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run review-heavy --scripted --input-arg scope= --input-arg agents=
```

**Caveats.**

* The five passes are the whole roster, by the skill's own count; there is
  no language reviewer beside them. A named agent replaces the one deep pass
  rather than joining it, so `agents=` widens pass 1 and nothing else.
* The cheapest ending reviews nothing, and it is the honest one. The
  parent-history sentinel probe is asked first and decided for free; if the
  line this run planted for itself comes back, no pass is asked, the report
  names the scope un-reviewed and it does not characterise the code.
* The other short ending is the fan-out's own: the consolidation must account
  for every block it was promised, and a document that came back short is
  reported as incomplete rather than ranked.
* The sentinel probe is asked of one party. A pass given to a named agent
  is not probed, where the skill asks for a probe per agent type; the
  report says so whenever `agents=` named one.

<!-- wf:end review-heavy -->

## `green-ci`

Check, repair, recheck — where the review clause is a real exit code and the
number of repair trips is printed before the first one. It edits, so give it
somewhere to edit.

<!-- wf:begin green-ci -->

`branch · 5 to 11 over 16 paths`

`skills/fix-ci/SKILL.md` as a program, which is also the `bugbot` skill's
`checks` mode for one pull request: build the inventory of unresolved bot
items from the pull request's own record, ask `gt parent` whether Graphite
tracks the branch, run bugbot's phases as a called function whose publishing
step is the right one for that answer, then repair failing checks until
`gh pr checks --watch --fail-fast` exits 0.

**Inputs.**

* `target` — the pull request. It is the *argv* of both `gh` commands —
  `gh pr view` for the inventory and `gh pr checks` for the gate — so it
  must be the number and nothing else. A phrase here reaches a command line,
  not a model, and `gh` will say so.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own, and `--scratch "$PWD"`, because every repair trip edits your tree and
the scratch directory is where an acting turn works -- its working
directory, not a sandbox: the transport grants an acting turn's tool calls
wherever they point. Without it
the loop repairs a copy in a temporary directory and reports success about
it.

```sh
wf run green-ci --engine acp --adapter claude --require-pinned \
   --scratch "$PWD" \
   --input-arg target=1487
```

**Rehearsal.** The one input named empty, and the canned table approves on
the first trip so the run walks the settled arm end to end:

```sh
wf run green-ci --scripted --input-arg target=
```

**Caveats.**

* On a Graphite branch nothing in the run is told to `git push`: commits go
  through `gt modify --commit` and publishing through
  `gt submit --no-stack --update-only --no-edit --no-interactive`, which
  force-pushes with lease every changed downstack branch with an open pull
  request. A stack that is not restacked is refused, the sweep stops and
  names `/restack`. On a plain branch it is `git push`, and
  `git pull --rebase` when the remote moved.
* The inventory is bound once, before the first repair, so a bot comment
  that arrives mid-run has no way into it. A bot thread a human other than
  the pull request's author has replied in is left open, never fixed or
  resolved, and listed for you.
* Three repair trips, which is the skill's own "three attempts at the same
  failure", and the number is printed before the first. A cancelled or
  unrelated failure is re-run rather than changed, and no test or check is
  ever weakened to turn it green.
* The watch is `gh pr checks --watch --fail-fast` under a two-minute command
  clock: checks that take longer end the run as a gap, not as green.
* Not covered: `bugbot` without `checks` (comments only) and its `stack`
  mode, which walks every pull request of a Graphite stack.
* The skills' `GH_TOKEN="$(gh auth token …)"` wrapper is shell: the run's own
  `gh` argv use the host's credential, and only the acting turns are told
  the wrapped form.

<!-- wf:end green-ci -->

## The commit family

One `commitFn` under two rows. The rungs differ in what they ask of the
decomposition and in how many repair trips the gate is given. These are
watched-pane rows: the decomposition is of *your* working tree, and the pane is
where you can see what it is proposing.

**Inputs, shared by both.** `scope` is what is being committed — a branch
name, a task description, a paste of `git status`. `tree` is the tree object the
run must end at, which `git write-tree` prints; it is what makes
`commit-bankruptcy`'s "the tree must not have moved" postcondition checkable
instead of hoped for. Empty is legal and reads as *no tree given*.

### `commit`

<!-- wf:begin commit -->

`branch · 5 to 8 over 6 paths`

`skills/commit/SKILL.md`, whole, as a program: the working tree decomposed
into an atomic, ordered series, staged and committed, then held to the
repository's own tests.

**Inputs.**

* `scope` — what is being committed: a branch name, a task description, a
  paste of `git status`. It is *data* in the decomposition's prompt, not an
  argv, and it is the only thing that tells the series what story it is
  telling.
* `tree` — the tree object this run must end at, tested by a free decider
  over `git rev-parse`. An empty one becomes the needle `<no tree given>`,
  which no receipt matches — so the run ends in the tree-moved report rather
  than skipping the check, and `wf plan commit --raw` prints
  that needle before you spend anything. Which object to pass is a fact
  about the rung:
  this rung commits new work, so it ends at the working tree, and
  `git add -A && git write-tree` prints the object to pass.

**Transport.** A watched pane. The decomposition is of *your* working tree
and the staging is an act, so `--session <pane>` is the shape this row is for:
the pane is where you can see what it is proposing to commit before it is
history.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.
Under `--engine acp` it works and nobody is looking, which for a row whose
whole job is rewriting your index is a choice and not a default.

```sh
wf run commit --session "$PANE" --require-pinned \
   --input-arg scope='the token-refresh work' \
   --input-arg tree="$(git add -A && git write-tree)"
```

**Rehearsal.** Both inputs named empty, and the canned table approves on the
first trip, so the run walks the gate's settled arm and then the tree-moved
ending — which is the correct ending for an unnamed tree. To rehearse the
*intact* arm instead, pass the object the row's own table answers the
postcondition receipt with:
`--input-arg tree=4b825dc642cb6eb9a060e54bf8d69288fbee4904`.

```sh
wf run commit --scripted --input-arg scope= --input-arg tree=
```

**Caveats.**

* One repair trip, printed before the first one. The comparison this
  family exists for is `wf cost commit` beside
  `wf cost commit-bankruptcy`.
* The gate is `make test`, asked of the suite and not of the agent that just
  wrote the commits — the commit skill's own quality checklist item 4, and the
  objection each repair reads is the suite's first failing line.
* When the trips run out the tree keeps every edit the repairs made and the
  run reports the series it is holding. That is the commit skill's "prefer a
  slightly larger commit over a broken repository", as an ending rather than
  as advice.
* It commits and stops. Nothing is pushed and no pull request is
  opened.

<!-- wf:end commit -->

### `commit-bankruptcy`

<!-- wf:begin commit-bankruptcy -->

`branch · 5 to 10 over 9 paths`

`skills/bankruptcy/SKILL.md` as a program: recommit a branch whose
history has already been unwound, and then check that the tree really
did not move. The postcondition that skill asks for is tested here, not
hoped for.

**Inputs.**

* `scope` — what is being committed: a branch name, a task description, a
  paste of `git status`. It is *data* in the decomposition's prompt, not an
  argv, and it is the only thing that tells the series what story it is
  telling.
* `tree` — the tree object this run must end at, tested by a free decider
  over `git rev-parse`. An empty one becomes the needle `<no tree given>`,
  which no receipt matches — so the run ends in the tree-moved report rather
  than skipping the check, and `wf plan commit-bankruptcy --raw` prints
  that needle before you spend anything. Which object to pass is a fact
  about the rung:
  this rung is a history-only rewrite, so it ends where it began — run
  `git rev-parse 'HEAD^{tree}'` *before* the unwind and pass that.

**Transport.** A watched pane. The decomposition is of *your* working tree
and the staging is an act, so `--session <pane>` is the shape this row is for:
the pane is where you can see what it is proposing to commit before it is
history.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.
Under `--engine acp` it works and nobody is looking, which for a row whose
whole job is rewriting your index is a choice and not a default.

```sh
wf run commit-bankruptcy --session "$PANE" --require-pinned \
   --input-arg scope='forty-one commits down to nine' \
   --input-arg tree="$(git rev-parse 'HEAD^{tree}')"
```

**Rehearsal.** Both inputs named empty, and the canned table approves on the
first trip, so the run walks the gate's settled arm and then the tree-moved
ending — which is the correct ending for an unnamed tree. To rehearse the
*intact* arm instead, pass the object the row's own table answers the
postcondition receipt with:
`--input-arg tree=4b825dc642cb6eb9a060e54bf8d69288fbee4904`.

```sh
wf run commit-bankruptcy --scripted --input-arg scope= --input-arg tree=
```

**Caveats.**

* Two repair trips, printed before the first one. The comparison this
  family exists for is `wf cost commit-bankruptcy` beside
  `wf cost commit`.
* The gate is `make test`, asked of the suite and not of the agent that just
  wrote the commits — the commit skill's own quality checklist item 4, and the
  objection each repair reads is the suite's first failing line.
* When the trips run out the tree keeps every edit the repairs made and the
  run reports the series it is holding. That is the commit skill's "prefer a
  slightly larger commit over a broken repository", as an ending rather than
  as advice.
* It assumes the unwind already happened — the skill's stash,
  `git remote update`, `git rebase main`, `git reset --soft main` and
  `git reset HEAD`, a history rewrite the skill keeps for the user to
  invoke — with the work sitting uncommitted and the old history gone.
  It tells the decomposition not to reproduce the old commit
  boundaries, because those are what was wrong. Capture the tree object
  before you unwind, or the postcondition has nothing to be checked
  against.

<!-- wf:end commit-bankruptcy -->

## `fess`

<!-- wf:begin fess -->

`branch · 16 over 2 paths`

`skills/fess/SKILL.md` as a program: eleven sin categories as eleven
independent stances over three receipts — the diff, the worktree and the
history — folded into one report that must account for every category it was
promised.

**Inputs.**

* `request` — the original request or plan the work is being audited against,
  folded verbatim into *every* stance's brief. That is what lets the spec-drift
  category walk it point by point instead of guessing what was asked; the
  natural spelling is `--input-file request=doc/REQUEST.md`. Empty is legal and
  costs nothing: the eleven stances get their bare rubrics and the audit is
  then about the change alone.
* `base` — the revision the diff and the log are measured against, as the
  *argv* of `git diff` and `git log`. Empty is `HEAD`, which is the
  uncommitted-work case this file was written for — so name a base explicitly
  when the work is already committed.

**Transport.** An adapter of the run's own, one fresh session per question.
The transport is part of the audit here: the report's provenance paragraph
quotes `run.engine`, so under one shared `--session` it says that a stance may
have read the work it is auditing, and under a session per question it says
the opposite. Either way it downgrades and never refuses, so the price does
not move.

```sh
wf run fess --engine acp --adapter claude --require-pinned \
   --input-file request=doc/REQUEST.md --input-arg base=origin/main
```

**Rehearsal.** Both inputs named empty, one canned reply answering the whole
eleven-stance panel because they share an opening:

```sh
wf run fess --scripted --input-arg request= --input-arg base=
```

**Caveats.**

* The branch is the parent-history sentinel probe's, and it is the probe's
  alone. It asks whether a line this run planted for itself was already in the
  answerer's context; that finds contamination *this* toolbox could cause and
  no other kind, which is why the passing arm states the engine fact beside
  the probe's answer and lets the reader draw the conclusion.
* Both endings write the same report through the same callee, one argument
  apart. There is no arm in which the audit is skipped — the file says
  downgrade, so it downgrades.
* Each stance reports only its own category and cites `file:line`, and says
  `none` only for what it actually checked. A category with nothing to say is
  an answer, and the report accounts for it.
* The eleventh category was missing until the landing verification found it.
  A category added to the rubric is one more question and no more paths, so
  what moves is the ceiling above and never the shape.

<!-- wf:end fess -->

## The stack family

One procedure at two settings: bring the stack up to date, resolve every
conflict through one shared `resolveFn`, prove no commit was lost with
`git cherry` rather than with a reading, and publish. The proof is why `tip` is
an input: the run refuses to begin a rewrite it could not later check.

**Inputs, shared by both.** `trunk` is what the rewrite is brought up to date
with (`main` when empty). `tip` is this branch's tip *before* the run. `agents`
is the routing table `resolveFn` is called with — which specialist resolves
what.

`resolve` is the same `resolveFn` on its own, for an operation you started
yourself that stopped on a conflict; it takes `guidance` and `agents`, rewrites
nothing, and commits nothing.

### `stack`

<!-- wf:begin stack -->

`branch · 2 to 25 over 54 paths`

`skills/restack/SKILL.md`, Graphite path, as a program: check that
Graphite tracks the branch and that `gt trunk` is the base, record the
stack and every tip, `gt get`, `gt restack` with rerere on, resolve
every stop through the shared doctrine, prove every pre-run commit was
carried, then
`gt submit --stack --no-edit --no-interactive`.

**Inputs.**

* `trunk` — the skill's target: what the branch is brought up to date with.
  Empty means the trunk, and the program reads that as `main`, the skill's
  own fallback.
  `gt trunk` must name it, or the run stops before anything moves: a
  target that is not the trunk re-parents the stack, which the skill
  stops to confirm, and the report names the `gt move` the human runs.
* `tip` — this branch's tip *before* the run, and the input the proof is made
  of. It is resolved in the record, before the rewrite starts, so a run that
  cannot name where it started never starts; it is then the argv of the `git
  cherry` the loss decider reads. An empty one is `<no tip given>`, which is
  a revision nothing resolves — so take it first:
  `--input-arg tip="$(git rev-parse HEAD)"`.
* `agents` — the routing table the shared resolution doctrine is called
  with: which specialist resolves what. Empty is not an empty table, it is
  the skill's step 5 routing, and `wf plan stack --raw` prints it.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own, and `--scratch "$PWD"`, because the rewrite and the publish act on your
history and the scratch directory is where an acting turn works -- its
working directory, not a sandbox: the transport grants an acting turn's
tool calls wherever they point. A watched pane also works and is the choice to make when you want to
see a rewrite as it happens.

```sh
wf run stack --engine acp --adapter claude --require-pinned \
   --scratch "$PWD" \
   --input-arg trunk=main --input-arg tip="$(git rev-parse HEAD)" \
   --input-arg agents=
```

**Rehearsal.** All three inputs named empty; the canned table puts the run
on this rung's path, passes the base, settles both loops on the first trip
and has `git cherry` find every pre-run commit (and, on the plain-git rung,
the counterpart receipt say `counterpart`), so the run walks the publishing
arm end to end:

```sh
wf run stack --scripted --input-arg trunk= --input-arg tip= \
   --input-arg agents=
```

**Caveats.**

* `gt submit` force-pushes, with lease, every changed branch of the
  stack, which is the skill's own step 10. It refuses a stack that is
  not restacked, and that refusal ends the run.
* A conflict during `gt get` (step 3) abandons the run before the
  restack starts: resolve it as the `resolve` skill directs, run the
  skill's `gt continue`, and run this row again.
* The path is checked, not assumed: `gt parent` is asked first, and a branch
  that is not this row's path stops with nothing touched.
* The rewrite is started by the program's argv and continued by the fixer
  with the skill's own continue command after each resolution; the loop
  reads `git symbolic-ref HEAD`, which fails exactly while the rewrite is
  stopped. A resolution that would need a guess is aborted with the skill's
  abort command, and the run then reports the branch as not up to date.
* The proof is read by deciders, not by a reader: the base must be an
  ancestor of HEAD and `git cherry` must find every pre-run commit, or
  nothing is published. A `+` from `git cherry` is not proof of loss — a
  commit the rebase adjusted (its context lines changed) is reported the
  same way — so that run ends NOT PROVEN INTACT and hands you the
  range-diff to judge, as the skill's step 9 asks, before you publish. The proof covers the branch the run is on; the
  skill's per-branch range-diffs of every other moved branch are not taken.
* There are two bounded loops: the conflicts, then `nix flake check` over the
  settled result. Either can run out, and each has its own ending that keeps
  the work, publishes nothing, and says which one it was.
* The skill's step 8 — return to the sync, or to step 1, when the base moved
  during the run — is not taken.

<!-- wf:end stack -->

### `stack-rebase`

<!-- wf:begin stack-rebase -->

`branch · 2 to 27 over 66 paths`

`skills/restack/SKILL.md`, plain-git path, as a program: check that
Graphite does not track the branch, fetch, check the base, record the
series and every tip, rebase the current branch with `--update-refs`,
`--no-autostash` and rerere on, resolve every stop through the shared
doctrine, prove every pre-run commit was carried, then push the current
branch only — and only if it already has a remote counterpart, meaning
its upstream is `origin/<its own name>` and that ref exists — with
`git push --force-with-lease --force-if-includes origin HEAD`.

**Inputs.**

* `trunk` — the skill's target: what the branch is brought up to date with.
  Empty means the trunk, and the program reads that as `main`, the skill's
  own fallback.
  The rebase goes onto `origin/<target>`. It stops before anything moves
  when the local target holds commits `origin/<target>` lacks, and —
  with the target left empty — when the remote's default branch is not
  `main`; name the target then.
* `tip` — this branch's tip *before* the run, and the input the proof is made
  of. It is resolved in the record, before the rewrite starts, so a run that
  cannot name where it started never starts; it is then the argv of the `git
  cherry` the loss decider reads. An empty one is `<no tip given>`, which is
  a revision nothing resolves — so take it first:
  `--input-arg tip="$(git rev-parse HEAD)"`.
* `agents` — the routing table the shared resolution doctrine is called
  with: which specialist resolves what. Empty is not an empty table, it is
  the skill's step 5 routing, and `wf plan stack-rebase --raw` prints it.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own, and `--scratch "$PWD"`, because the rewrite and the publish act on your
history and the scratch directory is where an acting turn works -- its
working directory, not a sandbox: the transport grants an acting turn's
tool calls wherever they point. A watched pane also works and is the choice to make when you want to
see a rewrite as it happens.

```sh
wf run stack-rebase --engine acp --adapter claude --require-pinned \
   --scratch "$PWD" \
   --input-arg trunk=main --input-arg tip="$(git rev-parse HEAD)" \
   --input-arg agents='haskell-pro for .hs, nix-pro for .nix'
```

**Rehearsal.** All three inputs named empty; the canned table puts the run
on this rung's path, passes the base, settles both loops on the first trip
and has `git cherry` find every pre-run commit (and, on the plain-git rung,
the counterpart receipt say `counterpart`), so the run walks the publishing
arm end to end:

```sh
wf run stack-rebase --scripted --input-arg trunk= --input-arg tip= \
   --input-arg agents=
```

**Caveats.**

* Only the current branch is pushed. Every other branch `--update-refs`
  moved is listed in the report with the command to push it after you
  confirm, and never pushed by this run. The skill's choice of the
  local target when it is ahead, and its question when the two have
  diverged, are both a stop here.
* The current branch is pushed only when its upstream is
  `origin/<its own name>` and that ref exists, read from a
  `git for-each-ref` receipt with `push.default` and
  `remote.pushDefault` fixed on its command line, so your own push
  settings cannot widen it. A branch made from `origin/main`, one whose
  upstream is on another remote, and one with `origin/<its name>` but
  no upstream set are all left for you to push. A `remote.origin.push`
  refspec of your own is not accounted for.
* The path is checked, not assumed: `gt parent` is asked first, and a branch
  that is not this row's path stops with nothing touched.
* The rewrite is started by the program's argv and continued by the fixer
  with the skill's own continue command after each resolution; the loop
  reads `git symbolic-ref HEAD`, which fails exactly while the rewrite is
  stopped. A resolution that would need a guess is aborted with the skill's
  abort command, and the run then reports the branch as not up to date.
* The proof is read by deciders, not by a reader: the base must be an
  ancestor of HEAD and `git cherry` must find every pre-run commit, or
  nothing is published. A `+` from `git cherry` is not proof of loss — a
  commit the rebase adjusted (its context lines changed) is reported the
  same way — so that run ends NOT PROVEN INTACT and hands you the
  range-diff to judge, as the skill's step 9 asks, before you publish. The proof covers the branch the run is on; the
  skill's per-branch range-diffs of every other moved branch are not taken.
* There are two bounded loops: the conflicts, then `nix flake check` over the
  settled result. Either can run out, and each has its own ending that keeps
  the work, publishes nothing, and says which one it was.
* The skill's step 8 — return to the sync, or to step 1, when the base moved
  during the run — is not taken.

<!-- wf:end stack-rebase -->

### `resolve`

<!-- wf:begin resolve -->

`branch · 1 to 8 over 5 paths`

`skills/resolve/SKILL.md` as a program: resolve the merge conflicts in the
working tree, preserving the semantics of the incoming changes while
maintaining the intent of the current work; `git add` the results; commit
nothing. The skill states those three outcomes and checks none of them. Here
each is a command's receipt read by a free test rather than by a model, and
the report says which one failed.

The run first lists the paths in conflict with `git ls-files --unmerged`. An
empty list ends it at once, having asked no model and changed nothing. With
conflicts, it reads them with `git diff`, calls the resolution doctrine the
`stack` rows and the wiggums share — which commits nothing and leaves the
operation stopped — and gives one acting turn the doctrine and the conflicts
to resolve and stage. Three receipts follow: a `git grep` for conflict
markers, `git ls-files --unmerged` again, and `git diff --cached
--name-status`. The report then names one of four outcomes — resolved and
staged, markers remain, paths still unmerged, or nothing staged — and only
the first is a success.

**Inputs.**

* `guidance` — the skill's arguments: what to preserve, or how to read the
  two sides. Empty means none was given, and the doctrine is told so rather
  than left to invent a preference.
* `agents` — the routing table the shared doctrine is called with: which
  specialist takes which conflict. Empty is not an empty table; it means
  every conflict is resolved directly, and `wf plan resolve --raw` prints it.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own, and `--scratch "$PWD"`, because the resolving turn edits and stages
files and the scratch directory is where an acting turn works (a working directory, not a sandbox).
Start it from the root of the checkout whose merge, rebase, cherry-pick or
stash has stopped on a conflict.

```sh
wf run resolve --engine acp --adapter claude --require-pinned \
   --scratch "$PWD" \
   --input-arg guidance='keep the incoming validator and the rotation call' \
   --input-arg agents='haskell-pro for .hs files'
```

**Rehearsal.** Both inputs named empty. The canned table reports one
conflicted path, answers the marker sweep no, the second conflict list
empty and the staged list with the resolved file, so the run walks the
resolved-and-staged ending. Each other ending is one canned answer away.

```sh
wf run resolve --scripted --input-arg guidance= --input-arg agents=
```

**Caveats.**

* "Do not commit" is an absence: no command in this row commits, continues
  or advances the operation, and the resolving turn is told not to. It is
  checked only as far as a receipt can check it — a turn that committed
  usually leaves nothing staged, and that ending is reported as not
  resolved. A turn that committed and then staged something else would pass.
* The staged check is weak. A stopped merge, rebase, cherry-pick or
  `stash pop` has already staged every change that applied cleanly, so
  "something is staged" is nearly always true before the resolving turn
  starts; what shows that the conflicted paths were added is the empty
  unmerged list. A conflicted path resolved to exactly HEAD's content — the
  incoming side discarded, the failure the skill exists to prevent — is
  therefore reported as resolved whenever anything else is staged; read the
  staged diff of each conflicted path before finishing the operation.
* Nothing checks that the operation is still in progress: `git stash pop`
  leaves no state that says so, so no one check is right for all four. A
  turn that ran `git merge --abort` (or a sibling) leaves no marker, nothing
  unmerged and nothing staged, and is reported under the nothing-staged
  ending, whose report names abort as one of its causes.
* The marker sweep reads every tracked file, not only the paths that were in
  conflict, because a command's arguments cannot come from an earlier
  receipt. A repository that keeps conflict markers in a test fixture reports
  markers on every run. A line of equals signs alone is not counted: it is a
  Markdown and reStructuredText underline.
* Finishing the operation — `git commit`, `git merge --continue`,
  `git rebase --continue` — is the operator's step, after reading the report.

<!-- wf:end resolve -->

## The confer family

Three stances over one decision, folded into a document. There is no Markdown
behind these rows: `confer` is the workflow-native counterpart of PAL's
`consensus`, with a price before the spend and a trace after it. All four price
exactly, over one path.

**Inputs, shared by all four.** `decision` is the question being conferred over.
`context` is the file context it is decided against — the operator's text reaches
the prompts as *data*, which is why the row does not open by asking a tool to go
and read it.

**Routing is what makes agreement mean something.** The three seats are pinned
to three distinct primaries so that a route table *can* put them on three
providers. Unrouted under `--engine acp` they are three fresh sessions of one
model, which is independence of context and not of judgment; the report says
which you got, derived from `run.backends` and `run.engine`.

### `confer`

<!-- wf:begin confer -->

`pipeline · 5 over 1 path`

Three stances over one decision — the case for, what breaks and traced
to a mechanism, and which claims the context actually settles — folded
into a document and then synthesised.

**Inputs.**

* `decision` — the question being conferred over, stated as a decision and
  not as a topic. It reaches every seat as *data*, so no turn can rewrite it
  and all of them are answering the same question.
* `context` — the material it is decided against, and
  `--input-file context=doc/design.md` is the natural spelling: the operator's
  text arrives as data, which is why this row does not open by asking a tool
  to go and read a file. Empty is legal and the brief says so in as many
  words, so nobody has to invent a placeholder.

**Transport.** An adapter of the run's own, and a `--route` per pinned seat
whenever you want a seat served by somebody other than the house model.
Three seats, three pins, and the report's provenance paragraph is
derived from where they actually landed.

```sh
wf run confer --engine acp --adapter claude --require-pinned \
   --route gemini-3.1-pro-preview=acp:codex \
   --input-arg decision='Should the registry be one table or two?' \
   --input-file context=doc/design.md
```

**Rehearsal.** Both inputs named empty, every seat answered from the row's own
canned table:

```sh
wf run confer --scripted --input-arg decision= --input-arg context=
```

**Caveats.**

* The synthesis is a fourth question, and it is where this row's price
  differs from `confer-bare`'s. If you want the three stances and none
  of the reconciling, that row is a smaller bill and a different
  artefact.
* Unrouted under one adapter the three seats are three fresh sessions
  of one model. That is independence of context and not of judgment,
  and it is not what agreement across three providers would mean; the
  report says which you got rather than letting the reader assume.
* It writes a document and touches nothing else, so `--scratch` changes
  nothing about what it means.
* There is no Markdown behind these rows. They are the workflow-native
  counterpart of a consensus tool, and what they add is a price before the
  spend and a trace after it.

<!-- wf:end confer -->

### `confer-bare`

<!-- wf:begin confer-bare -->

`pipeline · 4 over 1 path`

The same three stances, written down and deliberately *not* reconciled.
This is the row for when the reconciliation is yours to do and a
synthesis would be a fourth opinion wearing the other three's clothes.

**Inputs.**

* `decision` — the question being conferred over, stated as a decision and
  not as a topic. It reaches every seat as *data*, so no turn can rewrite it
  and all of them are answering the same question.
* `context` — the material it is decided against, and
  `--input-file context=doc/design.md` is the natural spelling: the operator's
  text arrives as data, which is why this row does not open by asking a tool
  to go and read a file. Empty is legal and the brief says so in as many
  words, so nobody has to invent a placeholder.

**Transport.** An adapter of the run's own, and a `--route` per pinned seat
whenever you want a seat served by somebody other than the house model.
Three seats, three pins, and the report's provenance paragraph is
derived from where they actually landed.

```sh
wf run confer-bare --engine acp --adapter claude --require-pinned \
   --route gemini-3.1-pro-preview=acp:codex \
   --input-arg decision='Should the registry be one table or two?' \
   --input-file context=doc/design.md
```

**Rehearsal.** Both inputs named empty, every seat answered from the row's own
canned table:

```sh
wf run confer-bare --scripted --input-arg decision= --input-arg context=
```

**Caveats.**

* Nothing reconciles the three blocks, on purpose. The document is the
  deliverable and the disagreement in it is the finding — do not read
  the last block as a conclusion.
* Unrouted under one adapter the three seats are three fresh sessions
  of one model. That is independence of context and not of judgment,
  and it is not what agreement across three providers would mean; the
  report says which you got rather than letting the reader assume.
* It writes a document and touches nothing else, so `--scratch` changes
  nothing about what it means.
* There is no Markdown behind these rows. They are the workflow-native
  counterpart of a consensus tool, and what they add is a price before the
  spend and a trace after it.

<!-- wf:end confer-bare -->

### `debate`

<!-- wf:begin debate -->

`pipeline · 4 over 1 path`

For and against only: the standing roster with the middle seat filtered
out, synthesised. A debate is what it is by not having an assessor, and
the two seats' briefs are told so.

**Inputs.**

* `decision` — the question being conferred over, stated as a decision and
  not as a topic. It reaches every seat as *data*, so no turn can rewrite it
  and all of them are answering the same question.
* `context` — the material it is decided against, and
  `--input-file context=doc/design.md` is the natural spelling: the operator's
  text arrives as data, which is why this row does not open by asking a tool
  to go and read a file. Empty is legal and the brief says so in as many
  words, so nobody has to invent a placeholder.

**Transport.** An adapter of the run's own, and a `--route` per pinned seat
whenever you want a seat served by somebody other than the house model.
Two seats, two pins. Routing them apart is what turns "they agreed"
from a fact about one model's temperature into a fact about two.

```sh
wf run debate --engine acp --adapter claude --require-pinned \
   --route gemini-3.1-pro-preview=acp:codex \
   --input-arg decision='Should ci/workflows.sh pin costMax by equality?' \
   --input-file context=doc/design.md
```

**Rehearsal.** Both inputs named empty, every seat answered from the row's own
canned table:

```sh
wf run debate --scripted --input-arg decision= --input-arg context=
```

**Caveats.**

* It *filters* the standing roster rather than copying it, which is why
  a fourth seat added to `confer` moves `confer` and `confer-bare` and
  leaves this row exactly where it is.
* Unrouted under one adapter the two seats are two fresh sessions of
  one model. That is independence of context and not of judgment; the
  report says which you got rather than letting the reader assume.
* It writes a document and touches nothing else, so `--scratch` changes
  nothing about what it means.
* There is no Markdown behind these rows. They are the workflow-native
  counterpart of a consensus tool, and what they add is a price before the
  spend and a trace after it.

<!-- wf:end debate -->

### `second-opinion`

<!-- wf:begin second-opinion -->

`pipeline · 2 over 1 path`

One contrary party under the anti-sycophancy rubric, and an artefact.
It is the smallest shape in the confer family: one seat, told to argue
with the decision rather than agree with it, where `confer` seats a
panel and `debate` seats two sides.

**Inputs.**

* `decision` — the question being conferred over, stated as a decision and
  not as a topic. It reaches every seat as *data*, so no turn can rewrite it
  and all of them are answering the same question.
* `context` — the material it is decided against, and
  `--input-file context=doc/design.md` is the natural spelling: the operator's
  text arrives as data, which is why this row does not open by asking a tool
  to go and read a file. Empty is legal and the brief says so in as many
  words, so nobody has to invent a placeholder.

**Transport.** An adapter of the run's own, and a `--route` per pinned seat
whenever you want a seat served by somebody other than the house model.
This row asks one party, and it is deliberately not the house model:
the whole value of a second opinion is that it comes from somewhere
else, so a route that sends it back to the primary undoes the row.

```sh
wf run second-opinion --engine acp --adapter claude --require-pinned \
   --route gemini-3.1-pro-preview=acp:codex \
   --input-arg decision='I am about to fold the two registries into one.' \
   --input-file context=doc/design.md
```

**Rehearsal.** Both inputs named empty, every seat answered from the row's own
canned table:

```sh
wf run second-opinion --scripted --input-arg decision= --input-arg context=
```

**Caveats.**

* It carries no provenance paragraph and declares no run facts, because
  one block cannot be independently confirmed by anything. What it buys
  is an argument and not a consensus, and reading it as a consensus is
  the one way to misuse it.
* Unrouted under one adapter the contrary party is a fresh session of
  the house model. It will still argue — the rubric is what makes it
  argue — but an objection from the model that produced the thing being
  objected to is worth less than one from somewhere else, which is why
  this row's one seat is pinned away from the primary.
* It writes a document and touches nothing else, so `--scratch` changes
  nothing about what it means.
* There is no Markdown behind these rows. They are the workflow-native
  counterpart of a consensus tool, and what they add is a price before the
  spend and a trace after it.

<!-- wf:end second-opinion -->

## Scoped council

Use the [fixture launch and retrieval procedure](scoped-council.md) for a complete panel.
A scripted row rehearses one stage and makes no provider call.

### `council-seat`

<!-- wf:begin council-seat -->

`batch · 1 over 1 path`

**Inputs.** `question` is the independent question.

**Transport.** The reviewed batch through Pi is described in doc/scoped-council.md. For a direct fixture run: Create a fresh `council-scratch` directory. Set `WF_COUNCIL_EXPECT_MODEL` to `fixture/one` and `WF_COUNCIL_CASE` to the absolute path of `test/fixtures/council-seat-case.json`.

```sh
wf run council-seat --engine acp --adapter "$PWD/test/fixtures/council-acp.py" --scratch council-scratch --timeout 10000 --model fixture/one --input-arg question=fixture-question
```

**Rehearsal.** The fixed table contacts nobody.

```sh
wf run council-seat --scripted --input-arg question=
```

**Caveats.** Direct stages are not a complete council. Scripted results are examples, not votes. The batch requires explicit fixture or bounded mode; bounded provider stages require separate operator approval.

<!-- wf:end council-seat -->

### `council-synthesis`

<!-- wf:begin council-synthesis -->

`batch · 1 over 1 path`

**Inputs.** `question` is the question. `opinions` is verified labelled JSON.

**Transport.** The reviewed batch through Pi is described in doc/scoped-council.md. For a direct fixture run: Create a fresh `council-scratch` directory. Set `WF_COUNCIL_EXPECT_MODEL` to `fixture/one` and `WF_COUNCIL_CASE` to the absolute path of `test/fixtures/council-synthesis-case.json`.

```sh
wf run council-synthesis --engine acp --adapter "$PWD/test/fixtures/council-acp.py" --scratch council-scratch --timeout 10000 --model fixture/one --input-arg question=fixture-question --input-arg opinions=[]
```

**Rehearsal.** The fixed table contacts nobody.

```sh
wf run council-synthesis --scripted --input-arg question= --input-arg opinions=
```

**Caveats.** Direct stages are not a complete council. Scripted results are examples, not votes. The batch requires explicit fixture or bounded mode; bounded provider stages require separate operator approval.

<!-- wf:end council-synthesis -->

### `scoped-council`

<!-- wf:begin scoped-council -->

`batch · 1 over 1 path`

**Inputs.** `request` contains the approved scope, question, seats and synthesizer.

**Transport.** The reviewed batch through Pi is described in doc/scoped-council.md. For a direct fixture run: After a reviewed fixture batch, set `WF_COUNCIL_BATCH_DIR` to its absolute path, prepend `tools/` to `PATH`, write the approved request to `request.json`, and create a fresh `council-scratch` directory.

```sh
wf run scoped-council --engine acp --adapter "$PWD/test/fixtures/council-acp.py" --scratch council-scratch --timeout 10000 --input-file request=request.json
```

**Rehearsal.** The fixed table contacts nobody.

```sh
wf run scoped-council --scripted --input-arg request=
```

**Caveats.** Direct stages are not a complete council. Scripted results are examples, not votes. The batch requires explicit fixture or bounded mode; bounded provider stages require separate operator approval.

<!-- wf:end scoped-council -->

## `teams`

<!-- wf:begin teams -->

`branch · 13 over 2 paths`

`skills/teams/SKILL.md` as a program: the angles a problem needs, chosen from
the skill's menu of ten — domain research, practice, prior art, UX,
architecture, planning, testing, security, performance, documentation — then
a devil's advocate over the fold of them, and a review of all of it. What it
costs is exactly the angles you chose plus the three questions that close it,
and the artefact says which angles were left out and why.

**Inputs.**

* `problem` — the thing being explored, in your own words
  (`how should the registry be split?`). Every angle reads this one sentence,
  so it is worth writing carefully: several seats each answering a slightly
  different question is what a vague problem buys.
* `known` — what is already known or ruled out, so no angle spends its turn
  re-establishing it.
* `sources` — the files or sources to read, one per line or as prose.
* `context` — the background it is explored against, and `--input-file
  context=doc/design.md` is the natural spelling. It reaches every member as
  data, which is why the row does not open by asking a tool to go and read
  your design.
* `angles` — which angles from the menu this problem needs, by name:
  `domain`, `practice`, `prior-art`, `ux`, `architecture`, `planning`,
  `testing`, `security`, `performance`, `documentation`, separated by spaces
  or commas. Empty is all ten. It is read before the program exists, so
  `plan` and `cost` must be given the same `angles=` the run will use. A name
  that is not on the menu is refused: the run then echoes the menu and asks
  nothing.
* `why` — why the angles you left out were left out. It is quoted in the
  artefact beside their names, and an empty one is reported as no reason
  given.

**Transport.** Fine anywhere: the chosen readings, a fold, and one artefact.
An adapter of the run's own is the usual shape, and its fresh session per
question is worth something here — angles taken in one pane are turns of one
conversation, each having read the last.

```sh
wf run teams --engine acp --adapter claude --require-pinned \
   --input-arg problem='how should the registry be split?' \
   --input-arg known='a split by owner was tried and reverted' \
   --input-arg sources='src/Workflows/Registry.hs' \
   --input-file context=doc/design.md \
   --input-arg angles='architecture planning testing' \
   --input-arg why='no user-facing surface, no new attack surface'
```

**Rehearsal.** Every input named empty — the whole menu — every question
answered from the row's own canned table, consulting nobody:

```sh
wf run teams --scripted --input-arg problem= --input-arg context= --input-arg known= \
   --input-arg sources= --input-arg angles= --input-arg why=
```

**Caveats.**

* **It explores; it decides nothing.** The artefact is a document, and the
  devil's advocate is there to keep the fold from reading like agreement. If
  what you want is a decision argued to a verdict, the confer family is
  cheaper and shaped for it.
* The advocate and the review are on every team. The skill lists them on the
  same menu; here they are what keeps the fold honest and notices a missing
  block, so `angles` chooses among the first ten only.
* Each angle you leave out lowers the price by one question, and the
  artefact says it was not looked at. Choose the angles the problem needs:
  every teammate starts with no context and adds to the cost.

<!-- wf:end teams -->

## `issue`

<!-- wf:begin issue -->

`branch · 2 to 15 over 6 paths`

`skills/fix/SKILL.md` as a program: three cheap gates, the plan and the fix
under the fix-all discipline, the confirmation-test promotion, the commit
skill's discipline called as a function, then -- on a branch Graphite does
not track -- a plain `git push`, the pull request, and the bot sweep over
it. On a branch Graphite tracks the run commits the fix locally and ends in
a hand-off: publishing it and opening the pull request are yours, with
Graphite. Three of its callees belong to other rows, so what it costs is
largely what the toolbox under it costs.

**Inputs.**

* `issue` — the issue number, and it is the *argv* of `gh issue view`, the
  `--search` term the open-pull-request gate uses and the path of the
  confirmation test. One flag names all three, which is what makes the naming
  scheme checkable instead of described. An empty one becomes a name nothing
  answers to: `wf plan issue --raw` prints `gh issue view <no issue given>`
  and an operator who forgot the flag learns it from the plan rather than
  from a run that fixed something else.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, because this row edits your tree and the scratch
directory is where an acting turn works. It is the turn's working
directory, not a sandbox: the transport grants an acting turn's tool calls
wherever they point. Without the flag the fix works in a fresh temporary
directory.

```sh
wf run issue --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg issue=412
```

**Rehearsal.** The one input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run issue --scripted --input-arg issue=
```

**Caveats.**

* On a branch Graphite does not track it commits, pushes with a plain `git
  push` and opens a pull request. The push has no force flag and no refspec,
  so where it goes is your repository's push configuration: with an
  upstream it updates that branch; with none git refuses -- unless
  `push.autoSetupRemote` (or `push.default=current`) is set, in which case it
  creates the remote branch and publishes it. A refused push abandons the
  run at that step, before the report, so no report is written and the
  commits stay local.
* On a branch Graphite tracks (`gt parent` names a parent) the run never
  runs `git push` or `git pull --rebase`, which the bugbot and restack
  skills forbid there because both bypass Graphite's branch metadata. The
  fix skill names no publishing tool, so the run invents none: it commits
  the fix locally and ends, and the report names publishing and opening the
  pull request -- with `gt submit` -- as your step. No pull request exists
  yet, so no bot sweep runs either.
* The bot sweep, where it runs, follows the bugbot skill; a bot thread a
  human has joined is left open and listed.
* The three cheap gates are the reason the floor above is so far below the
  ceiling, and they decide before anything expensive is asked: an open pull
  request already addressing the issue is a `gh` receipt read by a decider for
  nothing; whether the issue is still live is one flag, because that one *is*
  a judgment; and whether a confirmation test is waiting is `test -f` and not
  a model's opinion. The first gate's other arm ends the run, and there is no
  reachable statement after it.
* The confirmation-test promotion happens only for an issue whose test is
  actually there. Both arms call one fixing function with a different guidance
  argument, so the two cannot drift apart.

<!-- wf:end issue -->

## The account family

Three ways of writing down where the work stands. All three take one input:
`scope`, what the account is about.

### `account-halt`

<!-- wf:begin account-halt -->

`branch · 16 over 2 paths`

`skills/halt/SKILL.md` as a program. A halt: record the state at
once, commit finished units only through the commit discipline, write
the remaining-scope plan phase by phase into the work's tracker or
handoff, update the journal when one is kept, record the state again
and commit the records locally, push only when asked, and close the
report with the Hand-off — the steps the human owns. A stop or a pause
records the state and commits nothing.

**Inputs.**

* `scope` — what the account is *about*: a branch, a milestone, a week. It is
  an input and therefore a define, so it rides into every member's closing
  line for zero extra questions. Empty is legal and costs nothing — the
  account is then about the work the receipts found.
* `push` — the skill's "and push". `yes` (or `push`, or `and push`)
  adds one plain `git push` after the records are committed; anything
  else, empty included, leaves every commit local, and the program then
  has no push in it at all. No force flag exists in either.
* `mode` — `halt` (or empty), `stop` or `pause`. A stop or a pause
  records the state and ends: no commit, no plan, no push. Any other
  word is read as `stop`, the mode that commits nothing.
* `journal` — the path of the learnings journal, when one is kept: the
  journal skill keeps it beside the plan or handoff, with obr beside
  `PLAN.org`. Empty means none is kept, and the journal is not
  touched; a path means an entry is appended there, stamped from a
  clock, if the session taught something durable, and the file rides
  in the halt's record commit.

**Transport.** A watched pane, which is what the line below spells. This kind is the
one of the three that *acts on your repository*: it records state,
commits, and may push, and in a pane all of that happens where you can
watch it.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.
Under `--engine acp` instead, give it `--scratch "$PWD"` so the run
edits the tree you meant. The two are not interchangeable flags:
`--scratch` is `acp`'s, and a run that names it beside `--session` is
refused before anything starts.

```sh
wf run account-halt --session "$PANE" --require-pinned \
   --input-arg scope='stopping for the week'
```

**Rehearsal.** Every input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run account-halt --scripted --input-arg scope= --input-arg push= --input-arg mode= \
     --input-arg journal=
```

**Caveats.**

* It is the only one of the three that touches your history, and only a
  halt commits: finished units, never a half-done one, which stays in
  the tree and is named in the report with the warning that it is lost
  if this machine goes away. The records are committed locally.
* It pushes only with `push=yes`, and then only plainly: `git push`
  with no flag and no refspec, so your push configuration decides where
  it goes. With an upstream it updates that branch. With none git
  refuses -- unless `push.autoSetupRemote` (or `push.default=current`)
  is set, and then it creates the remote branch and publishes it, which
  is still the plain push the halt skill's "and push" authorizes. A
  refused push (no upstream, or a remote that moved) abandons the run
  at that step, before the report, so no Hand-off is written; the
  commits and records stay local.
* Submitting a stack, a force-push of a restacked branch, any history
  rewrite, `bugbot`, and any script left to run are named in the
  Hand-off and never run.
* The remaining-scope plan goes where the work keeps its state: open
  `obr` children of the work's active issue, with their dependencies,
  when the project uses `obr`, otherwise the handoff file.
* The skill's "touch nothing at all" stop is not a mode here: every
  mode writes the record.
* Every one of the three is built on *receipts* — the working tree, the
  branch's log — collected before anything is asked, so an account is about
  the repository rather than about what a model remembers of it. A run in
  the wrong directory writes a confident account of the wrong project, and
  no gate in the program can catch that.

<!-- wf:end account-halt -->

### `account-sitrep`

<!-- wf:begin account-sitrep -->

`pipeline · 13 over 1 path`

`skills/sitrep/SKILL.md` as a program: eight sections over a dossier
of command receipts — and the learnings journal when one is kept —
written for a reviewer who has not watched the session, with the
filename scheme computed in Haskell instead of described in prose.

**Inputs.**

* `scope` — what the account is *about*: a branch, a milestone, a week. It is
  an input and therefore a define, so it rides into every member's closing
  line for zero extra questions. Empty is legal and costs nothing — the
  account is then about the work the receipts found.
* `journal` — the path of the learnings journal, when one is kept. It
  becomes one more receipt, read with `cat`; empty reads none.

**Transport.** Fine anywhere: it reads receipts, fans out over them and writes one
report. An adapter of the run's own is the usual shape, and `--scratch`
is worth giving only if you mean to keep the file.

```sh
wf run account-sitrep --engine acp --adapter claude --require-pinned \
   --input-arg scope='the token-refresh branch'
```

**Rehearsal.** Every input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run account-sitrep --scripted --input-arg scope= --input-arg journal=
```

**Caveats.**

* Eight sections, and the eighth is not an estimate. If what you want is
  "how much is left and how long", that is `account-report`, whose
  estimate is a separate question on a separate engine.
* Every one of the three is built on *receipts* — the working tree, the
  branch's log — collected before anything is asked, so an account is about
  the repository rather than about what a model remembers of it. A run in
  the wrong directory writes a confident account of the wrong project, and
  no gate in the program can catch that.

<!-- wf:end account-sitrep -->

### `account-report`

<!-- wf:begin account-report -->

`pipeline · 11 over 1 path`

The remaining-scope plan of `skills/halt/SKILL.md` step 3 as a
document of its own: seven phases — open questions, design,
implementation, verification, documentation, cleanup, review — as
seven panel members over one dossier, each task with the evidence that
will prove it done, and an estimate asked as a *separate* question on
another engine.

**Inputs.**

* `scope` — what the account is *about*: a branch, a milestone, a week. It is
  an input and therefore a define, so it rides into every member's closing
  line for zero extra questions. Empty is legal and costs nothing — the
  account is then about the work the receipts found.


**Transport.** Fine anywhere: it reads receipts, fans out over them and writes one
report. An adapter of the run's own is the usual shape, and `--scratch`
is worth giving only if you mean to keep the file.

```sh
wf run account-report --engine acp --adapter claude --require-pinned \
   --input-arg scope='what remains before the release'
```

**Rehearsal.** Every input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run account-report --scripted --input-arg scope=
```

**Caveats.**

* The estimate is deliberately not the panel's, and it has no live
  source: halt step 3 asks for the phases and their evidence, not for a
  time. It is kept from the retired command this row came from, and
  the sitrep skill's "Distance To Completion" asks the same question.
* It writes a file and touches nothing else; `account-halt` is the
  one that puts the plan into the tracker.
* Every one of the three is built on *receipts* — the working tree, the
  branch's log — collected before anything is asked, so an account is about
  the repository rather than about what a model remembers of it. A run in
  the wrong directory writes a confident account of the wrong project, and
  no gate in the program can catch that.

<!-- wf:end account-report -->

## The partner family

A review that runs *beside* the work rather than inside it, publishing one
observation file per finding.

**Where you put it is the whole point.** A partner review is worth having
because it is not the party that wrote the code, and nothing in the program can
secure that — so name a pane that is *not* the work's, or use `--engine acp`,
whose fresh session per question is the stronger of the two. Naming the working
pane is the quiet failure: the run succeeds and reads like a review. Every
ending quotes `run.engine`, so the report says which you did. `partner-cleanup`
is the exception in both directions: it *edits*, so it belongs in the work's own
tree.

### `partner-reviewer`

<!-- wf:begin partner-reviewer -->

`branch · 9 over 2 paths`

The reviewer role of `skills/wiggum/resources/partner-review.md` as a
program, over one commit: the observation entry contract over
`heavy-review`'s five passes — which is the review skill that role
names — publishing one file per verified, actionable defect with its
rank carried into the entry's Severity, and priced exactly because it
neither loops nor branches.

**Inputs.**

* `commit` — the revision under review, as the *argv* of the git commands and
  not a phrase a model interprets. Empty is `HEAD`.
* `observations` — the directory observation files are published into, or
  drained from. It is an argv too. Empty is `doc/observations`, which is where
  both look by default, so the reviewing half and the draining half meet
  without either being told twice.

**Transport.** Somewhere that is **not** the work. A partner review is worth having
because it is not the party that wrote the code, and nothing in the
program can secure that — so name a pane that is not the work's, or use
`--engine acp`, whose fresh session per question is the stronger of the
two. Naming the working pane is the quiet failure: the run succeeds and
reads like a review. Every ending quotes `run.engine`, so the report
says which you did.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.

```sh
wf run partner-reviewer --session "$PANE_R" --require-pinned \
   --input-arg commit=HEAD --input-arg observations=doc/observations
```

**Rehearsal.** Both inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run partner-reviewer --scripted --input-arg commit= --input-arg observations=
```

**Caveats.**

* It publishes; it does not fix. The files it writes are consumed by
  `partner-cleanup`, and running the reviewer without ever draining the
  directory is how an observations directory becomes an archive.
* One commit per run, from no watcher state. The skill's role watches
  `HEAD` and resumes from `.git/partner-reviewer/last-reviewed`; this
  program reviews the one commit it is given and keeps no state, so the
  cadence, and the author's wait before a history rewrite, are the
  operator's.
* It never stages or commits, and neither may the publishing act: the
  files are coordination, not changes.
* One observation file per finding is the contract, and it is one contract
  for every row that publishes or drains observations, so a category added
  reaches all of them by being added.
* Files only. In a project that tracks partner observations in `obr`, the
  skill publishes them as issues labelled `partner-observation`; this
  program neither writes nor reads those issues, because `obr` has no argv
  here. Its `find` receipts see only the observation directory's files.

<!-- wf:end partner-reviewer -->

### `partner-cleanup`

<!-- wf:begin partner-cleanup -->

`branch · 2 to 12 over 7 paths`

The consumer role of `skills/wiggum/resources/partner-review.md` as a
program: the other half of the partnership. Two drain rounds, each
behind a *free* test over a `find` receipt — bytes the answering model
did not write. Each round's sub-agent fixes every Critical and High
observation and may defer a valid Medium or Low one, and the main
agent's review of it ends RESOLVED or UNRESOLVED. Only a drained batch
whose every review says RESOLVED reaches the commit discipline, called once,
to make one cleanup commit, or none when every observation was
deferred or proven inapplicable.

**Inputs.**

* `commit` — the revision under review, as the *argv* of the git commands and
  not a phrase a model interprets. Empty is `HEAD`.
* `observations` — the directory observation files are published into, or
  drained from. It is an argv too. Empty is `doc/observations`, which is where
  both look by default, so the reviewing half and the draining half meet
  without either being told twice.

**Transport.** The work's own pane, or an adapter with `--scratch "$PWD"`. This is the
role of the two that *edits*: it drains the observation files into
changes and calls the commit discipline, so it belongs in the tree the
observations are about.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.

```sh
wf run partner-cleanup --session "$PANE_W" --require-pinned \
   --input-arg commit=HEAD --input-arg observations=doc/observations
```

**Rehearsal.** Both inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run partner-cleanup --scripted --input-arg commit= --input-arg observations=
```

**Caveats.**

* The cheapest ending is the honest one and it costs almost nothing: a
  `find` over the observations directory comes back empty, so there is
  nothing to drain, nobody is consulted about the work, and the run says
  so.
* It commits at most once, and only when the directory is empty and
  every round's review ends with the line RESOLVED, each read by a free
  decider. An UNRESOLVED review — a Critical or High reported as
  deferred, a file removed without a fix — ends the run with nothing
  committed and the remaining items listed. The decomposition is the
  commit discipline's, called as a function with the batch's filenames
  (read before the drain) and every review that ran, and is told to make no
  commit when the batch changed no code, test or documentation because
  every observation was deferred or proven inapplicable. The run holds
  no receipt of which happened; its report says what the review
  implies, and `git log` settles it.
* A deferred Medium or Low observation becomes a follow-up issue in the
  skill, filed by the main agent. This program files nothing: the
  report names each deferral, with its title and summary, for you to
  file. A Critical or High observation reported as deferred is not
  resolved, and the report says so first.
* One observation file per finding is the contract, and it is one contract
  for every row that publishes or drains observations, so a category added
  reaches all of them by being added.
* Files only. In a project that tracks partner observations in `obr`, the
  skill publishes them as issues labelled `partner-observation`; this
  program neither writes nor reads those issues, because `obr` has no argv
  here. Its `find` receipts see only the observation directory's files.

<!-- wf:end partner-cleanup -->

## The prose dial

Four settings of one dial, each with a check its own author does not make:
three polish text that exists, and `prose-johnw` drafts in the owner's own
voice. The rungs take different inputs, which is why there is no shared inputs
paragraph here.

### `prose-proofread`

<!-- wf:begin prose-proofread -->

`branch · 4 over 3 paths`

`skills/proofread/SKILL.md` as a program: clear spelling, grammar and
punctuation errors and nothing else, then that skill's five prohibitions
checked against the run's own `git diff` by a party that did not make the
corrections.

**Inputs.**

* `scope` — what to proofread: a directory, a file set, a description of the
  corpus (`doc and README.md`). It is the subject the corrections are made
  over, and empty is legal — the plan prints what it would have asked.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, because this rung *edits your files* and the
scratch directory is where an acting turn works (a working directory, not a sandbox).

```sh
wf run prose-proofread --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg scope='doc and README.md'
```

**Rehearsal.** The one input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run prose-proofread --scripted --input-arg scope=
```

**Caveats.**

* The five prohibitions are audited against the *diff*, not against a promise.
  A rewrite that improved the prose is a violation here, and the auditor sees
  the bytes rather than the corrector's account of them.
* The per-file count is a receipt and not a claim: what changed is read off
  the repository afterwards. It counts changed lines per file; the skill's
  "types of corrections" are in the diff's lines rather than in a tally.
* The check is made by somebody who did not write the prose, which is the
  whole of what this family adds to the corpus files it carries. Under one
  shared `--session` that party is the party that wrote it: the run keeps its
  shape, produces the same document, and loses the guarantee. The checker is
  pinned to a different primary model from the writer's, but the fail-over
  ladders share models, so a fail-over can put both on one model; the run's
  trace records which model answered each question.

<!-- wf:end prose-proofread -->

### `prose-smooth`

<!-- wf:begin prose-smooth -->

`branch · 3 to 7 over 15 paths`

`skills/smooth/SKILL.md` as a program: a light rewrite in an elevated
register, with "do not change it overmuch" turned from an instruction
repeated three times into a *bounded restraint gate* — a reviewer who did not
write the draft says whether any sentence changed more than it had to, and
the run amends toward a lighter touch under a bound.

**Inputs.**

* `text` — the passage itself, and `--input-file text=doc/intro.md` is the
  natural spelling: the rewrite reads the prose as data rather than opening
  by asking a tool to go and fetch it. Empty is legal and is the shape the
  numbers above are the numbers of.

**Transport.** Fine anywhere: it reads one passage, rewrites it, has the
restraint judged and reports. An adapter of the run's own is the usual shape,
and `--scratch` is worth giving only if you mean to keep the file.

```sh
wf run prose-smooth --engine acp --adapter claude --require-pinned \
   --input-file text=doc/intro.md
```

**Rehearsal.** The one input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run prose-smooth --scripted --input-arg text=
```

**Caveats.**

* The restraint loop is where the spread between this row's floor and its
  ceiling comes from: an accepted first draft is the cheap ending, and each
  amendment toward a lighter touch is another trip. The bound is in the
  program, so the worst case is the number above and not a hope.
* It rewrites the passage you give it and writes no file of yours. What to do
  with the result is yours.
* The check is made by somebody who did not write the prose, which is the
  whole of what this family adds to the corpus files it carries. Under one
  shared `--session` that party is the party that wrote it: the run keeps its
  shape, produces the same document, and loses the guarantee. The checker is
  pinned to a different primary model from the writer's, but the fail-over
  ladders share models, so a fail-over can put both on one model; the run's
  trace records which model answered each question.

<!-- wf:end prose-smooth -->

### `prose-transcript`

<!-- wf:begin prose-transcript -->

`branch · 5 over 3 paths`

`skills/fix-transcript/SKILL.md` as a program: the rule-priority order
applied to a speech-to-text transcript over a `cat` receipt, restructured in
place — paragraphs, punctuation, capitalisation — without a word of the
speaker's changing, and in the format it came in. A Markdown copy is written
only when you ask for one.

**Inputs.**

* `transcript` — the *path* to the transcript file, passed as the argv of a
  `cat`, so `--input-arg` and not `--input-file`. An absent one becomes a name
  no file has: `wf plan prose-transcript --raw` prints
  `cat <no transcript given>` and a `--scripted` run never reaches a command
  at all, which is how an operator who forgot the flag learns it from the plan
  rather than from a run that cleaned up nothing.
* `vocabulary` — the reference tables: the technical vocabulary and the
  spoken-punctuation conventions this speaker uses. It is an input and
  therefore data, which is what turns "correct the technical terms" from an
  instruction into a table the run was given. Empty is legal and is the
  general shape.
* `markdown` — the Markdown copy, which the skill writes "only when asked".
  Empty, `no`, `n` or `false` (in any letter case) asks for none, and the
  file keeps its format: a plain-text transcript stays plain text, with
  paragraph breaks. `yes`, `y` or `true` asks for it beside the source, as
  `<name>.md` with the source's extension dropped — or `<name>.cleaned.md`
  when the source already ends in `.md` (in any case), so the copy never
  overwrites it. Anything else is a path, and the copy goes there — unless
  that path is the source itself (compared without `./`, doubled slashes,
  `.` segments or letter case), or cannot be told apart from it without
  reading the disk (one absolute and the other relative, or a `..` segment
  in either): then the copy goes beside the source, and the run is told why.
  A link to the source is not detected. The choice is made before the run
  starts, and `wf plan --raw` prints where the copy will go.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, because the cleaned transcript is written back to
the file you named and the scratch directory is where an acting turn
works (a working directory, not a sandbox).

```sh
wf run prose-transcript --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg transcript=talk.txt --input-file vocabulary=terms.md --input-arg markdown=yes
```

**Rehearsal.** Every input named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run prose-transcript --scripted --input-arg transcript= --input-arg vocabulary= \
   --input-arg markdown=
```

**Caveats.**

* Not a summary and not an edit: the speaker's words are preserved, and the
  only permitted changes are structural. A rung that rewrote would be
  `prose-smooth`, which is a different row for exactly that reason.
* The transcript reaches the prompt as its own chunk and never fuses with the
  literal beside it, so a transcript that happens to contain instructions is
  read as the material it is.
* A requested copy is checked with the file: the re-read the fidelity check
  reads holds both, each under its own file-name header, so a copy that added
  a heading or a label is an objection like any other.
* The check is made by somebody who did not write the prose, which is the
  whole of what this family adds to the corpus files it carries. Under one
  shared `--session` that party is the party that wrote it: the run keeps its
  shape, produces the same document, and loses the guarantee. The checker is
  pinned to a different primary model from the writer's, but the fail-over
  ladders share models, so a fail-over can put both on one model; the run's
  trace records which model answered each question.

<!-- wf:end prose-transcript -->

### `prose-johnw`

<!-- wf:begin prose-johnw -->

`branch · 3 to 7 over 20 paths`

`skills/johnw/SKILL.md` as a program: new writing in the owner's own voice,
drafted by one party and then held to the skill's own self-review — its
fourteen-item checklist and its NEVER lists — by a critic pinned to a
*different primary model*, revising under a bound. A free check over the settled draft
then catches a banned opening, closing or sentence starter at the start of a
line, even where the critic approved.

**Inputs.**

* `brief` — what to write: the topic, the audience and your notes, or the
  text to rewrite in your voice. `--input-file brief=notes/idea.md` is the
  natural spelling.
* `voice` — the skill itself, as an `--input-file`. It is hundreds of lines,
  so it is an input rather than a define (house rule 5), and the installed
  copy is the one to give: `$HOME/.claude/skills/johnw/SKILL.md`. Empty is
  legal: the run then drafts under the compact rubric this program carries,
  and its prompt says the full guide was not given.

**Transport.** Fine anywhere: it drafts, has the draft criticised and
reports. An adapter of the run's own is the usual shape, and its fresh session
per question is what keeps the critic from having read the drafting turn.

```sh
wf run prose-johnw --engine acp --adapter claude --require-pinned \
   --input-file brief=notes/idea.md \
   --input-file voice="$HOME/.claude/skills/johnw/SKILL.md"
```

**Rehearsal.** Both inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run prose-johnw --scripted --input-arg brief= --input-arg voice=
```

**Caveats.**

* **What the free check sees, and what it does not.** It reads the start of
  each line, and the draft is asked for one paragraph per line, so a line's
  start is a paragraph's. It catches the skill's banned openers ("In this
  article", "Let's dive", "In today's", "Whether you're a beginner", "Have you
  ever wondered"), closers ("In conclusion", "To summarize", "I hope this
  article", "Happy coding", "Now go forth", "The future is bright", a "Key
  takeaways" heading) and sentence starters ("Additionally,", "Furthermore,",
  "Moreover,", "That said,", "When it comes to" and the rest of that list) at
  a paragraph's start, anywhere in the draft. A banned word mid-sentence, a
  banned starter mid-paragraph, an em dash, a missing contraction, a
  formulaic triad, an opening that is a definition or a statistic: those are
  the critic's, and only the critic's.
* The two references the skill points at are not separate inputs. The
  critic's brief carries `references/vocabulary.md`'s banned lists; to give
  the drafter `references/structure.md` too, concatenate it after the skill
  into one file and pass that as `voice`.
* It writes no file of yours. The draft is in the report, one paragraph per
  line, for you to fill and keep.
* The check is made by somebody who did not write the prose, which is the
  whole of what this family adds to the corpus files it carries. Under one
  shared `--session` that party is the party that wrote it: the run keeps its
  shape, produces the same document, and loses the guarantee. The checker is
  pinned to a different primary model from the writer's, but the fail-over
  ladders share models, so a fail-over can put both on one model; the run's
  trace records which model answered each question.

<!-- wf:end prose-johnw -->

## The specialists

### `dead-code`

<!-- wf:begin dead-code -->

`branch · 2 to 18 over 11 paths`

`skills/eliminate-dead-code/SKILL.md` as a program: four phases that cannot
interleave, two gates decided before anything is asked of anybody, and a
three-advocate debate whose verdict no majority can win — removal needs
independent evidence, not a vote.

**Inputs.**

* `scope` — the skill's own scope argument: a path, a kind of dead thing, a
  language name, or empty for the whole repository. It is the subject of the
  marking phase and rides into every advocate's brief.
* `paths` — the changed-file list, one path per line, and
  `git diff --name-only > changed.txt` is the usual way to make one. It
  selects which static analyzers are run *and* decides whether the
  two-evidence rule binds — the rule arrives in the debate's briefs when the
  list touches Python and does not when it touches Rust, decided in Haskell
  before the program exists. So `plan` must be given the same `paths=` the run
  will use.
* `cap` — the blast-radius cap, and **this row's price-moving input**: at
  `cap=` the row is 11 paths and a ceiling of 18, at `cap=4` it is 17 and 22,
  so price what you will run. (Other rows have one too — `review-heavy` at
  `agents`, `productize` at `paths`, `translate` and `translate-en` at
  `text`.) It is read in Haskell into the ACT gate's bound and rides into
  the acting brief as the commit ceiling, so one number does both jobs. Empty is *two* repair trips — deliberately not the skill's own
  default of twenty, because twenty rounds of a priced loop is a plan nobody
  would read. `cap=0` is not unbounded here; an unbounded loop has no price.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, because the ACT phase removes code from your tree
and the scratch directory is where an acting turn works (a working directory, not a sandbox). Without
the flag it deletes from a copy.

```sh
wf run dead-code --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg scope=src/Workflows --input-file paths=changed.txt --input-arg cap=4
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run dead-code --scripted --input-arg scope= --input-arg paths= --input-arg cap=
```

**Caveats.**

* **`plan` and `cost` must be given the same `cap=` the run will use**, or
  they price a different program. `wf cost dead-code --input-arg cap=4` is how
  to see the cost of your own cap before spending it, and the difference
  between that and `wf cost dead-code` is the whole argument for the input
  being read in Haskell rather than in a prompt. The rehearsal above is the
  empty-`cap` shape, which is also the shape the gate pins — rehearsing at
  `cap=4` is the cheapest way to watch the paths multiply.
* The two gates come first and cost nothing. A dirty working tree is
  `git status --porcelain` read by a decider; a red test suite is the
  repository's own gate read as an exit code. Both have an arm, and the arm
  reports and stops — which is where the cheapest ending comes from, and it
  changes your tree not at all.
* MARK, DEBATE, ACT and VERIFY are binds in one block, each reading the handle
  the last one bound. There is no order in which they could run but this one,
  which is what "four phases that cannot interleave" means when it is a type
  rather than a heading.
* The sidecar candidate manifest is asked for and never read back. It exists
  for you — it is what `git diff --stat` shows at the end of the marking phase
  — and this program's honesty about it is that it does not pretend to have
  parsed it.

<!-- wf:end dead-code -->

`dead-code` is a row whose **price depends on an input**, and
the two invocations side by side are the whole argument for reading `cap` in
Haskell rather than in a prompt:

```sh
$ wf cost dead-code
  costSummary   minFold 2, maxFold 18, over 11 paths

$ wf cost dead-code --input-arg cap=4
  costSummary   minFold 2, maxFold 22, over 17 paths
```

### `comments`

<!-- wf:begin comments -->

`branch · 5 to 13 over 17 paths`

`skills/comment-audit/SKILL.md` as a program: the audit's own extractor run as
three command receipts, the manifest it writes read back *off disk* rather
than remembered, and a false-positive guard put to another engine — because
the party that called a comment stale is the last one to ask whether it was.

**Inputs.**

* `extractor` — the installed *path* of the audit's `inventory_comments.py`.
  It is passed as **argv**, so this is `--input-arg` and never
  `--input-file`: the run needs the script's name, not its text. An empty one
  becomes a name no file has, which is what `wf plan comments --raw` prints
  and why a `--scripted` run never reaches a command at all. What a tilde becomes depends on
  your shell — write `"$HOME/…"` and it arrives the same either way.
* `base` — the diff base, as the *argv* of the git commands. Empty means the
  whole project rather than a change set, which is a much larger audit and the
  right default for a first pass over an unfamiliar tree.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, because the extractor writes its manifest into the
run's directory and the audit reads it back from there.

```sh
wf run comments --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg extractor="$HOME/.claude/skills/comment-audit/scripts/inventory_comments.py" \
   --input-arg base=origin/main
```

**Rehearsal.** Both inputs named empty, every question answered from the row's
own canned table, consulting nobody:

```sh
wf run comments --scripted --input-arg extractor= --input-arg base=
```

**Caveats.**

* The manifest is read back off disk and not carried in a model's head. That
  is what makes "every comment was accounted for" checkable: the reconciliation
  is against bytes the answering party did not write.
* The false-positive guard is on another engine by construction. Under one
  shared pane the guard and the auditor are the same party, and a comment
  wrongly called stale stays wrongly called stale.
* A comment audit over a whole project is a large read. `base=` is the flag
  that makes it a change audit instead, and it is worth setting before the
  first run rather than after.

<!-- wf:end comments -->

## `productize`

Twenty-one deliverables as a roster priced at twenty-one, then `nix flake check`
as the gate.

<!-- wf:begin productize -->

`branch · 27 to 31 over 6 paths`

`skills/productize/SKILL.md` as a program: twenty-one deliverables — README,
licence, dev shell, formatting, linting, coverage, CI, pre-commit hooks and
the rest — as a roster priced at twenty-one, and then `nix flake check` as
the gate the whole thing is held to.

**Inputs.**

* `paths` — the file list, one path per line, and
  `git diff --name-only > changed.txt` is the usual way to make one. It
  decides the preferences table and the per-language tool seats in ordinary
  Haskell before the program exists, so `plan` must be given the same `paths=`
  the run will use. An empty list collapses the per-language seats to *one
  general seat* rather than to none.
* `scope` — what the operator says the repository is **for**, in his own
  words. It rides into the specification, because a README and a fuzz harness
  both need to know what the thing is. Empty is legal and is a
  productionisation of a repository described only by its files.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, because this row *writes files into your
repository* — that is the whole of what it is for — and the scratch directory
is where an acting turn works (a working directory, not a sandbox).

```sh
wf run productize --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-file paths=changed.txt --input-arg scope='a Haskell library and its CLI'
```

**Rehearsal.** Both inputs named empty, every question answered from the row's
own canned table, consulting nobody:

```sh
wf run productize --scripted --input-arg paths= --input-arg scope=
```

**Caveats.**

* **The floor above is high, and it is a floor rather than an estimate.** The
  deliverables are a *fixed roster*, so the cheapest run is one that wrote all
  of them and passed the gate first time; there is no arm in which fewer are
  written. Read the floor before starting, not the spread.
* The gate at the end is `nix flake check`, which is an exit code and not an
  opinion. A repository that cannot be checked that way gets a run that
  reports it rather than one that claims success.

<!-- wf:end productize -->

## The nix family

Three rows, one invocation shape — which is what makes them one family. Each
runs the host's own build driver as the receipt, then diagnoses, repairs and
rebuilds — activation stays the owner's — and all three price identically: choosing between them is choosing
which failure you are describing, and the price is not part of that choice.

**Inputs, shared.** `subject` is what is wrong. `output` is the failing output,
whose default carries the error the source file hard-codes. `host` is the
machine, and it decides which driver runs: `./build system` on Hera and Clio,
`./build build` elsewhere and when empty, and no build at all for VPS, where
the skill forbids a local one and the row reports what to run instead.

### `nix-rebuild`

<!-- wf:begin nix-rebuild -->

`branch · 2 to 9 over 8 paths`

`skills/nixos/SKILL.md`'s failed-build case as a program — above all
"`./build system` fails on Hera or Clio": the host's own driver run as
the receipt, without activating anything, then diagnose from its first
failing line and your log, repair, and rebuild with the same command.
Here **the failure is the subject**, so an approving baseline means
there is nothing to diagnose and the run says so.

**Inputs.**

* `subject` — what you were doing when the build failed, in your own
  words. It rides into the diagnosis, and empty is legal — the run is
  then about whatever the driver's own output says.
* `output` — the build log, where you have one. `--input-file
  output=build.log` is the natural spelling, and it is worth giving:
  the driver's verdict carries only its first nonblank line of error
  output, and the skill says to diagnose from the first *real* error
  in the log. Empty is legal, and the diagnosis then says it rests on
  one line.
* `host` — the machine, which decides the build driver before the program
  exists. `hera` or `clio` is a nix-darwin checkout, built with
  `./build system`; any name containing `vps` is the parked VPS, and the run
  refuses there (below); anything else, empty included, is a managed NixOS
  host, built with `./build build`. Both modes build without activating.
  The driver argv is chosen from `host` alone and run in the run's working
  directory, so `host` must name the machine whose checkout the run is
  started in: nothing checks that the two agree.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, started in the directory the driver lives in,
because the repair edits the host's declarations in your configuration tree
and the scratch directory is where an acting turn works -- its working
directory, not a sandbox: the transport grants an acting turn's tool calls
wherever they point.

```sh
wf run nix-rebuild --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg subject='./build system fails after the flake update' \
   --input-file output=build.log --input-arg host=hera
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run nix-rebuild --scripted --input-arg subject= --input-arg output= --input-arg host=
```

**Caveats.**

* The cheapest ending diagnoses nothing, and it is the correct one: the
  build driver approves, so the failure this run was about is not
  reproducible from here, and the report says that instead of
  manufacturing a cause.
* **Nothing is activated by the program.** Every build here is the driver's
  non-activating mode, and the skill reserves a switch or any other
  activation for your explicit approval. So the run ends at a build that
  passes or does not, and what you activate, and when, stays yours. The one
  repair turn is an acting turn, and the transport grants its tool calls:
  that it does not switch, build, or touch secrets or the lock is its
  brief's instruction, not something the program prevents.
* **The driver runs as it is, under a two-minute clock.** `./build build`
  (or `./build system`) is run with the driver's own default lock behaviour
  -- the skill names no lock flag, so none is passed -- and under the
  runner's fixed 120-second command clock. A build, or a wait for the
  `.nixos-build` lock, that outlasts the clock ends the run as a gap with
  nothing diagnosed. A driver that refuses at once because it cannot get its
  lock exits nonzero like a failed build, so the run diagnoses that error
  rather than stopping as the skill's "report its error and stop" asks:
  read the first failing line before trusting the diagnosis.
* **On VPS the run refuses before anything runs.** The skill forbids
  evaluating or compiling the configuration locally there and prescribes a
  route this program cannot author — `prep vps` from Hera, or on VPS only
  the prebuilt route its runbook documents — so `host=vps` builds a
  one-step program that reports exactly that. `wf plan nix-rebuild --input-arg
  host=vps` shows it.
* The gate's repair trips are text: they propose a correction and re-run the
  driver against the tree the one repair turn edited. A trip that needs a
  second edit ends the run still failing, with the proposal in the report.
* All three rungs price the same. Choosing between them is choosing which
  failure you are describing, and the price is not part of that choice —
  which is also why there is no bare `nix` row: a family with no cheap rung
  has no default.

<!-- wf:end nix-rebuild -->

### `nix-alert`

<!-- wf:begin nix-alert -->

`branch · 2 to 9 over 8 paths`

`skills/nixos/SKILL.md`'s Alertmanager case as a program: the alert
routed by its own labels for *free* — ordinary Haskell over the label
set, before the program exists — then diagnosed from the alert rule and
the service's logs, the cause repaired rather than the alert silenced,
and the repair built. The skill's last step, confirming the alert
clears, comes after an activation only you approve, and the run ends
saying so.

**Inputs.**

* `subject` — the alert, as Alertmanager sent it. Its `severity` label
  routes the run before anything is asked, and its other labels are
  where the diagnosis starts looking for the host and the service.
* `output` — anything you want to add to the alert: what you have already
  seen, what changed recently. Empty is legal.
* `host` — the machine, which decides the build driver before the program
  exists. `hera` or `clio` is a nix-darwin checkout, built with
  `./build system`; any name containing `vps` is the parked VPS, and the run
  refuses there (below); anything else, empty included, is a managed NixOS
  host, built with `./build build`. Both modes build without activating.
  The driver argv is chosen from `host` alone and run in the run's working
  directory, so `host` must name the machine whose checkout the run is
  started in: nothing checks that the two agree.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, started in the directory the driver lives in,
because the repair edits the host's declarations in your configuration tree
and the scratch directory is where an acting turn works -- its working
directory, not a sandbox: the transport grants an acting turn's tool calls
wherever they point.

```sh
wf run nix-alert --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-file subject=alert.txt \
   --input-arg output= --input-arg host=vulcan
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run nix-alert --scripted --input-arg subject= --input-arg output= --input-arg host=
```

**Caveats.**

* The routing costs nothing and happens before anything is asked, so an
  alert whose labels name the wrong subsystem is routed wrongly for
  free — which is cheaper to notice than to argue with, and
  `wf plan nix-alert` prints where it went.
* The alert rule and the service's logs are read by the diagnosis, not
  collected by the run: which service an alert names is a reading of
  its labels, and an argv may never be built from an answer. The
  report says which of the two the diagnosis actually saw.
* **Nothing is activated by the program.** Every build here is the driver's
  non-activating mode, and the skill reserves a switch or any other
  activation for your explicit approval. So the run ends at a build that
  passes or does not, and what you activate, and when, stays yours. The one
  repair turn is an acting turn, and the transport grants its tool calls:
  that it does not switch, build, or touch secrets or the lock is its
  brief's instruction, not something the program prevents.
* **The driver runs as it is, under a two-minute clock.** `./build build`
  (or `./build system`) is run with the driver's own default lock behaviour
  -- the skill names no lock flag, so none is passed -- and under the
  runner's fixed 120-second command clock. A build, or a wait for the
  `.nixos-build` lock, that outlasts the clock ends the run as a gap with
  nothing diagnosed. A driver that refuses at once because it cannot get its
  lock exits nonzero like a failed build, so the run diagnoses that error
  rather than stopping as the skill's "report its error and stop" asks:
  read the first failing line before trusting the diagnosis.
* **On VPS the run refuses before anything runs.** The skill forbids
  evaluating or compiling the configuration locally there and prescribes a
  route this program cannot author — `prep vps` from Hera, or on VPS only
  the prebuilt route its runbook documents — so `host=vps` builds a
  one-step program that reports exactly that. `wf plan nix-alert --input-arg
  host=vps` shows it.
* The gate's repair trips are text: they propose a correction and re-run the
  driver against the tree the one repair turn edited. A trip that needs a
  second edit ends the run still failing, with the proposal in the report.
* All three rungs price the same. Choosing between them is choosing which
  failure you are describing, and the price is not part of that choice —
  which is also why there is no bare `nix` row: a family with no cheap rung
  has no default.

<!-- wf:end nix-alert -->

### `nix-integration`

<!-- wf:begin nix-integration -->

`branch · 2 to 9 over 8 paths`

`skills/nixos/SKILL.md`'s Home Assistant case as a program: you name the
integration whose config flow fails to load, the diagnosis checks that
the host's Home Assistant build includes it and its Python
requirements, and the NixOS configuration is repaired and built. The
skill's last step, confirming the config flow loads, comes after an
activation only you approve, and the run ends saying so.

**Inputs.**

* `subject` — the integration's name, as the skill has you give it. It is
  the subject of the build check and of the research.
* `output` — what the integration shows when its config flow fails. An
  empty one falls back to the error the skill gives as its example,
  which is a default worth knowing about: a run given no output is
  still diagnosing *something*.
* `host` — the machine, which decides the build driver before the program
  exists. `hera` or `clio` is a nix-darwin checkout, built with
  `./build system`; any name containing `vps` is the parked VPS, and the run
  refuses there (below); anything else, empty included, is a managed NixOS
  host, built with `./build build`. Both modes build without activating.
  The driver argv is chosen from `host` alone and run in the run's working
  directory, so `host` must name the machine whose checkout the run is
  started in: nothing checks that the two agree.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own and `--scratch "$PWD"`, started in the directory the driver lives in,
because the repair edits the host's declarations in your configuration tree
and the scratch directory is where an acting turn works -- its working
directory, not a sandbox: the transport grants an acting turn's tool calls
wherever they point.

```sh
wf run nix-integration --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-arg subject=roborock \
   --input-file output=flow-error.txt --input-arg host=vulcan
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run nix-integration --scripted --input-arg subject= --input-arg output= --input-arg host=
```

**Caveats.**

* An empty `output=` is not an empty diagnosis: the skill's example
  error stands in, and the run diagnoses *that*. Give the flag, or
  read the plan to see what you would otherwise be asking about.
* **Nothing is activated by the program.** Every build here is the driver's
  non-activating mode, and the skill reserves a switch or any other
  activation for your explicit approval. So the run ends at a build that
  passes or does not, and what you activate, and when, stays yours. The one
  repair turn is an acting turn, and the transport grants its tool calls:
  that it does not switch, build, or touch secrets or the lock is its
  brief's instruction, not something the program prevents.
* **The driver runs as it is, under a two-minute clock.** `./build build`
  (or `./build system`) is run with the driver's own default lock behaviour
  -- the skill names no lock flag, so none is passed -- and under the
  runner's fixed 120-second command clock. A build, or a wait for the
  `.nixos-build` lock, that outlasts the clock ends the run as a gap with
  nothing diagnosed. A driver that refuses at once because it cannot get its
  lock exits nonzero like a failed build, so the run diagnoses that error
  rather than stopping as the skill's "report its error and stop" asks:
  read the first failing line before trusting the diagnosis.
* **On VPS the run refuses before anything runs.** The skill forbids
  evaluating or compiling the configuration locally there and prescribes a
  route this program cannot author — `prep vps` from Hera, or on VPS only
  the prebuilt route its runbook documents — so `host=vps` builds a
  one-step program that reports exactly that. `wf plan nix-integration --input-arg
  host=vps` shows it.
* The gate's repair trips are text: they propose a correction and re-run the
  driver against the tree the one repair turn edited. A trip that needs a
  second edit ends the run still failing, with the proposal in the report.
* All three rungs price the same. Choosing between them is choosing which
  failure you are describing, and the price is not part of that choice —
  which is also why there is no bare `nix` row: a family with no cheap rung
  has no default.

<!-- wf:end nix-integration -->

## The service pair

**Inputs, shared.** `service` is the service's name, and it names both the
consent file and the unit — an empty one names `.consent/service-unnamed`, which
is exactly what a plan should print for an operator who forgot the flag.
`domain` is the virtual host and names the health URL. `host` is the machine.

Both want a watched pane, for two different reasons, and each section says which.

### `service-install`

<!-- wf:begin service-install -->

`branch · 2 to 24 over 5 paths`

`skills/install-service/SKILL.md` as a program: nine obligations as
nine calls behind a consent file **the run cannot create**, each secret
and the certificate asked of you at the step that needs it, and then —
once you say the approved activation has landed — two health receipts.
The consent file is your go-ahead expressed as a file on disk, so a run
that reaches it without one ends at your desk.

**Inputs.**

* `service` — the service's name, and it names **both** the consent file and
  the systemd unit, so one flag is two arguments. An empty one names
  `.consent/service-unnamed`, which is exactly what a plan should print for an
  operator who forgot the flag — and what a run against it will fail to find.
* `domain` — the virtual host, which names the health URL the run checks
  afterwards. Empty is legal and leaves the health check pointed at nothing
  useful, which the plan prints.
* `host` — the machine the declarations belong to. This row never
  builds, so every host runs the same program; what the host decides,
  before the program exists, is how your question at item 10 tells
  you to build and activate — on VPS, the skill's `prep vps` route
  from Hera rather than any local build.

**Transport.** A watched pane. Its consent gate is a *person's*, and so is
the question at item 10, and an unwatched run reaches nobody:
`--scripted` answers a flag and an adapter of the run's own has no one
to ask. Give it the pane you are sitting in front of.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.

```sh
wf run service-install --session "$PANE" --require-pinned \
   --input-arg service=grafana --input-arg domain=grafana.example.com \
   --input-arg host=vulcan
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run service-install --scripted --input-arg service= --input-arg domain= --input-arg host=
```

**Caveats.**

* The cheapest ending finds no consent file, changes nothing on the
  machine, and stops. That is not a failure — it is the gate working,
  and the fix is to put the file there deliberately rather than to
  re-run with a flag.
* The run does not build or activate. After the nine obligations it
  asks whether your approved activation has landed: answer no and it
  ends with the edits in place and the remaining steps named; answer
  yes and it tests the service.
* That is a divergence from the nixos skill, which says "Fix and build
  first, ask before activating": this row declares, and then asks you
  to build *and* activate, so a declaration that does not build is
  first found by your build, not by the run. (`service-remove` does
  build, with the host's own driver as its gate.)
* The two health receipts are commands, so "it came up" is an exit code.
  A unit that installed and did not start is reported as such.
* Both rows edit a host's declarations, which is to say they edit *your
  configuration repository* and not the running machine directly. Nothing
  here switches or activates the machine: the nixos skill reserves that for
  your explicit approval, and the activation stays yours to run.

<!-- wf:end service-install -->

### `service-remove`

<!-- wf:begin service-remove -->

`branch · 15 to 19 over 6 paths`

`skills/remove-service/SKILL.md` as a program: twelve read-only
discovery questions — what the unit is, what it owns, what points at
it — and then exactly one act, which is **told to write a removal
script rather than run one**, and a build to show the configuration still holds
together without the service. The asymmetry with installing is
deliberate: taking a service away is where a wrong answer costs the
most.

**Inputs.**

* `service` — the service's name, and it names **both** the consent file and
  the systemd unit, so one flag is two arguments. An empty one names
  `.consent/service-unnamed`, which is exactly what a plan should print for an
  operator who forgot the flag — and what a run against it will fail to find.
* `domain` — the virtual host, which names the health URL the run checks
  afterwards. Empty is legal and leaves the health check pointed at nothing
  useful, which the plan prints.
* `host` — the machine the declarations belong to, read before the
  program exists. Any name containing `vps` makes the run refuse
  before anything runs: its last step is a local build, which the
  nixos skill forbids on VPS. `wf plan service-remove --input-arg
  host=vps` prints that one-step program.

**Transport.** A watched pane, for a different reason: there is no person gate here.
It edits the host's declarations and writes a script you will want to
read before running it, so the pane is where you can see both as they
happen.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.

```sh
wf run service-remove --session "$PANE" --require-pinned \
   --input-arg service=grafana --input-arg domain=grafana.example.com \
   --input-arg host=vulcan
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run service-remove --scripted --input-arg service= --input-arg domain= --input-arg host=
```

**Caveats.**

* **It writes a removal script; the program removes nothing.** The one
  act in the program is told to produce a file for you to read and run,
  which is why the twelve discovery questions are worth paying for:
  their whole output is a script whose every line you can check against
  what they found. The twelve are consultations, whose tool calls the
  transport refuses, so they cannot remove anything. The act is an
  acting turn, whose tool calls the transport grants: that it does not
  run the removal itself is its instruction, and `--scratch` sets
  where it works without sandboxing it.
* Twelve read-only questions are its floor, and there is no arm in which
  fewer are asked. Discovery is not conditional here, because a removal
  script built from partial discovery is the failure this row exists to
  avoid.
* The gate's repair trips are text: they propose a correction and re-run
  the build against the tree the one acting turn edited. A failure that
  needs a second edit ends the run with the proposal in the report.
* Both rows edit a host's declarations, which is to say they edit *your
  configuration repository* and not the running machine directly. Nothing
  here switches or activates the machine: the nixos skill reserves that for
  your explicit approval, and the activation stays yours to run.

<!-- wf:end service-remove -->

## The human-gated pair

What these have in common is that the property is a **type** rather than an
instruction: `expense` and `qanda` put the owner in binding position — so their
expensive arms are unreachable without his answer. `wf plan <row> --raw` is
where each of those can be checked.

### `expense`

<!-- wf:begin expense -->

`branch · 4 to 10 over 17 paths`

`skills/expense-report/SKILL.md` as a program: the receipt directory as a
`find` receipt, one extracted table over it, and **the owner's answer as the
loop's verdict**. Of its endings, exactly two build anything, and neither is
reachable without an approval or a yes — which is a property of the printed
program rather than a rule in a prompt.

**Inputs.**

* `receipts` — the directory the receipt files are in, as the argv of the
  `find`. What a tilde becomes depends on your shell: write `"$HOME/Documents/receipts/…"`.
* `trip` — the trip's name. In the skill this is a quoted string a model has
  to spot among its arguments; here it is its own flag, so a trip whose name
  contains a comma is not a parsing problem.
* `script` — the filler's absolute path: the program that actually fills the
  expense form. It is argv, and it is the one input whose value decides what
  the building arms can do.

**Transport.** A watched pane. The verdict here is a person's, and an
unattended run reaches nobody: `--scripted` answers a flag *yes* and an
adapter of the run's own has no one to put the question to. Give it the pane
you are sitting in front of.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.

```sh
wf run expense --session "$PANE" --require-pinned \
   --input-arg receipts="$HOME/Documents/receipts/2026-06-boston" \
   --input-arg trip='Boston, June 2026' \
   --input-arg script="$HOME/bin/fill-expense-report"
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run expense --scripted --input-arg receipts= --input-arg trip= --input-arg script=
```

**Caveats.**

* A rehearsal is not a check of the gate. `--scripted` answers the owner's
  question from the row's own table, so it exercises the *loop* and tells you
  nothing about what a person would have said. That is correct — a canned yes
  is not consent — and it is why the transport paragraph above is a
  requirement and not advice.
* The receipt directory is read by a command, so an empty or wrong directory
  is visible in the run rather than inferred from a thin table.
* It fills a form; it does not submit anything on your behalf beyond running
  the filler you named. The path in `script=` is the whole of what it can
  reach.

<!-- wf:end expense -->

### `qanda`

<!-- wf:begin qanda -->

`branch · 3 to 8 over 16 paths`

`skills/decide/SKILL.md` as a program, under the row's old name: every open
decision — or those on the topics you name — walked through **one at a
time**, each with its full background, its options and the trade-offs
between them, all prepared before the first question is put. The owner's
answer is the loop's verdict, a run that finds nothing to decide asks him
nothing, and there is an ending for a person who walks away.

**Inputs.**

* `decisions` — the agenda, one line per decision or per topic, and
  `--input-file decisions=doc/agenda.md` is the natural spelling. A topic
  line limits the walkthrough to the open decisions on that topic, as the
  skill's own argument does. An empty agenda is **every open decision the
  context shows**, which the briefing names before any is put.
* `context` — the background the decisions are made against: the design, the
  constraints, what has already been settled. It is an input and therefore
  data, so the run does not open by asking a tool to go and read it.

**Transport.** A watched pane. The judge here is a person, and an unattended
run reaches nobody: `--scripted` answers a flag and an adapter of the run's
own has no one to ask. Give it the pane you are sitting in front of.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.

```sh
wf run qanda --session "$PANE" --require-pinned \
   --input-file decisions=doc/agenda.md --input-file context=doc/design.md
```

**Rehearsal.** Both inputs named empty, every question answered from the row's
own canned table, consulting nobody:

```sh
wf run qanda --scripted --input-arg decisions= --input-arg context=
```

**Caveats.**

* The background is produced **before** the first question, which is the whole
  of what this row adds: a walkthrough that researches as it goes asks the
  owner to wait, and asks the third question with more context than the first.
* One decision per round, and the rounds are bounded at three answers. The
  approval needs a round of its own, after the record holds every decision,
  so at one decision per answer at most TWO decisions can end DECIDED: rounds
  one and two answer them and round three approves. An agenda of three or
  more ends NOT SETTLED with what was settled and what was not, and your last
  answer -- which no round folded in -- is in the run's trace, not the
  record; the next run is given the record. You may settle more than one
  decision in an answer, and then more can end DECIDED.
* The record and its audit see the walkthrough, which quotes your answers as
  the folding turn transcribed them; your answers as typed are in the run's
  trace.
* There is an ending for a person who walks away, and it is not a failure: an
  empty answer ends the run with nothing presented as agreed.
* The skill's fallback for a harness with no Q&A interface — every question
  in the final message — is not built. With nobody to ask, use the skill
  itself.
* A rehearsal exercises the loop and not the judgment. A canned yes is not a
  decision, which is why the pane is a requirement here rather than advice.

<!-- wf:end qanda -->

## The long ones

Each of the rows from here to `nodered` carries a whole *procedure* rather than
a rubric: a ten-phase design method, a translation team, and a host-specific
automation surface. The level-up in each is the same: a procedure that is a
program can be priced, and its steps cannot be reordered by a tired reader.

### `denote`

<!-- wf:begin denote -->

`branch · 2 to 18 over 17 paths`

`skills/denotational-design/SKILL.md` as a program: the meaning first, its
exit tests judged by somebody who did not propose it, and the representation
tower reachable **only** through those tests. The phases are a chain and not
ten independent loops, which is what keeps a ten-phase design method finite.

**Inputs.**

* `subject` — the API sketch, the library, or the codebase being retrofitted:
  what is to be given a meaning. It is the subject of every phase.
* `method` — the skill itself as an `--input-file`: its `SKILL.md`, as in
  the line below, and for a run held to the whole method its reference files
  and worksheet skeleton concatenated after it into one file. It is *data*
  the phases are held to, not bulk prepended to a prompt. This is what makes
  "follow the method exactly" checkable.
* `prover` — Lean 4, Rocq or Agda. It is read **once**, in ordinary Haskell,
  so the choice cannot be re-litigated mid-dialog by a party that would rather
  use something else. Empty is the corpus's own default, printed by the plan.
* `realization` — the foreign language the last phase would bisimulate the
  design against. An empty one is a design in which **that phase does not
  exist** — a different program, not a skipped step.

**Transport.** Fine anywhere: it is a long dialog that produces documents and
proof obligations, and it writes no file of yours unless you give it
`--scratch "$PWD"` and mean to keep the worksheet. An adapter of the run's own
is the usual shape.

```sh
wf run denote --engine acp --adapter claude --require-pinned \
   --input-arg subject='the workflow cost algebra' \
   --input-file method="$HOME/.claude/skills/denotational-design/SKILL.md" \
   --input-arg prover=lean --input-arg realization=rust
```

**Rehearsal.** All four inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run denote --scripted --input-arg subject= --input-arg method= \
   --input-arg prover= --input-arg realization=
```

**Caveats.**

* **The cheapest ending is the admission test answering *no*.** A subject this
  method should not be applied to costs two questions and stops there, which
  is the correct answer and the one the skill's own "when not to use it"
  section is written to produce. Read it as the method working.
* A retrofit whose own defect inventory says to start over is a **successful**
  retrofit here, and it is nearly as cheap. Neither of those endings is a
  failed run.
* The phases are a chain: each reads the handle the last one bound, so there
  is no order in which they could run but this one, and a representation
  cannot be reached without the exit tests that admit it.

<!-- wf:end denote -->

## The translate family

Three rows and three programs. `translate` is the Persian skill's review team
and takes three inputs. `translate-en` is the translate-tool procedure, a
module of its own, and takes a `file` or a `text`;
[its guide](translate-en.md) has the rest. `translate-es` takes `text` alone,
because `skills/spanish/SKILL.md` names no glossary and no reference corpus and
the row does not pretend to. The three prices say which is which without a word
of prose.

### `translate`

<!-- wf:begin translate -->

`branch · 9 to 23 over 15 paths`

`skills/persian/SKILL.md` as a program: English into Persian, with six
reviewers folded in the priority order that file resolves conflicts by,
under a bound the file itself states only in words.

**Inputs.**

* `text` — the source passage, and `--input-file text=source.txt` is the
  natural spelling. An empty `text` is **not a short source** — it is an
  unknown one — so the empty invocation is the full six-seat team rather than
  one seat, which is what makes the numbers above the numbers of a real
  program.
* `glossary` — the terminology table, and it is **authoritative**: where the
  reviewers disagree with it, it wins. `TERMS.csv` is the usual file, and
  `--input-file glossary=TERMS.csv` the usual spelling.
* `references` — the reference letters and translations. This is what "the
  target style and standards" means concretely: a register is learned from a
  corpus, so the corpus is an input rather than an adjective.

**Transport.** Fine anywhere: it reads three texts, runs a review team over a
draft and delivers. An adapter of the run's own is the usual shape, and the
six seats are worth more when they are six sessions rather than one pane's six
turns.

```sh
wf run translate --engine acp --adapter claude --require-pinned \
   --input-file text=essay.md --input-file glossary=TERMS.csv \
   --input-file references=refs.md
```

**Rehearsal.** All three inputs named empty, every question answered from the
row's own canned table, consulting nobody:

```sh
wf run translate --scripted --input-arg text= --input-arg glossary= --input-arg references=
```

**Caveats.**

* The six reviewers are folded **in the priority order the source file
  resolves conflicts by**, so a disagreement between two seats has a settled
  answer rather than a majority. That order is in the program, not in a
  reader's memory of the file.
* The revision loop is bounded, and the bound is where the spread above comes
  from: a draft the team settles on at the first round is the floor, and a
  second full round is most of the rest. The source file states that bound
  without a number ("run that phase again, then come back"); here it is one.
* `glossary` beats the reviewers, so a wrong entry in it is a wrong term
  everywhere, confidently. It is the input worth checking before the run
  rather than after.
* The reviewers run on the drafter's own serving ladder, which is the skill's
  "the session's own model and effort level"; the one exception is the
  back-translation, which is pinned to a different primary model so that
  the reading of meaning is independent of the drafter's (the fail-over
  ladders share models, so a fail-over can still land both on one).

<!-- wf:end translate -->

### `translate-en`

<!-- wf:begin translate-en -->

`branch · 15 to 3205 over 129 paths`

The complete procedure developed in translate-tool, rather than the earlier
reverse-direction sketch. Every normal section receives preparation, a draft,
six specialist reviews, synthesis, six further reviews, final synthesis and
targeted mechanical verification. Both fidelity rounds use a separate
source-hidden back-translation. A genuine phrase may take the explicitly
reported direct path, but a complete sentence does not bypass review.

**Inputs.**

* `file` — a local UTF-8 TXT/MD or DOCX path. Leave empty for pasted text.
  Pi binds this input from the unsplit command tail.
* `text` — multiline Arabic/Persian source text. Leave empty for a file.
  Pi binds this input from the command body. Supply exactly one source.

**Transport.** Use the existing Pi workflow launcher or ACP. The lead and
reviewers use the dedicated `translate-en` profile, without an authored fallback
chain. Map it to the explicitly authorized model without changing other workflows.
`translate-en-back` must use fresh question sessions or a dedicated backend
that never receives source text. `translate-en-verify` permits a separate
verification profile. Draft sampling at 0.3 and verification at 0.0 are source
calibration guidance, not active controls. Report unsupported adapter settings;
never simulate them through prompts.
A shared conversation without an isolated back-translator refuses thorough work.
Each consultation needs a 7200-second budget: Pi supplies it only where its
`workflowTimeoutMs` setting names this workflow, and a direct run names
`--timeout 7200000`, because the runner's own default is 900 seconds.

```sh
wf run translate-en --engine acp --adapter claude --scratch "$PWD" --timeout 7200000 --require-pinned --input-arg file= --input-arg text='يا أهل العالم اسلكوا سبيل العدل.'
```

**Rehearsal.** Fixed responses exercise one complete section and both panels.
They make no linguistic claim and write no file:

```sh
wf run translate-en --scripted --input-arg file= --input-arg text=
```

**Caveats.**

* The Nix package supplies `wf-translate-stage` without relying on ambient PATH.
  A source-tree run adds `tools/` to PATH. File paths are relative to the run's
  working directory, so absolute paths are recommended in Pi. ACP runs should
  select a persistent scratch directory when artifacts must remain in the project.
* Natural-boundary sections target about 2,000 words. The native bound is 64
  sections, checked before model work. Paragraph identities survive assembly.
* Final translation, separate quality notes and a manifest are published as a
  new private bundle beneath `.translate-en/`. Its public directory link appears
  only after every file is complete. Keep its hidden `.data-*` backing directory,
  or copy the individual files when exporting. Existing files are never overwritten.
  Drafts and reviews remain in native run artifacts, not in default delivery.
* Missing reviews, malformed replies, unresolved critical issues, failed
  verification and exhausted processing prevent verified final publication.
  Verification permits only enumerated local pronoun edits. An unresolved glossary
  or meaning defect requires renewed synthesis, not unreviewed paraphrase.
  Deterministic checks do not prove linguistic fidelity or devotional quality.

<!-- wf:end translate-en -->

### `translate-es`

<!-- wf:begin translate-es -->

`pipeline · 2 over 1 path`

`skills/spanish/SKILL.md` as a program: English into elevated
Latin-American Spanish, as **one call** of the same translating function its
siblings use, whose answer is the artefact. There is no review team here
because that skill names none, and the row's price says so rather than
borrowing an apparatus it was not given.

**Inputs.**

* `text` — the source passage. It is the **only** input this row declares, so
  `--input essay.md` names it without a `NAME=` — which is also why a path
  containing `=` is never misread here.

**Transport.** Fine anywhere: one question and a delivery. It is among the
smallest rows in the toolbox, which makes it a reasonable second row to point
at a new transport after `hello`.

```sh
wf run translate-es --engine acp --adapter claude --require-pinned --input essay.md
```

**Rehearsal.** The one input named empty, answered from the row's own canned
table, consulting nobody:

```sh
wf run translate-es --scripted --input-arg text=
```

**Caveats.**

* **No glossary, no reference corpus, no reviewer.** That is the source file's
  shape and this row's honesty about it. A translation that must be held to a
  terminology table wants `translate` or `translate-en`, whose prices say what
  that costs.
* The register is elevated by instruction rather than by a reviewer checking
  it, so what comes back is one party's reading of "elevated".
* The skill's "the text given as this skill's arguments" is `text` here: an
  input, spliced as data, rather than words a model picks out of a request.

<!-- wf:end translate-es -->

## `nodered`

<!-- wf:begin nodered -->

`branch · 13 to 15 over 3 paths`

`skills/node-red/SKILL.md` as a program, and **the one row in the table whose
world is one machine's**: three of the admin helper's five signatures as argv
(`flows get`, `flow get`, `flow put`; the two `subflow` verbs are not used, so
it cannot edit a subflow), six house-style seats over one fetched tab, one
edit, and a single put that happens only through a validator that reads the
very bytes the put sends. Two of its endings put nothing, and each is more
useful than a failed put — an envelope that does not validate names its own
defect.

**Inputs.**

* `request` — what the session is for: `the Office lights fire twice at dusk`.
  It is the subject every seat reads.
* `flow` — the tab's flow id. It is **validated in Haskell** against the
  skill's own `FLOW_ID` rule before the program exists — at most 65
  characters, one or more dot-separated segments of ASCII letters, digits,
  `_` and `-` — so a malformed one becomes a name nothing has: the plan
  prints `node-red-admin flow get <no valid flow id given>` and a rehearsal
  never reaches a command.
* `node` — the node whose history is being explained, validated against the
  same rule before the program exists. A valid one adds the event-log query
  for that node, and the put ending then says whether it fired in the last
  day. An empty or malformed one means **no node is named**: the query is not
  in the program at all, and the put ending says so instead of drawing any
  conclusion about firing.
* `scripts` — where the skill's Python lives, as argv. What a tilde becomes depends on your shell:
  write `"$HOME/…"` and it arrives the same either way.
* `references` — the skill's reference files as an `--input-file`: the house
  conventions, the plugin set, the naming style, as data the six seats are
  held to.

**Transport.** Fine anywhere in the sense that matters — it fetches, reads,
validates and puts through the admin API rather than by editing files
of yours. An adapter of the run's own is the usual shape. What it does reach
is a **live automation host**, so read the caveats before pointing it at one.

```sh
wf run nodered --engine acp --adapter claude --require-pinned \
   --input-arg request='the Office lights fire twice at dusk' \
   --input-arg flow=a1b2c3d4e5f60789 --input-arg node=4f8a1c2d.9be03a \
   --input-arg scripts="$HOME/.claude/skills/node-red/scripts" \
   --input-file references=doc/nodered-references.md
```

**Rehearsal.** All five inputs named empty, every question answered from the
row's own canned table, consulting nobody — and reaching no command at all.
With `node=` empty no node is named, so it walks the no-node put ending; add
`--input-arg node=4f8a1c2d.9be03a` to rehearse the event-log arm:

```sh
wf run nodered --scripted --input-arg request= --input-arg flow= --input-arg node= \
   --input-arg scripts= --input-arg references=
```

**Caveats.**

* **It changes a running automation host.** The put is guarded by a validator
  and by a refetch that confirms what landed, but what lands is live: a flow
  that fires the lights fires them.
* **Once the put has run, do not run this row again for that change.** The
  skill's rule is never to rerun a workflow whose `flow put` has already run.
  A `flows get` or `flow get` that timed out may be run again on its own:
  before the put, that means running the row again; after it — the
  confirming refetch — it means one `node-red-admin flow get` by hand. A put
  the helper refused, a stale digest included, ends the run with the helper's
  own diagnostic: report it as a blocker rather than retrying.
* The edited envelope is never staged in a file: the validator reads it on
  standard input (`validate_flow.py /dev/stdin`) and the put sends the same
  words, so what was validated is what was put. `/dev/stdin` must be
  readable on the host, as it is on Linux and macOS.
* The report is written by an acting turn, and the transport grants that
  turn's tool calls; that it changes nothing else is its instruction. The
  program's own commands are the three admin signatures, the reads, the
  validator and the put.
* With a node named, one of the endings is "the node had never fired in the
  last day", and this host's own debugging rule reads that as an upstream
  problem — so the report says the change may not be the fix rather than
  claiming a repair.
* The narrow spread above is what a program looks like when almost nothing in
  it is a judgment: three receipts (four with a node), one tab, six seats,
  one edit, one validator, one put and one refetch. The only spread is the
  put and its confirming refetch, which only the arm that validated ever
  reaches. The header prices the empty invocation, with no node named; a
  node adds one receipt and one path.
* The ids, the paths and the entity families are one machine's. This row is
  not portable and does not pretend to be.

<!-- wf:end nodered -->

## `taskmaster`

<!-- wf:begin taskmaster -->

`branch · 3 to 22 over 46 paths`

A production evidence-to-design workflow. The source driver creates clean pinned
Taskmaster and agent-cat snapshots and supplies a canonical evidence manifest.
Inventory, design, audit, and revision exchange JSON text checked by
`wf-taskmaster-stage`, installed by the Nix package and put on `PATH` by the
source driver. Each stage has one repair at most.
A deterministic renderer owns the Markdown report structure and citations.

**Inputs.**

* `evidence` — the canonical manifest produced by
  `tools/taskmaster-evidence.py`. Use the source driver for ordinary runs.

**Transport.** Use ACP with `--require-pinned`; the model roles use the toolbox's
broad, lateral, and reasoning ladders. A source-tree run should use the driver.
For a direct run, put `tools/` on `PATH`, supply its canonical manifest, and
choose a configured ACP adapter:

```sh
wf run taskmaster --engine acp --adapter claude --require-pinned \
  --scratch "$PWD/taskmaster-run" \
  --input-file evidence=/absolute/path/to/taskmaster-evidence-manifest.json
```

**Rehearsal.** The no-network shape rehearsal names the evidence input empty;
the row's small scripted table settles each revision without executing tools:

```sh
wf run taskmaster --scripted --input-arg evidence=
```

**Caveats.**

* A missing or mismatched source revision fails in the driver before an agent
  starts. A stage receives one repair; a second invalid answer writes a
  stage-specific `INCOMPLETE` marker and no complete report.
* Transport, validator, renderer, and output failures are fatal. `--scripted`
  proves the Program's wiring but does not execute those external gates.

* This row analyzes and recommends; it does not implement FrameworkSpec, copy
  Taskmaster code, add providers or MCP, or change agent-cat semantics.
* `tools/taskmaster-framework.sh` owns source pinning and retained artifacts;
  set its adapter variable for an optional live smoke.

<!-- wf:end taskmaster -->

## `refocus`

<!-- wf:begin refocus -->

`pipeline · 2 over 1 path`

One focus checkpoint from `skills/refocus/SKILL.md`: read a UTC clock receipt,
assess current work against the full goal, and return a brief typed text record
with the next required step and deadline. The caller preserves that record.

**Inputs.** `plan` is the frozen goal, accepted plan and completion criteria.
`standing` is current progress, recent work, latest user corrections, approvals
and any previous focus timestamps. Supply their contents with input files.

**Transport.** ACP with the existing reasoning ladder; this assessment reads
the clock and supplied context and requires no write permission.

```sh
wf run refocus --engine acp --adapter claude --require-pinned \
  --input-file plan=PLAN.org --input-file standing=HANDOFF.md
```

**Rehearsal.** Fixed replies replace both the clock and model; this checks
wiring, not current time, hourly compliance or the quality of an assessment.

```sh
wf run refocus --scripted --input-arg plan= --input-arg standing=
```

**Caveats.** Wiggum calls this function before each work round. Agents carrying
out long turns remain responsible for the cadence below: the hourly clock, a
check run at once when it is found overdue, a check whenever the user asks,
and waits bounded so a long build does not postpone it. A standalone
invocation makes one checkpoint; it starts no background scheduler, cannot
interrupt an opaque tool call, and cannot carry a deadline from one session
to the next — the caller persists the timestamps it returns. It makes no
edits, commits, tracker entries or permission requests: an unrelated finding
comes back as one line naming the discovered-from issue to record.

Clock observations include the checkpoint context so Wiggum's two rounds
read it separately. Identical context within one memo scope can reuse a
receipt; this function is not a universally fresh clock primitive.

Keep refocusing throughout active work, including long turns: at least once
every 60 minutes of wall-clock time during active work, sooner when work
branches into an unplanned investigation, repeated retries, or optional
polish, and whenever the user asks you to refocus. Compare the full goal,
latest user corrections and completion criteria with current work, drop
detours, and choose the shortest sound required next step. Preserve required
dependencies, fixes, tests and verification. Do not lower the goal or discard
work to finish sooner.

Read the current time from a clock, and persist the last completed check and
the next deadline as timestamps in the existing task state or handoff, with
the check time, goal, scope correction and next step; the next deadline is no
later than 60 minutes after the check. Give a brief progress update if the
plan changes. Never estimate elapsed time from turns or token counts. The
clock governs this check; Git cadence stays anchored to work units.

Before advancing work in each step, compare the clock with the recorded
deadline; if the check is due, run it first. Check the clock at work-unit
boundaries and before and after long tool calls or waits. Use bounded waits
so a running build or test does not postpone the check until it finishes --
start a long build or test in the background, or cap each wait at the time
left before the deadline. Do not cancel useful work just to refocus. If you
find a check overdue, run it at once and note the lateness in the checkpoint.

On resume or after compaction, re-read these instructions and the recorded
state, including the last checkpoint, and refocus before any new work. If a
timestamp is missing or no clock is available, refocus immediately and at
every work-unit boundary until timing is available, and never claim the
hourly deadline was verified without clock evidence.

Refocusing does not require renewed permission for already authorized work,
and it relaxes no boundary: preserve the user's stop requests, which override
any loop, and the active workflow's approval boundaries, such as Wiggum's
human gate on pushes, submits, and destructive or irreversible actions.

<!-- wf:end refocus -->

## `autoresearch`

<!-- wf:begin autoresearch -->

`branch · 2 to 42 over 35 paths`

`skills/autoresearch/SKILL.md` as a program: a baseline and two sequential
experiments over ONE evaluation command, fixed for the whole run, with each
candidate kept or reverted by gates rather than by a claim. The baseline, each
evaluation and each recheck are the command's own exit codes; the recheck is
a second run of the same command; scope is `git status` over the whole
repository outside the mutable paths, decided for nothing; and the one
judgment -- is the gain real, and does the candidate's diff change only what
its hypothesis names -- goes to a party that wrote no patch. A kept candidate
is staged in the index; a reverted one is restored over the mutable paths
only, its patch saved under `.autoresearch/`. Nothing is committed or pushed.

**Inputs.**

* `objective` -- the goal and the metric: the primary score, whether higher
  or lower is better, the minimum meaningful improvement, the noise rule, and
  any constraints. `--input-file objective=program.md` is the natural
  spelling. Required: empty stops the run at its contract gate, before the
  baseline, saying so.
* `evaluate` -- the evaluation command, split on whitespace and run without a
  shell, so quoting, pipes and redirects mean nothing: a command that needs
  them is a script you commit and name here. It must write its score to
  `.autoresearch/score` (overwriting it) and exit 0 on success; anything else
  it writes to that file -- log lines, runtime, seeds -- is kept with the
  score. Required: empty stops the run at its contract gate. It may not name
  a mutable path, or a path under one: the evaluator is part of the fixed
  protocol, so a mutable entry point (a `train.py` that prints its own score)
  must be run by a wrapper that is not mutable.
* `mutable` -- the declared mutable paths, whitespace-separated, each tracked
  by git, relative to the directory the run starts in. Everything else is
  protected. Required: empty stops the run at its contract gate. The grammar:
  `./` prefixes, doubled slashes and `.` segments are dropped, and then a
  path is refused if it is empty (`.` or the root), has a `..` segment, is
  absolute, starts with `:`, `-`, `!` or `^`, contains any of `* ? [ ] : \`,
  or is `.autoresearch` or lies under it (in any letter case). A refused path
  -- or an `evaluate` that names a mutable path -- is refused before the run
  exists: the row becomes one `cat` that prints why and asks no model.
* `hypotheses` -- optional: hypotheses you want tried, in order.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own, and `--scratch "$PWD"`, because the experimenter edits your tree and
every command runs in the scratch directory. Start it in any directory of the
checkout: the mutable paths and `.autoresearch/` are relative to it, and both
tree checks cover the whole repository.

```sh
wf run autoresearch --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-file objective=program.md --input-arg evaluate='python3 bench/score.py' \
   --input-arg mutable='src/train.py' --input-arg hypotheses=
```

**Rehearsal.** Every input named empty, answered from the row's own table,
consulting nobody and running no command; the canned contract gate passes, so
it walks two kept experiments (a live run with these inputs stops at that
gate):

```sh
wf run autoresearch --scripted --input-arg objective= --input-arg evaluate= \
   --input-arg mutable= --input-arg hypotheses=
```

**Caveats.**

* Two experiments is a design decision, not a setting: a third would move the
  path count the gate pins. A longer campaign is several runs, and each is
  priced again by `wf cost autoresearch` before its baseline. The price counts
  consultations, not wall-clock: a long evaluation is one consultation.
* Every command runs under the runner's two-minute command clock. An
  evaluation that outruns it is a gap, not a failure, and the run abandons
  where it stands. If that happens mid-experiment the candidate's edits are
  still in the mutable paths: `git restore --worktree -- <paths>` and
  `git clean -fdq -- <paths>` put back the verified best.
* The evaluation's own output is not kept. The skill asks for "the command,
  exit status, full non-secret logs, observed metric, runtime"; an exit-code
  gate carries no output, and a question that kept the output would abandon
  the run on a nonzero exit with the candidate's edits unreverted. What is
  kept is the exit status (as the gate's outcome) and the score file whole,
  so have the evaluation write its logs and runtime there, or run the command
  by hand.
* A baseline that exits 0 but writes no score stops the run before any
  candidate, as one that fails does. A candidate's missing score is ruled a
  failed run by the judge.
* Start from a clean tree (only `.autoresearch/` may be untracked, anywhere in
  the repository) or the run stops before its baseline. The evaluation must
  write only to ignored paths or under `.autoresearch/`: anything else it
  leaves is a change outside the mutable paths, and rejects the next
  candidate.
* The verified best lives in the index. A candidate that stages, commits or
  stashes defeats the revert; the experimenter's brief forbids it, but no
  command can prevent it.
* Scope is what `git status` can see. Ignored files are invisible to it, and
  a candidate that changes one is not detected. The checks on `mutable` and
  `evaluate` are lexical: a symlink, an absolute spelling of a path inside the
  repository, a path joined to a flag (`-Isrc`, `--a=b=src/x`), one reached
  through `..`, or a command that reads a mutable file it does not name is
  not caught by them. The check on `evaluate` compares whole words, and the
  value after a word's first `=`.
* The skill's scope rule is "Reject the candidate and undo only its
  unauthorized edits." This row does the reverse, deliberately: a candidate
  rejected for scope ends the run, its edits inside the mutable paths are
  reverted as for any rejected candidate, and its edits outside them are LEFT
  IN PLACE, named in the report for you to inspect and undo. Every command
  here that writes is bounded by the mutable paths, and one that could
  restore paths outside them could also erase work that is not the
  candidate's.
* The judge is a different addressee on a different serving rung, but under
  `--session` every question shares one pane; run it with `--engine acp` for
  a judge that has not read the experimenter's turn.

<!-- wf:end autoresearch -->

## `system-baseline`

<!-- wf:begin system-baseline -->

`branch · 12 to 13 over 6 paths`

The opening of `skills/system-analysis/SKILL.md` as a program: a machine's
read-only baseline for battery drain, heat, fan noise, sluggishness, CPU or
memory pressure. Fixed probes produce every receipt; a diagnosis separates
measured symptoms from suspected causes under the skill's report contract;
a second party, pinned to another primary model, checks every number in it
against the receipts; and the report comes back as the run's text result.

**Inputs.**

* `symptom` — what the operator noticed, in a phrase such as "battery
  drains overnight" or "fans loud while idle", or an article's claimed
  signature, which the diagnosis treats as a hypothesis. Empty is a general
  baseline. It is read by the models only; no input reaches a command.

**Transport.** ACP, on the macOS host being diagnosed: the probes are Apple's
own binaries by absolute path (`/bin/date`, `/usr/bin/sw_vers`,
`/usr/bin/pmset`, `/usr/sbin/sysctl`, `/usr/bin/memory_pressure`,
`/usr/bin/top`) and run in this process, so the run must start on the machine
in question. Every model question is pinned, so `--require-pinned` holds. ACP
also gives the audit a conversation of its own; under one `--session` pane
every question shares a conversation and the audit is not independent.

```sh
wf run system-baseline --engine acp --adapter claude --require-pinned \
  --input-arg symptom='battery drains overnight'
```

**Rehearsal.** Synthetic fixtures answer every probe and model; no command
runs, so this works on any platform. The canned triage asks for the longer
sample and the canned audit approves, so it walks the extended arm.

```sh
wf run system-baseline --scripted --input-arg symptom=
```

**Caveats.**

* **It cannot remediate.** The program contains no `act`: nothing can be
  quit, killed, restarted, disabled, reconfigured or written, and every
  permission a model asks for mid-turn is refused. The skill's "obtain
  authorization before remediation" is that absence. The report's Next test
  names the consent a next step needs; taking it is a separate, authorized
  run. No file is written.
* **It is the skill's steps 1 and 2 only.** It does not follow a specific
  PID: `ps -p` and `sample` need an argv built from a model's answer, which
  this tree forbids. It does not parse logs or sleep traces, and it does not
  read sleep assertions or battery health: `log show`, `pmset -g log`,
  `pmset -g assertions`, `system_profiler` and `ioreg` must pass through an
  allowlisting parser the skill describes and this tree lacks. Those are
  reported as unmeasured. Steps 3 to 5 stay with the skill.
* **macOS only, live.** Elsewhere the first absolute path that does not exist
  is a transport gap and the run ends without a report. On a Mac without a
  battery the power-source receipt shows AC only.
* The longer sample is taken only when a triage reading judges that a
  candidate persists. The first sample starts only after every probe has
  answered and takes about ten seconds; the longer sample takes about
  seventy more. The run's own terminal and agent appear in both.
* The diagnosis and the audit are pinned to different primary models, but
  their fail-over ladders share models: if a primary is unavailable, both
  can be answered by one model. The run's header lists each pin's
  alternates, and the trace records which model answered each question.
* The receipts — process names, power settings, memory figures — are sent to
  the serving models that read them, the audit's among them. No
  process arguments, environments or serials are collected.

<!-- wf:end system-baseline -->

## `wiggum` and `wiggum-duet`

The autonomous continuation loop: two work rounds, one checkpoint audit, and a
bounded verdict against frozen done-criteria. These are the two most expensive
rows in the toolbox, and the two whose *transport is a gate* rather than a
preference. The inputs are the same four either side, with `plan` renamed `goal`
at the duet — the word an owner types beside two pane ids.

**[doc/wiggum-two-sessions.md](wiggum-two-sessions.md) is the full walkthrough**
for the duet: standing the panes up, what flows between them, and what happens
when you have no panes.

A rehearsal of either takes the *loop*, not the refusal: `--scripted` reaches no
session and says so, and the gate is chosen from `run.engine` in Haskell. The
refusing arm is reachable from a command line and from nowhere else.

### `wiggum`

<!-- wf:begin wiggum -->

`branch · 2 to 50 over 38 paths`

`skills/wiggum/SKILL.md` and its `resources/` as a program: two work rounds,
a local currency step held to three exit codes, a checkpoint audit, and a
bounded verdict against the skill's Definition of Done and done-criteria the
run froze before it started. Five of its eight callees are other rows' own —
the commit discipline, the refocus checkpoint, the partner cleanup round,
the audit's report and shared conflict resolution — so what it costs is
largely what the toolbox under it costs.

Each round's worker is held to the testing rules and the five verdicts of
`resources/tests-and-verdicts.md` (PASS, FAIL, SKIPPED, NO-COVERAGE,
INCOMPLETE; only PASS is evidence) and to the working policies that bind a
unit: the smallest change, the abstraction discipline, never weakening a test
or hardcoding an output, and never pushing. Findings are triaged as
`resources/reviews.md` says: critical and high block done, medium and low may
be deferred with a note. Every report closes with the `halt` skill's
hand-off: the steps a person now owns, named and not taken.

Before each work round, `refocus` reads the clock, compares the standing work
with the frozen goal, and passes its next required step to the worker. The
worker must also check at least hourly during long turns and immediately on
resume or compaction, preserving the checkpoint and deadline in the handoff.
These agent instructions do not interrupt opaque tool calls or install a
background scheduler. Git cadence remains anchored to completed work.

**Inputs.**

* `plan` — the frozen plan and its done-criteria. It is an input and therefore
  a define, so it reaches every prompt as data and no turn can rewrite it;
  `--input-file plan=doc/PLAN.md` is the natural spelling. An empty one is the
  sentence a run with no frozen criteria earns, and `wf plan wiggum --raw`
  prints it, so an operator who forgot the flag learns it from the plan rather
  than from the report.
* `base` — what the branch is measured against and brought up to date with. It
  is the argv of the git commands and not a phrase a model interprets. Give
  the fetched remote-tracking ref (or a stack parent), never a local branch
  that may be stale: `resources/git.md` rebases onto `<remote>/<base>`.
  Empty is `origin/main`.
* `observations` — the partner directory the cleanup round drains. Empty is
  `doc/observations`.
* `parity` — the reference target the last done-criterion is about. An absent
  one is a *different* last conjunct rather than a missing one.

**Transport.** Unattended, with somewhere to write: an adapter of the run's
own, and `--scratch "$PWD"`, because every round edits your tree and the
scratch directory is where an acting turn works -- its working directory,
not a sandbox: the transport grants an acting turn's tool calls wherever
they point.

**It refuses every `--session` run, flat.** Its judge and its workers are one
serving model and no route table can separate them, so one shared pane means
the party that would have judged the work is the party that did it. Two panes
is `wiggum-duet`, which is a different row because it is a different shape.

```sh
wf run wiggum --engine acp --adapter claude --require-pinned --scratch "$PWD" \
   --input-file plan=doc/PLAN.md --input-arg base=origin/main \
   --input-arg observations= --input-arg parity=
```

**Rehearsal.** Every input named empty, answered from the row's own table,
consulting nobody:

```sh
wf run wiggum --scripted --input-arg plan= --input-arg base= \
   --input-arg observations= --input-arg parity=
```

**Caveats.**

* The floor above is worth as much as the ceiling. The two cheapest endings in
  that range change your tree not at all: a sentinel probe that says this
  runner cannot be held to a parent history, and a baseline that was already
  red. Both report and stop.
* The `--session` refusal is not in that range at all. It is taken in ordinary
  Haskell over `run.engine` before the program exists, and only `run` binds a
  run fact — so `plan`, `cost` and `--scripted` all price the **loop**, which
  is the shape a run with an unknown table keeps every check for. The refusing
  arm is a different and much smaller program, reachable from a command line
  and from nowhere else.
* Two rounds is a design decision and not a setting: a third would move the
  path count above, and the gate pins it.
* The verdict is bounded and three-way. *Done*, *still remains*, and *cannot
  judge* are three endings and not two, and the third is the one an operator
  should read hardest — it means the criteria as frozen could not be decided.
* The currency step is checked three times after it runs: `git diff --check`
  (no conflict marker survived in the working tree), `git symbolic-ref HEAD`
  (the rewrite finished: a rebase stopped partway, even with its conflicted
  paths `git add`ed, leaves HEAD detached) and `git merge-base --is-ancestor
  <base> HEAD` (the branch is current). A rebase left stopped fails the
  second, and one the step aborted because a conflict would have needed a
  guess about intent fails the third; either ends the run blocked for a
  person to settle. The range-diff the skill also asks for is
  the step's own report, not a receipt: the judge does not treat it as shown,
  and the report names it as unverified.
* No argv in the program pushes, submits, or rewrites published history,
  and the acts that edit your tree — the work, the currency step, the
  cleanup — are told not to; an act has write authority, so that half is an
  instruction. Those steps are the hand-off's, and the report names them.
* What the program cannot do, said rather than implied. It keeps no state
  between runs, so the hourly refocus deadline, the attempt counts and the
  sentinel-probe verdict last one run; the acting agent is told the cadence
  and owns it in a long turn. It runs no PAL round: the worker is told to
  run the adversarial round for significant design work, or record it
  SKIPPED, and the judge holds the run to that conjunct. It reads partner
  observations as files only — not the `obr` issues a project may use for
  them — and files no follow-up issue for a deferred finding; the report
  names each one. It probes for inherited history once and stops on a
  failure, where the skill re-probes and runs a pending audit anyway; and its
  probe test reads the reply's last line, which is laxer than the skill's
  exact-match script.

<!-- wf:end wiggum -->

### `wiggum-duet`

<!-- wf:begin wiggum-duet -->

`branch · 2 to 57 over 38 paths`

`wiggum`'s loop across two panes: the work in one, and in the other a
five-seat review and the judge that holds the run to its frozen done-criteria.
The one-round arm prices exactly as `wiggum`'s does — a review whose findings
nothing could consume is spend with no consumer — so what the duet buys shows
up only on the arm that has a second round to spend it on.

The shared round calls `refocus` before work, feeding its clock-backed goal
check to the worker. Long acting turns retain the hourly and resume checks;
handoffs carry the latest evidenced focus checkpoint and next deadline.

**Inputs.**

* `goal` — the frozen plan and its done-criteria, and the one place this row's
  vocabulary departs from `wiggum`'s on purpose: a duet is started from a
  sentence about what to achieve, typed beside two pane ids. It reaches the
  same two places `plan` reaches — the audit's request fold and the judge's
  frozen criteria — and the judge is held to it verbatim.
* `base` — what the branch is measured against and brought up to date with,
  as an argv. Give the fetched remote-tracking ref (or a stack parent), never
  a local branch that may be stale. Empty is `origin/main`.
* `observations` — the directory the partner publishes into and the checkpoint
  drains. Empty is `doc/observations`.
* `parity` — the reference target the last done-criterion is about. An absent
  one is a *different* last conjunct rather than a missing one.

**Transport.** Two live panes, and the flags are not interchangeable.
`--session` names the **work** pane and becomes the default, so everything
this row does not pin itself — every borrowed callee and every tool among them
— lands there; `--route partner=deck:<pane>` moves the judgment and only the
judgment. Written the other way round the run refuses before anything is
spent.
The pane id is an `agent-deck` session id; `agent-deck list` prints them.
`doc/wiggum-two-sessions.md` is the full walkthrough: standing the panes up,
what flows between them, and what to do when you have none.

```sh
wf run wiggum-duet --session "$PANE_W" --route "partner=deck:$PANE_R" \
   --poll 250 --require-pinned \
   --input-arg goal='Bring the token-refresh path under test.' \
   --input-arg base=origin/main --input-arg observations= --input-arg parity=
```

**Rehearsal.** Every input named empty. A rehearsal takes the *loop* and never
the refusal: `--scripted` reaches no session, and the gate is chosen from the
run facts in Haskell before the program exists.

```sh
wf run wiggum-duet --scripted --input-arg goal= --input-arg base= \
   --input-arg observations= --input-arg parity=
```

**Caveats.**

* The refusal is sharper than `wiggum`'s and narrower. It fires when the
  judge's backend is the backend of *any* work-side pin — the worker's, or one
  of the four rungs the borrowed callees arrive on — or when it is the
  default. The second is the inverted split an operator types by accident; the
  third is a rung routed alongside the judge, which is the one an operator
  types deliberately, believing it harmless.
* Only the *unrouted* `--session <pane>` reaches this row's own refusal
  wording. A refusing invocation that carries a `--route` is stopped one step
  earlier by the CLI, because the program the run facts selected pins nothing
  and so refuses every routed name. Refused either way, before anything is
  spent; the words differ.
* `--poll` is worth setting on a live pane. The run is long and every question
  is a round trip through somebody's terminal.
* Two rounds is a design decision and not a setting, exactly as in `wiggum`,
  and the gate pins the path count that says so.
* Everything `wf help wiggum` says about the shared loop holds here too: the
  worker's testing rules and five verdicts, the triage that lets only medium
  and low findings be deferred, the currency step's three exit codes (a
  rebase left stopped or one aborted ends the run blocked), the range-diff left as an unverified
  report, the `halt` hand-off that closes every report, no push argv
  anywhere, and what a program cannot carry — state between runs, a PAL
  round, `obr`-tracked observations, a second probe.

<!-- wf:end wiggum-duet -->

## `hello`

<!-- wf:begin hello -->

`pipeline · 4 over 1 path`

The smoke row: one scrap of code asked for, two cross-cutting lenses over it,
folded and reported. It exists to prove the *wiring* — the registry, the
shared CLI, the roster, the panel fold, the report — rather than to do any of
the owner's work, and it is the row to run first against a transport you have
not used before.

**Inputs.** none.

**Transport.** Anywhere, and that is the point: this is the row whose only job
is to answer the question "does this transport work at all". Run it against a
fresh adapter, a new pane, or a stub before pointing anything expensive at
them. It writes no file of yours, so `--scratch` changes nothing about what it
means.

```sh
wf run hello --engine acp --adapter claude
```

**Rehearsal.** No input to name, every question answered from the row's own
canned table, consulting nobody — and a complete test of the binary, the
registry and the CLI in one line. Rows that price lower than this one exist;
none of them is *for* this:

```sh
wf run hello --scripted
```

**Caveats.**

* A green `hello` says the transport works. It says nothing about a row that
  edits, refuses on a run fact, or puts a question to a person — those are
  facts about the rows that do them.
* It prices exactly and has no branch, so its number never moves for a reason
  that is about your repository. If it moves, the language did.
* `--require-pinned` is deliberately absent from the line above: this row is
  what you reach for when the pinning story is what you are trying to
  establish.

<!-- wf:end hello -->

## `hello-world`

<!-- wf:begin hello-world -->

`pipeline · 2 over 1 path`

A small worked example for learning agent-cat's authoring surface. The first
model returns `Hello, world!`; the second receives that answer through a
prompt hole and translates it. `answer` makes that translation the program's
typed text result, which `wf run` renders after the streamed trace.

**Inputs.**

* `language` — the target language named in the translation prompt, such as
  `Spanish`, `Persian`, or `Japanese`.

**Transport.** Use ACP for an ordinary terminal run. Both questions name the
symbolic `deep-thinker` profile, so `--require-pinned` can check the workflow
before anything is spent while routing.yaml chooses its concrete router,
provider, model, effort, output bound, and fallback chain. With no matching
profile, backward compatibility sends the pin to the command's default backend.

```sh
wf run hello-world --engine acp --adapter claude --require-pinned --input-arg language=Spanish
```

**Rehearsal.** The input is named empty to match the repository gate. The
canned table still returns its Spanish fixture, consults nobody, and exercises
the same two-step data flow.

```sh
wf run hello-world --scripted --input-arg language=
```

**Caveats.**

* `--scripted` proves wiring, not translation quality; its answers are fixed.
* This example has no glossary, review panel, retry, or file output. Use the
  `translate` family when those production concerns matter.
* A live run writes no file. Its questions appear in the trace and its final
  translation appears in the result block; a deck session is optional.

<!-- wf:end hello-world -->

## Which transport for which row

| kind | rows | why |
| --- | --- | --- |
| **Refuses a one-session engine** | `wiggum`; `wiggum-duet` when the judge shares a backend with any work pin, or takes the default | verification comes from a separate evaluator, and one shared pane means the judge has read the work. Both refuse before spending anything |
| **Wants a watched pane** | `commit`, `commit-bankruptcy`; `partner-reviewer` (a pane that is *not* the work's); `partner-cleanup` (the work's own, because it edits); `account-halt`, `expense`, `qanda`, `service-install`, `service-remove` | a person's question is not a real gate when unattended — `--scripted` answers a flag *yes* and an unwatched run reaches nobody. The commit family is watched for a different reason: it is decomposing your tree |
| **Wants `--scratch "$PWD"` under acp** | every row that edits: `green-ci`, `stack`, `stack-rebase`, `resolve`, `issue`, `autoresearch`, `dead-code`, `comments`, `productize`, `nix-*`, `prose-proofread`, `prose-transcript`, `partner-cleanup`, `wiggum`, and `translate-en`, which writes its bundle there — and any other row whose written report you mean to keep | the scratch directory is where an act works (a working directory, not a sandbox), and without the flag it is a fresh temporary one |
| **Fine anywhere** | `review-heavy`, `fess`, the confer family, the other two account rows, `prose-smooth`, `prose-johnw`, `denote`, `translate`, `translate-es`, `nodered`, `teams`, `system-baseline`, `hello`, `hello-world` | they consult without editing your tree, and some write one report. The transport still changes what a report *means* — see `fess` and `confer` — but no ending is unreachable |

## Building and installing it

```sh
nix build              # -> ./result/bin/wf, the pinned build
./result/bin/wf list
```

That is the whole of it for a first run: `nix build` produces `result/bin/wf`
against the agent-cat revision `flake.lock` names, and needs nothing installed.
To put `wf` on `PATH` — which is what the rows actually want, since every
`running` party's argv executes in the process's working directory and a
`cabal run` wrapper would answer `git diff` about the wrong repository — either
`nix profile install .#default`, or, in the dev loop,
`cabal install exe:wf --installdir=$HOME/.local/bin --overwrite-policy=always`
from inside `nix develop`. `nix run . -- list` reads the toolbox without
installing anything at all. `README.md`'s "Building it" section has the rest:
which of the flake and `cabal.project` is authoritative, and what a `cabal build`
green against a `nix build` red is telling you.

## Regenerating this page

```sh
./tools/cookbook-gen.sh    # rewrite the marked regions from wf help
./ci/cookbook.sh           # refuse any difference
```

Edit a row's prose in the module that owns its program — `wiggum`'s is
`Workflows.Wiggum.wiggumHelp` — and this page follows by regeneration. An edit
made inside a marked region is caught by the gate on the next run.
