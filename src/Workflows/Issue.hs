-- |
-- Module      : Workflows.Issue
-- Description : A GitHub issue, fixed — with the three cheap gates that decide
--               whether anything expensive happens at all.
--
-- == The map: the skills -> this program
--
-- +-------------------------------------+-----------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@           | here                                                      |
-- +=====================================+===========================================================+
-- | @skills\/fix\/SKILL.md@             | @issue@ — the whole skill: the gates, the work, the        |
-- |                                     | confirmation-test promotion, @call_ commitFn@, the push,   |
-- |                                     | the pull request, and the bot sweep over it                |
-- +-------------------------------------+-----------------------------------------------------------+
-- | @skills\/commit\/SKILL.md@          | @'Workflows.Git.Commit.commitFn'@, called                   |
-- +-------------------------------------+-----------------------------------------------------------+
-- | @skills\/bugbot\/SKILL.md@          | @'Workflows.Fix.Green.botSweepFn'@, called on a branch      |
-- |                                     | Graphite does not track; its Graphite rule, which ends     |
-- |                                     | the run on a branch Graphite does track                    |
-- +-------------------------------------+-----------------------------------------------------------+
-- | the fix-all rule (no live skill;    | "Workflows.Rubrics.Discipline", spliced into the work      |
-- | the wiggum skill restates a         |                                                           |
-- | narrower form)                      |                                                           |
-- +-------------------------------------+-----------------------------------------------------------+
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __Three cheap gates decide whether any expensive work happens.__
--      @doc\/design.md@ §7.2 row 20 is this sentence, and the three are: an open
--      pull request already addressing the issue
--      ('Workflows.Deciders.openPullRequest', a @'Agentic.Workflow.matches'@ over
--      a @gh@ receipt, zero questions); whether the issue is still live at all
--      (one flag, because that one /is/ a judgment); and whether a confirmation
--      test is waiting in @test\/todo@ (an exit code, decided by @test -f@ and
--      not by a model). The fix skill states all three and checks none of them:
--      its first is a @NOTE@ addressed to whoever read the file.
--
--   2. __\"Just give the PR number and stop immediately\" is a terminal.__ In
--      the corpus that instruction sits eleven paragraphs above the work it is
--      supposed to prevent. Here the false arm of the first decider ends the
--      run, and there is no reachable statement after it — which is a fact about
--      the printed program rather than about how carefully the file was read.
--
--   3. __The confirmation-test promotion is one flag and two call sites.__
--      The skill's @# If present, change confirmation tests into regression
--      tests@ section is conditional on a file existing. The condition is
--      @'Workflows.Evidence.filePresent'@ at the path
--      'todoTestPath' computes from the issue number, and the two arms call
--      __one__ fixing function with a different guidance argument — so the two
--      cannot drift apart, and the promotion cannot happen for an issue whose
--      test is not there.
--
--   4. __A Graphite branch is committed and handed off, never plain-pushed.__
--      The bugbot and restack skills: \"On a Graphite branch, never run @git
--      push@ or @git pull --rebase@ — both bypass Graphite's branch
--      metadata.\" Whether Graphite tracks the branch is
--      @'Workflows.Evidence.gtParent'@'s exit code, asked once, and it chooses
--      between 'issueFixFn' (push, pull request, bot sweep) and
--      'issueFixGraphiteFn', which makes and commits the fix and stops. The fix
--      skill names no publishing tool, so this program invents none: on a
--      Graphite branch publishing and opening the pull request are the owner's
--      step with Graphite (@gt submit@), and the report says so
--      ('committedLocallyNote'). No @git push@, no @gh pr create@ and no bot
--      sweep — which needs a pull request that does not yet exist — is
--      reachable on that arm.
--
-- == Two honest limits, named rather than papered over
--
-- __The CI-monitoring half of the fix skill is a second run, and it has to be.__
-- The skill ends by monitoring the checks on the pull request it just created. The
-- workflow for that is @green-ci@, whose input is the pull request /number/ —
-- and this run cannot supply it: the number exists only in a receipt, and an
-- argv is part of the printed program. So @issue@ does not call @green-ci@; its
-- report names it as the next run, with the branch it is on. The bot sweep
-- /is/ reachable, and for exactly the complementary reason:
-- @'Workflows.Evidence.ghPrCurrent'@ names its subject by position rather than
-- by number, so a run that opened the pull request can still read it.
--
-- __The skill's @GH_TOKEN=\"$(gh auth token …)\"@ wrapper is not carried by the
-- run's own argv.__ It is shell, and "Agentic.Shell" runs an argv with @proc@
-- and never @sh -c@ — which is the rule that makes every placeholder in
-- "Workflows.Evidence" safe. See @'Workflows.Evidence.ghIssueView'@ for what
-- replaces it and how it fails.
--
-- __The plain push is only as safe as the repository's push configuration.__
-- @git push@ with no refspec publishes wherever @push.default@ and the branch's
-- upstream send it. With an upstream it updates that branch and a remote that
-- moved refuses it; with no upstream git refuses — unless @push.autoSetupRemote@
-- (or @push.default=current@) is set, in which case git creates the remote
-- branch, sets the upstream and publishes. A refusal is a nonzero exit of an
-- @act@, which abandons the run there: the report function is never reached,
-- so no report is written, and the commits stay local.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE MonoLocalBinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Issue
  ( -- * The row
    issueName,
    issueDoc,
    issueHelp,

    -- * The program
    issueProgram,
    issueScript,

    -- * The naming scheme, computed
    issueNumber,
    todoTestPath,

    -- * The functions
    issueWorkFn,
    issueFixFn,
    issueFixGraphiteFn,
    issueReportFn,
    issueTable,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Fix.Green
  ( Publishing (GraphiteBranch, PlainBranch),
    botSweepFn,
  )
import Workflows.Git.Commit (commitFn)
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The row
-- ---------------------------------------------------------------------------

-- | The name the operator types.
issueName :: Text
issueName = "issue"

-- | The one line @wf list@ prints beside the row.
issueDoc :: Text
issueDoc =
  "skills/fix: three cheap gates, the fix, `commitFn`, then a plain push, a pull request and the bot sweep over it -- or, on a Graphite branch, a hand-off"

-- | The page @wf help issue@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __It states no price.__ The header above it carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
issueHelp :: Text
issueHelp =
  [wft|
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
  |]

-- ---------------------------------------------------------------------------
-- The naming scheme, computed
-- ---------------------------------------------------------------------------

-- | The issue number, and the one place an absent input is given a meaning.
--
-- __Tier 1__ ("Workflows.Deciders"): the fact is in the invocation.
-- 'Workflows.Git.Commit.treeNeedle' is the precedent and the rule is its —
-- an absent input becomes a name nothing answers to, so @wf plan issue --raw@
-- prints @gh issue view \<no issue given\>@ and an operator who forgot the flag
-- learns it from the plan rather than from a run that fixed something else.
issueNumber :: Text -> Text
issueNumber n
  | T.null (T.strip n) = "<no issue given>"
  | otherwise = T.strip n

-- | @test\/todo\/\<n\>.test@ — the path the fix skill's confirmation-test section
-- names.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s own sentence: \"Sometime an issue will
-- already have a \'confirmation test\' in the directory test\/todo, with the
-- name @\<ISSUE-NUMBER\>.test@\".
todoTestPath :: Text -> Text
todoTestPath n = "test/todo/" <> issueNumber n <> ".test"

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | What the pull-request search receipt is introduced as.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s @NOTE@. The prompt goes to the child's standard
-- input, which @gh@ does not read; it is here because @plan --raw@ prints it, so
-- a reader of the plan can see what the receipt is for.
prSearchBrief :: Text
prSearchBrief =
  [wft|
  The open pull requests whose text mentions this issue, one URL per line, as
  `gh pr list --search` reports them. Nothing at all means nobody is already
  working on it.|]

-- | What the issue receipt is introduced as.
issueBrief :: Text
issueBrief =
  [wft|
  The GitHub issue this run was given, as JSON: its title, its state, its
  labels, its body and its comments. This is the whole statement of the
  problem, and anything not in it is not part of this issue.|]

-- | What the branch-history receipt is introduced as.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s \"if you find that the bug or feature you're
-- attempting to fix has already been addressed in an earlier commit\", which is
-- a question about history and is asked here with the history in hand.
historyBrief :: Text
historyBrief =
  [wft|
  The commits this branch carries over the trunk, oldest first. If the issue
  below has already been dealt with, it was dealt with here.|]

-- | @skills\/fix\/SKILL.md@'s second gate, as the one question in this program that
-- is genuinely a judgment.
--
-- __Tier 3__, and the haddock says why it is not lower: whether a commit already
-- addresses an issue is a reading of both, and no needle decides it. What the
-- program supplies is the /evidence/ — the issue and the branch's own log, both
-- receipts — so the judgment is made over bytes rather than over a memory.
triageBrief :: Text
triageBrief =
  [wft|
  Decide one thing: is the work this issue asks for still outstanding?

  Read the issue and the branch's commit log below. Answer no -- the issue is
  NOT outstanding -- if the log shows the behaviour it asks for has already
  been implemented or the bug it reports has already been fixed. Answer yes if
  the work still has to be done, or if the log does not settle it: a wrong
  "no" ends this run without fixing anything, and a wrong "yes" costs one
  superfluous investigation. Prefer yes when the evidence is thin, and say
  nothing but the answer.|]

-- | What the confirmation-test flag asks.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s confirmation-test section, whose condition is
-- the existence of one file. The words go to @test@'s standard input, which it
-- does not read; @plan --raw@ prints them, and the /answer/ is the exit code.
confirmationBrief :: Text
confirmationBrief =
  [wft|
  Does this issue already have a confirmation test in test/todo? The answer is
  the exit code of `test -f`, and nothing here is being asked of a model.|]

-- | @skills\/fix\/SKILL.md@'s @# Think, Research, Plan, Act, Review@ opening, as
-- the planning question.
--
-- /Source:/ \"Analyze the issue below, write a plan of action from the context
-- that follows, then carry it out\" and \"make a complete plan, then carry it
-- out to the end, including the new regression tests\", plus its @# Follow
-- these steps@ list, compressed to the part that is about /this/ plan. The
-- sentence about signing commits is dropped: it names a git identity, which is
-- the environment's and not a program's to assert.
planBrief :: Text
planBrief =
  [wft|
  Analyze the issue below, then write the plan of action for fixing it and
  nothing else: a complete plan, which the next turn carries out to the end.

  The plan is a numbered list. Each entry names the file it touches, what
  changes there, and how that step will be verified -- the command to run, or
  the test that must go from failing to passing. Foundational steps come
  before the steps that depend on them.

  The plan must include the tests: every fix carries the test that would have
  caught the bug, and a step that says "add tests" without saying which
  behaviour they pin is not a step. It must also include the linting and
  type-checking the repository already runs, as its own last step.

  Do not begin the work and do not write code here. This job is long, and a
  plan that can be read in one page is what makes it resumable.|]

-- | What the working act is told, above the plan and the guidance.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s steps 3 to 6, its \"carry it out to the
-- end\" and its delegation and research bullets, with the standing
-- no-deferral, upstream and testing rules spliced from
-- "Workflows.Rubrics.Discipline" — which is where those sentences live once.
workBrief :: Text
workBrief =
  [wft|
  Carry out the plan below to the end, in the order it gives.

  Hand a diagnosis, fix or piece of new code to cpp-pro, python-pro,
  emacs-lisp-pro, rust-pro or haskell-pro when it is large and independent
  enough to repay a fresh agent's start-up (it begins with no context); do
  small or sequential work yourself. Use available live web search as needed
  for research and discovering resources.

  After each step, run the verification that step names and do not proceed
  past a failing one: fix the cause, then continue. When the plan is done, run
  the repository's own linting and type checking and leave both clean.

  {noDeferral}

  {upstream}

  {testing}

  When you are done, reply DONE.|]
  where
    noDeferral = fixAllRule
    upstream = upstreamRule
    testing = testingStandard

-- | The guidance the two confirmation-test arms differ in.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s @# If present, change confirmation tests into
-- regression tests@ section, whole, in the arm where the file is there; and its
-- absence in the arm where it is not.
workGuidance :: Bool -> Text -> Text
workGuidance promoting n
  | not promoting = ""
  | otherwise =
      [wft|
      This issue has a confirmation test waiting at {path}. That test
      "confirms" the bug by asserting the behaviour the issue reports, so it
      passes while the bug is present.

      Promote it as part of this work: move it to `test/regress`, then rewrite
      it to assert the CORRECT expected behaviour -- which will fail at first
      -- and fix the issue until it passes. Research what the correct
      behaviour actually is, with your superpowers skills and with cpp-pro
      where the question is large enough to repay a fresh agent's start-up,
      rather than inverting the assertion; an inverted confirmation test pins
      whatever the fix happened to do. Add whatever further tests show that no
      neighbouring behaviour moved.|]
  where
    path = todoTestPath n

-- | The regression-test-only arm's act.
--
-- /Source:/ @skills\/fix\/SKILL.md@, verbatim in substance: \"if you find that the
-- bug or feature you're attempting to fix has already been addressed in an
-- earlier commit, just add a regression test to demonstrate the item has been
-- dealt with.\"
regressionOnlyBrief :: Text
regressionOnlyBrief =
  [wft|
  The issue below has already been addressed by a commit on this branch, so
  there is no fix to write. Add the regression test that demonstrates it has
  been dealt with, and nothing else.

  The test must fail if the fixing commit were reverted -- that is the whole
  of its value. Name, in one line above it, which commit it pins.

  Do not re-fix, do not refactor what the commit did, and do not add tests for
  behaviour the issue does not mention. When you are done, reply DONE.|]

-- | What the push act is told.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s \"push the fixes\", which names no force
-- flag, so the argv carries none.
pushBrief :: Text
pushBrief =
  [wft|
  Push the branch with a plain push. What is being published is the series the
  commit step just produced; a remote that moved refuses the push rather than
  losing somebody else's work.|]

-- | What the pull-request act is told.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s \"create a PR using my jwiegley user on
-- GitHub\". The user is the environment's @gh@ credential and not a program's
-- assertion; what the program says is what the pull request is for.
prBrief :: Text
prBrief =
  [wft|
  Open the pull request for the branch that was just pushed, filled from the
  commit series. Its body must name the issue this run fixed, so that merging it
  closes the issue. Then reply DONE.|]

-- | What the current branch's pull-request record is introduced as.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s closing section and
-- @skills\/bugbot\/SKILL.md@ Phase 1 step 4. The subject is named by position
-- rather than by number, which is the only way a run that just created a pull
-- request can read it — see @'Workflows.Evidence.ghPrCurrent'@.
sweepLedgerBrief :: Text
sweepLedgerBrief =
  [wft|
  This is the record of the pull request this run just opened, as JSON,
  straight from the GitHub API. Build the inventory of unresolved automated
  review items in it -- BugBot, Cursor, Devin and the rest -- as a numbered
  checklist: number, author, category, file and line where applicable, and one
  line on what each raises.

  Include only bot and automated authors: an author whose type is Bot, or
  failing that whose login contains "bot", "[bot]" or "app/". A thread belongs
  to the author of its first comment; a bot thread that any human other than
  the pull request's author has replied in stays out of the checklist and is
  listed after it, under "Left open: a human joined". If there are none,
  reply with exactly

    No unresolved bot comments found

  and nothing else.|]

-- | What this caller asks of the commit decomposition, above the standing
-- discipline, by publishing kind.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s instruction — \"When the fix is verified,
-- follow the @commit@ skill's atomic decomposition, sequencing, message,
-- staging, and per-commit verification rules\" — plus its own demand that the
-- regression test come first. It is @'Workflows.Git.Commit.commitFn'@'s @style@ argument, which is
-- the whole of what separates that function's callers.
commitStyle :: Publishing -> Text
commitStyle publishing =
  [wft|
  {fate} so the last commit's message is the one a reviewer reads first:
  write it as the summary of the whole, and name the issue in it.

  The regression test and the fix it pins belong to two different commits,
  test first, so that the series shows the test failing before it shows it
  passing. A reviewer bisecting this branch should be able to stop at the test
  commit and watch it fail.|]
  where
    fate = case publishing of
      PlainBranch ->
        [wft|
        This series fixes a GitHub issue and will be pushed and opened as a
        pull request as soon as it is written,|]
      GraphiteBranch ->
        [wft|
        This series fixes a GitHub issue on a branch Graphite tracks. It stays
        committed locally -- the owner publishes it and opens the pull request
        with Graphite -- and only commits are made here: no push and no
        `gt` command,|]

-- | What the Graphite question asks, for this row.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ and @skills\/restack\/SKILL.md@'s
-- path test (@GIT_EDITOR=true gt parent@ names its parent). This row's own
-- words rather than 'Workflows.Fix.Green.graphiteBrief', because here the
-- answer chooses whether the run publishes at all, not how a sweep publishes.
issueGraphiteBrief :: Text
issueGraphiteBrief =
  [wft|
  Does Graphite track the current branch? `gt parent` exits 0 when it names
  the branch's parent; the run then commits the fix locally and hands the
  publishing to the owner, and never runs `git push`.|]

-- | The exclusion policy this caller hands @botSweepFn@.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ Phase 1 step 4, and
-- @skills\/fix\/SKILL.md@'s own \"BugBot, Cursor or Devin comments\". It is an
-- argument for @'Workflows.Fix.Green.botSweepFn'@'s stated reason — so that this
-- caller and @green-ci@'s cannot disagree about it without the difference being
-- visible at two call sites.
botExclusions :: Text
botExclusions =
  [wft|
  Exclude every human author, without exception: never address, reply to, or
  resolve a human reviewer's comment. This sweep runs immediately after the
  pull request was opened, so a human comment on it is a colleague reading a
  fresh diff. A thread belongs to the author of its first comment, and a bot
  thread that any human other than the pull request's author has replied in
  stays open -- never fix or resolve it, and list it in the final report.|]

-- | The brief the report act is given.
issueWriteBrief :: Text
issueWriteBrief =
  [wft|
  Write the report for an issue run. It is read by somebody who was not
  watching and has to decide what happens next.

  Open with the provenance line you were given, verbatim, on its own line. It
  is the run's own account of how it ended and it is not yours to soften.

  Then, from the evidence below and nothing else: what the issue asked for,
  what this run did about it, and what the next run would have to do. Name
  every file, command and commit the evidence names, and nothing it does not.

  Do not describe work the evidence does not show, and do not report the issue
  as closed -- closing it is the pull request's business and merging is
  somebody else's.|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | The arm where somebody was already on it.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s @NOTE@, whose \"stop immediately\" this is.
alreadyOpenNote :: Text
alreadyOpenNote =
  [wft|
  Outcome: ALREADY IN HAND. A search of the open pull requests found at least
  one that mentions this issue, so no investigation was started and nothing was
  changed. Report the pull request URLs below and stop there: this run's whole
  job was to find out that somebody is already on it.|]

-- | The arm where the issue turned out to be fixed already.
alreadyFixedNote :: Text
alreadyFixedNote =
  [wft|
  Outcome: ALREADY ADDRESSED. The issue and the branch's own commit log were
  read together, and the work the issue asks for is already in the history -- so
  this run added the regression test that demonstrates it and did nothing else.
  Report which commit the test pins, and do not describe a fix that was not
  written here.|]

-- | The arm where the work was done and committed on a branch Graphite tracks,
-- and handed off unpublished.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@'s and @skills\/restack\/SKILL.md@'s
-- Graphite rule, and @skills\/halt\/SKILL.md@'s hand-off, which names a
-- step the human owns with its exact command and does not run it.
committedLocallyNote :: Bool -> Text
committedLocallyNote promoting =
  [wft|
  Outcome: FIXED AND COMMITTED LOCALLY -- NOT PUBLISHED. The issue was still
  outstanding, the plan was carried out and the series was committed through
  the standing commit discipline. Graphite tracks this branch (`gt parent`
  named its parent), and on a Graphite branch a plain `git push` bypasses
  Graphite's branch metadata, so this run pushed nothing and opened no pull
  request; with no pull request there was nothing for a bot sweep to read, so
  none ran. {promotedClause} The owner's step, which the report must name and
  not describe as done: publish the branch and open its pull request with
  Graphite (`gt submit`), naming the issue so that merging it closes the
  issue. After that, `green-ci` watches its checks and `bugbot` sweeps its bot
  comments.|]
  where
    promotedClause = promotedText promoting

-- | The arm where the work was done and published.
fixedNote :: Bool -> Text
fixedNote promoting =
  [wft|
  Outcome: FIXED AND PUBLISHED. The issue was still outstanding, the plan was
  carried out, the series was committed through the standing commit discipline,
  Graphite does not track the branch, the branch was pushed with a plain push
  and a pull request was opened; the bot comments on that pull request were
  then swept. {promotedClause} Two things this run did NOT do,
  and the report must not claim: it did not watch CI -- that is the `green-ci`
  workflow, and it takes the pull request number this run cannot know -- and it
  did not merge anything.|]
  where
    promotedClause = promotedText promoting

-- | What the two published-or-not endings say about the confirmation test.
promotedText :: Bool -> Text
promotedText promoting
  | promoting =
      [wft|
      The confirmation test in `test/todo` was promoted to `test/regress` and
      rewritten to assert the correct behaviour.|]
  | otherwise =
      [wft|
      No confirmation test was waiting in `test/todo` for this issue, so none
      was promoted.|]

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | Plan, then work.
--
-- Two parameters: the issue itself, and the guidance this call site adds —
-- the fix skill's confirmation-test section where there is a test to promote.
--
-- A function rather than a copy for "Workflows.Report"'s reason: a call is
-- priced at the callee's own body with the arguments ignored, so a second call
-- site is free and the two cannot drift.
issueWorkFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
issueWorkFn =
  function
    "issue.work"
    ( takes @"issue" Text
        . takes @"guidance" Text
        $ noParams
    )
    \issue guidance -> W.do
      plan <- ask (reasoning (model "plan")) [wf|
          {planBrief}

          The issue:

          {issue}|]

      act (tool "issue-worker") [wf|
          {workBrief}

          What else this run is standing under:

          {guidance}

          The plan:

          {plan}|]
      done

-- | The fix skill's tail: the work, the series, the push, the pull request,
-- and the sweep over it, on a branch Graphite does not track.
--
-- Every statement is a thing the skill names. It is a function and not a block for the reason the two arms above it
-- exist: the confirmation-test flag chooses between two guidance texts and
-- nothing else, so the two arms differ in one argument and share this body.
--
-- __Its callees precede it in 'issueTable'__, which is what
-- @'Agentic.Workflow.defining'@ checks: a function may call a function the table
-- declared earlier, and 'issueWorkFn', @commitFn@ and the sweep all do.
issueFixFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
issueFixFn = fixFor PlainBranch

-- | The tail on a branch Graphite tracks: the work and the series, and
-- nothing after them. No @git push@, no @gh pr create@ and no sweep is in its
-- body — the skills forbid the first on a Graphite branch, the fix skill names
-- no Graphite publishing argv for this program to run, and a sweep needs the
-- pull request the owner has not yet opened. 'committedLocallyNote' is the
-- ending its caller takes.
issueFixGraphiteFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
issueFixGraphiteFn = fixFor GraphiteBranch

-- | One body, two names: a function body is a straight line, so the Graphite
-- question is the program's, and its answer chooses which of the two is called.
-- The publishing kind is Haskell here (tier 1 inside the function), so the
-- Graphite body simply has no publishing statements.
fixFor :: Publishing -> Fn '[ 'CodeText, 'CodeText] 'CodeAck
fixFor publishing =
  function
    (name publishing)
    ( takes @"issue" Text
        . takes @"guidance" Text
        $ noParams
    )
    \issue guidance -> W.do
      call_ issueWorkFn (arg issue :> arg guidance :> noArgs)

      -- The commit discipline, called. The fix skill's own sentence is "When
      -- the fix is verified, follow the `commit` skill's atomic decomposition,
      -- sequencing, message, staging, and per-commit verification rules", and
      -- this is where that sentence ends.
      call_ commitFn (arg issue :> arg (commitStyle publishing) :> noArgs)

      case publishing of
        -- Graphite tracks the branch: committed, and handed off.
        GraphiteBranch -> done
        PlainBranch -> W.do
          act gitPush [wf|{pushBrief}|]
          act ghPrCreate [wf|{prBrief}|]

          -- The pull request now exists, so it can be read -- by position,
          -- which is the only handle a run that just created it has.
          inventory <- ask ghPrCurrent [wf|{sweepLedgerBrief}|]
          call_ botSweepFn (arg inventory :> arg botExclusions :> noArgs)
          done
  where
    name PlainBranch = "issue.fix"
    name GraphiteBranch = "issue.fix.graphite"

-- | The report every ending calls.
--
-- Two parameters, provenance first, for 'Workflows.Report.reportFn''s reason: it
-- is the thing a report must not omit and the one argument the arms differ in.
issueReportFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
issueReportFn =
  function
    "issue.report"
    ( takes @"provenance" Text
        . takes @"evidence" Text
        $ noParams
    )
    \provenance evidence -> W.do
      act reporter [wf|
          {issueWriteBrief}

          Provenance:

          {provenance}

          The evidence:

          {evidence}

          Write the report, then reply DONE.|]
      done

-- | The table 'issueProgram' hands @'Agentic.Workflow.defining'@.
--
-- Declaration order is load-bearing: 'issueFixFn' calls three functions above
-- it and 'issueFixGraphiteFn' two, and @defining@ refuses a call to a function
-- the list declares later.
issueTable :: [SomeFn]
issueTable =
  [ SomeFn issueWorkFn,
    SomeFn commitFn,
    SomeFn botSweepFn,
    SomeFn issueFixFn,
    SomeFn issueFixGraphiteFn,
    SomeFn issueReportFn
  ]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | Three gates, the work, and an ending that names what it did not do.
--
-- One input. @issue@ is the number, and it is the argv of @gh issue view@, the
-- @--search@ term and the confirmation test's path.
issueProgram :: Parameterized
issueProgram =
  taking (input "issue" :> noInputs) \issue ->
    let n = issueNumber issue
     in defining issueTable W.do
            -- Gate 1, tier 2: is somebody already on it? Zero questions, and
            -- the needle is in the plan before the run.
            prs <- ask (ghPrSearch n) [wf|{prSearchBrief}|]
            taken <- tested openPullRequest prs

            if taken
              then W.do
                call_ issueReportFn (arg alreadyOpenNote :> arg prs :> noArgs)
                stop
              else W.do
                details <- ask (ghIssueView n) [wf|{issueBrief}|]
                history <- ask (gitLogSeries "main") [wf|{historyBrief}|]

                -- Gate 2, tier 3: the one judgment in this program, made over
                -- two receipts rather than over a memory.
                live <- confirm (reasoning (model "triage")) [wf|
                    {triageBrief}

                    The issue:

                    {details}

                    The branch's history:

                    {history}|]

                if live
                  then W.do
                    -- Graphite or a plain branch: whether this run publishes
                    -- at all. A receipt, for one question.
                    graphite <- passes gtParent [wf|{issueGraphiteBrief}|]

                    -- Gate 3, tier 2: an exit code, not a model's reading of a
                    -- directory listing.
                    promote <- passes (filePresent (todoTestPath n)) [wf|{confirmationBrief}|]

                    let fixing fixFn note =
                          if promote
                            then W.do
                              call_ fixFn (arg details :> arg (workGuidance True n) :> noArgs)
                              call_ issueReportFn (arg (note True) :> arg details :> noArgs)
                              stop
                            else W.do
                              call_ fixFn (arg details :> arg (workGuidance False n) :> noArgs)
                              call_ issueReportFn (arg (note False) :> arg details :> noArgs)
                              stop

                    if graphite
                      then fixing issueFixGraphiteFn committedLocallyNote
                      else fixing issueFixFn fixedNote
                  else W.do
                    act (tool "issue-worker") [wf|
                        {regressionOnlyBrief}

                        The issue:

                        {details}

                        The branch's history:

                        {history}|]
                    call_ issueReportFn (arg alreadyFixedNote :> arg history :> noArgs)
                    stop
-- ---------------------------------------------------------------------------
-- The registry's other column
-- ---------------------------------------------------------------------------

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction: every receipt's question opens with its own brief, the
-- plan's with 'planBrief', and the sweep's ledger with 'sweepLedgerBrief'.
--
-- __Two rows and the scripted default steer the run, down the longest path.__
-- 'prSearchBrief' answers with nothing that begins @https:@, so gate 1 says
-- nobody is on it; 'issueGraphiteBrief' answers @no@, so the branch is a
-- plain one and the run publishes; @'Agentic.Exec.scriptedDefault'@ answers a
-- flag @yes@, so gate 2 says the issue is live and gate 3 says the
-- confirmation test is there — which is the arm where the promotion happens,
-- and the one an operator most wants rehearsed. Every other ending is one edit
-- away: put a URL in the search answer for the already-in-hand arm, add
-- @(triageBrief, \"no\")@ for the regression-only arm, add
-- @(confirmationBrief, \"no\")@ for the unpromoted arm, and drop the
-- 'issueGraphiteBrief' row for the Graphite hand-off. All of them exit 0.
issueScript :: [(Text, Text)]
issueScript =
  [ (prSearchBrief, ""),
    (issueGraphiteBrief, "no"),
    (issueBrief, issueAnswer),
    (historyBrief, historyAnswer),
    (planBrief, planAnswer),
    (sweepLedgerBrief, sweepAnswer)
  ]
  where

    -- fixture bytes, not prose: fake `gh issue view --json` stdout. The record
    -- is ONE line, so the fences are one line each and `<>` joins them where the
    -- old gaps broke; `{{` is the fence's literal open brace.
    issueAnswer =
      [wft|{{"number":1024,"title":"format --json drops the trailing newline",|]
        <> [wft|"state":"OPEN","labels":[{{"name":"bug"}],|]
        <> [wft|"body":"Running `fmt --json` on a file ending in a newline writes one |]
        <> [wft|that does not. The plain formatter is fine.","comments":[]}|]

    -- fixture bytes, not prose: fake `git log --oneline` stdout. The fence
    -- carries the exact bytes, one commit a line.
    historyAnswer =
      [wft|
      a1b2c3d Add the JSON writer
      e4f5a6b Reuse the plain formatter's buffer|]

    planAnswer =
      [wft|
      1. test/todo/1024.test -> test/regress/1024.test -- promote, and rewrite
         the expectation to a trailing newline. Verify: the test fails before
         step 2 and passes after it.
      2. src/Json.hs -- the writer drops the final newline because it joins with
         `intercalate`; append it. Verify: `make test`.
      3. Run the repository's linting and type checking. Verify: both clean.|]

    sweepAnswer = "No unresolved bot comments found"
