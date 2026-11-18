-- |
-- Module      : Workflows.Fix.Green
-- Description : The gated fix loop — check, repair, recheck, with the exit code
--               as the review clause.
--
-- == The map: old Markdown -> new program
--
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@                 | here                                                          |
-- +===========================================+===============================================================+
-- | @commands\/fix-ci.md@                     | @green-ci@ — the whole file, which is two sentences and an     |
-- |                                           | unbounded \"monitor … until everything passes\"                |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @commands\/bugbot.md@                     | 'botSweepFn', called by @green-ci@ — @fix-ci@'s second         |
-- |                                           | sentence is a silent, lossy copy of that 89-line protocol, and |
-- |                                           | a call is not a copy                                           |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @commands\/bugbot-stack.md@               | @green-ci@ per pull request; the stack walk is @stack@'s and   |
-- |                                           | not this program's                                            |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/fix-all\/SKILL.md@               | "Workflows.Rubrics.Discipline", spliced into the repair prompt |
-- +-------------------------------------------+---------------------------------------------------------------+
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __The receipt-authored check: the review clause /is/ the exit code.__
--      @fix-ci.md@ says \"monitor with @gh@ … until everything passes\", which
--      asks a model to run a command, read it, and report faithfully on its own
--      work. Here the review of each trip is
--      @ask (ghPrChecks n) [wf|{candidate}|]@ at __verdict__: "Agentic.Shell"
--      approves on exit @0@ and objects with the command's own first failing
--      line on nonzero. The repair reads what CI actually said, not a model's
--      memory of it. See 'Workflows.Gates.gate', where this is written once.
--
--   2. __A missing command is a third outcome, and the corpus has no word for
--      it.__ A check that is absent or outran its clock raises a
--      @GapTransportRefusal@: the gate did not say no, it did not run. Nine
--      corpus commands invoke real argv and not one of them can tell those
--      apart.
--
--   3. __The priced fan-out — of /trips/, not of reviewers.__ \"Until everything
--      passes\" is an unbounded loop with no budget an operator can read.
--      @'Agentic.Workflow.atMost'@ makes it a number, and
--      @'Agentic.Plan.costSummary'@ answers \"between one and n+1 checks\" as two
--      numbers before the run. @wf cost green-ci@ is the pre-spend contract that
--      @fix-ci.md@'s two sentences cannot write.
--
--   4. __The yielded exhaustion.__ Every corpus loop ends at \"until it passes\"
--      and none of them says what happens when it does not.
--      @'Agentic.Workflow.Unsettled'@ carries the candidate, so the exhausted
--      arm hands back the artefact the last repair produced and the final check
--      objected to — the tree keeps every edit — and reports it as still red
--      instead of throwing the work away or claiming success.
--
--   5. __The protocol is called, not copied.__ @bugbot.md@'s five phases exist
--      once, as 'botSweepFn', and @green-ci@ calls it. A call is priced at the
--      callee's own body with the arguments ignored, so sharing it moves
--      @size@, @askNodes@ and every path by nothing — which is why the corpus's
--      reason for copying (\"it is only two sentences\") was never a saving.
--
--   6. __The ledger is bound once.__ @bugbot.md@ Phase 5 closes with \"if new
--      bot comments appeared during processing, ignore them\" — a scoping
--      invariant maintained by asking the runner to remember. Here the inventory
--      is one handle bound before the loop; a comment that arrives mid-run has
--      no way in, structurally.
--
-- == Why 'Workflows.Gates.gate' and not @revisingOn@
--
-- With an exec review, @AbandonedOn@ is unreachable: "Agentic.Shell" answers a
-- verdict with approve or object and never with a refusal, and a verdict decodes
-- as declined only on an __empty__ answer, which is a thing a model does and a
-- process does not. The three-ending ladder ('Workflows.Escalation.escalating')
-- is the right loop when the reviewer is a model whose refusal must end the run.
-- Here the reviewer is @gh pr checks@.
--
-- == One known gap, named rather than papered over
--
-- @green-ci@'s ledger is @'Workflows.Evidence.ghPrView'@, which is
-- @gh pr view N --json number,title,headRefOid,files,reviews@. That carries the
-- pull request's /reviews/ and not its review __threads__: no thread id, no
-- @isResolved@, no @author.__typename@. @commands\/bugbot.md@ Phase 1 steps 2–4
-- fetch exactly those three through @gh api graphql@, and 'inventoryBrief' —
-- which is that phase, transcribed — asks for them. So a live @green-ci@ builds
-- a thinner inventory than the Markdown does, and 'botSweepFn' is handed thread
-- ids it was not given.
--
-- Closing it is __one argv__, and the design of record already names it
-- (@ghGraphqlThreads@, §6.2). It is not written here: every argv in this tree
-- lives in "Workflows.Evidence" so that the one module where the read-only rule
-- could be broken is reviewable as a unit, and a program that spelled its own
-- @running@ pair would be the first exception to that. Reported as a finding
-- against "Workflows.Evidence"; nothing in this module routes around it.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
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
    botSweepFn,
    botProtocol,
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
greenDoc = "sweep the bot threads, then repair until `gh pr checks` exits 0"

-- | The page @wf help green-ci@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __The one input's meaning is the thing to get right.__ @target@ is the
-- /argv/ of both @gh@ commands and therefore a number. An operator who passes a
-- phrase has a run that fails at the command line, and no price can tell them
-- so.
--
-- __It states no price.__ The header above carries the numbers, off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
greenHelp :: Text
greenHelp =
  [wft|
  `commands/fix-ci.md` and `commands/bugbot.md` as one program: build the
  inventory of unresolved bot items from the pull request's own record, run
  `bugbot`'s five phases as a called function rather than a copied paragraph,
  then repair until the checks exit 0.

  **Inputs.**

  * `target` — the pull request. It is the *argv* of both `gh` commands —
    `gh pr view` for the inventory and `gh pr checks` for the gate — so it
    must be the number and nothing else. A phrase here reaches a command line,
    not a model, and `gh` will say so.

  **Transport.** Unattended, with somewhere to write: an adapter of the run's
  own, and `--scratch "$PWD"`, because every repair trip edits your tree and
  the scratch directory is the only place an acting turn may write. Without it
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

  * The inventory is bound once, before the first repair, so a bot comment
    that arrives mid-run has no way into it. That is `bugbot`'s scoping rule
    made structural rather than requested, and it is why a sweep can be said
    to be complete.
  * Three repair trips, and the number is printed before the first one. When
    they run out the run reports the state it is holding and says still-red;
    it does not claim green and it does not throw the repairs away.
  * The sweep is an act and not an ask: it pushes commits, posts replies and
    resolves threads. Under `--engine acp` nobody is between it and your pull
    request, so `--scratch "$PWD"` and a branch you are willing to have
    written to are both part of the invocation.
  |]

-- | How many repair trips the gate is given.
--
-- /Source:/ 'Workflows.Rubrics.Ladder.rungBound' is the same idea one module
-- over: the Markdown ladder orders its rungs by a feeling about weight, and a
-- number an operator can read before spending is what the paragraph was reaching
-- for. This one is the owner's own patience, written down.
greenBudget :: Bound
greenBudget = atMost 3

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | What the ledger question asks for.
--
-- /Source:/ @commands\/bugbot.md@ Phase 1, steps 1–7, compressed to the part
-- that is about /what the inventory is/. Its steps 1–3 are @gh@ invocations, and
-- they are the argv of this question rather than instructions inside it.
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
  "bot", "[bot]" or "app/". Exclude every human author.

  If there are zero such items, reply with exactly

    No unresolved bot comments found

  and nothing else.|]

-- | The five-phase protocol, as one text.
--
-- /Source:/ @commands\/bugbot.md@, Phases 2 through 5, with its @gh api graphql@
-- mutations carried because they are the operative part of Phase 4 and a
-- paraphrase of a mutation is not a mutation.
--
-- Phase 1 is not here: it is the /caller's/ opening question, so that the
-- inventory is a handle bound before anything is fixed rather than a step this
-- text asks a model to remember doing.
botProtocol :: Text
botProtocol =
  [wft|
  Work the inventory below through the remaining phases, in order. Do not skip
  or reorder them.

  FIX. For each item: read the comment carefully and understand the exact
  issue it raises; read the relevant source; make the change that addresses
  it. If the comment is purely informational or a false positive requiring no
  code change, note that explicitly -- you still must reply to it and resolve
  it. Commit fixes with clear messages referencing what was addressed.

  PUSH. Push all commits to the remote branch. If the push fails due to remote
  changes, pull with rebase first, then push again.

  REPLY AND RESOLVE. After pushing, process every item from the inventory.
  For a review thread, reply explaining what you fixed -- one or two sentences
  -- or why no change was needed, then resolve the thread:

    gh api graphql -f query='
      mutation($threadId: ID!, $body: String!) {{
        addPullRequestReviewThreadReply(input: {{pullRequestReviewThreadId: $threadId, body: $body}) {{
          comment {{ id }
        }
      }' -f threadId='THREAD_NODE_ID' -f body='Fixed: <brief explanation>'

    gh api graphql -f query='
      mutation($threadId: ID!) {{
        resolveReviewThread(input: {{threadId: $threadId}) {{
          thread {{ isResolved }
        }
      }' -f threadId='THREAD_NODE_ID'

  Confirm the response shows isResolved true; if not, retry once. For a
  top-level comment, reply on the issue and then minimize the original with
  classifier RESOLVED.

  VERIFY. Re-fetch every review thread and confirm that each inventory item is
  now resolved or minimized. Retry the reply-and-resolve step for any that are
  not. Report completion only when every item from the original inventory has
  been verified, with the final tally in the form "N/N bot comments resolved."

  The verification checks only items from the original inventory. If new bot
  comments appeared while you were working, ignore them: they belong to the
  next run.|]

-- | The one line the corpus repeats and never enforces.
--
-- /Source:/ @commands\/bugbot.md@ Phase 1 step 4, whose last sentence is in bold
-- there. It is one argument here so that the two callers of 'botSweepFn' cannot
-- disagree about it.
humansExcluded :: Text
humansExcluded =
  [wft|
  Exclude every human author, without exception. A human's review comment is not
  this run's business: replying to one on a bot's behalf is how an automated
  sweep starts answering a colleague.|]

-- | What a repairing model is told, beside the failing line.
--
-- /Source:/ 'Workflows.Gates.repairBrief' (the part that is about /this trip/)
-- with @skills\/fix-all\/SKILL.md@'s two standing rules spliced by the caller,
-- which is what that module's haddock asks a caller to do.
--
-- The testing standard is deliberately __not__ here: it is a page, it would be
-- paid for once per trip, and the rule this loop actually needs from it — do not
-- weaken the check — is already 'Workflows.Gates.repairBrief''s second
-- paragraph.
greenRepair :: Text
greenRepair =
  [wft|
  {trip}

  {noDeferral}

  {upstream}|]
  where
    trip = repairBrief
    noDeferral = fixAllRule
    upstream = upstreamRule

-- | The provenance line a settled gate reports under.
greenNote :: Text
greenNote =
  "Outcome: GREEN. The check for rung `"
    <> greenName
    <> [wft|
       ` exited 0. Everything below is what the run produced; the check's own
       approval, and not a model's account of it, is why this says green.|]

-- | The provenance line an exhausted gate reports under.
--
-- /Source:/ 'Workflows.Escalation.remainsNote', specialised. The sentence about
-- what was /not/ asked for is the load-bearing one and is kept: the candidate an
-- exhausted loop yields is the one the last repair produced and the final check
-- objected to, not one produced in answer to that objection.
stillRedNote :: Text
stillRedNote =
  "Outcome: STILL RED. The repair budget for rung `"
    <> greenName
    <> [wft|
       ` ran out with the check still failing. The artefact below is what the
       last repair produced and the final check objected to; no trip was spent
       answering that last objection, and every edit the repairs made is still
       in the tree. Name the check that is red and the line it failed on. Do not
       describe this as finished.|]

-- ---------------------------------------------------------------------------
-- The protocol that is called rather than copied
-- ---------------------------------------------------------------------------

-- | @commands\/bugbot.md@'s Phases 2–5, as the function @fix-ci@ copies in one
-- sentence.
--
-- An @'Agentic.Workflow.act'@ and not an @ask@: the phases push commits, post
-- replies and resolve threads, and an act at @receipt@ is the only kind of
-- answer the ACP transport grants write authority to. The corpus's version of
-- that distinction is the hope that a reviewer will not edit.
botSweepFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
botSweepFn =
  function
    "green.bots"
    ( takes @"inventory" Text
        . takes @"exclusions" Text
        $ noParams
    )
    \inventory exclusions -> W.do
      act (tool "bot-sweep") [wf|
          {botProtocol}

          {exclusions}

          The inventory:

          {inventory}

          Reply DONE when every item in it has been verified resolved.|]
      done

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The gated fix loop.
--
-- One input, @target@: the pull request number, which is the /argv/ of both
-- @gh@ commands, not a string a model parses.
--
-- Three parts: a ledger bound once, the gate, and a total case over its two
-- endings.
greenProgram :: Parameterized
greenProgram =
  taking (input "target" :> noInputs) \target ->
    defining (SomeFn botSweepFn : reportTable) W.do
      -- The ledger, bound ONCE. A comment arriving mid-run has no way in,
      -- which is `bugbot` Phase 5's scoping invariant made structural.
      inventory <- ask (ghPrView target) [wf|{inventoryBrief}|]

      -- The protocol `fix-ci` copies in prose, called instead of copied.
      call_ botSweepFn (arg inventory :> arg humansExcluded :> noArgs)

      -- The gate. The objection each repair reads is CI's own failing line.
      gated <- gate (ghPrChecks target) greenRepair (reasoning (model "repair")) inventory greenBudget

      case gated of
        Settled state -> W.do
          call_ reportFn (arg greenNote :> arg state :> noArgs)
          stop
        Unsettled state -> W.do
          call_ reportFn (arg stillRedNote :> arg state :> noArgs)
          stop

-- | The canned replies a @--scripted@ run answers from.
--
-- __Most questions need no entry.__ @'Agentic.Exec.scriptedDefault'@ answers a
-- verdict @APPROVE@ and a receipt @DONE@ — so the gate's check approves on the
-- first trip and the run walks the @Settled@ arm, and the bot sweep's act and
-- the report call answer @DONE@. The repair's row is written anyway: it is the
-- prompt a second trip would send, and a table that only covers the path taken
-- is a table that goes stale the first time the gate objects.
--
-- The keys are the defines themselves, so each is a prefix of the rendered
-- prompt by construction.
greenScript :: [(Text, Text)]
greenScript =
  [ (greenRepair, repairedAnswer),
    (inventoryBrief, inventoryAnswer)
  ]
  where
    inventoryAnswer =
      [wft|
      1. cursor[bot] — review thread — src/parse.rs:118 — unchecked slice index
         when the header is empty.
      2. graphite-app[bot] — top-level comment — the stack's base branch moved;
         rebase before merging.|]

    repairedAnswer =
      [wft|
      tests::race_on_tempdir now allocates its directory with
      tempfile::tempdir()
      and drops it at the end of the test, so two concurrent runs cannot
      collide.|]
