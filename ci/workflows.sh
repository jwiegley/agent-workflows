#!/usr/bin/env bash
#
# The toolbox gate — every registered workflow, against a table pinned in this
# file.
#
#     ./ci/workflows.sh          # from the repository root, inside the devShell
#
# `Workflows.Registry.registry` is the owner's toolbox: his current AI skills,
# and this repository's own rows, as agent-cat programs. It is held to a
# DIFFERENT discipline from agent-cat's `cli/ci/examples.sh`, and the difference
# is the whole reason there are two registries.
#
#   cli/ci/examples.sh pins level, size, askNodes, costSummary and both bills by
#   EQUALITY. Those programs are evidence about the language, and a moved
#   number is a fact worth stopping for.
#
#   This gate pins what a toolbox can honestly hold still. A lens added to a
#   roster moves askNodes, costMax and every path count in every program that
#   panels it — and that is a Tuesday, not a regression. A gate that went red
#   every Tuesday would be re-pinned by reflex, and the reflex would spread to
#   the gate next door.
#
# So, per row:
#
#   wf plan <name>              level    EQUALITY  — a rung is a design decision
#                               paths    EQUALITY  — a new branch is a design decision
#   wf cost <name>              costMax  CEILING   — a budget is a promise about
#                                                    the worst case; it may fall
#                                                    freely and rises only by
#                                                    editing one number here
#   wf run <name> --scripted    exit 0             — every branch a scripted
#                                                    default takes is reachable,
#                                                    and every text question has
#                                                    a canned reply
#
# `size`, `askNodes` and the bills are deliberately NOT pinned: they are exactly
# the fields a reworded rubric or an added lens moves, and pinning them here
# would buy nothing this gate does not already catch through `paths` and the
# ceiling.
#
# The registry is read from the binary rather than transcribed: a workflow
# registered and not pinned is a workflow whose price nobody is watching, and a
# row naming no workflow is a row about something that has gone.
#
# No Lean, no network, no agent: `--scripted` answers from each row's own table
# and runs no command. Exits 0 only if every check below passed.
set -uo pipefail
# `|| exit` and not `set -e`: this gate counts failures rather than stopping at
# the first one. Everything below is relative to the repository root, which is
# also the package root.
cd "$(dirname "$0")/.." || exit 1

work="$(mktemp -d "${TMPDIR:-/tmp}/agent-workflows.XXXXXX")"
trap 'rm -rf "$work"' EXIT

# Stub-backed runs must not load the operator's live routing profiles.
export XDG_CONFIG_HOME="$work/config"
mkdir -p "$XDG_CONFIG_HOME" || exit 1

failures=0

note() { echo "ci/workflows: $*"; }
bad() {
  # workflow, field, expected, actual — a gate that says only "something moved"
  # costs an afternoon finding out what.
  echo "ci/workflows: FAIL $1: $2: expected '$3', actual '$4'" >&2
  failures=$((failures + 1))
}

# ---------------------------------------------------------------------------
# The inputs a row is priced and run with
# ---------------------------------------------------------------------------
#
# EVERY INPUT IS THE EMPTY STRING, deliberately. `plan` and `cost` bind `""` for
# an input nobody gave, and `run` refuses until every input is named — so the
# only way to run the very program that was priced is to name each one empty.
# That is also what makes house rule WR-1 a gate rather than a convention: a
# roster-shaping input must read `""` as THE DEFAULT ROSTER and never as NO
# MEMBERS, because `panel []` is an `error` on a CAF and would take the whole
# binary down here.
inputsFor() {
  case "$1" in
    hello-world) ins=(--input-arg language=) ;;
    # `agents=` empty is WR-1's default roster: pass 1 runs once, as the one
    # `deep` member, and never zero times.
    review-heavy) ins=(--input-arg scope= --input-arg agents=) ;;
    green-ci) ins=(--input-arg target=) ;;
    commit | commit-*) ins=(--input-arg scope= --input-arg tree=) ;;
    fess) ins=(--input-arg request= --input-arg base=) ;;
    # The confer family. Neither input shapes the roster — the roster is in the
    # source and the inputs are the subject — so WR-1 has nothing to say here
    # and `""` is simply an empty decision over an empty context. That is the
    # invocation priced above, and it is the one this gate runs.
    scoped-council) ins=(--input-arg request=) ;;
    council-seat) ins=(--input-arg question=) ;;
    council-synthesis) ins=(--input-arg question= --input-arg opinions=) ;;
    confer | confer-bare | debate | second-opinion)
      ins=(--input-arg decision= --input-arg context=)
      ;;
    stack | stack-rebase)
      ins=(--input-arg trunk= --input-arg tip= --input-arg agents=)
      ;;
    # `angles=` IS roster-shaping, and WR-1 is what makes the empty one safe:
    # `selectAngles ""` is the whole menu of ten, never a team of none. The
    # other five are the briefing and the reason, defines and nothing more.
    teams)
      ins=(--input-arg problem= --input-arg context= --input-arg known= --input-arg sources= --input-arg angles= --input-arg why=)
      ;;
    # Wave 3, the daily drivers. None of these takes a roster-shaping input any
    # more: the partner reviewer's roster is `heavy-review`'s fixed five, and
    # the cleanup reads none.
    issue) ins=(--input-arg issue=) ;;
    # `push=` empty is no push at all — the program then holds no push argv —
    # `mode=` empty is a halt, and `journal=` empty is no journal kept, so its
    # call is unreachable. All three are read in Haskell before the program
    # exists; none shapes a roster.
    account-halt)
      ins=(--input-arg scope= --input-arg push= --input-arg mode= --input-arg journal=)
      ;;
    account-sitrep) ins=(--input-arg scope= --input-arg journal=) ;;
    account-report) ins=(--input-arg scope=) ;;
    partner-*)
      ins=(--input-arg commit= --input-arg observations=)
      ;;
    # Across the prose dial the rows take DIFFERENT inputs, which is what a rung
    # may do: the scope of a project-wide proofread, one passage, a file plus
    # its reference tables and the Markdown-copy request, or a brief plus the
    # voice guide. A row's inputs are its own, and `wf plan` prints them.
    # `markdown=` empty is the skill's default -- no copy -- and `voice=` empty
    # is the compact rubric the program carries; both are decided in Haskell
    # and neither shapes a roster.
    prose-proofread) ins=(--input-arg scope=) ;;
    prose-smooth) ins=(--input-arg text=) ;;
    prose-transcript)
      ins=(--input-arg transcript= --input-arg vocabulary= --input-arg markdown=)
      ;;
    prose-johnw) ins=(--input-arg brief= --input-arg voice=) ;;
    # `dead-code` has an input-dependent price, as do `review-heavy` at
    # `agents=`, `productize` at `paths=` and the Persian translation's
    # short-source roster.
    # `cap=` empty is `capBound ""`, which is two repair trips, and
    # `--input-arg cap=4` would price four. That is
    # `doc/design.md` §10's third risk showing on purpose, and it is why the
    # ceiling below is pinned at the shape this line runs.
    dead-code) ins=(--input-arg scope= --input-arg paths= --input-arg cap=) ;;
    # `extractor=` empty is a name no file has, so `wf plan --raw` prints
    # `python3 <no extractor given> inventory` and this gate's `--scripted` run
    # never reaches a command at all.
    comments) ins=(--input-arg extractor= --input-arg base=) ;;
    # `productize` takes a roster-shaping `paths=`, and WR-1 is what makes the
    # empty one safe: the twenty-one deliverables are a FIXED list, and the
    # per-language tool seats collapse to ONE general seat rather than to zero
    # members — `panel []` is an `error` on a CAF and would take this binary down
    # here.
    productize) ins=(--input-arg paths= --input-arg scope=) ;;
    # The three nix rows share one invocation shape, which is what makes them one
    # family. `host=` empty is a managed NixOS host, so the numbers below are the
    # `./build build` shape; `host=hera` or `host=clio` swaps the argv for
    # `./build system` and moves no path. `host=vps` is tier 1 too, but it
    # chooses a DIFFERENT program -- the skill forbids a local build there, so the
    # row is one refusing report, 1 path and 1 consultation -- and is reached by
    # `--input-arg host=vps`, never by this gate's empty invocation.
    nix-*) ins=(--input-arg subject= --input-arg output= --input-arg host=) ;;
    # `service=` empty names the consent file `.consent/service-unnamed`, which is
    # exactly what a plan should print for an operator who forgot the flag.
    # `host=` empty is a NixOS host; `service-remove --input-arg host=vps` is the
    # same one-step refusal as the nix rows', and `service-install`, which never
    # builds, is the same program on every host.
    service-*) ins=(--input-arg service= --input-arg domain= --input-arg host=) ;;
    # Wave 4's second half. `expense` names a directory, and `""` is given a
    # meaning in Haskell rather than left to the command: an absent path becomes a
    # name nothing has, so `wf plan --raw` prints the omission and this gate's own
    # `--scripted` run never reaches a command at all. Same rule as `comments`.
    expense) ins=(--input-arg receipts= --input-arg trip= --input-arg script=) ;;
    # `decisions=` is the roster-shaping input in this half, and WR-1 is what
    # makes the empty one safe: `decisionsOf ""` is ONE placeholder line --
    # "every open decision the context shows", the decide skill's own default --
    # never the empty list, which would ask the owner to walk through nothing.
    qanda) ins=(--input-arg decisions= --input-arg context=) ;;
    # Wave 5, the long ones.
    # `denote`'s four inputs shape no roster: `prover=` empty is Lean 4 and
    # `realization=` empty is a design where phase 10 does not exist, both of
    # which are DEFINES rather than members, so WR-1 has nothing to say here.
    denote) ins=(--input-arg subject= --input-arg method= --input-arg prover= --input-arg realization=) ;;
    # English now implements translate-tool, with file/text source-aware inputs.
    # The other directions retain their original input contracts.
    translate) ins=(--input-arg text= --input-arg glossary= --input-arg references=) ;;
    translate-en) ins=(--input-arg file= --input-arg text=) ;;
    translate-es) ins=(--input-arg text=) ;;
    # `nodered` names TWO identifiers and a scripts directory, and all three are
    # validated or defaulted in Haskell: `flow=` empty fails the skill's own
    # FLOW_ID rule, so `wf plan --raw` prints
    # `node-red-admin flow get <no valid flow id given>` and this gate's own
    # `--scripted` run never reaches a command at all; `node=` empty names no
    # node, so the program has no event-log query in it. Same rule as
    # `comments` and `expense`, applied to an identifier rather than to a path.
    nodered)
      ins=(--input-arg request= --input-arg flow= --input-arg node= --input-arg scripts= --input-arg references=)
      ;;
    taskmaster) ins=(--input-arg evidence=) ;;
    # The standalone resolution. Neither input shapes the program: `agents=`
    # empty is "resolve every conflict directly" and `guidance=` empty is the
    # sentence an absent guidance earns, both defines decided in Haskell.
    resolve) ins=(--input-arg guidance= --input-arg agents=) ;;
    # Controlled experiments. None of the four shapes a roster, and each empty
    # one is read in Haskell: `objective=`, `evaluate=` or `mutable=` empty is a
    # contract with a field missing, which keeps the LOOP's shape and turns its
    # contract gate's argv into `false` (a live run stops there, saying which
    # field), and `hypotheses=` empty means the hypothesis party forms its own.
    # So the empty invocation this gate prices is the real two-experiment loop.
    # A NON-empty unsafe `mutable=` (`.`, `..`, absolute, pathspec magic,
    # `.autoresearch`) or an `evaluate=` naming a mutable path is refused
    # before the program exists -- a one-`cat` program at 1 path -- and is not
    # reachable from here. `--scripted` runs no command and answers every flag
    # yes, so this gate rehearses the loop.
    autoresearch)
      ins=(--input-arg objective= --input-arg evaluate= --input-arg mutable= --input-arg hypotheses=)
      ;;
    # `symptom=` empty is a general baseline, said in words by `symptomOf`, so
    # `wf plan system-baseline --raw` prints what the diagnosis is told. It
    # shapes no roster and reaches no argv: the nine probes are constants.
    system-baseline) ins=(--input-arg symptom=) ;;
    # The top of the loop. NONE of its four inputs shapes a roster, so WR-1 has
    # nothing to say here and every empty one is given a meaning in Haskell
    # instead: `base=` empty is `origin/main`, the remote-tracking ref that
    # `skills/wiggum/resources/git.md` rebases onto (an argv), `observations=`
    # empty is `doc/observations` (an argv), `parity=` empty is the OTHER half
    # of the definition of done's parity conjunct rather than a missing one, and
    # `plan=` empty is the sentence a run with no frozen done-criteria earns --
    # which `wf plan wiggum --raw` prints, so an operator who forgot the flag
    # learns it from the plan and not from a report.
    refocus) ins=(--input-arg plan= --input-arg standing=) ;;
    wiggum)
      ins=(--input-arg plan= --input-arg base= --input-arg observations= --input-arg parity=)
      ;;
    # The same loop across two panes. Same four inputs and the same reading of
    # every empty one, with `plan=` renamed `goal=` — which is the word an owner
    # types beside two pane ids, and which reaches the same two places: the
    # audit's request fold and the judge's frozen criteria.
    #
    # NONE of the four is a run fact, and the two that decide this row's SHAPE
    # are: `run.routes` and `run.engine` are bound by `run` and by nothing else,
    # so the numbers pinned below are the numbers of the LOOP — the shape a run
    # with an unknown table takes. The refusal arm is a different and much
    # smaller program and is not reachable from here; the block at the end of
    # this file is where it is reached.
    wiggum-duet)
      ins=(--input-arg goal= --input-arg base= --input-arg observations= --input-arg parity=)
      ;;
    *) ins=() ;;
  esac
}

# ---------------------------------------------------------------------------
# The pinned table
# ---------------------------------------------------------------------------
#
#   pin <name> <level> <paths> <costCeiling>

names=()
declare -A pinLevel pinPaths pinCeiling

pin() {
  names+=("$1")
  pinLevel[$1]=$2
  pinPaths[$1]=$3
  pinCeiling[$1]=$4
}

#   name                level     paths  ceiling

# The smoke row (`Workflows.Hello`). One scrap, two lenses of its own folded
# into a document, one report call: no branch and no loop, so its price is exact
# and the ceiling is the price.
#
# SIXTEEN of the forty-six rows price exactly — minFold equals maxFold,
# `wf cost` answers with a number and not a range — and they are `hello`,
# `hello-world`, `fess`, `confer`, `confer-bare`, `debate`, `second-opinion`,
# `teams`, `account-halt`, `account-sitrep`, `account-report`,
# `partner-reviewer`, `prose-proofread`, `prose-transcript`, `translate-es` and
# `refocus`. The list is stated here, once, and the blocks below point back at
# it.
#
# It exists to prove the wiring — the registry,
# the shared CLI, the roster, the panel fold, `defining`'s table — rather than to
# do any of the owner's work, and it is the row this gate should be read against
# when a change to the foundation breaks something.
pin hello               pipeline      1       4

# The beginner row (`Workflows.HelloWorld`). One model answer is spliced into
# the next model's prompt; the second question is terminal, so the pipeline has
# one path and an exact price.
pin hello-world         pipeline      1       2

# The heavy review (`Workflows.Review.Heavy`). `heavy-review`'s five passes over
# one snapshot. The ceiling is the snapshot, the probe, the file-list receipt,
# the five passes, the synthesis and the report: 1 + 1 + 1 + 5 + 1 + 1 = 10. The
# three paths are the probe refusing (3), the fan-out coming back short, and the
# complete review. A named agent in `agents=` widens pass 1 and moves the
# ceiling by one per name beyond the first; the empty input is the one pass.
pin review-heavy        branch        3      10

# The gated fix loop (`Workflows.Fix.Green`). The path count is the loop's, and
# it is the number to watch: a row that grew a branch grew a way to end.
#
# 8 -> 16 paths and 10 -> 11 on 2026-11-17, when the row was brought to the
# current bugbot skill: `gt parent` is asked before the sweep (one question),
# and its two answers call two sweeps — `gt submit` on a Graphite branch, `git
# push` on a plain one — each followed by the same eight-ending gate. Ceiling:
# the ledger, the Graphite flag, the sweep, four checks and three repairs, and
# the report: 1 + 1 + 1 + 4 + 3 + 1 = 11.
pin green-ci            branch       16      11

# The commit-discipline pipeline (`Workflows.Git.Commit`). One `commitFn` with
# two rows of its own over it; the rungs differ in what they ask of the
# decomposition and in how many repair trips the gate is given, and the ceiling
# is where that shows.
pin commit              branch        6       8
pin commit-bankruptcy   branch        9      10

# The audit (`Workflows.Fess`). Eleven stances over three receipts, and one
# of the rows whose minimum equals its maximum with more than one path: nothing
# in it is a loop, and the one branch chooses which provenance the report
# carries rather than how much is asked.
#
# The ceiling was 15 until 2026-08-19, when the landing verification found that
# `Rubrics.Fess.sins` carried ten of `fess-auditor.md`'s ELEVEN bold sections
# (that file is `skills/fess/SKILL.md` since nix 9d654160, rubric unchanged) —
# `**Loose ends**`, the file's last, was missing. Restoring it is one more lens,
# which is one more question and no more paths: 15 -> 16, `paths` still 2. This
# is the movement that gate comment above is about — a lens added to a roster is
# a Tuesday — and it is re-pinned here rather than absorbed, so the next reader
# can tell a repair from a drift.
pin fess                branch        2      16

# The git family (`Workflows.Git.Stack`): the restack skill's Graphite path
# (`stack`) and plain-git path (`stack-rebase`), one body.
#
# Re-pinned on 2026-11-17 to the current skill: 40 -> 54 and 21 -> 25 for
# `stack`, 40 -> 66 and 21 -> 27 for `stack-rebase`. Both now ask `gt parent`
# first (the path choice) and check the base before anything moves (two
# refusal endings), start the rewrite with the program's own argv, and test
# `git merge-base --is-ancestor` before publishing (a not-up-to-date ending).
# The conflict gate gives 4 settled and 4 unsettled endings, the build gate 3
# and 3, so: `stack` = 4 x (3 x 3 + 3) + 4 + 2 = 54, where the 3 leaves after a
# green build are lost, published, not up to date; `stack-rebase` has a fourth
# — no remote counterpart, nothing pushed — so 4 x (3 x 4 + 3) + 4 + 2 = 66.
# Ceilings: path flag, probe, three record receipts, sync, doctrine, start,
# 4 + 3 conflict trips, 3 + 2 build trips, ancestor flag, range-diff, cherry,
# publish, report = 25 for `stack` (the probe is `gt trunk`, the sync `gt
# get`); `stack-rebase` fetches instead of `gt get`, asks two probe receipts
# with `trunk=` empty, and asks the counterpart flag before its push: 27.
pin stack               branch       54      25
pin stack-rebase        branch       66      27

# The confer family (`Workflows.Confer`). Four rows, and four of the rows in
# this table whose ceiling IS their price: nothing in them branches and nothing loops, so `minFold` equals `maxFold` and
# `paths` is 1 for every one. That is the shape a pre-spend contract is at its
# sharpest — `wf cost confer` answers "what will this spend" before a word of the
# decision has been written, and a run that bills anything other than 5 is a run
# of a different program.
#
# The arithmetic is the roster's and is legible at a glance: `askNodes` is
# |roster| + 2 for the synthesised rows and |roster| + 1 for the bare one. A
# fourth seat added to `conferRoster` moves `confer` to 6 and `confer-bare` to 5
# and leaves `debate` where it is, because `debate` filters rather than copies.
pin confer              pipeline      1       5
pin confer-bare         pipeline      1       4
pin debate              pipeline      1       4
pin second-opinion      pipeline      1       2
pin council-seat        batch         1       1
pin council-synthesis   batch         1       1
pin scoped-council      batch         1       1

# The most literal panel in the corpus (`Workflows.Teams`). It prices EXACTLY:
# nothing in it loops, and the one branch it carries chooses which provenance
# the artefact opens with rather than how much is asked.
#
# The skill makes the ten angles a MENU, and `angles=` is the choice, read in
# Haskell before the program exists. The price is the chosen angles plus three
# -- the devil's advocate as a second tier, the review of all the work, and the
# artefact -- so the pinned 13 is the whole menu, 10 + 3, which is the empty
# input this gate runs, and `wf cost teams --input-arg angles='architecture
# testing'` prints 5. A name off the menu builds the refusal instead: one `cat`
# echoing the menu, level batch, one path, 1. An eleventh angle on the menu
# moves the pinned figure to 14.
pin teams               branch        2      13

# ---------------------------------------------------------------------------
# Wave 3 — the daily drivers (`doc/design.md` §8)
# ---------------------------------------------------------------------------
#
# Ten rows, four programs, and §8's claim about them is testable from this
# table: "these mostly `call_` waves 1–2". Three of them do, and the numbers say
# where — `issue` at 15 is the second largest precisely because it calls
# `commitFn` and a bot sweep; `account-halt` at 16 is the largest of all because
# it records twice, calls `commitFn` and then panels seven phases.

# The issue driver (`Workflows.Issue`). `issue`'s 15 is the wave's second
# largest and every part of it is a call: `issueWorkFn`, then `commitFn`, then the
# push, the pull request and a bot sweep over the ledger that now exists. Its
# minFold of 2 is the gate that matters — an open pull request already mentioning
# the issue costs one receipt and one report, which is the fix skill's own NOTE
# with a price on it.
#
# 4 -> 6 paths and 14 -> 15 on 2026-11-17: the bugbot skill never `git push`es
# a Graphite branch, so `gt parent` is asked once in the live arm (one question)
# and chooses which sweep the fix calls. The six paths are already-in-hand,
# already-addressed, and the confirmation-test flag's two arms under each of
# the Graphite flag's two.
pin issue               branch        6      15

# The three accounts (`Workflows.Account`). Two of them are `pipeline` and that
# is the point of the pair: nothing in a sitrep or a remaining-scope report
# branches, because there is no judgment about how to END one — so `wf cost`
# answers with a single number and the ceiling IS the price. The third,
# `account-halt`, branches on whether the tree came back clean, which chooses
# whether its report leads with the half-done-unit warning.
#
# `account-halt` at 16 is the wave's largest, priced as a halt with no push and
# no journal (every input empty): two receipts, the first record, `commitFn`'s
# two questions, seven remaining-scope phases and the act that writes them where
# the work keeps its state, the second record, the closing tree receipt and the
# report. It was 15 until 2026-11-17, when the row was brought to the current
# halt skill: the unconditional journal call and the unconditional push left
# (`push=yes` adds one plain push, `journal=PATH` adds the clock and the
# journal act, both decided in Haskell), and the two records came in.
# `account-sitrep`'s 13 is four receipts, eight sections and the artefact (a
# `journal=` path adds a fifth receipt); `account-report`'s 11 is two receipts,
# seven phases, the estimate on another engine, and the artefact. An eighth
# phase moves the last two by one each, which is a Tuesday.
pin account-halt        branch        2      16
pin account-sitrep      pipeline      1      13
pin account-report      pipeline      1      11

# The partnership (`Workflows.Partner`). `partner-reviewer` is `heavy-review`'s
# five passes and NOTHING else, plus four questions of its own — the `git show`
# receipt, the publishing act, the `find` read-back and the report: 5 + 4 = 9,
# on both of its two paths (published, or nothing published), so it prices
# exactly. A pass added to `heavy-review` moves this row with it.
#
# `partner-cleanup`'s seven paths are a two-round drain's — nothing to do;
# drained after one round, split by the main agent's review; drained after two,
# split three ways (round one's review unresolved, round two's unresolved, both
# resolved); or still not drained — and its minFold of 2 is the arm where the
# directory was already empty. Each review ends in a fixed RESOLVED or
# UNRESOLVED line read by a free decider, and only a drain whose every review
# said RESOLVED reaches `commitFn` (two questions). Round one's review is read
# on the two-round arm as well, because an observation it calls unresolved may
# already be deleted and so be missing from what round two reviewed. The
# ceiling stays 12 (batch receipt, two rounds of three, two re-reads, the
# commit's two, the report); the folds are 2, 6, 8, 10 (x3), 12.
pin partner-reviewer    branch        2       9
pin partner-cleanup     branch        7      12

# The prose dial (`Workflows.Prose.Polish`). Four settings, and the number to look
# at is `prose-smooth`'s 15 paths: that is `Workflows.Escalation`'s own arithmetic
# — a three-way `revisingOn` replicates its tail 2n+1 times in the plan, and at
# `atMost 2` with three report arms that is fifteen. It is the price of an ending
# for "the reviewer would not judge it", and the smooth skill has no such ending.
#
# `prose-johnw` is the same loop with one more arm: under `SettledOn` a free
# decider over the settled draft (`Workflows.Deciders.johnwSlop`) splits "approved
# and clean" from "approved, but a banned line opening survived", so the tail has
# four report arms and 5 x 4 = 20 paths. The decider asks nobody, so the ceiling
# is `prose-smooth`'s to the digit: the draft, then at most three reviews and two
# revisions, then the report -- 1 + 3 + 2 + 1 = 7. The floor, 3, is a first
# draft the critic approves.
#
# `prose-transcript`'s Markdown copy is tier 1: `markdown=` names where the copy
# goes, which changes the rewrite's define and the re-read's argv (`cat` of one
# file, or `tail -n +1` of the file and its copy) and no question or path.
pin prose-proofread     branch        3       4
pin prose-smooth        branch       15       7
pin prose-transcript    branch        3       5
pin prose-johnw         branch       20       7

# ---------------------------------------------------------------------------
# Wave 4, first half — the audits and the specialists (`doc/design.md` §8)
# ---------------------------------------------------------------------------
#
# Eight rows, five programs, and the wave's claim is legible from this table: these
# are the rows that TRANSPLANT A SUBSTANTIAL RUBRIC rather than compose waves 1-3.
# Only two of the eight call anything (`productize`'s two acting turns and
# `service-install`'s nine obligations are calls of this wave's own functions), and
# the ceilings are correspondingly the widest in this half — 31 and 24 — because
# what a specialist costs is the size of the thing it is specialising in.

# The dead-code pass (`Workflows.EliminateDeadCode`). Eleven paths, and every one of them is
# a place the corpus says "abort" or "stop": a dirty tree, a red baseline, a marker
# that escaped, a gate that never came back. Two of the eleven cost 2 and 3 -- the
# two refusals to start -- which is the whole argument for putting them first.
#
# The ceiling is the number to watch here for a reason no other row in this table
# has: `cap=N` is read in Haskell into the ACT gate's bound, so this row's price is
# a function of an input. 18 is the shape at `cap=` empty, which is two repair
# trips; `--input-arg cap=4` prices higher and `wf cost` says so before anything is
# spent. Raising the DEFAULT would be a design decision and would show here.
pin dead-code           branch       11      18

# The comment audit (`Workflows.CommentAudit`). Seventeen paths is the largest count in
# this half of the table, and it is the false-positive guard's arithmetic:
# `Workflows.Escalation`'s three-way loop replicates its tail 2n+1 times in the
# plan, and at `atMost 2` with three endings under two completion gates that is
# seventeen. It is the price of an ending for "the guard would not judge these
# verdicts", and `comment-audit/SKILL.md` has no such ending -- its guardrails are
# a checklist, and a checklist has no outcome.
pin comments            branch       17      13

# Productization (`Workflows.Productize`). 31 is the widest ceiling in this half and
# it is meant to be: twenty-one deliverables, one tool seat, two acting turns, a
# gate with two repair trips and a report. The productize skill is a bullet list
# with no number anywhere in it, and this row is that list PRICED -- which is
# §7.2 row 42's whole claim.
pin productize          branch        6      31

# The NixOS host (`Workflows.Nix`). THREE IDENTICAL TRIPLES, and that is the row
# family's strongest evidence: `nix-rebuild`, `nix-alert` and `nix-integration`
# differ only in what their symptom IS -- a receipt and the operator's log, an
# alert payload plus its routing and the skill's duties for an alert, or a named
# integration with the skill's example error as its default -- and all three of
# those are tier 1. A difference decided in ordinary Haskell over an input
# changes a define and an argv, never a question and never a path, so three of
# the nixos skill's triggers price the same to the digit.
#
# Eight paths each: the first build's verdict has three arms, and one of those
# arms carries a two-trip gate with two endings. The ceiling is the working arm:
# baseline build 1 + diagnosis 1 + repair act 1 + three gate checks and two
# repair proposals 5 + report 1 = 9. Nothing activates on any path, so the
# skill's post-activation confirmations are endings' words, not questions.
pin nix-rebuild         branch        8       9
pin nix-alert           branch        8       9
pin nix-integration     branch        8       9

# Services on the host (`Workflows.Service`). `service-install`'s minFold of 2 is
# the number worth reading first: the consent file is absent, so the run asks the
# owner for his go-ahead and ends, having changed nothing. Its 24 is the other end
# of the same branch -- the consent flag 1 + the shape question 1 + nine
# obligations at two questions each 18 + the owner's answer that his approved
# activation has landed 1 + two health receipts 2 + the report 1. Five paths:
# no consent, not activated, not running, not answering, installed. The fifth
# path and the 24th consultation are that owner question, added when the row
# stopped testing a service nothing had built or activated (it was 4 and 23).
#
# `service-remove` is the tree's exemplar of structural read-only, and its numbers
# say so: twelve of its fifteen minimum consultations are questions asked at `text`,
# which have no write authority at all, and the single node in the program that can
# write anything is told to write a script and not to run it -- an instruction,
# since that acting turn's tool calls are granted.
pin service-install     branch        5      24
pin service-remove      branch        6      19

# ---------------------------------------------------------------------------
# Wave 4, second half — the specialists (`doc/design.md` §8)
# ---------------------------------------------------------------------------
#
# Two rows, two programs, no rungs, and what they have in common is the wave's
# closing claim: each one's HUMAN-GATED CHARACTER IS A TYPE. `expense` and
# `qanda` put the owner in binding position, so their expensive arms are
# unreachable without his answer.
#
# Both carry a three-way loop, and that is where their paths come from:
# `Workflows.Escalation`'s arithmetic replicates the tail 2n+1 times in the plan,
# so at `atMost 2` with three endings the loops alone are 15 paths rather than 3.
# The number to read is the CEILING, which is small on both.

# The expense report (`Workflows.ExpenseReport`). Seventeen paths, which is the
# `comments` count exactly and for the same reason -- a three-way loop under a
# branch -- and the branch is the level-up: the extraction's own `REVIEW` flag,
# read for nothing, chooses between a bounded revision with the owner in binding
# position and a single yes/no. Four of its six endings build NOTHING, and the two
# that build are both behind his answer.
pin expense             branch       17      10

# The decision walkthrough (`Workflows.Qanda`), the decide skill as a program.
# Sixteen paths: the skill's "Do you have decisions that you need from me? If
# so, ..." is a free decider over the briefing (`noOpenDecisions`), whose
# nothing-to-decide arm asks the owner nothing -- one path, and the minFold of 3:
# the briefing, then the record's support audit and its act. The other arm is
# the three-way loop, 5 x 3 = 15. The ceiling is unmoved at 8: the briefing, at
# most three answers and two folds (one decision put per round), then the audit
# and the act -- 1 + 5 + 2. The skill has no named input and no bound; this row
# is its ask with an agenda, a bound, and an ending for a person who walks away.
pin qanda               branch       16       8

# ---------------------------------------------------------------------------
# Wave 5 — the long ones (`doc/design.md` §8)
# ---------------------------------------------------------------------------
#
# Nine rows, eight programs. §8 put `denote`, the three translation directions
# and `nodered` in this wave, and what those share is that each transplants a
# whole PROCEDURE rather than a rubric; `taskmaster`, `resolve`, `autoresearch`
# and `system-baseline` are in no wave of §8 and are filed here, ahead of the
# wave's last rows. Their paths are dominated by two things: the
# free deciders that give a procedure its endings, and `Workflows.Escalation`'s
# 2n+1 replication wherever a phase has a reviewer that may decline.

# Denotational design (`Workflows.DenotationalDesign`). Seventeen paths and a ceiling of 18,
# and the two numbers to read together are the minFold of 2 and the path count.
# The 2 is the admission test answering no -- one flag and one report, for a
# subject the method should not be applied to, which is the cheapest correct
# answer this program has and the one `## When to use, and when not` is written
# to produce. The 3 is a retrofit whose own defect inventory says to start over,
# which the skill calls a SUCCESSFUL retrofit and which costs one phase.
#
# The seventeen are `Workflows.Escalation`'s arithmetic over three report arms
# (5 x 3 = 15) plus those two early endings. The ceiling is small for a
# ten-phase design method because the phases are a CHAIN and not ten loops:
# `doc/design.md` §7.4 row 6 sketches ten `revisingOn` triples, which would be
# 5^10 paths, and the module header records the departure and what it costs.
pin denote              branch       17      18

# The Persian and Spanish rows retain their existing shapes. English implements
# the complete translate-tool procedure: two mandatory six-seat text panels per
# section, hidden-source back-translations, validated artifacts and a text result.
# Its 64-section ceiling includes deterministic tool requests. A normal section
# uses 19 model consultations; the separate native-flow test verifies that count.
pin translate           branch       15      23
pin translate-en        branch      129    3205
pin translate-es        pipeline      1       2

# Flows on the owner's own host (`Workflows.NodeRed`). Priced, like every row
# here, at the empty invocation -- which names no node, and since 2026-11-17
# that is decided in Haskell: an empty or malformed `node` is no node at all,
# so the event-log query and the never-fired classification are not in the
# program (they were, over a placeholder id whose zero rows read as "never
# fired"). Three paths, and a NARROW range: 13 to 15. That is what a program looks like when almost nothing in it is a
# judgment -- three receipts, one fetched tab, six seats, one edit, one
# validator, one put and one refetch -- and the two consultations of spread
# are the put and the confirming refetch, which only the arm that validated
# reaches.
#
# The three endings are the validator's three tags: put (saying no node was
# named, so nothing is claimed about firing), not put because the envelope did
# not validate, and not put because the validator did not run. Two of the
# three write nothing. `wf cost nodered --input-arg node=<id>` prices the
# other shape: the event-log receipt and the row-count branch make it four
# paths, 14 to 16.
#
# 4 -> 3 paths and 17 -> 15 on 2026-11-17: the node above (one receipt and the
# row-count branch), and the staging act, which is gone -- the validator now
# reads the edited envelope on standard input, the same words the put sends,
# so the bytes validated are the bytes put and no file stands between them.
pin nodered             branch        3      15

# Pinned evidence to a deterministic design report (`Workflows.Taskmaster`). Four
# nested one-repair revisions yield 46 complete/exhausted paths and a finite
# ceiling of 22. `--scripted` proves the Program shape but executes no command;
# `ci/taskmaster.sh` separately runs every schema gate, one repair and exhaustion.
pin taskmaster           branch       46      22

# The standalone resolution (`Workflows.Git.Resolve`), `skills/resolve` as a
# row: the same `resolveFn` both `stack` rungs call, for an operation the
# operator started and that stopped on a conflict. Five paths, and the 1 is the
# number to read first: `git ls-files --unmerged` empty, read by a free decider,
# ends the run having asked no model. The other four paths all cost 8 — the
# conflict list, the conflict diff, the doctrine, the resolving act, the marker
# sweep, the second conflict list, the staged list and the report — because all
# three closing receipts are taken before the first branch. A sixth path would
# be a fifth way to end, which is a design decision.
pin resolve             branch        5       8

# Controlled experiments (`Workflows.Autoresearch`). Four precondition endings
# -- a dirty tree; the contract gate (an empty `objective=`, `evaluate=` or
# `mutable=`, whose gate is then `false`, or an untracked mutable path); a red
# baseline; a baseline that exited 0 and wrote no score (a free test of its
# score receipt) -- then experiment one's six endings. A scope rejection closes
# the run; the other five (failed, recheck failed, kept, reverted,
# inconclusive) each enter experiment two, whose six endings all close it:
# 4 + 1 + 5 x 6 = 35 paths. The ceiling is the longest path: eight
# consultations before the first candidate (clean-start receipt, contract gate,
# output directory, score reset, baseline, revision, baseline score, protocol),
# sixteen in experiment one's reverting arms (hypothesis, change, diff, reset,
# join, scope, evaluation, score, recheck, score, judge, join, saved patch,
# restore, clean, record) and eighteen in experiment two's (the same fifteen,
# then the close's staged diff, tree and package): 8 + 16 + 18 = 42. The floor,
# 2, is the dirty tree. Most of those consultations are commands, not models.
# Two experiments is the design: a third would multiply the continuing arms by
# six again.
#
# 34 -> 35 paths and 38 -> 42 on 2026-11-17: the unscored-baseline ending (+1
# path, no consultation: the test is free), and the candidate's `git diff` and
# its join onto the evidence (+2 per experiment), which is how the judge sees
# the hypothesis and the diff the skill's step 4 asks it to confirm. A scope
# rejection's arm also takes a second `git status` and a join (+2) to name the
# edits it leaves in place, which moves no ceiling.
#   fold distribution: 2, 3, 6, 8, 22, 32, 33, 34 (x2), 35 (x3), 36 (x2),
#                      37 (x6), 38 (x3), 39 (x4), 40 (x4), 42 (x4)
pin autoresearch        branch       35      42

# A machine's read-only baseline (`Workflows.SystemBaseline`), from
# `skills/system-analysis/SKILL.md` steps 1-2. It contains no `act` at all, so
# `wf plan system-baseline --raw` is the evidence that it cannot remediate.
#
# The arithmetic. Seven low-volume probe receipts in one panel, the CPU sample,
# and the triage reading make nine on every path; the free decider over the
# triage's last line costs nothing and splits the program in two, and only the
# EXTEND arm takes the longer `top` sample (+1). Each arm then asks the
# diagnosis and the sourcing audit (+2), and the audit's verdict splits it three
# ways, each ending in one writer question through `baselineReportFn` (+1):
#
#   short arm      7 + 1 + 1     + 2 + 1 = 12   (x3 endings)
#   extended arm   7 + 1 + 1 + 1 + 2 + 1 = 13   (x3 endings)
#
# so 2 x 3 = 6 paths and a ceiling of 13. A probe added to the panel moves both
# folds by one, which is a Tuesday; a fourth ending is a design decision.
pin system-baseline     branch        6      13

# ---------------------------------------------------------------------------
# Wave 5's last row — the top of the loop (`doc/design.md` §8)
# ---------------------------------------------------------------------------
#
# Three rows: `refocus`, which both loops call before each work round, and the
# two loops themselves.
#
# Refocus is one UTC receipt and one goal/scope assessment, returned as text.
pin refocus             pipeline      1       2

# Both Wiggum variants call refocus before each work round. Two extra
# consultations per round add four to the longest paths and add no branch.
# The failed-independence and failed-baseline endings still cost 2 and 3.
#
# The currency step had TWO exit-code postconditions after the skills
# alignment of 2026-11: `git diff --check` (a marker survived -> the conflict
# terminal) and then `git merge-base --is-ancestor <base> HEAD` (the branch is
# not current -> the not-current terminal). `resources/git.md` tells the step
# to ABORT a rebase whose conflict would need a guess, and an aborted rebase
# leaves a clean tree that the first check passes; the second is what catches
# it. On 2026-11-17 a THIRD went between them: `git symbolic-ref HEAD` (HEAD
# detached -> the stopped terminal). A rebase stopped partway whose conflicted
# paths were `git add`ed, markers and all, passes `git diff --check` (the
# index matches the tree) and passes the ancestry check (the detached HEAD is
# already on the new base); reproduced in a scratch repository, only
# `symbolic-ref` fails it. So each of the two round-count arms gains one
# terminal (36 -> 38 paths): the stopped terminal costs its conflict sibling
# plus the flag (14 on the one-round arm, 21 on the two-round arm), the
# not-current terminals move by one (14 -> 15, 21 -> 22), and every path that
# reaches the checkpoint pays the flag once more (ceiling 49 -> 50).
pin wiggum              branch       38      50

# Duet buys the same refocus checks plus its seven-consultation partner review
# -- `heavy-review`'s five passes on the partner's pane, the publish act and its
# `find` listing -- once on the two-round arm. Its path count and minimum match
# wiggum's, and the postconditions above move it the same way: the ancestry
# check took it 34 -> 36 paths and 55 -> 56, the on-branch check 36 -> 38
# paths and 56 -> 57. Current full fold distributions:
#   wiggum       2, 3, 13, 14, 15, 20, 21, 22, 39 (x6), 41 (x6), 43 (x3), 46 (x6), 48 (x6), 50 (x3)
#   wiggum-duet  2, 3, 13, 14, 15, 27, 28, 29, 39 (x6), 41 (x6), 43 (x3), 53 (x6), 55 (x6), 57 (x3)
# The partner's seats are `review-heavy`'s default roster, so a pass added to
# `heavy-review` raises this ceiling by one and requires an explicit change to
# that budget here.
pin wiggum-duet         branch       38      57

# ---------------------------------------------------------------------------
# The binary, resolved once
# ---------------------------------------------------------------------------
#
# `cabal list-bin` and not `cabal run`, for the reason `wf` must be a real binary
# on PATH: every `running` party's argv executes in the process's working
# directory, and `cabal run` may move it. A gate that ran the toolbox from
# somewhere else would be answering `git diff` about another repository.

cabal build all > "$work/build" 2>&1 \
  || { echo "ci/workflows: the build failed:" >&2; cat "$work/build" >&2; exit 1; }

# Zero warnings is part of the gate: a warning nobody can fix is a warning
# everybody learns to scroll past.
#
# The pattern is GHC's own — `FILE:LINE:COL: warning:` — and deliberately not a
# search for the word. cabal writes `Warning: The package list for
# 'hackage.haskell.org' is 30 days old` on a machine that has not run
# `cabal update` recently, which is a fact about the index and not about this
# code; a gate that went red for it would be turned off within the week.
if grep -qE "^[^[:space:]].*:[0-9]+:[0-9]+: warning:" "$work/build"; then
  echo "ci/workflows: the build warned:" >&2
  grep -nE "^[^[:space:]].*:[0-9]+:[0-9]+: warning:" -A6 "$work/build" >&2
  failures=$((failures + 1))
fi

wf=$(cabal list-bin exe:wf 2>/dev/null | tail -1)
[ -x "$wf" ] || { echo "ci/workflows: no wf binary: '$wf'" >&2; exit 1; }

# ---------------------------------------------------------------------------
# The registry, read from the binary
# ---------------------------------------------------------------------------

"$wf" list > "$work/list" 2>&1
registered=$(sed -n 's/^  \([^ ][^ ]*\) .*/\1/p' "$work/list")
[ -n "$registered" ] || {
  echo "ci/workflows: could not read the registry: $(cat "$work/list")" >&2
  exit 1
}

for n in $registered; do
  [ -n "${pinLevel[$n]+set}" ] \
    || bad "$n" registry "a pinned row" "registered, and pinned nowhere in ci/workflows.sh"
done
for n in "${names[@]}"; do
  echo "$registered" | grep -qx "$n" \
    || bad "$n" registry "a registered workflow" "pinned here, and registered nowhere"
done

# ---------------------------------------------------------------------------
# The pin rosters `judgeIsElsewhere` is given, held to the program's own answer
# ---------------------------------------------------------------------------
#
# `Workflows.Deciders.judgeIsElsewhere` compares the judge's backend against the
# backend of every pin the WORK reaches, and the list of those pins is STATIC —
# `Workflows.Parties.ladderPins`, and `routablePins` less the judge's own at
# `Workflows.WiggumDuet.duetWorkPins`. It has to be static: the gate is tier 1 and runs
# before the `Program` exists, so it cannot ask the program. That makes the list
# the one part of the gate that could rot silently — a rung added to the ladder
# and not to the list would be a name the judge is never compared against, which
# is a hole shaped exactly like the one this check exists to keep shut.
#
# So it is checked from OUTSIDE the source, against `pinnedModels` — the primaries
# and their spares off the built program's own served chains, published by
# `list --json` under `pins`, which is also exactly the set `--route` will accept.
# A name in one and not the other fails here.
"$wf" list --json > "$work/list.json" 2>&1

# Bare `wf` is the usage on stderr under exit 1; `--help` is the same payload
# on stdout under exit 0. The human catalog is complete, ordered, and bounded;
# the machine catalog keeps the full prose.
"$wf" --help > "$work/usage.out" 2> "$work/usage.err"
code=$?
[ "$code" = 0 ] || bad "--help" "exit" 0 "$code"
[ -s "$work/usage.out" ] || bad "--help" "stdout" "the usage" "empty"
[ ! -s "$work/usage.err" ] \
  || bad "--help" "stderr" "empty" "$(head -1 "$work/usage.err")"

"$wf" > "$work/usage.bare.out" 2> "$work/usage.bare.err"
code=$?
[ "$code" = 1 ] || bad "bare wf" "exit" 1 "$code"
[ ! -s "$work/usage.bare.out" ] \
  || bad "bare wf" "stdout" "empty" "$(head -1 "$work/usage.bare.out")"
[ -s "$work/usage.bare.err" ] || bad "bare wf" "stderr" "the usage" "empty"
sed '1s/^wf: //' "$work/usage.bare.err" > "$work/usage.bare"
cmp -s "$work/usage.bare" "$work/usage.out" \
  || bad "bare wf" "usage payload" "the --help bytes" "different"

usage_registered=$(sed -n \
  '/^  <workflow> is one of:$/,/^$/s/^  \([^ ][^ ]*\)  .*/\1/p' \
  "$work/usage.out")
[ "$usage_registered" = "$registered" ] \
  || bad wf "usage catalog names" "$registered" "$usage_registered"
while read -r n; do
  [ -n "$n" ] || continue
  doc=$(sed -n "/^  <workflow> is one of:$/,/^$/s/^  $n  *//p" "$work/usage.out")
  [ -n "$doc" ] || bad "$n" "usage summary" "one line" "empty"
done <<< "$usage_registered"
too_wide=$(awk 'length($0) > 80 { print NR ":" length($0); exit }' "$work/usage.out")
[ -z "$too_wide" ] || bad wf "usage line width" "at most 80" "$too_wide"

# A row whose `wf list` blurb is far over 80 characters, so its usage line
# must be cut: `nodered`, at 151. It stood at `retest-categorical` until that
# row was retired; any row over 80 exercises the same property.
full_blurb=$(sed -n 's/^  nodered  *//p' "$work/list")
# Split only at top-level row boundaries. `capabilities` is now a nested object
# between `blurb` and `name`, so splitting at every `{` loses the blurb before
# the line on which the name appears.
json_blurb=$(
  sed 's/},{"askNodes"/\n{"askNodes"/g' < "$work/list.json" \
    | grep '"name":"nodered"' \
    | sed -n 's/.*"blurb":"\([^"]*\)".*/\1/p'
)
[ "$json_blurb" = "$full_blurb" ] \
  || bad nodered "JSON blurb" "$full_blurb" "$json_blurb"
[ "${#json_blurb}" -gt 80 ] \
  || bad nodered "JSON blurb length" "more than 80" "${#json_blurb}"
usage_blurb=$(sed -n \
  '/^  <workflow> is one of:$/,/^$/s/^  nodered  *//p' \
  "$work/usage.out")
case "$usage_blurb" in
  *…) ;;
  *) bad nodered "usage summary" "a deterministic ellipsis" "$usage_blurb" ;;
esac

# The `pins` array of one row, comma-separated, in `pinnedModels`' own sorted
# order. Python's standard JSON parser survives nested descriptor-v2 input
# objects without adding a package dependency.
pinsOf() {
  python3 - "$work/list.json" "$1" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    rows = json.load(stream)
row = next(row for row in rows if row["name"] == sys.argv[2])
print(",".join(row["pins"]))
PY
}

# `Workflows.Parties.routablePins` — the four ladder rungs and the two pins.
duetPins="fable,gemini-3.1-pro-preview,gpt-5.5-pro,opus,partner,worker"
# `Workflows.Parties.ladderPins` — this row pins no pane, so the rungs are all of
# it, and `opus` among them is BOTH its judge's pin and its round account's.
wiggumPins="fable,gemini-3.1-pro-preview,gpt-5.5-pro,opus"

got=$(pinsOf wiggum-duet)
[ "$got" = "$duetPins" ] \
  || bad wiggum-duet "routablePins against the program's pins" "$duetPins" "$got"
got=$(pinsOf wiggum)
if [ "$got" = "$wiggumPins" ]; then
  note "the gate's pin rosters match the programs': 6 at wiggum-duet, 4 at wiggum"
else
  bad wiggum "ladderPins against the program's pins" "$wiggumPins" "$got"
fi
translationPins="translate-en,translate-en-back,translate-en-verify"
got=$(pinsOf translate-en)
[ "$got" = "$translationPins" ] \
  || bad translate-en "dedicated translation profiles" "$translationPins" "$got"

# Every row's one line, because `wf list` is what an operator browses and a blank
# line is a row nobody can choose.
while read -r n; do
  [ -n "$n" ] || continue
  doc=$(sed -n "s/^  $n  *//p" "$work/list")
  [ -n "$doc" ] || bad "$n" blurb "one line" "empty"
done <<< "$registered"

# ---------------------------------------------------------------------------
# No row's name is a verb
# ---------------------------------------------------------------------------
#
# `Agentic.Cli`'s parse order decides a verb in head position BEFORE a row name
# is ever looked up, so a row named `plan` would not be ambiguous — it would be
# unreachable by name, which is exactly the kind of thing a gate should shout
# about rather than a thing to discover. Checked against the real registry, not
# against a literal transcribed from it.
while read -r n; do
  [ -n "$n" ] || continue
  case "$n" in
    list | plan | cost | run | help)
      bad "$n" "the reserved verbs" "a name that is not a verb" "$n"
      ;;
  esac
done <<< "$registered"

# ---------------------------------------------------------------------------
# Every row's page
# ---------------------------------------------------------------------------
#
# `wf help <row>` is HALF COMPUTED AND HALF AUTHORED, and this block holds the
# authored half to the shape `doc/research/help-design.md` §3 specifies while
# leaving the computed half to the pins above. Eight things, per row:
#
#   1. `help NAME` exits 0 and says something.
#   2. `NAME --help` — the owner's own spelling, and the ruling's — is BYTE
#      IDENTICAL to it. Two spellings, one renderer, one thing to keep true.
#   3. The body carries the four headings a page is made of. A page missing
#      `**Transport.**` is a page that does not answer the question the ruling
#      asked ("which arguments and patterns would be useful").
#   4. Every declared input is named in the body as `` `name` ``, and no
#      `--input-arg X=` or `--input-file X=` in the body names an X the row does
#      not declare. THAT is the check that catches a renamed input against a
#      stale page, in the direction that actually happens.
#   5. Two fenced blocks at least: the first is a live line and must NOT carry
#      `--scripted`, the last is the rehearsal and must begin exactly
#      `wf run NAME --scripted`. The guard is not decorative — a live line
#      pasted into a rehearsal block is what a reader would copy.
#   6. The body restates NO price. `minFold`, `maxFold` and `over N paths` are
#      the header's, computed from the same `Facts` the pins above read, and a
#      hand-copied number in the prose could only ever disagree with them; and
#      no page claims a place in the table's PRICE ORDER, which is the same
#      defect written in words instead of digits.
#   7. THE PRINTED LIVE LINE PARSES, AND NAMES ONE TRANSPORT. Run against a row
#      name no registry holds, so it stops at the registry lookup — see
#      `targetCheck`.
#   8. THE PRINTED REHEARSAL RUNS. Not `inputsFor`'s spelling of it: the printed
#      one, word for word, at exit 0 — and its input names are still compared
#      against `list --json`'s `inputs`, because a rehearsal can run green while
#      naming the wrong things.
#
# WHY 7 AND 8 ARE BOTH HERE. A page is a thing a reader PASTES, so the evidence
# that has to exist is that the bytes on it work — not that a command spelled
# elsewhere in this file works. Held to `inputsFor`, a page could print any
# transport at all and stay green: that is how `account-halt` came to print
# `--session "$PANE" --scratch "$PWD"`, which the CLI refuses, for as long as it
# did.

# Input names in declaration order. Descriptor v1 used strings; v2 records
# each name and source. Accept both while the runner catalogue is upgraded.
inputsOf() {
  python3 - "$work/list.json" "$1" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as stream:
    rows = json.load(stream)
row = next(row for row in rows if row["name"] == sys.argv[2])
print(",".join(value if isinstance(value, str) else value["name"] for value in row["inputs"]))
PY
}

# The authored half of a page: everything below the computed header and above
# the footer. Both ends are `Agentic.Cli`'s and neither is a row's, so neither
# may be held to a row's rules.
helpBody() { sed -e '1,/^  pins /d' -e '/^  wf --help lists the flags/,$d' "$1"; }

# The nth fenced `sh` block of a body, whole — continuation lines included,
# because a rehearsal that wraps is still one command line.
fenceAt() { tail -n +"$(($2 + 1))" "$1" | sed -n '1,/^```$/p' | sed '$d'; }

# A fenced block as ONE line: the trailing backslashes dropped and the newlines
# closed up, which is what the shell does with a continuation and therefore what
# a reader who pasted the block would get.
oneLine() { fenceAt "$1" "$2" | sed -e 's/[[:space:]]*\\$//' | tr '\n' ' '; }

# A row name no registry holds, and the three pane ids the pages spell.
#
# The panes are set because a page's live line is written for an operator who
# HAS two panes — `--route "partner=deck:$PANE_R"` against an unset variable is
# `deck:` and refuses for a reason that is about this gate's environment rather
# than about the page. Standing in as that operator is the point.
sentinel="ci-no-such-row-and-never-will-be"
export PANE=ci-pane PANE_R=ci-pane-reviewer PANE_W=ci-pane-work

if echo "$registered" | grep -qx "$sentinel"; then
  # Not a `bad`: if this name were ever registered the check below would RUN a
  # row live, which is the one thing no gate here may do by accident.
  echo "ci/workflows: '$sentinel' is a registered row; pick another sentinel" >&2
  exit 1
fi

# THE PRINTED LIVE LINE, RUN — against the sentinel name, so that it stops.
#
# `Agentic.Cli.parseCommand` chooses the run's TARGET while it is still parsing:
# `chooseTarget` decides which of the three transports a combination of flags
# names, and refuses every combination that names two — `--scratch` under
# `--session`, `--adapter` under a deck run, `--scripted` beside either. Only
# after that does the command look the row up. So a live line typed with a name
# no registry holds is driven through every one of those refusals and then stops
# at `no workflow named`, having started no adapter, opened no session and spent
# nothing.
#
# That is the whole check: a line that could not run refuses in the TRANSPORT's
# words, and a line that could refuses in the registry's. Appending `--json`
# instead was considered and does not work — `--json` is refused by the option
# loop, several arms before `chooseTarget` is reached, so it passes a line the
# CLI would refuse.
#
# `eval`, because the page is quoted the way a command line is (`--scratch
# "$PWD"`, `--input-arg trip='Boston, June 2026'`) and word-splitting would tear
# those apart. Two things are done to the line first, and both are the
# difference between reading a command line's SHAPE and obeying it.
#
#   * EVERY COMMAND SUBSTITUTION IS REPLACED BY A PLACEHOLDER. Four pages spell
#     a value as one — `--input-arg tree="$(git add -A && git write-tree)"` is
#     the commit family's, and running it would stage this gate's own working
#     tree. A substitution is a hole the reader fills, not part of the line's
#     shape, and what is under test here is which transport the FLAGS name.
#   * WHAT IS LEFT MUST BE A PLAIN COMMAND LINE. After the holes are out, a
#     page carrying a `;`, a pipe, a redirect or a backtick is a page this gate
#     fails rather than executes.
targetCheck() {
  local n="$1" line="$2" rest out code

  line=$(printf '%s' "$line" | sed -e 's/\$([^)]*)/SUBSTITUTION/g' -e 's/`[^`]*`/SUBSTITUTION/g')

  case "$line" in
    *';'* | *'|'* | *'&'* | *'`'* | *'$('* | *'>'* | *'<'*)
      bad "$n" "the page's live line" "a plain command line" "it carries a shell metacharacter"
      return
      ;;
  esac

  rest=${line#wf run $n }
  out=$(eval "$(printf '%q' "$wf") run $(printf '%q' "$sentinel") $rest +RTS -N8 -RTS" < /dev/null 2>&1)
  code=$?

  if [ "$code" != 1 ]; then
    bad "$n" "the page's live line, parsed" "exit 1 at the registry" "$code"
    echo "  $line" >&2
    echo "  $out" | head -3 >&2
  elif ! echo "$out" | grep -q "no workflow named"; then
    # It got as far as a transport refusal, which means the flags on the page
    # do not name a transport this CLI will take. The refusal says which.
    bad "$n" "the page's live line" "a transport the CLI takes" "$(echo "$out" | head -1)"
    echo "  $line" >&2
  fi

  # THE ONE FLAG ON THE LINE THAT IS THE ROW'S AND NOT THE TRANSPORT'S.
  # `--require-pinned` refuses the program unless every model ask names the
  # model that serves it, and whether it does is a fact about THIS row — which
  # is exactly what the sentinel above cannot see, because it stops before the
  # row is looked up. `plan` is the verb that answers it: same check, before
  # anything is printed, started or spent. A page that prints the flag against a
  # row that cannot satisfy it prints a line that does not run, which is the
  # defect this whole block is about, wearing a different flag.
  case "$line" in
    *--require-pinned*)
      "$wf" plan "$n" --require-pinned > /dev/null 2>&1 \
        || bad "$n" "the page's live line" "--require-pinned, which this row satisfies" "the program is refused under it"
      ;;
  esac
}

helpCheck() {
  local n="$1" page="$work/$1.help" alt="$work/$1.help.alt" body="$work/$1.helpbody"
  local code declared given fences first last firstLine lastLine want got
  local -a rehearsal

  "$wf" help "$n" > "$page" 2>&1
  code=$?
  [ "$code" = 0 ] || { bad "$n" "help exit" 0 "$code"; return; }
  [ -s "$page" ] || { bad "$n" "help" "a page" "empty"; return; }

  # The ruling's own spelling, and the verb-first one, are one renderer.
  "$wf" "$n" --help > "$alt" 2>&1
  cmp -s "$page" "$alt" \
    || bad "$n" "help NAME against NAME --help" "byte-identical" "they differ"

  helpBody "$page" > "$body"
  for want in '\*\*Inputs\.\*\*' '\*\*Transport\.\*\*' '\*\*Rehearsal\.\*\*' '\*\*Caveats\.\*\*'; do
    grep -q "$want" "$body" \
      || bad "$n" "the page's sections" "$(echo "$want" | tr -d '\\')" "absent"
  done

  # A price is the header's to state. `over N path` is spelled as the summary
  # spells it, so a body that quoted the line would be caught by any of three.
  for want in minFold maxFold; do
    grep -q "$want" "$body" \
      && bad "$n" "the page's prose" "no price restated" "it names $want"
  done
  grep -qE ' over [0-9]+ path' "$body" \
    && bad "$n" "the page's prose" "no price restated" "it names a path count"

  # And no page claims a rank in the table's price order. "the cheapest ending"
  # is a claim about THIS row's own paths and is fine — the header's two bounds
  # are exactly that claim's evidence. "the cheapest command in the toolbox" is
  # a claim about every other row, nothing in the header can check it,
  # and re-pricing any one of them falsifies it silently. That is a hand-copied
  # price with the digits left out, so it is banned where the digits are.
  grep -qiE '(cheapest|costliest|priciest|dearest|most expensive)[^.]*(in the (toolbox|table)|of the (forty-one|forty-two|forty-five|forty-six|seventy-two|seventy-three|seventy-four|rows)|of any (row|workflow)|registered row)' "$body" \
    && bad "$n" "the page's prose" "no rank in the price order" "a superlative across the table"
  grep -qiE "(toolbox|table)'s [a-z]* ?(cheapest|costliest|priciest|dearest|most expensive)" "$body" \
    && bad "$n" "the page's prose" "no rank in the price order" "a superlative across the table"

  # Every declared input named, and no flag naming an input that is not one.
  declared=$(inputsOf "$n" | tr ',' ' ')
  for want in $declared; do
    grep -q '`'"$want"'`' "$body" \
      || bad "$n" "the page's inputs" "\`$want\` named in the prose" "absent"
  done
  given=$(grep -oE -- '--input-(arg|file) [A-Za-z0-9_]+=' "$body" \
            | sed -e 's/^--input-[a-z]* //' -e 's/=$//' | sort -u)
  for got in $given; do
    echo " $declared " | grep -q " $got " \
      || bad "$n" "the page's flags" "only declared inputs" "--input-… $got="
  done

  # Two blocks: a live line, then the rehearsal. The order is the page's, and
  # the guard on the last one is what keeps a live command out of a block a
  # reader is invited to paste.
  fences=$(grep -c '^```sh$' "$body")
  if [ "$fences" -lt 2 ]; then
    bad "$n" "the page's blocks" "at least 2" "$fences"
    return
  fi
  first=$(grep -n '^```sh$' "$body" | head -1 | cut -d: -f1)
  last=$(grep -n '^```sh$' "$body" | tail -1 | cut -d: -f1)
  firstLine=$(fenceAt "$body" "$first" | head -1)
  lastLine=$(fenceAt "$body" "$last" | head -1)

  case "$firstLine" in
    "wf run $n "*) ;;
    *) bad "$n" "the page's live line" "wf run $n …" "$firstLine" ;;
  esac
  case "$firstLine" in
    *--scripted*) bad "$n" "the page's live line" "a live transport" "--scripted" ;;
  esac
  case "$lastLine" in
    "wf run $n --scripted"*) ;;
    *) bad "$n" "the page's rehearsal" "wf run $n --scripted …" "$lastLine" ;;
  esac

  # The live line, driven through `chooseTarget` and stopped at the registry.
  targetCheck "$n" "$(oneLine "$body" "$first")"

  # The rehearsal names exactly the row's inputs, each `--input-arg NAME=` and
  # empty — and then it is RUN, as printed. `inputsFor` above spells the same
  # command for the same row, and for a while that was taken as reason enough
  # not to run this one; but `inputsFor` is a table in this file and the
  # rehearsal is bytes on a page, and the whole claim a page makes is that its
  # bytes work. The naming check stays beside the run, because a rehearsal can
  # be green and still name the wrong inputs.
  fenceAt "$body" "$last" | grep -q -- '--input-file' \
    && bad "$n" "the page's rehearsal" "--input-arg NAME= for every input" "--input-file"
  fenceAt "$body" "$last" | grep -qE -- '--input-arg [A-Za-z0-9_]+=[^ \\]' \
    && bad "$n" "the page's rehearsal" "every input empty" "a value"
  want=$(echo "$declared" | tr ' ' '\n' | grep -v '^$' | sort -u | tr '\n' ' ')
  got=$(fenceAt "$body" "$last" \
          | grep -oE -- '--input-(arg|file) [A-Za-z0-9_]+=' \
          | sed -e 's/^--input-[a-z]* //' -e 's/=$//' | sort -u | tr '\n' ' ')
  [ "$want" = "$got" ] \
    || bad "$n" "the page's rehearsal inputs" "$want" "$got"

  # Run it. Every value is empty and there is no `--input-file` — both asserted
  # just above — so the printed block splits into words on whitespace and no
  # `eval` is wanted here: unlike the live line, this one carries no quoting to
  # preserve. stdin is /dev/null, for the reason the priced run has it: a
  # scripted run asks nobody, and this is what makes that a fact.
  read -r -a rehearsal <<< "$(oneLine "$body" "$last")"
  "$wf" "${rehearsal[@]:1}" < /dev/null > "$work/$n.rehearsal" 2>&1
  code=$?
  [ "$code" = 0 ] || {
    bad "$n" "the page's rehearsal, run as printed" "exit 0" "$code"
    tail -5 "$work/$n.rehearsal" >&2
  }
}

# ---------------------------------------------------------------------------
# Every row, field by field
# ---------------------------------------------------------------------------

# The value on a `  <label>   <value>` line, or the empty string.
field() { sed -n "s/^  *$2  *//p" "$1" | head -1; }

for n in "${names[@]}"; do
  inputsFor "$n"

  "$wf" plan "$n" > "$work/$n.plan" 2>&1
  code=$?
  [ "$code" = 0 ] || bad "$n" "plan exit" 0 "$code"

  got_level=$(field "$work/$n.plan" level)
  [ "$got_level" = "${pinLevel[$n]}" ] || bad "$n" level "${pinLevel[$n]}" "$got_level"

  # `paths` and `maxFold` both come off the one cost summary line, which `plan`
  # and `cost` share so the two verbs cannot disagree about them.
  summary=$(field "$work/$n.plan" cost)
  got_paths=$(echo "$summary" | sed -n 's/.*over \([0-9][0-9]*\) path.*/\1/p')
  [ "$got_paths" = "${pinPaths[$n]}" ] || bad "$n" paths "${pinPaths[$n]}" "$got_paths"

  "$wf" cost "$n" > "$work/$n.cost" 2>&1
  code=$?
  [ "$code" = 0 ] || bad "$n" "cost exit" 0 "$code"

  got_max=$(field "$work/$n.cost" costSummary | sed -n 's/.*maxFold \([0-9][0-9]*\).*/\1/p')
  if [ -z "$got_max" ]; then
    bad "$n" costMax "a number" "no maxFold on the costSummary line"
  elif [ "$got_max" -gt "${pinCeiling[$n]}" ]; then
    bad "$n" costMax "at most ${pinCeiling[$n]}" "$got_max"
  fi

  # stdin is /dev/null: a scripted run asks nobody, and this is what makes that a
  # fact rather than a hope.
  "$wf" run "$n" --scripted "${ins[@]}" +RTS -N8 -RTS < /dev/null > "$work/$n.run" 2>&1
  code=$?
  [ "$code" = 0 ] || {
    bad "$n" "run --scripted exit" 0 "$code"
    tail -20 "$work/$n.run" >&2
  }

  helpCheck "$n"

  note "$n: ${pinLevel[$n]}, ${got_paths} path(s), costMax $got_max of ${pinCeiling[$n]}; scripted exit $code"
done

# `hello-world` is the result-channel regression: the translation must be the
# final text result, not merely the last trace event followed by unit.
grep -q '^    result  *text$' "$work/hello-world.run" \
  || bad hello-world "final result" "a text result block" "absent"
grep -q '¡Hola, mundo!' "$work/hello-world.run" \
  || bad hello-world "final result value" "the canned Spanish translation" "absent"
grep -q '^    answer  *()' "$work/hello-world.run" \
  && bad hello-world "final result" "not unit" "answer ()"

# Capture ordered native traces, including real translation tools with fixture models.
if ! cabal test refocus-flow translate-en-flow --test-show-details=direct; then
  bad native-flows "checkpoint and translation data flow" "passing interpreter tests" "failed"
fi
if ! python3 test/translate_en_stage_test.py; then
  bad translate-en "document and response integrity" "passing helper tests" "failed"
fi
grep -q '^    result  *text$' "$work/translate-en.run" \
  || bad translate-en "final result" "a text result block" "absent"

note "help: ${#names[@]} page(s) checked — sections, both spellings, no price restated, and both printed command lines run"

# ---------------------------------------------------------------------------
# The `Agentic.Cli` contract
# ---------------------------------------------------------------------------
#
# This binary serves ITS OWN table under ITS OWN noun. `Agentic.Cli` is one
# function in agent-cat and both registries call it, so the outside evidence that
# `regNoun` and `regBinary` are still doing their job is that a refusal here is
# spelled in this registry's words and not in the examples'.

"$wf" plan --no-such-workflow > "$work/refusal" 2>&1
if grep -q "no workflow named" "$work/refusal"; then
  note "wf refuses in its own noun: two registries, one CLI"
else
  bad wf "the registry's noun" "no workflow named …" "$(cat "$work/refusal")"
fi

# ---------------------------------------------------------------------------
# The one thing a scripted run cannot prove: `wiggum-duet`'s refusal arm
# ---------------------------------------------------------------------------
#
# The loop above pins the SHAPE and the PRICE of every row and nothing else, and
# for `wiggum-duet` that is deliberately not enough. Its first gate is
# `Workflows.Deciders.judgeIsElsewhere` over `run.routes` and `run.engine`, and
# ONLY `run` binds a run fact — so `plan`, `cost` and `--scripted` all take the
# loop, which is right (an unknown table must price as the shape that keeps every
# check) and means the refusal is reachable from a command line and from nowhere
# else. So two command lines are run here, and between them they cover both
# refusing rows of the design's decision table.
#
# THREE DEPARTURES FROM THE DESIGN'S §6.2, RECORDED RATHER THAN GLOSSED.
#
#   1. It said "no adapter and no session needed, because the gate fires before
#      the first question". The gate does fire first, but the refusing program is
#      not empty: it calls `duetReportFn`, which is an `act`, which is a
#      question — so a live-shaped transport IS needed for the one turn the
#      refusal spends. That is agent-cat's deck STUB, pointed at by `--binary`,
#      same fixture `agent-cat/engine/agent-deck/ci/deck.sh` runs; it answers an `ack`
#      question with `DONE` and reaches no network and no agent.
#
#   2. It said row 7 — the inverted split — was "the one worth pinning, since it
#      is the one an operator will type". It is pinned, but NOT as the program's
#      own refusal, because it cannot be: `Agentic.Cli`'s `--route` check runs
#      against the program the run facts BUILT, and on a refusing row those facts
#      have already selected the refusal program, whose only ask is a tool. A
#      program that pins no model refuses every `--route` by name, so NO routed
#      refusal — row 5, row 7, or the ladder-rung attack below — ever reaches
#      `judgeIsElsewhere`'s WORDS. It reaches the predicate: the gate is what
#      selected the refusal program, and the CLI's complaint is downstream of
#      that verdict rather than instead of it. The operator is still refused
#      before anything is spent, which is the guarantee that matters, but in the
#      CLI's words and not the gate's, and the CLI's words ("it pins no model at
#      all") are true of the refusal program and misleading about the row, which
#      pins six. That is agent-cat's to settle if it is worth settling; here it is
#      pinned as the behaviour that actually happens, so a change to it is a
#      change somebody notices.
#
#   3. Row 4 — an unrouted `--session` run, where judge and work both fall to the
#      default — is therefore the ONLY reachable spelling of the program's own
#      refusal, and it is where the gate's own words are checked.
#
# `cabal.project` already requires the sibling tree, so the fixture is present
# whenever this gate can build at all; it is guarded anyway, because a gate that
# dies on a missing fixture teaches nothing.

stub="../agent-cat/engine/agent-deck/test/stub-deck.sh"

# The row's inputs from the one place that spells them, so a fifth input reaches
# these two command lines by being added there and nowhere else.
inputsFor wiggum-duet

if [ ! -x "$stub" ]; then
  bad wiggum-duet "the deck stub" "an executable at $stub" "missing or not executable"
else
  # DECISION-TABLE ROW 4. One pane, no route: J == W == D, and the run refuses in
  # the program's own words, having put exactly one question — the report every
  # ending owes its operator.
  DECK_STUB_STATE="$work/one-pane" \
    "$wf" run wiggum-duet \
      --session one-pane \
      --binary "$stub" --poll 20 --timeout 30000 \
      "${ins[@]}" \
      +RTS -N8 -RTS \
      < /dev/null > "$work/row4.run" 2>&1
  code=$?
  [ "$code" = 0 ] || {
    bad wiggum-duet "row 4's exit" 0 "$code"
    tail -20 "$work/row4.run" >&2
  }

  # The gate-unique sentence, not the shared banner: the probe-failure ending
  # also prints WORK BLOCKED, so matching that alone cannot tell the two apart.
  grep -q "This run puts the judgment in a conversation the work also reaches" \
    "$work/row4.run" \
    || bad wiggum-duet "row 4: the refusal's wording" \
         "the gate's own sentence" "not in the run's output"

  # The fact the refusal is made of, quoted into the report by the run rather
  # than described: `run.routes`, in the header's own spelling.
  grep -q "(default) = deck:one-pane" "$work/row4.run" \
    || bad wiggum-duet "row 4: run.routes in the report" \
         "(default) = deck:one-pane" "not in the run's output"

  # A refusal the size of a refusal: ONE question put, and it is the report. Its
  # `effect` intent is the write authority; a run that had started the loop would
  # have put the sentinel probe first.
  put=$(grep -c '^  effect ack -> tool write-report' "$work/row4.run")
  [ "$put" = 1 ] \
    || bad wiggum-duet "row 4: questions put" 1 "$put report act(s)"
  if grep -q "model independence" "$work/row4.run"; then
    bad wiggum-duet "row 4: the refused run" "no probe" "the sentinel probe was put"
  fi

  # DECISION-TABLE ROW 7. The inversion, refused earlier and by somebody else —
  # see departure 2 above. Nonzero, and no question at all.
  DECK_STUB_STATE="$work/inverted" \
    "$wf" run wiggum-duet \
      --session judge-pane \
      --route worker=deck:work-pane \
      --binary "$stub" --poll 20 --timeout 30000 \
      "${ins[@]}" \
      +RTS -N8 -RTS \
      < /dev/null > "$work/row7.run" 2>&1
  code=$?
  [ "$code" = 0 ] && bad wiggum-duet "row 7's exit" "nonzero" 0
  grep -q "never pins" "$work/row7.run" \
    || bad wiggum-duet "row 7: the refusal" \
         "--route names the model 'worker', which this workflow never pins" \
         "$(head -1 "$work/row7.run")"
  [ -d "$work/inverted" ] \
    && bad wiggum-duet "row 7: what was spent" "nothing" "the stub was reached"

  # A LADDER RUNG ROUTED ALONGSIDE THE JUDGE, which is the invocation a
  # two-name gate accepted. `partner` and `opus` on one pane leaves the judge
  # off the default and off `worker`, so the old predicate said "elsewhere" and
  # the loop STARTED — with `model "decompose"`, `model "resolve"`,
  # `model "cleanup-review"` and the audit's `reasoning` stances answering in the
  # pane about to judge them. Every one of the four rungs is a spelling of it,
  # and every one of the four is run here: the roster check above compares a
  # pinned literal against the program, so it structurally cannot see a rung
  # dropped from the SOURCE list — a perturbation trial proved a binary built
  # without gemini in ladderPins sailed through everything but this loop. Two
  # extra stub runs buy the only coverage that direction has.
  #
  # Refused now, and refused by the CLI for departure 2's reason — the gate's
  # verdict is what selected the program that pins nothing, and the message is
  # about the flag. What is checked is therefore what is guaranteed: NONZERO, and
  # nothing reached. A stub that was never run leaves no state directory, which is
  # the strongest statement this gate can make about spend.
  for rung in opus fable gpt-5.5-pro gemini-3.1-pro-preview; do
    DECK_STUB_STATE="$work/rung-$rung" \
      "$wf" run wiggum-duet \
        --session work-pane \
        --route partner=deck:judge-pane \
        --route "$rung=deck:judge-pane" \
        --binary "$stub" --poll 20 --timeout 30000 \
        "${ins[@]}" \
        +RTS -N8 -RTS \
        < /dev/null > "$work/rung-$rung.run" 2>&1
    code=$?
    [ "$code" = 0 ] \
      && bad wiggum-duet "the $rung rung on the judge's pane: exit" "nonzero" 0
    grep -q "never pins" "$work/rung-$rung.run" \
      || bad wiggum-duet "the $rung rung on the judge's pane: the refusal" \
           "a --route refused by name" "$(head -1 "$work/rung-$rung.run")"
    [ -d "$work/rung-$rung" ] \
      && bad wiggum-duet "the $rung rung on the judge's pane: what was spent" \
           "nothing" "the stub was reached"
    if grep -q "model independence" "$work/rung-$rung.run"; then
      bad wiggum-duet "the $rung rung on the judge's pane" "no probe" "the loop started"
    fi
  done

  # AND THE SPLIT ITSELF STILL RUNS, which is the other half of the claim: the
  # list the judge is compared against must refuse a rung routed onto the judge's
  # pane WITHOUT refusing the two-pane invocation the row exists for. Decision
  # table row 6, the owner's own command line, reaching the probe.
  DECK_STUB_STATE="$work/split" \
    "$wf" run wiggum-duet \
      --session work-pane \
      --route partner=deck:judge-pane \
      --binary "$stub" --poll 20 --timeout 30000 \
      "${ins[@]}" \
      +RTS -N8 -RTS \
      < /dev/null > "$work/row6.run" 2>&1
  code=$?
  [ "$code" = 0 ] || {
    bad wiggum-duet "row 6's exit" 0 "$code"
    tail -20 "$work/row6.run" >&2
  }
  grep -q "text -> model independence" "$work/row6.run" \
    || bad wiggum-duet "row 6: the gate accepted" \
         "the sentinel probe put" "no probe in the run's output"
  grep -q "This run puts the judgment in a conversation the work also reaches" \
    "$work/row6.run" \
    && bad wiggum-duet "row 6: the gate accepted" "no refusal" "the gate refused the split"

  note "wiggum-duet: row 4 refuses in the gate's own words; row 7, and a rung on the judge's pane, never start; row 6 runs"
fi

# ---------------------------------------------------------------------------
# `autoresearch`'s tier-1 refusal, which the empty invocation above never builds
# ---------------------------------------------------------------------------
#
# The loop above prices the row with every input empty, which is the
# two-experiment loop (see `inputsFor`). An unsafe NON-empty `mutable=` -- the
# whole tree, a `..` segment, an absolute path, pathspec magic, the run's own
# output directory -- and an `evaluate=` that names a mutable path are refused
# in Haskell before the program exists, and the row is then one `cat` that
# echoes why. Each of those is held here to that shape: one path, no model,
# the refusal's own first words, and a scripted run that exits 0 having put
# only the echo.
for spell in "mutable=." "mutable=./" "mutable=.." "mutable=/etc/hosts" \
  "mutable=:/" "mutable=:!src" "mutable=src/*.py" "mutable=.autoresearch" \
  "mutable=.AUTORESEARCH/x" "mutable=-rf" "evaluate=python3 src/train.py"; do
  case "$spell" in
    mutable=*) refusedIns=(--input-arg objective=o --input-arg "evaluate=python3 bench/score.py" --input-arg "$spell" --input-arg hypotheses=) ;;
    *) refusedIns=(--input-arg objective=o --input-arg "$spell" --input-arg mutable=src --input-arg hypotheses=) ;;
  esac
  "$wf" plan autoresearch "${refusedIns[@]}" > "$work/ar-refused.plan" 2>&1
  got=$(field "$work/ar-refused.plan" cost | sed -n 's/.*over \([0-9][0-9]*\) path.*/\1/p')
  [ "$got" = 1 ] || bad autoresearch "the refusal at $spell: paths" 1 "$got"
  "$wf" run autoresearch --scripted "${refusedIns[@]}" +RTS -N8 -RTS < /dev/null > "$work/ar-refused.run" 2>&1
  code=$?
  [ "$code" = 0 ] || bad autoresearch "the refusal at $spell: scripted exit" 0 "$code"
  grep -q "REFUSED: no experiment was set up" "$work/ar-refused.run" \
    || bad autoresearch "the refusal at $spell: wording" "REFUSED: no experiment was set up" "absent"
  put=$(grep -cE '^  (consult|effect) ' "$work/ar-refused.run")
  [ "$put" = 0 ] || bad autoresearch "the refusal at $spell: models asked or acts put" 0 "$put"
done
note "autoresearch: every unsafe mutable path, and an evaluator naming one, is refused at 1 path with no model asked"

# ---------------------------------------------------------------------------

if [ "$failures" = 0 ]; then
  echo "ci/workflows: ${#names[@]} workflow(s) pinned, 0 failed"
else
  echo "ci/workflows: $failures check(s) failed" >&2
fi
exit $((failures > 0))
