-- |
-- Module      : Workflows.Fix.Green
-- Description : The gated fix loop — check, repair, recheck, with the exit code
--               as the review clause — and the bot-comment protocol it calls.
--
-- == The map: the skills -> this program
--
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@                 | here                                                          |
-- +===========================================+===============================================================+
-- | @skills\/fix-ci\/SKILL.md@                | @green-ci@ — the whole skill: fix failing CI, push the fixes, |
-- |                                           | monitor until everything passes, and fix, reply to and        |
-- |                                           | resolve the bots' comments along the way                      |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/bugbot\/SKILL.md@, @checks@ mode | @green-ci@ — Phases 2 to 5 as a called function               |
-- |                                           | ('botSweepFn' or 'botSweepGraphiteFn'), then the failing      |
-- |                                           | checks fixed and watched by a gate                            |
-- +-------------------------------------------+---------------------------------------------------------------+
--
-- __What is not covered.__ @bugbot@ with no mode word (bot comments only, no
-- checks) is not a row of its own; @green-ci@ always ends at the checks. Its
-- @stack@ mode — every PR in the Graphite stack bottom to top, then
-- @gt submit --stack --update-only@ from the bottom branch — is not a row
-- either: no program here walks a stack's pull requests.
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __The receipt-authored check: the review clause /is/ the exit code.__
--      @fix-ci@ says \"monitor with @gh@ … until everything passes\", which
--      asks a model to run a command, read it, and report faithfully on its own
--      work. Here the review of each trip is
--      @gh pr checks N --watch --fail-fast@ (bugbot Phase 5 step 4's own
--      command) at __verdict__: "Agentic.Shell" approves on exit @0@ and
--      objects with the command's own first failing line on nonzero. See
--      'Workflows.Gates.gate', where this is written once.
--
--   2. __Graphite or not is a receipt, decided before the sweep.__ The bugbot
--      skill publishes through @gt@ when Graphite tracks the branch
--      (@GIT_EDITOR=true gt parent@ names its parent) and forbids @git push@
--      there. Here that is @'Workflows.Evidence.gtParent'@'s exit code, asked
--      once, and the two arms call two functions whose publishing paragraphs
--      differ — so the Graphite arm's prompt has no @git push@ in it to obey.
--
--   3. __The priced fan-out — of /trips/, not of reviewers.__ \"Until everything
--      passes\" is an unbounded loop with no budget an operator can read.
--      @'Agentic.Workflow.atMost'@ makes it a number, and it is the skill's own
--      number: \"after three attempts at the same failure without progress,
--      stop and report it rather than thrash\".
--
--   4. __The yielded exhaustion.__ @'Agentic.Workflow.Unsettled'@ carries the
--      candidate, so the exhausted arm reports the state the last repair left
--      and says still-red, instead of throwing the work away or claiming
--      success.
--
--   5. __The protocol is called, not copied.__ bugbot's phases exist once, as
--      'botProtocolFor', and both @green-ci@ and @issue@ call the function
--      built from it. A call is priced at the callee's own body.
--
--   6. __The ledger is bound once.__ bugbot Phase 5 closes with \"If new bot
--      comments appeared during processing, ignore them\" — a scoping
--      invariant maintained by asking the runner to remember. Here the inventory
--      is one handle bound before the loop; a comment that arrives mid-run has
--      no way in, structurally.
--
-- == Why 'Workflows.Gates.gate' and not @revisingOn@
--
-- With an exec review, @AbandonedOn@ is unreachable: "Agentic.Shell" answers a
-- verdict with approve or object and never with a refusal, and a verdict decodes
-- as declined only on an __empty__ answer, which is a thing a model does and a
-- process does not. Here the reviewer is @gh pr checks@.
--
-- == Known gaps, named rather than papered over
--
-- __The ledger carries reviews, not review threads.__ @green-ci@'s ledger is
-- @'Workflows.Evidence.ghPrView'@, which is
-- @gh pr view N --json number,title,headRefOid,files,reviews@: no thread id, no
-- @isResolved@, no @author.__typename@, and no way to see which bot threads a
-- human has joined. bugbot Phase 1 fetches those through @gh api graphql@, and
-- 'inventoryBrief' asks for them. Closing it is one argv in
-- "Workflows.Evidence"; nothing in this module routes around it.
--
-- __The watch runs under a two-minute clock.__ "Agentic.Shell" gives every
-- command two minutes, so checks that outlast it end the gate's question as a
-- gap — the gate did not run — and never as green.
--
-- __The failing checks are fixed after the sweep, not inside its inventory.__
-- bugbot's @checks@ mode lists failing checks in Phase 1 beside the comments;
-- here the sweep handles the comments and the gate the checks, each with the
-- skill's rules for its half.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE MonoLocalBinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Fix.Green
  ( -- * The row
    greenName,
    greenDoc,
    greenHelp,

    -- * The program
    greenProgram,
    greenScript,

    -- * The protocol that is called rather than copied
    Publishing (..),
    botSweepFn,
    botSweepGraphiteFn,
    botProtocol,
    botProtocolFor,
    graphiteBrief,
  )
where

import Data.String (fromString)
import Data.Text (Text)
import Workflows.Prelude
import qualified Agentic.Workflow.Do as W
import Prelude

-- ---------------------------------------------------------------------------
-- The row
-- ---------------------------------------------------------------------------

-- | The name the operator types.
greenName :: Text
greenName = "green-ci"

-- | The one line @wf list@ prints beside the row.
greenDoc :: Text
greenDoc =
  "skills/fix-ci and bugbot's checks mode: sweep the bot threads, then repair until `gh pr checks --watch` exits 0"

-- | The page @wf help green-ci@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __The one input's meaning is the thing to get right.__ @target@ is the
-- /argv/ of both @gh@ commands and therefore a number.
--
-- __It states no price.__ The header above carries the numbers, off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
greenHelp :: Text
greenHelp =
  [wft|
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
  |]

-- | How many repair trips the gate is given.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ Phase 5 step 4: \"after three attempts
-- at the same failure without progress, stop and report it rather than
-- thrash.\"
greenBudget :: Bound
greenBudget = atMost 3

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | The account-scoped @gh@ form every acting turn is told to use.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ and @skills\/fix-ci\/SKILL.md@, which
-- spell every @gh@ call this way. It is shell, so it can only ever be an
-- instruction to an acting turn and never an argv here.
ghAccount :: Text
ghAccount =
  [wft|
  Run every `gh` command as `GH_TOKEN="$(gh auth token --hostname github.com
  --user jwiegley)" gh ...`.|]

-- | What the ledger question asks for.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ Phase 1, steps 4, 6, 7 and 8,
-- compressed to the part that is about /what the inventory is/. Its steps 1–3
-- are @gh@ invocations, and they are the argv of this question rather than
-- instructions inside it.
inventoryBrief :: Text
inventoryBrief =
  [wft|
  This is the pull request's own record, as JSON, straight from the GitHub
  API. Build the complete inventory of unresolved automated-review items in
  it, as a numbered checklist, before any code changes.

  For each item: number, author, category (an inline review thread with a
  resolvable thread id, or a top-level PR comment), file and line where
  applicable, and a one-line summary of the issue raised.

  Filter to unresolved items from bot or automated authors only. An author is
  a bot if its __typename is "Bot" -- which catches cursor, graphite-app,
  github-actions and the rest regardless of how the login is spelled. As a
  fallback for a response missing __typename, also match a login containing
  "bot", "[bot]" or "app/". Exclude every human author: never address, reply
  to, or resolve a human reviewer's comment. A thread belongs to the author of
  its first comment. A bot thread that any human other than the pull
  request's author has replied in stays open: leave it out of the checklist
  and list it after it, under "Left open: a human joined".

  If there are zero such items, reply with exactly

    No unresolved bot comments found

  and nothing else, apart from that list of threads left open.|]

-- | How the sweep publishes, which is the one thing its two functions differ
-- in.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@: \"If Graphite tracks the current
-- branch (@GIT_EDITOR=true gt parent@ names its parent), commit and publish
-- through @gt@ as Phases 2 and 3 direct.\"
data Publishing
  = -- | A branch Graphite does not track: @git push@.
    PlainBranch
  | -- | A branch Graphite tracks: @gt modify@ and @gt submit@, never @git push@.
    GraphiteBranch

-- | Phase 2 step 4's commit, by publishing kind.
commitStep :: Publishing -> Text
commitStep PlainBranch =
  [wft|
  Commit fixes with clear messages referencing what was addressed.|]
commitStep GraphiteBranch =
  [wft|
  Commit fixes with clear messages referencing what was addressed. This is a
  Graphite branch: stage the fixed files by path and commit with
  `GIT_EDITOR=true gt modify --commit --message "<message>" --no-interactive`,
  which also restacks the branches above it locally; if one of those restacks
  conflicts, resolve it the way the `resolve` skill directs and run
  `GIT_EDITOR=true gt continue`.|]

-- | Phase 3, by publishing kind.
pushStep :: Publishing -> Text
pushStep PlainBranch =
  [wft|
  PUSH. Push all commits to the remote branch with `git push`. If the push
  fails due to remote changes, pull with rebase first (`git pull --rebase`),
  then push again.|]
pushStep GraphiteBranch =
  [wft|
  PUSH. This is a Graphite branch: never run `git push` or `git pull
  --rebase` -- both bypass Graphite's branch metadata. Publish with
  `GIT_EDITOR=true gt submit --no-stack --update-only --no-edit
  --no-interactive`. Know what that pushes before you run it:

  - `gt submit` force-pushes, with lease, the current branch and every
    downstack branch whose PR is open and whose branch changed -- including a
    lower PR that was amended or restacked locally and never submitted -- not
    just this PR. `--update-only` skips branches without an open PR;
    `--no-stack` leaves the branches above unpushed.
  - Every PR it rewrites resets its reviewers' "viewed" markers.
  - It refuses a stack that is not restacked. If it does, stop: submit
    nothing further, and report it, naming `/restack` as the user's next step.
  - If it refuses because a remote branch changed since it was last submitted
    or fetched, run `GIT_EDITOR=true gt get --no-interactive` (never with
    `--force`, which overwrites local branches with their remote copies). It
    syncs and restacks the whole current stack, the branches above this PR
    included. Resolve any conflict the way the `resolve` skill directs and run
    `GIT_EDITOR=true gt continue`, rerun the affected tests, and submit again.

  The branches above this PR are restacked locally and left unpublished: list
  them in the report as needing `/bugbot stack` or `/restack` to publish.|]

-- | bugbot's Phases 2 through 5, as one text, for one publishing kind.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@, Phases 2 through 5, with its
-- @gh api graphql@ mutations carried because they are the operative part of
-- Phase 4 and a paraphrase of a mutation is not a mutation.
--
-- Phase 1 is not here: it is the /caller's/ opening question, so that the
-- inventory is a handle bound before anything is fixed. The failing-check
-- steps of the @checks@ mode are not here either: @green-ci@'s gate holds them
-- ('greenRepair').
botProtocolFor :: Publishing -> Text
botProtocolFor publishing =
  [wft|
  Work the inventory below through the remaining phases, in order. Do not skip
  or reorder them. {account}

  FIX. For each item: read the comment carefully and understand the exact
  issue it raises; read the relevant source; make the change that addresses
  it. If the comment is purely informational or a false positive requiring no
  code change, note that explicitly -- you still must reply to it and resolve
  it. {commit}

  {push}

  REPLY AND RESOLVE. After pushing, process every item from the inventory.
  For a review thread, reply explaining what you fixed -- one or two sentences
  -- or why no change was needed, then resolve the thread:

    GH_TOKEN="$(gh auth token --hostname github.com --user jwiegley)" gh api graphql -f query='
      mutation($threadId: ID!, $body: String!) {{
        addPullRequestReviewThreadReply(input: {{pullRequestReviewThreadId: $threadId, body: $body}) {{
          comment {{ id }
        }
      }' -f threadId='THREAD_NODE_ID' -f body='Fixed: <brief explanation>'

    GH_TOKEN="$(gh auth token --hostname github.com --user jwiegley)" gh api graphql -f query='
      mutation($threadId: ID!) {{
        resolveReviewThread(input: {{threadId: $threadId}) {{
          thread {{ isResolved }
        }
      }' -f threadId='THREAD_NODE_ID'

  Confirm the response shows isResolved true; if not, retry once. For a
  top-level comment, reply on the issue with the actual pull request number
  and then minimize the original with classifier RESOLVED.

  VERIFY. Re-fetch every review thread and confirm that each inventory item is
  now resolved or minimized. Retry the reply-and-resolve step for any that are
  not. Report completion only when every item from the original inventory has
  been verified, with the final tally in the form "N/N bot comments
  resolved.", and list every bot thread left open because a human joined it.

  The verification checks only items from the original inventory. If new bot
  comments appeared while you were working, ignore them: they belong to the
  next run.|]
  where
    account = ghAccount
    commit = commitStep publishing
    push = pushStep publishing

-- | The protocol on a plain branch, which is the one 'botSweepFn' runs.
botProtocol :: Text
botProtocol = botProtocolFor PlainBranch

-- | The one rule the skill repeats and the sweep must not bend.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ Phase 1 step 4. It is one argument
-- here so that the two callers of the sweep cannot disagree about it.
humansExcluded :: Text
humansExcluded =
  [wft|
  Exclude every human author, without exception: never address, reply to, or
  resolve a human reviewer's comment. A thread belongs to the author of its
  first comment, and a bot thread that any human other than the pull
  request's author has replied in stays open -- never fix or resolve it, and
  list it in the final report.|]

-- | What the Graphite flag asks. Its answer is an exit code.
graphiteBrief :: Text
graphiteBrief =
  [wft|
  Does Graphite track the current branch? `gt parent` exits 0 when it names
  the branch's parent, and the sweep then commits and publishes through `gt`.|]

-- | What a repairing model is told, beside the failing line, by publishing
-- kind.
--
-- /Source:/ 'Workflows.Gates.repairBrief' (the part that is about /this trip/),
-- @skills\/bugbot\/SKILL.md@'s failing-check steps (Phase 2 steps 1 and 3,
-- Phase 5 step 4) and its publishing step for this branch, with the
-- no-deferral and upstream rules of "Workflows.Rubrics.Discipline" spliced.
greenRepair :: Publishing -> Text
greenRepair publishing =
  [wft|
  {trip}

  {checks}

  {commit}

  {push}

  {noDeferral}

  {upstream}|]
  where
    trip = repairBrief
    checks = checksRule
    commit = commitStep publishing
    push = pushStep publishing
    noDeferral = fixAllRule
    upstream = upstreamRule

-- | bugbot's failing-check rules.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ Phase 2 steps 1 and 3, verbatim in
-- substance.
checksRule :: Text
checksRule =
  [wft|
  The check above is the pull request's CI. Read the failing check's log:
  `GH_TOKEN="$(gh auth token --hostname github.com --user jwiegley)" gh run
  view <run-id> --log-failed` for a GitHub Actions run (the run id is in the
  check's link), otherwise whatever the check's link shows. Fix a failing
  check at its cause, reproducing it locally where the project allows; never
  weaken, skip, or delete a test or check to turn it green. If the check was
  cancelled, or its failure is unrelated to this pull request (a runner
  outage, a flaky network fetch), re-run it with
  `GH_TOKEN="$(gh auth token --hostname github.com --user jwiegley)" gh run
  rerun <run-id> --failed` instead of changing code, and say so. A fix is not
  seen by CI until it is committed and published:|]

-- | The provenance line a settled gate reports under.
greenNote :: Text
greenNote =
  "Outcome: GREEN. The check for rung `"
    <> greenName
    <> [wft|
       ` exited 0. Everything below is what the run produced; the check's own
       approval, and not a model's account of it, is why this says green.|]

-- | The provenance line an exhausted gate reports under.
stillRedNote :: Text
stillRedNote =
  "Outcome: STILL RED. The repair budget for rung `"
    <> greenName
    <> [wft|
       ` ran out with the check still failing -- the skill's three attempts.
       The artefact below is what the last repair produced and the final check
       objected to; every edit the repairs made is still in the tree. Name the
       check that is red and the line it failed on. Do not describe this as
       finished.|]

-- ---------------------------------------------------------------------------
-- The protocol that is called rather than copied
-- ---------------------------------------------------------------------------

-- | bugbot's Phases 2–5 on a plain branch, as the function @fix-ci@'s second
-- sentence asks for.
--
-- An @'Agentic.Workflow.act'@ and not an @ask@: the phases push commits, post
-- replies and resolve threads, and an act at @receipt@ is the only kind of
-- answer the ACP transport grants write authority to.
botSweepFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
botSweepFn = sweepFor PlainBranch

-- | The same phases on a Graphite branch: no @git push@ anywhere in its
-- prompt.
botSweepGraphiteFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
botSweepGraphiteFn = sweepFor GraphiteBranch

-- | One body, two names. A function body is a straight line, so the Graphite
-- question is the caller's, and the answer chooses which of the two it calls.
sweepFor :: Publishing -> Fn '[ 'CodeText, 'CodeText] 'CodeAck
sweepFor publishing =
  function
    (name publishing)
    ( takes @"inventory" Text
        . takes @"exclusions" Text
        $ noParams
    )
    \inventory exclusions -> W.do
      act (tool "bot-sweep") [wf|
          {protocol}

          {exclusions}

          The inventory:

          {inventory}

          Reply DONE when every item in it has been verified resolved.|]
      done
  where
    protocol = botProtocolFor publishing
    name PlainBranch = "green.bots"
    name GraphiteBranch = "green.bots.graphite"

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The gated fix loop.
--
-- One input, @target@: the pull request number, which is the /argv/ of both
-- @gh@ commands, not a string a model parses.
--
-- A ledger bound once, the Graphite question, the sweep that answer chooses,
-- the gate, and a total case over its two endings. The part after the sweep
-- is bound once with @let@ and called from both arms, so it is written once.
greenProgram :: Parameterized
greenProgram =
  taking (input "target" :> noInputs) \target ->
    defining (SomeFn botSweepFn : SomeFn botSweepGraphiteFn : reportTable) W.do
      -- The ledger, bound ONCE. A comment arriving mid-run has no way in,
      -- which is bugbot Phase 5's scoping invariant made structural.
      inventory <- ask (ghPrView target) [wf|{inventoryBrief}|]

      -- Graphite or a plain branch: a receipt, for one question.
      graphite <- passes gtParent [wf|{graphiteBrief}|]

      let watched publishing = W.do
            -- The gate. The objection each repair reads is CI's own failing
            -- line, from bugbot's own watch command.
            gated <- gate (ghPrChecks target) (greenRepair publishing) (reasoning (model "repair")) inventory greenBudget

            case gated of
              Settled state -> W.do
                call_ reportFn (arg greenNote :> arg state :> noArgs)
                stop
              Unsettled state -> W.do
                call_ reportFn (arg stillRedNote :> arg state :> noArgs)
                stop

      if graphite
        then W.do
          call_ botSweepGraphiteFn (arg inventory :> arg humansExcluded :> noArgs)
          watched GraphiteBranch
        else W.do
          call_ botSweepFn (arg inventory :> arg humansExcluded :> noArgs)
          watched PlainBranch

-- | The canned replies a @--scripted@ run answers from.
--
-- __Most questions need no entry.__ @'Agentic.Exec.scriptedDefault'@ answers a
-- flag @yes@ (so the run takes the Graphite arm), a verdict @APPROVE@ — so the
-- gate's check approves on the first trip and the run walks the @Settled@ arm —
-- and a receipt @DONE@. The repair rows are written anyway: they are the
-- prompts a second trip would send, one per arm.
--
-- The keys are the defines themselves, so each is a prefix of the rendered
-- prompt by construction.
greenScript :: [(Text, Text)]
greenScript =
  [ (greenRepair GraphiteBranch, repairedAnswer),
    (greenRepair PlainBranch, repairedAnswer),
    (inventoryBrief, inventoryAnswer)
  ]
  where
    inventoryAnswer =
      [wft|
      1. cursor[bot] — review thread — src/parse.rs:118 — unchecked slice index
         when the header is empty.
      2. graphite-app[bot] — top-level comment — the stack's base branch moved;
         rebase before merging.|]

    -- A text-only fixer's answer: the repair trip is a consultation, whose
    -- tool calls the transport cancels, so it can propose a change and name
    -- the commands that would publish it, and cannot claim to have run them.
    repairedAnswer =
      [wft|
      Proposed fix for the failing check: tests::race_on_tempdir should
      allocate its directory with tempfile::tempdir() and drop it at the end
      of the test, so two concurrent runs cannot collide. Nothing was edited,
      committed or published by this answer: it is the change to make, then
      commit with gt modify --commit and publish with gt submit --no-stack
      --update-only --no-edit --no-interactive.|]
