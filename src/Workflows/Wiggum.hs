-- |
-- Module      : Workflows.Wiggum
-- Description : The top of the loop — work, checkpoint, verify, with a price
--               printed before the first round.
--
-- == The map: Markdown -> program
--
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@                  | here                                                         |
-- +============================================+==============================================================+
-- | @skills\/wiggum\/SKILL.md@                 | @wiggum@ — this program: the loop, the Definition of Done    |
-- |                                            | ('doneCriteriaBrief'), the cadence                           |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/wiggum\/resources\/@               | the round's working brief ('workBrief'): the testing rules,  |
-- | @tests-and-verdicts.md@,                   | the five verdicts, and the policies that bind a unit inside  |
-- | @working-policies.md@, @reviews.md@        | a program; the triage scale the judge holds findings to      |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/wiggum\/resources\/git.md@         | the currency step ('currencyBrief') and its three exit-code  |
-- |                                            | postconditions; the commit rules ('roundCommitStyle')        |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/wiggum\/resources\/fess-audit.md@  | 'wiggumCheckpointFn' — the final audit, over the whole       |
-- |                                            | branch against its base                                      |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/wiggum\/resources\/@               | @call_ 'Workflows.Partner.cleanupRoundFn'@ — the consumer     |
-- | @partner-review.md@, Consumer role         | role, draining observation files                             |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/wiggum\/resources\/@               | the endings: 'stillRemainsNote', 'cannotJudgeNote',          |
-- | @stop-and-escalate.md@                     | 'conflictNote', 'notCurrentNote', 'notIndependentNote'       |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/halt\/SKILL.md@, @## Hand-off@     | 'wiggumReportBrief' — the close every final report ends in   |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/commit\/SKILL.md@ (called, with    | @call_ 'Workflows.Git.Commit.commitFn'@                       |
-- | @resources\/git.md@'s Commits rules as     |                                                              |
-- | the caller's style)                        |                                                              |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/resolve\/SKILL.md@                | @call 'Workflows.Git.Stack.resolveFn'@                        |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/fess\/SKILL.md@ (the rubric the   | 'Workflows.Rubrics.Fess.fessRoster' spread by                 |
-- | @fess-auditor@ specialist is projected     | 'Workflows.Panels.withEvidence', ending in                    |
-- | from)                                      | @call_ 'Workflows.Fess.fessReportFn'@                   |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/parallel\/SKILL.md@                | the sentinel probe, once, as this run's own precondition —    |
-- |                                            | under a free gate on @run.engine@ that is the /real/ test of  |
-- |                                            | a separate evaluator ('sharedSessionNote') — plus the fan-out |
-- |                                            | cap, /computed/ by 'stageWaves'                               |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @skills\/refocus\/SKILL.md@                 | 'refocusFn' before every work round, with hourly agent checks |
-- +--------------------------------------------+--------------------------------------------------------------+
-- | @commands\/run-orchestrator.md@ (retired:   | 'roundStages' and 'stageWaves' — its steps 1–8 as the        |
-- | deleted in nix @b8979411@, no successor)   | round's obligation graph, sorted in Haskell                  |
-- +--------------------------------------------+--------------------------------------------------------------+
--
-- The skill is now a spine with resources (nix @61f6d275@ split it; the
-- @commands\/@ that started and fed it were folded in or deleted by
-- @749731f9@, @b8979411@ and @9d654160@). The one retired row above is kept because the round's obligation
-- table was read from it and nothing in the current corpus replaces it.
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == Why this row is built last
--
-- @doc\/design.md@ §7.4 row 1 says it: \"@wiggum@, __built last__: it calls
-- almost everything.\" Five of its eight declared callees are shared functions:
-- @refocusFn@, @commitFn@, @resolveFn@, @cleanupRoundFn@ and @fessReportFn@.
-- This module owns the round, checkpoint and report. What is /new/ here is the shape:
-- a bound, a verdict set and named endings, which is the one thing an
-- autonomous loop must have before it starts and the corpus's version of it
-- does not.
--
-- == The leveling-up, item by item
--
--   1. __The loop has a price.__ This is wave 5's gate
--      (@doc\/design.md@ §8) and the whole reason the row exists:
--      @wf cost wiggum@ prints a finite @maxFold@ over finitely many paths
--      before the first token. @SKILL.md@'s loop is \"repeat until the
--      Definition of Done holds or a stop condition fires\", which is a budget
--      nobody can read, and every bound in it is a word: \"a bounded number of
--      attempts (default 3)\", \"roughly 3-5 at a time\", \"about four hours of
--      active work\". Here the bound is @'Agentic.Workflow.atMost'@, the rounds
--      are unrolled and counted, and the fan-out cap is @'stageWaves'@'s widest
--      wave rather than a guess.
--
--   2. __The durable-state section dissolves, exactly as the design predicted.__
--      @resources\/obr.md@'s durable artefacts are the frozen plan, the handoff
--      and (when one is kept) the journal. The frozen plan is a program
--      __input__ — which is what makes \"read-only for the purpose of lowering
--      the bar\" true rather than requested, since no question in this program
--      can write to an input and the plan reaches the verifier's brief in
--      ordinary Haskell before the 'Agentic.Builder.Program' exists. The handoff
--      is a __handle__ ('handoffBrief'), bound over receipts and read by the
--      verifier. The journal is @account-halt@'s @journalFn@, which is a
--      different row.
--
--   3. __The endings are a sum type, and the escalations are written.__
--      @WORK COMPLETE@ \/ @WORK REMAINS@ \/ @WORK BLOCKED@ is
--      "Workflows.Escalation"'s own vocabulary, transplanted /from this skill/
--      in wave 1 and reaching its first caller here. The exhausted arm yields
--      its candidate, which is literally the stop-and-escalate resource's
--      \"report where you are, what you tried, and what you need\" — and the
--      refusal arm is the stop-and-escalate condition for requirements that
--      turned out to be ambiguous.
--
--   4. __\"Never submit or push the stack in the loop\" is absent from the
--      program's argv, and an instruction to its acting turns.__ @SKILL.md@
--      (loop step 5), @resources\/git.md@ and @resources\/working-policies.md@
--      all say it, because it is the one irreversible thing an unattended loop
--      could do, and all three now name it as the human's step in the @halt@
--      skill's Hand-off. There is no push argv reachable from this module, no
--      @gh pr create@ and no @gt submit@, and every question at @text@, @flag@
--      or @verdict@ is a consultation whose tool calls the transport cancels:
--      so the program itself cannot publish, and grep this file for @push@ and
--      the answer is this paragraph, the briefs that forbid it, and the
--      report's hand-off that names it as the person's step. The acts that edit
--      — the round, the currency step, the cleanup, the report — are effects,
--      and @Agentic.Acp.permissionByIntent@ grants every tool call their turns
--      ask for: nothing structural stops one of them running @git push@, and
--      only its brief forbids it. @--scratch@ sets where they work; it does
--      not sandbox them.
--
--   5. __The verifier is not the worker, and most of that is a type.__
--      \"Verification comes from a separate evaluator, not from grading your own
--      work\" is the skill's sharpest sentence and it has no mechanism. Here the
--      round's account is written over @git log@'s bytes, the suite's verdict is
--      the suite's own exit code, the audit is eleven independent stances on
--      three serving rungs, and the done-criteria judge is a party that answered
--      none of them.
--
--      __The part that is /not/ a type is the one the sentence is really
--      about__, and it is a fact rather than a shape: a party can be a different
--      /addressee/ and still be the same conversation. That is the engine's
--      doing, not the program's, and the program can only refuse to start — which
--      is 'sharedSessionNote', taken in Haskell over @run.engine@ before anything
--      is spent. Read that note for why the sentinel probe underneath it cannot
--      do this job.
--
--   6. __Steps 5 and 6 of @run-orchestrator.md@ stop being questions.__ \"Check
--      task dependencies\" and \"identify tasks that can run in parallel\" were,
--      in that retired file, work given to a coordinator /model/. Here the
--      round's obligations are 'roundStages' — a @[(Text, [Text])]@ — and
--      'stageWaves' is a layered topological sort over it: __zero questions,
--      zero paths__ (tier 1), and the answer is spliced into the round's own
--      brief. That is @doc\/design.md@ §7.2 row 59's rework, and it is the
--      reason that command was a fold into this row rather than a row of its
--      own.
--
--   7. __The audit is called, not described.__ The skill's loop step 3 and
--      @resources\/fess-audit.md@ ask for a @fess@ audit by name and cannot make
--      one happen. 'wiggumCheckpointFn' spreads
--      'Workflows.Rubrics.Fess.fessRoster' over the diff and the receipts and
--      ends in @call_ 'Workflows.Fess.fessReportFn'@, with the original request
--      folded into all eleven briefs by 'Workflows.Fess.requesting' — where the
--      request is the frozen plan, which is what that file's context snapshot
--      asks for first.
--
--   8. __The currency step is held to three exit codes.__ @git diff --check@
--      first, for a marker left in the working tree. Then
--      'Workflows.Evidence.gitOnBranch' (@git symbolic-ref HEAD@): a rebase
--      stopped partway leaves @HEAD@ detached, and once its conflicted paths
--      are @git add@ed — markers and all — @git diff --check@ (which compares
--      the working tree with the index) is clean and the detached @HEAD@
--      already descends from the base, so only this check sees it; a no is
--      'stoppedNote'. Then 'Workflows.Evidence.gitIsAncestor', the question
--      @resources\/git.md@ step 6 proves with (\"@git merge-base
--      --is-ancestor \<remote\>\/\<base\> \<new-tip\>@ succeeds\"): the
--      step is told to /abort/ a rebase whose conflict would need a guess about
--      intent, an aborted rebase leaves a clean tree on the old base, and a no
--      is 'notCurrentNote'. Each of the three was reproduced in a scratch
--      repository.
--
-- == Five honest notes
--
-- __The audit runs once per run, not once per commit.__ @SKILL.md@'s loop step 3
-- audits every commit that advances the work; @resources\/fess-audit.md@ then
-- carves out the fix commits and cleanup commits made through a sub-agent, and
-- closes with the obligation this program keeps: \"Before declaring the work
-- done, run one final audit whose range covers the last work commit and every
-- fix or cleanup commit after it, even if the most recent commits were
-- themselves fixes, plus every rewritten commit that Scope adds.\" One audit
-- over @git diff \<base\>@ immediately before the verdict is that sentence —
-- its range is the whole branch, so it covers every later fix, cleanup and
-- rewritten commit by construction; K audits would be K eleven-stance fan-outs
-- for a Definition-of-Done clause that is stated once. The per-commit audit is a
-- row that already exists — @wf run fess@ — and an operator who wants it per
-- commit has it.
--
-- __@fessAudit@ is a 'Agentic.Workflow.Parameterized' and not a
-- 'Agentic.Workflow.Fn', so it cannot be @call_@ed.__ What is callable is
-- @fessReportFn@; what is /shared/ is everything else the flagship exports —
-- the roster, the closing, the request fold and both provenance notes. So the
-- eleven briefs exist once, in "Workflows.Rubrics.Fess", and the fan-out here is
-- the same 'Workflows.Panels.withEvidence' call the flagship makes. No rubric
-- text is copied; the fan-out /statement/ is written twice, and turning it into a
-- function would mean rewriting a flagship whose numbers @ci\/workflows.sh@ pins.
--
-- __The restack's advancing command is an
-- @'Agentic.Workflow.act'@ with no argv.__ @resources\/git.md@ says \"on a
-- Graphite stack … @gt restack --downstack --no-interactive@; otherwise …
-- @git rebase --update-refs \<remote\>\/\<base\>@\" — which command that is,
-- is a fact about the repository and not about this program, so naming one
-- would make the argv a lie half the time. What /is/ program-authored is the
-- doctrine (@call resolveFn@, the same body both @stack@ rungs call) and the
-- three postconditions (@git diff --check@, @git symbolic-ref HEAD@ and
-- @git merge-base --is-ancestor@, all exit codes). The row that runs the advancing command with a real argv is
-- @wf run stack@, and it is a program rather than a function, so it cannot be
-- called from here.
--
-- __The bound is spent inside one run.__ The stop-and-escalate resource asks
-- that the attempt count be recorded \"in the handoff state so it survives
-- compaction\". A count that survives a fresh process is state outside any
-- program, and this one does not pretend to carry it: what it has instead is
-- @atMost 2@, printed by @wf cost@ before anything is spent, and an
-- @UnsettledOn@ arm that hands back the candidate rather than thrashing.
--
-- __The two rounds are unrolled, and could now be a revision.__ agent-cat's
-- @'Agentic.Workflow.amendWith' (call roundFn …)@ makes a whole straight-line
-- round expressible as a revision's amendment ("Workflows.Gates" states the
-- grammar), where this module used to say a revision could amend only by one
-- question. The rounds here are still unrolled: round two is entered behind a
-- free test over round one's own last line, the endings branch, and converting
-- would be a restructuring with its own price — an owner's decision, not a
-- comment's.
--
-- == What stays with the skill, honestly
--
-- These are harness-level policies, not runs to price, and each is here because
-- pretending otherwise would be the manufacture the @fess@ audit exists to catch.
--
--   * __The stop, pause and halt override.__ The Definition of Done opens: \"A
--     user request to stop, pause, or halt overrides everything below: follow
--     the @halt@ skill.\" A mid-run human interrupt is a harness event — no
--     question in this program can observe one, so the override belongs to
--     whoever is holding the run, exactly as the skill states it. What the
--     program does carry is the @halt@ skill's Hand-off, which closes every
--     report ('wiggumReportBrief').
--   * __Refresh after compaction.__ Re-read the skill and its resources by
--     path, refocus, run a baseline verification, and treat the recorded
--     sentinel-probe verdict as expired. A compaction is an event in the
--     harness's context window and is invisible to a program: there is nothing
--     here to observe it, and a run that could not see it cannot branch on it.
--     What the section /demands/ does survive — the baseline verification before
--     touching anything new, and a fresh probe, both at the top of
--     'wiggumProgram' on every run.
--   * __The durable files.__ @obr@ issues, @PLAN.org@, the handoff Markdown, the
--     journal (@resources\/obr.md@). The plan and the handoff are an input and a
--     handle here (see item 2), which is the part that belongs in a program; the
--     /files/ that survive a machine death belong to the harness, and
--     @account-halt@ is the row that writes one.
--   * __The working policies that are about the environment.__
--     @CARGO_TARGET_DIR@, @~\/Products@ for build products, @direnv exec .@,
--     @git-surgeon@ over plain @git@ (@resources\/working-policies.md@, which
--     now calls the toolchain rules defaults a project's own instructions
--     override). Every one of them is an environment or tooling decision for
--     whoever is holding the hands, and none of them is expressible:
--     "Agentic.Shell" runs an argv with @proc@ and never a shell, so this tree
--     cannot set an environment variable at all. The policies that bind a
--     /unit/ — smallest change, the abstraction discipline, the testing rules,
--     no pushing — are in 'workBrief'.
--   * __\"Do not enter this mode on your own — only when the user invokes it.\"__
--     A rule about who may /start/ a run, which is the invocation
--     (@wf run wiggum@) and not the program. The program has nothing to say
--     about it, and says nothing.
--   * __The Git cadence.__ @resources\/git.md@: bring the branch current at a
--     unit boundary, and \"if no such checkpoint has come for about four hours of
--     active work, do it at the next unit boundary\". Here the cadence /is/ the
--     program's shape: one currency step, between the last round and the
--     checkpoint, so a restack and a commit never collide in one step.
--   * __PAL MCP, and the adversarial round.__ The PAL rows (the @confer@
--     family) are @Parameterized@, so none can be called from here, and this
--     program runs no PAL round. The adversarial round is a Definition-of-Done
--     conjunct for significant design work, so the judge holds the run to it:
--     the round's worker is told the policy (use PAL if it is working; record a
--     SKIPPED round if not), the handoff reports it, and a run that did
--     significant design work with neither on record is not done.
--   * __Stop-and-escalate conditions 4, 6 and 7__ — a sub-agent's unusable
--     output twice or a PAL disagreement, a secret about to enter context, a
--     destructive or irreversible step — have no referent among this program's
--     own questions. Conditions 6 and 7 bind the acting agent and are in
--     'workBrief', as a stop; condition 4 is about dispatches that agent makes
--     itself, and stays with it. The program's own conditions are 1
--     ('verdictTrips'), 2 ('cannotJudgeNote'), 3 ('conflictNote',
--     'notCurrentNote') and 5 ('notIndependentNote').
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE FlexibleContexts #-}
{-# LANGUAGE MonoLocalBinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Wiggum
  ( -- * The program
    wiggumProgram,
    wiggumDoc,
    wiggumHelp,
    wiggumScript,

    -- * The retired @run-orchestrator.md@'s dependency graph, sorted in Haskell
    roundStages,
    stageGraph,
    stageWaves,
    roundWaves,
    roundFanOut,

    -- * The functions
    wiggumRoundFn,
    wiggumCheckpointFn,
    wiggumReportFn,
    wiggumTable,

    -- * The three bodies a second loop over the same shape borrows
    loopRoundFn,
    loopCheckpointFn,
    loopReportFn,

    -- * The defines a second loop's own term holes
    restacker,
    verdictTrips,
    orchestration,
    baselineBrief,
    currencyBrief,
    markersBrief,
    onBranchBrief,
    currentBrief,
    doneCriteriaBrief,
    continuationBrief,
    brokenBaseNote,
    conflictNote,
    stoppedNote,
    notCurrentNote,
    notIndependentNote,
    doneNote,
    stillRemainsNote,
    cannotJudgeNote,

    -- * The two places an absent input is given a meaning
    trunkOf,
    parityClause,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Fess
  ( fessClosing,
    fessReportFn,
    fessScript,
    requesting,
    verifiedIndependence,
  )
import Workflows.Git.Commit
  ( CommitRung (Commit),
    commitFn,
    commitScript,
  )
import Workflows.Git.Stack
  ( StackRung (Restack),
    resolveFn,
    rungSpecialists,
    stackScript,
  )
import Workflows.Partner
  ( PartnerRole (Cleanup),
    cleanupRoundFn,
    observationsDir,
    partnerScript,
  )
import Workflows.Prelude
import Workflows.Refocus (refocusCadence, refocusExample, refocusFn, refocusScript)
import Prelude

-- ---------------------------------------------------------------------------
-- The two parties that are this program's own
-- ---------------------------------------------------------------------------

-- | The party a round's unit of work is done through.
--
-- A @tool@ with __no__ argv, for 'Workflows.Git.Commit''s reason: the argv of
-- \"advance one logical unit of work\" is whatever the plan says, and an
-- @'Agentic.Workflow.act'@ at @'Agentic.Raw.CodeAck'@ is the only kind of answer
-- the ACP transport grants write authority to. Everything this tree /can/ name
-- as an argv is in "Workflows.Evidence"; this is a case where it cannot, and the
-- act is where that shows.
worker :: Party 'IsTool
worker = tool "wiggum-work"

-- | The party the currency step is taken through.
--
-- A @tool@ with no argv, and the module header says why: whether the advancing
-- command is @gt restack@ or @git rebase@ is a fact about the repository. What
-- is program-authored either side of it is the doctrine (@resolveFn@) and the
-- three postconditions (@'Workflows.Evidence.gitDiffCheck'@,
-- @'Workflows.Evidence.gitOnBranch'@ and @'Workflows.Evidence.gitIsAncestor'@).
restacker :: Party 'IsTool
restacker = tool "wiggum-restack"

-- ---------------------------------------------------------------------------
-- Tier 1 — decided in Haskell, before the program exists
-- ---------------------------------------------------------------------------

-- | The base the branch is brought up to date with, and measured against.
--
-- /Source:/ @skills\/wiggum\/resources\/git.md@, @## Bringing the branch
-- current@: fetch the base, then rebase \"onto the remote-tracking ref, never a
-- stale local copy\", and prove currency against @\<remote\>\/\<base\>@; and
-- @resources\/reviews.md@ rung 3, \"fetch the remote-tracking base (for example
-- @origin\/main@, or the stack parent; never a local @main@)\". So the default
-- is @origin\/main@, the remote-tracking ref, and no longer @main@ — which named
-- a local branch and could be stale or carry commits the remote lacks. A given
-- base is taken as given: name the remote-tracking ref (or a stack parent) to
-- measure against something else.
--
-- __Tier 1__ ("Workflows.Deciders"): zero questions and __zero paths__, because
-- it shapes an argv rather than adding a branch. Total on @\"\"@, which is house
-- rule 6.
trunkOf :: Text -> Text
trunkOf b
  | T.null (T.strip b) = "origin/main"
  | otherwise = T.strip b

-- | The Definition of Done's last conjunct, which exists only when a target was
-- given.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@, two sentences of it: \"\\\"Parity\\\"
-- means the work matches a named reference target … Either way, done requires
-- every objective of the current plan complete and independently verified; a
-- target adds the parity check to that\" and the Definition of Done's own \"If a
-- parity target was given, a parity check reports PASS, with evidence.\"
--
-- __Tier 1, and the case the corpus states and cannot select between.__ Both
-- halves of that conditional are written here, one is chosen before the
-- 'Agentic.Builder.Program' exists, and @wf plan wiggum --raw@ prints the
-- conjunct the verifier will actually be held to.
parityClause :: Text -> Text
parityClause t
  | T.null (T.strip t) =
      [wft|
      - no parity target was given, so there is no parity check: "done" means
        every objective of the frozen plan below is complete AND independently
        verified, and nothing more is required of the work than the plan asks
        for;|]
  | otherwise =
      [wft|
      - a parity target WAS given, so a parity check against it reports PASS,
        with evidence rather than by assertion, on top of every objective of the
        frozen plan below being complete and independently verified. The
        target: {target};|]
  where
    target = T.strip t

-- ---------------------------------------------------------------------------
-- The retired run-orchestrator.md's dependency graph, sorted in Haskell
-- ---------------------------------------------------------------------------

-- | A round's obligations: the name, what it is, and what must be done first.
--
-- /Source:/ @commands\/run-orchestrator.md@'s numbered steps 1–8 — a retired
-- source, deleted from the corpus in nix @b8979411@ (2026-10-29) with no
-- successor — folded onto @skills\/wiggum\/SKILL.md@'s loop (steps 1 and 2:
-- advance one unit, commit it), which is where those steps happen and which
-- still reads the same.
--
-- __Two of that file's eight steps are deliberately not rows here__, and they
-- are the two @doc\/design.md@ §7.2 row 59 calls the rework: step 5 (\"check
-- task dependencies\") and step 6 (\"identify tasks that can run in parallel\").
-- They are not obligations, they are 'stageWaves' — a pure function of the third
-- column below. In the corpus they are work handed to a coordinator model, which
-- is a question asked about a table the program already holds.
roundStages :: [(Text, Text, [Text])]
roundStages =
  [ ( "decompose",
      "break the remaining work into concrete units and name the ONE this round advances",
      []
    ),
    ( "findings",
      "record what the investigation established, so the next round does not rediscover it",
      ["decompose"]
    ),
    ( "advance",
      "carry out that one unit -- a coherent change that builds and passes",
      ["decompose"]
    ),
    ( "commit",
      "commit it as an atomic, ordered series, through the standing commit discipline",
      ["advance"]
    ),
    ( "verify",
      "say what actually works against what should work, from the commands' own output",
      ["commit"]
    ),
    ( "account",
      "say where the round leaves the work, ending with the round's verdict word",
      ["findings", "verify"]
    )
  ]

-- | 'roundStages' with the descriptions dropped: the dependency graph itself.
stageGraph :: [(Text, [Text])]
stageGraph = [(n, ds) | (n, _, ds) <- roundStages]

-- | The layered topological sort: each wave is the set of stages whose
-- dependencies are all already done, so the stages within a wave are independent
-- of one another.
--
-- This is the whole of @run-orchestrator.md@ steps 5 and 6, and it costs
-- __zero questions and zero paths__: it is ordinary Haskell over an ordinary
-- list, applied before the 'Agentic.Builder.Program' exists.
--
-- __The cycle arm is written, and it is why this function is total.__ A table
-- with a dependency cycle has no next wave, and rather than loop forever this
-- emits what is left as one final wave. 'stageGraph' has no cycle; that is a
-- fact about the table, and the arm below is what makes it a fact this function
-- does not have to be trusted about.
stageWaves :: [(Text, [Text])] -> [[Text]]
stageWaves g = go (map fst g) []
  where
    go [] _ = []
    go pending settled =
      case [n | n <- pending, all (`elem` settled) (depsOf n)] of
        [] -> [pending]
        wave -> wave : go [n | n <- pending, n `notElem` wave] (settled <> wave)

    depsOf n = concat [ds | (m, ds) <- g, m == n]

-- | 'stageGraph', sorted.
roundWaves :: [[Text]]
roundWaves = stageWaves stageGraph

-- | The widest wave — this round's fan-out, __computed__.
--
-- /Source:/ @skills\/wiggum\/resources\/working-policies.md@, @## Fan-out@ —
-- \"Bound fan-out to what you can review (roughly 3-5 at a time …)\", under the
-- @parallel@ skill's own cap — which is a guess about a number the graph above
-- determines. "Workflows.Panels"' header says the arity discipline is what
-- survives of that skill; this is the arity, and it is arithmetic rather than
-- advice.
roundFanOut :: Int
roundFanOut = maximum (1 : map length roundWaves)

-- | The waves, as the text a round's brief carries.
--
-- Derived from the same table the graph is built from, so a stage added to
-- 'roundStages' reaches the brief __by being added__ — which is
-- 'Workflows.Panels.memberNote''s rule at a different table.
orchestration :: Text
orchestration =
  [wft|
  The obligations of one round, in dependency order. This ordering is not
  advice and was not computed by anybody you can argue with: it is a
  topological sort of the round's own dependency table, done before this
  question existed.

  {waves}

  What each obligation is:

  {table}

  Stages listed together on one line are independent of each other and may be
  advanced together. The widest line has {width} stages in it, so that is this
  round's fan-out -- not a number somebody guessed, and not a licence to widen
  it. Do not reorder the lines, and do not start a stage whose line has not
  been reached.|]
  where
    waves =
      numbered
        [T.intercalate ", " w | w <- roundWaves]
    table = bullets [(n, what) | (n, what, _) <- roundStages]
    width = tshow roundFanOut

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | What the baseline flag's words say.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@ @## Refresh after compaction@ step 3 —
-- \"Run a baseline verification … to confirm the current state before touching
-- anything new. Starting new work on an already-broken base only makes it
-- worse.\"
--
-- The words go to the child's standard input, which @nix flake check@ does not
-- read; they are here because @wf plan --raw@ prints them, so a reader of the
-- plan can see what the exit code is being asked about. That is
-- "Workflows.Gates"' own reason for writing one.
baselineBrief :: Text
baselineBrief =
  [wft|
  The baseline verification, before any new work: does this tree already build
  and pass? A nonzero exit here ends the run, because starting new work on an
  already-broken base only makes it worse.|]

-- | What the round's working act is told.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@ @## The loop@ item 1, verbatim on the
-- part that is a judgment about size, and its @### Cadence@; then the rules
-- that bind a /unit/ inside a program, each from the resource that states it:
--
--   * @resources\/working-policies.md@ — the smallest change with no scope
--     creep, the @abstraction-review@ discipline, PAL if it is working (and a
--     recorded skip if not), and never anything that pushes, submits or posts
--     to a pull request;
--   * @resources\/reviews.md@ rung 2 — \"Fixing what the work uncovers is not
--     scope creep; unrequested refactors, reformatting, renames, and upgrades
--     are\", and the narrowed fix-all rule
--     ('Workflows.Rubrics.Discipline.fixAllRule');
--   * @resources\/tests-and-verdicts.md@ — proportionate testing, the
--     regression test for every bug fix, no test theater, the five verdicts and
--     \"only PASS counts as a gate's evidence\", background builds within the
--     refocus skill's bounded waits, and measuring under the host's real load;
--   * @resources\/stop-and-escalate.md@ conditions 6 and 7 — a secret's value,
--     and a destructive or irreversible step — as a stop, because the acting
--     agent is the only party here that could meet either;
--   * @SKILL.md@'s Confer via PAL — the adversarial round before significant
--     design work is declared done, which the Definition of Done requires.
--
-- The environment policies (@CARGO_TARGET_DIR@, @~\/Products@, @direnv exec@)
-- are not repeated: the module header says why a program cannot carry them, and
-- the acting agent's own harness does.
workBrief :: Text
workBrief =
  [wft|
  Advance the work by ONE logical unit: a coherent change that builds and
  passes on its own, tested as below. If that unit is very small, take a larger
  step instead -- a commit cycle is slow, and committing too often slows the
  work down without making it safer. Do not batch many units into one giant
  change either, and do not stop mid-unit.

  Make the smallest change that fully solves the task, with no scope creep, and
  keep a steady focus on the goal you were given. Fixing what the work uncovers
  is not scope creep; unrequested refactors, reformatting, renames, and
  upgrades are. Do not circumvent an existing abstraction merely to reach the
  goal expediently: the goal is the outcome and also the principled way of
  reaching it. When the task does not fit the shared path, extend or correct
  the abstraction instead of routing around it, and say that you did.

  {noDeferral}

  Test the unit in proportion to its scope and risk: the build plus the tests
  its change affects, and a regression test for every bug fix that fails
  without the fix and passes with it. Everything you change or add gets a real
  test that would fail if the code were wrong, or an explicit reason why none
  can; no test theater -- when the build already proves a change, such as a
  config value or a rename the compiler checks, say so instead of adding a
  test. Never weaken, skip, or delete existing tests, and never hardcode outputs
  to satisfy a check: that is reward hacking, and it defeats the loop.

  Give every gate you run one verdict and keep the verdicts distinct; never
  collapse them into a pass count. PASS: it ran and passed. FAIL: it ran and
  failed. SKIPPED: deliberately not run, with the reason. NO-COVERAGE: it ran,
  but the tests that ran exercise none of the changed code. INCOMPLETE: it was
  empty, unrunnable, timed out, or cut short, such as a filter that matched no
  test. Only PASS counts as a gate's evidence. Start long builds and tests in
  the background, within the bounded waits below, and run the whole sweep
  before reporting rather than stopping at the first failure. Measure under the
  host's real load; never stop, pause, or slow other sessions' work.

  Use PAL MCP for genuine plans, designs and significant decisions if it is
  working. Before declaring significant design work done, run its adversarial
  round: one PAL consensus call with both configured reasoning models in the
  against stance, given the diff and the latest review report. If PAL is not
  working, skip it and record the round as SKIPPED.

  Never push, submit, or post to a pull request: that is a person's step after
  this run. Stop and say why, instead of proceeding, if a secret's value -- a
  credential, key, token, or certificate -- would enter your context, an argv,
  a log, a file, or your output, or if a step would be destructive or
  irreversible (data loss, force-pushing or submitting shared history,
  deleting work or data): write such a step as a script for a person to review
  and run, and name its path.

  {refocusCadence}

  When the unit is finished and the tree builds and passes, reply DONE. The
  round below says what this unit is.|]
  where
    noDeferral = fixAllRule

-- | What this caller asks of the commit decomposition.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@ @## The loop@ item 2 and @### Cadence@,
-- and @resources\/git.md@ @## Commits@, the part of it a commit /plan/ can
-- carry: one coherent change per commit, foundations first, the message shape,
-- staging only this unit's changes by explicit path, and no hook bypassed. It is
-- the @style@ argument of @'Workflows.Git.Commit.commitFn'@, which is the only
-- thing a caller of that function gets to say, and it reaches only the planning
-- question — the act that creates the commits reads the plan — so the staging
-- rules are asked for /in/ the plan.
--
-- __One conflict this caller cannot settle.__ @resources\/git.md@ forbids
-- @git add -p@ and every interactive mode; "Workflows.Git.Commit"'s staging
-- brief, which the committing act reads, recommends @git add -p@ for hunks.
-- That brief is another row's; the plan asked for here names explicit paths.
roundCommitStyle :: Text
roundCommitStyle =
  [wft|
  This is one round of an autonomous work loop, and what is being committed is
  ONE completed logical unit of work. Commit at the unit, not inside it: make
  each commit one coherent change that reverts cleanly on its own, foundations
  before what depends on them, and when changes are too entangled to split
  safely, prefer one slightly larger commit to a broken one.

  Stage only this unit's changes, by explicit path: untracked partner
  observation files, other sessions' PLAN.org hunks and a sub-agent's
  unreviewed edits stay out, and so does anything `git status` shows that this
  unit did not make. Never use `git add -p`, `git add -i` or another
  interactive mode, and never blanket staging. Say so in the plan, because the
  act that creates the commits reads only the plan. Read `git diff --cached`
  before each commit. Never bypass hooks (`--no-verify`) or the signing the
  project requires.

  Write an imperative summary under about 50 characters, with no period, and a
  body wrapped at 72 that says why, not what.

  Nothing is being published. The branch is not pushed and no pull request is
  opened by this run.|]

-- | What the cleanup cycle asks of the commit decomposition.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@'s consumer role,
-- @**Commit rules.**@ — one commit for the whole batch, and none when every
-- observation was deferred or proven inapplicable — reached from
-- @skills\/wiggum\/SKILL.md@'s loop item 4 (\"let it make its cleanup commit
-- (there is none when every observation was deferred or proved
-- inapplicable)\"), which is where that role runs and where its commit belongs.
-- @commitFn@ has no empty-tree arm, so the no-commit rule reaches it here.
--
-- __Kept in step with 'Workflows.Partner.cleanupCommitStyle'__, with one
-- difference the language forces. @partner-cleanup@ reads each round's review by its
-- last line (@RESOLVED@ or @UNRESOLVED@) with a free decider and does not call
-- @commitFn@ at all on an unresolved batch. Here the drain and the commit sit
-- inside the checkpoint, a function body, which cannot branch; so the same
-- rule reaches the commit step as this instruction, and the handoff carries
-- the review to the done-criteria judge, for whom an unresolved Critical or
-- High is a blocking finding.
drainCommitStyle :: Text
drainCommitStyle =
  [wft|
  This is the cleanup of a batch of partner review observations, and it is
  exactly ONE commit for the whole batch -- not one per observation, and not
  folded into the work commits that came before it -- unless there are no
  code, test, or documentation changes because every observation was deferred
  or proven inapplicable. Then make NO commit, plan none, and say that none was
  due. If the main agent's review below does not end with the line RESOLVED,
  the batch is not complete: make NO commit, plan none, and say that the
  review found it unresolved. Commit only the cleanup changes and the removal
  of any tracked observation files; do not add untracked observation files.

  The message is of this shape:

    Address partner review observations

    Resolve observations from <first timestamp> through <last timestamp>.

  with the timestamps taken from the observation files listed below, as they
  stood before the drain.|]

-- | What the round's series receipt is introduced as.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@'s \"with evidence rather than
-- self-assertion\". The round's account below is written over these bytes rather
-- than over what the working act remembers doing, which is the difference
-- between a report and a claim.
roundSeriesBrief :: Text
roundSeriesBrief =
  [wft|
  What this branch now carries, oldest first, as `git log` reports it against
  the base this run was given. These are bytes; whoever did the work did not
  write them.|]

-- | What the round's closing question asks for.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@'s loop (\"repeat until the Definition of
-- Done holds or a stop condition fires\") and @resources\/obr.md@'s @## Handoff
-- state in comments@, whose list of what each checkpoint records is long and
-- mostly about state outside a program (issue ids, a mailbox, a journal path).
-- The fields a round /can/ fill from what it holds are here: what is done and
-- what remains, how to resume, the attempt counts, the gates with their
-- verdicts (@resources\/tests-and-verdicts.md@), the PAL skip, and the refocus
-- checkpoint.
--
-- __The last line is the sentinel__, and it is
-- @'Workflows.Deciders.saysComplete'@'s needle spelled out where the answerer
-- can see it: the two words come from 'Workflows.Escalation.endings', which was
-- transplanted from this skill, so the free test between rounds reads a word this
-- brief demanded rather than a word a reader hoped for.
roundAccountBrief :: Text
roundAccountBrief =
  [wft|
  Account for the round that has just finished. This is the handoff: it is the
  only thing the next round is given about this one, so write it for somebody
  who was not watching.

  Six things, in this order:

  1. What is now done, and what in the receipts below shows it.
  2. What remains, as concretely as the plan allows.
  3. How a fresh run would resume -- the first command, the first file.
  4. Each gate this round ran, with its one verdict: PASS, FAIL, SKIPPED (with
     the reason), NO-COVERAGE or INCOMPLETE. Never a pass count, and only PASS
     counts as evidence. Then any gate or failing signature that has now
     objected more than once, and how many times. A count nobody wrote down is
     a count that resets itself.
  5. Whether this round was significant design work and, if it was, its
     adversarial PAL round: what it found, or SKIPPED because PAL was not
     working.
  6. The latest refocus checkpoint evidenced by the supplied inputs: its clock
     evidence, goal, scope correction, next required step, and next deadline,
     and any lateness it noted. Preserve it for the next round or resumed run.
     A DONE acknowledgement is not evidence of later in-turn checks; say when
     those are unverified, and require an immediate check on resume rather
     than inventing a newer checkpoint.

  Then end your answer with exactly one of these two lines, on its own last
  line and with nothing after it:

    WORK COMPLETE -- the frozen plan's objectives are all advanced as far as
    this loop can take them, and there is no next unit to start.

    WORK REMAINS -- the work is sound so far and there is more of it; item 2
    above says what the next unit is.

  That line is read mechanically. It decides whether another round is spent, so
  do not write it as a hope.|]

-- | What the currency act is told.
--
-- /Source:/ @skills\/wiggum\/resources\/git.md@, @## Bringing the branch
-- current@ steps 1–6 closely transcribed, with @## History rewrites@' partner
-- stagger and @## Keep the branch current@'s force-push clause; and
-- @SKILL.md@'s loop item 5, \"Never submit or push the stack in the loop: that
-- is the human's step\" — carried as words here and as an /absence/ in the
-- program; see the module header, item 4.
--
-- __Abort, not markers.__ The file now says that \"if a resolution would need a
-- guess about intent, abort (@gt abort@ or @git rebase --abort@) and stop\", and
-- this brief says so. The old brief said to leave such a conflict marked and
-- unresolved, and the program's only postcondition was @git diff --check@; an
-- aborted rebase passes that check, and so does a rebase stopped partway whose
-- conflicted paths were @git add@ed. So the program now reads @git symbolic-ref
-- HEAD@ and the ancestry check after it ('onBranchBrief', 'stoppedNote',
-- 'currentBrief', 'notCurrentNote'), and either ends in an escalation rather
-- than in the checkpoint.
--
-- A function of the base, which is tier 1: the run's base is spliced into the
-- words before the 'Agentic.Builder.Program' exists, so the act is told which
-- ref it is bringing the branch current with.
currencyBrief :: Text -> Text
currencyBrief trunk =
  [wft|
  {refocusCadence}

  Bring the branch current with its base, `{trunk}`, yourself and only
  locally. Run every `gt` command, and every `git rebase --continue`, with
  GIT_EDITOR=true, so no editor blocks this unattended loop.

  1. If a partner reviewer is watching this branch, wait until its
     last-reviewed commit -- `$(git rev-parse --git-dir)/partner-reviewer/last-reviewed`
     in the checkout where it runs -- equals HEAD. Then record each branch you
     will move: its tip (`git rev-parse <branch>`; on Graphite also `gt ls`)
     and the base it sits on.
  2. Fetch the base (`git fetch <remote>`); a rebase onto a stale base proves
     nothing. Keep rerere on for the whole operation unless the repository
     already enables it: `git -c rerere.enabled=true`, or for `gt`
     GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=rerere.enabled
     GIT_CONFIG_VALUE_0=true.
  3. Rebase onto the fetched base. If a local branch of the base's name exists
     and has commits the remote base lacks (`git merge-base --is-ancestor
     <base> <remote>/<base>` exits 1), never move or discard them: stop, and
     say so. On a Graphite stack, fast-forward local trunk to the remote base
     only when it can be fast-forwarded and is checked out in no other
     worktree, then run `GIT_EDITOR=true gt restack --downstack
     --no-interactive`. Otherwise run `git rebase --update-refs
     <remote>/<base>` -- onto the remote-tracking ref, never a stale local
     copy.
  4. Resolve each conflict before continuing: identify which commit is being
     applied onto what, and read the three-way diff; keep the incoming
     change's semantics while preserving the intent of the work already
     rebased, and where each side added something orthogonal, keep both;
     verify that no conflict markers remain, the affected code builds and its
     tests pass; then `git add` the resolved paths and continue -- `gt
     continue` on Graphite, `git rebase --continue` otherwise -- never
     committing by hand mid-rebase. If a resolution would need a guess about
     intent, ABORT (`gt abort` or `git rebase --abort`) and stop: a guess
     committed is worse than a conflict reported.
  5. If the base moved again meanwhile, repeat from step 2.
  6. Prove the result: `git merge-base --is-ancestor <remote>/<base>
     <new-tip>` succeeds, and `git range-diff <old-base>..<old-tip>
     <new-base>..<new-tip>` shows only the expected adjustments. Say what both
     showed and which commits' patches changed beyond a base shift.

  This is a currency operation and nothing else. Do NOT submit the stack, do
  NOT push, and do NOT open or update a pull request: publishing rewritten or
  shared history is a person's step after this run, and nothing in this run can
  do it for you. If a branch you restacked had already been pushed, say so:
  its force-push is that person's to make.

  When the branch is current, or when it is not and you have said why, reply
  DONE. What the last round left is below.|]

-- | What the conflict-marker flag's words say.
--
-- /Source:/ @skills\/resolve\/SKILL.md@ (\"leave the resolved files in the
-- working tree\", markers gone) and @resources\/git.md@ step 4's \"verify the
-- resolution: no conflict markers remain\", together with the stop-and-escalate
-- condition \"a rebase or restack conflict cannot be resolved without guessing
-- intent\".
--
-- __Asked as a flag, and that is the level-up.__ In the corpus the condition is
-- a judgment a tired runner makes about its own rebase. @git diff --check@
-- exits nonzero when a conflict marker or a whitespace error survives, so the
-- answer is an exit code that no model authored — and the arm it selects is a
-- terminal. It is the first of three postconditions, and the narrowest: it
-- compares the working tree with the index, so a marker that was @git add@ed
-- is invisible to it. 'onBranchBrief' and 'currentBrief' are the other two.
markersBrief :: Text
markersBrief =
  [wft|
  Did the currency step leave the tree clean? A nonzero exit means a conflict
  marker or a whitespace error survived, which is the stop-and-escalate
  condition for a conflict that cannot be resolved without guessing intent.|]

-- | What the on-branch flag's words say.
--
-- /Source:/ @skills\/wiggum\/resources\/git.md@ step 4's \"continue — @gt
-- continue@ on Graphite, @git rebase --continue@ otherwise\" until the
-- operation is finished, read by 'Workflows.Evidence.gitOnBranch' as an exit
-- code — the binding both @stack@ rungs' conflict loop already reads.
--
-- __Why it is a postcondition of its own.__ A rebase stopped on a conflict
-- whose paths were @git add@ed with their markers still in them, and never
-- continued, passes @git diff --check@ (the index matches the tree) and passes
-- @git merge-base --is-ancestor@ (the detached @HEAD@ is already on the new
-- base), while the branch itself has not moved. Reproduced in a scratch
-- repository; only @git symbolic-ref HEAD@ exits nonzero there.
onBranchBrief :: Text
onBranchBrief =
  [wft|
  Did the currency step finish its rewrite? `git symbolic-ref HEAD` exits 0
  only when HEAD is a branch again. A nonzero exit means HEAD is detached: a
  rebase or restack is still stopped partway, and the branch has not been
  brought current.|]

-- | What the ancestry flag's words say.
--
-- /Source:/ @skills\/wiggum\/resources\/git.md@ step 6, \"@git merge-base
-- --is-ancestor \<remote\>\/\<base\> \<new-tip\>@ succeeds (the branch is
-- current)\", read by 'Workflows.Evidence.gitIsAncestor' as an exit code.
--
-- __Why it is a third flag and not a replacement.__ The postconditions see
-- different failures. An aborted rebase — what step 4 now demands when a
-- resolution would need a guess — leaves a clean tree on a branch, which
-- @git diff --check@ and @git symbolic-ref HEAD@ pass and this check fails. A
-- rebase stopped partway has @HEAD@ already on the new base, which this check
-- passes: with unstaged markers @git diff --check@ fails it, and with its
-- conflicted paths @git add@ed only @git symbolic-ref HEAD@ does. Dropping any
-- one would let one of them through.
currentBrief :: Text
currentBrief =
  [wft|
  Is the branch now current with its base? `git merge-base --is-ancestor`
  exits 0 only when the base is an ancestor of HEAD. A nonzero exit means the
  branch was not brought current -- a rebase that was aborted because a
  conflict would have needed a guess about intent, a local base carrying
  commits the remote lacks, or a base that could not be resolved -- which is a
  stop-and-escalate condition, not a step to retry.|]

-- | What the observations receipt is introduced as.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@ loop item 4 — \"Check for partner
-- observations on this run's branch: open @obr@ issues labelled
-- @partner-observation@, or non-hidden Markdown files directly under
-- @doc\/observations\/@\" — read through @'Workflows.Evidence.mdFilesIn'@,
-- whose four filters are the consumer role's own scope clause. The @obr@ half
-- is not read: this program has no @obr@ argv ("Workflows.Partner"'s header).
observationsBrief :: Text
observationsBrief =
  [wft|
  The partner review observations standing in the directory this run was given,
  one path per line, as `find` reports them -- regular, non-hidden Markdown
  directly inside it, and nothing else. Sorted lexicographically this is
  chronological, because every filename is an ISO timestamp.|]

-- | What the suite's verdict receipt is introduced as.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@'s Definition of Done, second conjunct:
-- \"The build and the full test suite each report PASS
-- (@resources\/tests-and-verdicts.md@), and you have shown the output.\"
--
-- __Asked at @verdict@ rather than at @text@__, and that is what makes the
-- conjunct checkable: "Agentic.Shell" approves on exit @0@ and objects __with
-- the command's own first failing line__ on nonzero, so a red suite is an answer
-- the done-criteria judge reads rather than a run that ended. A @text@ ask would
-- have abandoned the run on the one tree this clause exists to describe. In
-- that file's vocabulary an approval is PASS and an objection is FAIL; a command
-- that did not run at all is INCOMPLETE, and is a transport gap rather than an
-- answer ("Workflows.Gates").
suiteBrief :: Text
suiteBrief =
  [wft|
  The repository's own green gate, run over the tree as the rounds left it.
  Whatever it says is the output the definition of done asks to be shown: an
  approval is its PASS, and if it failed, its own first failing line is the
  answer and its verdict is FAIL.|]

-- | What the checkpoint's diff receipt is introduced as.
--
-- /Source:/ @skills\/fess\/SKILL.md@ @## What To Inspect@, items 1 and 2 —
-- \"the working-tree status and the diff under audit — taken from the caller's
-- snapshot when you are a delegated subagent\" — reached from
-- @skills\/wiggum\/resources\/fess-audit.md@'s context snapshot.
checkpointChangesBrief :: Text
checkpointChangesBrief =
  [wft|
  The work this loop produced, as `git diff` reports it against the base the run
  was given. This is the change under audit -- the diff itself, not a
  description of one.|]

-- | What the checkpoint's worktree receipt is introduced as.
checkpointWorktreeBrief :: Text
checkpointWorktreeBrief =
  [wft|
  The working tree as `git status --porcelain` reports it after the rounds and
  the currency step: every path with an uncommitted change, staged or not, and
  every untracked file. Anything listed here is work the commits do not carry.|]

-- | What the checkpoint's history receipt is introduced as.
checkpointHistoryBrief :: Text
checkpointHistoryBrief =
  [wft|
  The commits this loop produced, oldest first, as `git log` reports them
  against the base. The final audit's range is all of them: the last work
  commit and every fix or cleanup commit after it.|]

-- | What the handoff question asks for.
--
-- /Source:/ @skills\/wiggum\/resources\/obr.md@, @## Handoff state in
-- comments@ — the subset of its fields a run can fill from its own receipts —
-- which is the section @doc\/design.md@ §7.4 row 1 says __dissolves__. This is
-- where it dissolves /to/: the handoff is a handle in a priced program rather
-- than a file somebody has to remember to append to, and it is assembled from
-- the receipts above rather than from anybody's memory of them.
--
-- It is the candidate the bounded verdict loop revises, which is why it is asked
-- at all: 'Workflows.Escalation.escalating' needs one artefact, and the artefact
-- an autonomous loop is judged on is its own account of where the work stands.
handoffBrief :: Text
handoffBrief =
  [wft|
  Assemble the handoff for this run. It is the artefact the definition of done
  is applied to, and it is read by somebody who was not watching -- including,
  possibly, a fresh process on another day.

  Write it from the receipts and the rounds below and from nothing else. Ten
  parts, in this order:

  1. What was done, one line per unit, each naming the commit that carries it.
  2. What remains.
  3. How to resume: the first command a fresh run would type.
  4. Every gate, each with one verdict -- PASS, FAIL, SKIPPED (with the
     reason), NO-COVERAGE or INCOMPLETE -- and never a pass count. Quote what
     the green gate said, including its failing line if it has one. Only PASS
     counts as evidence.
  5. What the audit found, by category, with `none` kept as `none`.
  6. The partner cleanup: each observation's resolution (fixed, deferred, or
     inapplicable), any Critical or High observation not resolved, and each
     deferred Medium or Low finding with the issue still to be filed for it.
  7. The currency step: its ancestry check as stated below, and that its
     range-diff is the currency step's own proof and is not among these
     receipts -- say so rather than describing one. Say whether the rounds show
     the branch was already pushed, so that a force-push would be a person's
     step, and say so when they do not show it.
  8. Whether the run included significant design work and, if it did, its
     adversarial PAL round: run with its findings, or SKIPPED because PAL was
     not working.
  9. Every gate or failing signature that has objected more than once, with its
     count.
  10. The latest refocus checkpoint evidenced by the supplied inputs and its
      next deadline, with an immediate check before resumed work. Mark any
      later in-turn checks as unverified unless the supplied evidence records
      them.

  Do not describe work the receipts do not show, and do not soften what the
  gate said. A handoff that reads better than the tree is the failure this
  whole loop exists to prevent.|]

-- | The Definition of Done, as the judge's brief.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@ @## Definition of Done@, its seven
-- conjuncts in order, closely transcribed; the five verdicts of
-- @resources\/tests-and-verdicts.md@; the scale and blocking rule of
-- @resources\/reviews.md@ @## Triage@; the narrowing at the end of that file's
-- rung 2; and the never-lower-the-bar paragraph with its reward-hacking
-- prohibition. The parity conjunct is 'parityClause', chosen in Haskell.
--
-- __Two conjuncts the program partly carries itself, and says so.__ The final
-- audit's range is the whole branch against its base, so \"whose range also
-- covers every later fix or cleanup commit, and every commit a rewrite changed
-- beyond a base shift\" holds by construction; the judge reads the findings.
-- And the ancestry half of currency is two exit codes the program read before
-- this question could be reached ('onBranchBrief', then 'currentBrief': @HEAD@
-- is a branch, and the base is its ancestor), so the checkpoint states it as a
-- fact; the range-diff half is the currency act's own report, which the
-- handoff carries and the judge weighs.
--
-- __What the judge is not trusted with.__ The frozen plan arrives here as an
-- input, spliced before the 'Agentic.Builder.Program' exists — so \"never edit
-- the plan or the done-criteria to lower the bar\" is not a rule the judge is
-- trusted with, because the plan it is judging against is not something any
-- question in this program can reach.
doneCriteriaBrief :: Text -> Text -> Text
doneCriteriaBrief plan parity =
  [wft|
  You are the separate evaluator. You did none of the work below and you are
  not being asked to improve it: you are being asked whether it is done,
  against a plan that was frozen before it started.

  Exit successfully ONLY when ALL of these hold, with evidence in the handoff
  rather than self-assertion:

  - every planned task or done-criterion is complete;
  - the build and the full test suite each report PASS, and the output is
    shown. Only PASS counts: FAIL, SKIPPED, NO-COVERAGE and INCOMPLETE are not
    evidence of a gate, and a pass count is not a verdict;
  - the last work commit has passed a final audit whose range also covers every
    later fix or cleanup commit, and every commit a rewrite changed beyond a
    base shift. Here the audit ran over the whole branch against its base, so
    its range covers all of them; its findings are in the handoff, `none` in a
    category means somebody checked it, and every audit finding about the
    audited work blocks until it is fixed or refuted, whatever its rank;
  - no blocking finding -- critical or high -- is outstanding from any review
    that ran, partner observations for this run's branch included as of the
    last cleanup cycle. Critical: an `alexey-review` block on a demonstrable
    correctness bug or an unsynchronized race, or a partner's Severity
    Critical. High: any other `alexey-review` block, or Severity High. Medium:
    Severity Medium. Low: an `alexey-review` nit, or Severity Low. A question,
    or a finding nobody verified, has no rank until it is verified.
    Critical and high block done while unfixed and unrefuted, and deferring one
    to an issue does not unblock it. Only medium and low findings may be
    deferred, so review need not drain to empty: a note that further,
    non-blocking findings are deferred is an acceptable ending;
  - the branch is current with its base, locally, with range-diff and ancestry
    evidence -- or, where the project's own instructions gate that restack, the
    ancestry check is recorded and the restack is named as a person's step.
    This run holds the ancestry half as two exit codes it read before this
    checkpoint: `git symbolic-ref HEAD` (HEAD is a branch, so no rebase is
    stopped partway) and `git merge-base --is-ancestor` (the base is an
    ancestor of HEAD); this checkpoint is reached only when both exited 0. The
    range-diff
    is the currency step's own proof, which no receipt here carries and no later
    round of this run could produce: do not object for its absence alone, but
    do not treat it as shown either -- it stays a named verification gap;
  {parityConjunct}
  - if the run included significant design work, its adversarial PAL round has
    run with no blocking finding outstanding, or PAL was not working and the
    SKIPPED round is recorded.

  Never lower the bar. Do not restate a criterion more weakly, and do not treat
  a weakened assertion, a skipped, deleted or weakened test, or a hardcoded
  output as a criterion met. For an item the plan requires, or a finding the
  work caused or that blocks the goal, do not accept "out of scope",
  "pre-existing" or "follow-up ticket" as an account of it. That rule is
  narrowed and no further: an unrelated finding recorded as an issue linked
  discovered-from is not an incomplete item, and a medium or low finding
  deferred with a note does not block. If following the plan would require
  shipping something broken, say so plainly instead of approving it.

  The frozen plan, verbatim. It is the whole of what "done" means here:

  {frozen}|]
  where
    parityConjunct = parity
    frozen = frozenOr plan

-- | The plan, or the sentence an absent one earns.
--
-- __Tier 1__, and it is the one place this module decides what an absent plan
-- means: a run given no done-criteria has none, and the judge is told exactly
-- that rather than being left to invent them. @wf plan wiggum --raw@ prints this
-- sentence, so an operator who forgot the flag learns it from the plan.
frozenOr :: Text -> Text
frozenOr p
  | T.null (T.strip p) =
      [wft|
      (No plan was given to this run. There are therefore no frozen
      done-criteria to check the work against. Say that, and treat the run as
      unfinished: an autonomous loop with no stated target cannot have reached
      one.)|]
  | otherwise = T.strip p

-- | What the continuation is told when the judge objects.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@'s loop, read at the granularity this
-- program's amendment has. What the amendment produces is the next /handoff/
-- and not the next commit: "Workflows.Escalation" amends with one
-- @'Agentic.Workflow.ask'@, and an ask is a consultation, whose tool calls
-- @Agentic.Acp.permissionByIntent@ cancels — so a trip here does not advance
-- the tree,
-- and this brief says so rather than implying it does. (agent-cat's
-- @'Agentic.Workflow.amendWith'@ could now make the amendment a call whose body
-- acts; this program does not, and the module header says why.)
continuationBrief :: Text
continuationBrief =
  [wft|
  The evaluator has objected to the handoff below: by its reading, the
  definition of done does not yet hold, and its one line says what is missing.

  Produce the next version of the handoff and nothing else. You may not do the
  work from here and you may not change the tree: what you can do is account
  for the objection honestly -- fold in what the receipts already show and the
  last version missed, and where the objection names work that genuinely has
  not been done, say so in part 2 rather than dressing it up. A handoff amended
  into an approval it has not earned is the one outcome worse than an
  unfinished run. Keep every gate's verdict as it was; a FAIL, SKIPPED,
  NO-COVERAGE or INCOMPLETE does not become PASS by being restated. Preserve
  the latest evidenced refocus checkpoint and deadline; never infer later
  checks from a DONE acknowledgement or invent clock evidence.|]

-- ---------------------------------------------------------------------------
-- The provenance lines the endings differ in
-- ---------------------------------------------------------------------------

-- | The arm the __engine fact__ closes, before a question is put.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@'s \"verification comes from a separate
-- evaluator, not from grading your own work\", which is the clause this gate
-- actually enforces — and which the sentinel probe below it never could.
--
-- __Why this gate exists at all, which is the whole of the finding it closes.__
-- The probe asks whether a line /this runner planted/ was already in the
-- answerer's context. An ordinary used @agent-deck@ pane — one that did the work
-- and is now being asked to judge it — has no such line in it, so it answers
-- @PARENT_HISTORY_ABSENT@ truthfully and the probe passes. The loop would then
-- have started, run its rounds, and had its Definition of Done judged by the
-- party that wrote the work, with a report saying independence was verified. The
-- probe was detecting only the contamination the toolbox itself could cause.
--
-- __The fact that settles it is the runner's, and it is free.__ @run.engine@
-- ('Agentic.Workflow.runFacts') says whether every question of the run lands in
-- one conversation, and 'Agentic.Workflow.sharesOneSession' reads it — in
-- ordinary Haskell, before the 'Agentic.Builder.Program' exists. That is
-- "Workflows.Deciders"' __tier 1__: zero questions and zero paths, because the
-- arm not taken is not in the term. A 'Agentic.Workflow.matches' could not have
-- done it — a decider reads a @V h 'CodeText'@, a name bound in scope, and an
-- input is a define — and it would have been the more expensive answer anyway.
--
-- __Where the probe still earns its question.__ On the residual this fact cannot
-- see: an adapter that resumes a conversation behind the client's back, or a
-- fan-out that leaks one prompt into another. So the order is the honest one —
-- the engine first, for nothing, and the probe only for the runs the engine
-- cleared.
--
-- __What the gate reads now, and why the words did not change.__ The @case@ at
-- the top of 'wiggumProgram' calls
-- @'Workflows.Deciders.judgeIsElsewhere'@ — the general form, over
-- @run.routes@ as well as @run.engine@ and over the whole of
-- @'Workflows.Parties.ladderPins'@, shared with "Workflows.WiggumDuet" so the two rows
-- cannot drift. For /this/ row it computes the same answer for every command line
-- there is, because @opus@ serves both the judge and the round account, so the
-- judge's pin is itself one of the work-side pins the predicate compares against
-- and the whole thing reduces to @'Agentic.Workflow.sharesOneSession'@ exactly.
-- __That is a stronger statement than it looks__: it is what makes
-- @--route opus=deck:\<elsewhere\>@ a refusal here too, rather than a way to
-- move this row's judge into a pane of its own while its round account follows it
-- there. The sentence below is therefore still true of every run that reaches it,
-- and rewording it to mention a table this row cannot act on would be a note
-- saying something new about the work. A row that /can/ separate judge from work
-- says so in its own words; that is @'Workflows.WiggumDuet.duetProgram'@.
sharedSessionNote :: Text
sharedSessionNote =
  [wft|
  Outcome: WORK BLOCKED, AND NOTHING WAS STARTED. This run's engine puts every
  question of the run into one shared conversation -- the fact is quoted below
  and it came from the runner, not from anybody asked -- so the party that would
  have judged the work is the party that would have done it. No question was
  put: no round ran, no commit was made, no gate was run and no audit was asked
  for. Every clause of this loop's definition of done is a claim checked by an
  evaluator that must not be the runner, and under one shared session there is
  no such evaluator to reach. Report that, quote the engine fact, and say what
  would fix it: run this loop under an engine that opens a new session per
  question (`--engine acp`), which is the one transport here that can put a
  question to a party that has not read the answer.|]

-- | The whole of a refused run's material, which is the fact that refused it.
--
-- 'wiggumReportFn' is handed a provenance line and a state, and asks the reporter
-- for what the run has to show. A run stopped by 'sharedSessionNote' has shown
-- nothing, and the honest state is a sentence saying so with the read fact
-- quoted under it — rather than the engine text alone, which a reporter would
-- have to guess the meaning of, or a handle, of which there is none: no question
-- was put, so there is no receipt to pass.
sharedSessionState :: Text -> Text
sharedSessionState engine =
  [wft|
  Nothing ran, so there is no receipt, no commit, no gate output and no audit
  to account for -- and any of those in a report would be invented. The whole
  of this run's material is the one fact the gate read, which is this run's
  engine and its session policy:

  {engine}|]

-- | The arm where the sentinel probe did not pass.
--
-- /Source:/ @skills\/parallel\/SKILL.md@'s \"a separate context window alone
-- is not evidence of independence\" (as @SKILL.md@'s loop step 3 quotes it),
-- @resources\/stop-and-escalate.md@'s fifth condition, and
-- 'Workflows.Rubrics.Discipline.unverifiedIndependence'.
--
-- __Why this is a terminal here and a downgrade in @fess@.__ The audit can
-- honestly run without a passing probe and report that it did — that is
-- @skills\/fess\/SKILL.md@'s own sentence, and 'Workflows.Fess' keeps it.
-- An autonomous loop cannot: every clause of its Definition of Done is a claim
-- checked by somebody who must not be the runner, so a loop that cannot show its
-- evaluator is separate has no way to finish and should not start spending.
--
-- __Where this departs from the skill, recorded.__ The skill corrects the
-- dispatch and probes once more, and only when the probe fails twice does it
-- stop — after running \"a pending @fess@ audit anyway\" with its independence
-- reported as unverified. This program probes once, before any work, so there
-- is no pending audit to run, and it has no second dispatch to correct: the
-- runner's engine is the dispatch, and the next run is the retry. The probe is
-- also read by 'Workflows.Deciders.historyAbsent', which is laxer than the
-- skill's script (that define's haddock says how).
--
-- __What it claims is now what it tested.__ It used to say the runner \"could not
-- be shown to dispatch without inheriting the parent transcript\", which is more
-- than a failing probe establishes and, worse, implied that a /passing/ one
-- established the converse. Reaching this arm means a line this run planted came
-- back — planted context, found — and that is what the sentence says.
-- 'sharedSessionNote' is the gate for the other half.
notIndependentNote :: Text
notIndependentNote =
  [wft|
  Outcome: WORK BLOCKED, AND NOTHING WAS STARTED. The parent-history sentinel
  probe did not answer PARENT_HISTORY_ABSENT: a line this run generated for
  itself and put in no other place came back, so context this runner planted was
  already in front of the answerer. No round ran, no commit was made and no
  audit was asked for. Every clause of this loop's definition of done is a claim
  checked by an evaluator that must not be the runner, and an answerer that has
  read another of this run's prompts is not one. Report that, name the probe's
  answer below, and say that the loop needs an engine that puts each question to
  a party that has seen no other before it can be run unattended.|]

-- | The run's own transport, appended to whichever ending was reached.
--
-- __Nine endings, nine lines, one statement about the run.__ The endings differ
-- in /what happened/; they do not differ in /what this run was/, so the two facts
-- go on once, here, rather than nine times in nine notes that would then have
-- to be kept in step.
--
-- __Why an autonomous loop owes the reader this.__ Every clause of this loop's
-- definition of done is a claim checked by somebody who must not be the runner
-- ('notIndependentNote' says so, and makes it a terminal). The engine is what
-- decides whether \"somebody else\" is even possible: under a new session per
-- question the evaluator's context is its own, and under one session for the
-- whole run it has read the work it is judging. That was previously invisible —
-- the run's header is terminal output and no party receives it — and it is now
-- @run.engine@ ('Agentic.Workflow.runFacts'), bound by the runner from the very
-- field the header prints.
--
-- The sentence is added and the ending's own words are untouched, because a
-- report opens with this line verbatim ('wiggumReportBrief') and a note reworded
-- to accommodate a fact would be a note that says something new about the work.
runProvenance :: Text -> Text -> Text -> Text
runProvenance backends engine note =
  [wft|
  {note} This run's answerers: {backends}. Its engine: {engine}. Both facts came
  from the runner and from no party asked below, and the second one is what
  this loop gates on before it spends anything: an evaluator that shared one
  conversation with the work it was judging is not the separate evaluator the
  definition of done requires, so a run whose engine says it would have is
  refused rather than reported on. Quote both facts and let the reader check
  the ending above against them.|]

-- | The arm where the baseline was already red.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@ @## Refresh after compaction@ step 3,
-- whose last sentence states the consequence and gives it nowhere to go:
-- \"Starting new work on an already-broken base only makes it worse.\"
brokenBaseNote :: Text
brokenBaseNote =
  [wft|
  Outcome: WORK BLOCKED, ON A BROKEN BASE. The baseline verification was run
  before anything was touched and the repository's own green gate did not exit
  0, so no round ran and nothing in the tree was changed by this loop. Report
  the gate that failed and what it said. Starting new work here would only make
  it worse, and the next run's first job is the failure that was already
  present.|]

-- | The arm where the currency step left the tree marked up.
--
-- /Source:/ @skills\/wiggum\/resources\/stop-and-escalate.md@'s third
-- condition, \"a rebase or restack conflict cannot be resolved without guessing
-- intent\", and @skills\/resolve\/SKILL.md@'s postcondition, which that skill
-- states and never tests. Under @resources\/git.md@ the currency step should
-- have aborted rather than leave a marker, so reaching this arm also means the
-- step stopped mid-rebase or ignored that rule; either way it is a person's.
conflictNote :: Text
conflictNote =
  [wft|
  Outcome: WORK BLOCKED, ON A CONFLICT. The rounds' work is committed, the
  currency step ran, and `git diff --check` then exited nonzero -- a conflict
  marker or a whitespace error survived it, where the step should have aborted
  rather than leave one. This is the stop-and-escalate condition for a conflict
  that cannot be resolved without guessing intent, and it is a human's to
  settle. NOTHING WAS PUBLISHED and nothing in this loop can publish. Report the
  doctrine below, name every path still marked, say whether a rebase may still
  be in progress, and say what the resolution turns on.|]

-- | The arm where the currency step left a rewrite stopped partway.
--
-- /Source:/ @skills\/wiggum\/resources\/git.md@ step 4 (resolve, @git add@,
-- continue, never commit by hand mid-rebase; abort rather than guess) and
-- @resources\/stop-and-escalate.md@'s rebase-conflict condition, read through
-- 'onBranchBrief''s exit code. The not-current escalation, with its own
-- provenance line because its cause and its next step differ: the operation is
-- still in progress, so a person continues or aborts it.
stoppedNote :: Text
stoppedNote =
  [wft|
  Outcome: WORK BLOCKED, NOT CURRENT WITH THE BASE -- A REWRITE IS STILL
  STOPPED. The rounds' work is committed and the currency step ran, and `git
  symbolic-ref HEAD` then exited nonzero: HEAD is detached, so a rebase or
  restack stopped partway and was neither continued to its end nor aborted.
  `git diff --check` passed, which it does once the conflicted paths are `git
  add`ed even with markers still in them, so do not read that as the conflict
  being resolved. The branch has not been brought current. This is a
  stop-and-escalate condition, and it is a human's to settle. NOTHING WAS
  PUBLISHED and nothing in this loop can publish. Report the doctrine below,
  say what the currency step reported, name the operation still in progress
  and any path still marked, and name the skill's continue and abort commands
  as the human's next step.|]

-- | The arm where the branch did not come out current with its base.
--
-- /Source:/ @skills\/wiggum\/resources\/git.md@, @## Bringing the branch
-- current@ — step 3's \"stop and escalate\" for a local base carrying commits
-- the remote lacks, step 4's \"if a resolution would need a guess about intent,
-- abort … and stop as @resources\/stop-and-escalate.md@ says\", and step 6's
-- proof — read through 'currentBrief''s exit code. This is the arm an aborted
-- rebase reaches: before it existed, an abort left a clean tree, @git diff
-- --check@ passed it, and the run went on to judge a branch that had not moved.
notCurrentNote :: Text
notCurrentNote =
  [wft|
  Outcome: WORK BLOCKED, NOT CURRENT WITH THE BASE. The rounds' work is
  committed and the currency step ran, and `git merge-base --is-ancestor` then
  exited nonzero: the base is not an ancestor of HEAD, so the branch was not
  brought current. The likeliest cause is the one the currency step is told to
  take when a conflict would need a guess about intent -- it aborted the rebase
  and stopped -- or a local base carrying commits the remote lacks. This is a
  stop-and-escalate condition, and it is a human's to settle. NOTHING WAS
  PUBLISHED and nothing in this loop can publish. Report the doctrine below,
  say what the currency step reported, and name the conflict or the commits
  the decision turns on.|]

-- | The @SettledOn@ arm.
--
-- /Source:/ 'Workflows.Escalation.completeNote', which was transplanted from
-- this skill's Definition of Done in wave 1, plus the clause that makes it this
-- program's: the evidence is named, and the hand-off of the @halt@ skill closes
-- the report (\"Loaded by the Wiggum skill at a done exit, only the Hand-off
-- section applies\").
doneNote :: Text
doneNote =
  [wft|
  {completeNote} This is `wiggum`'s WORK COMPLETE: the evaluator was a party
  that answered none of the work's own questions, the final audit ran over the
  whole branch against its base, the branch was found current with that base
  by its own exit code, and the green gate's own output is in the handoff
  below. Say which clause of the definition of done each item satisfies, and
  close with the hand-off of what is left for a person -- publishing, above all,
  which this loop cannot do.|]

-- | The @UnsettledOn@ arm.
--
-- /Source:/ 'Workflows.Escalation.remainsNote' — whose load-bearing sentence
-- about the un-answered last objection is kept — closed with
-- @resources\/stop-and-escalate.md@'s first condition (\"do a root-cause pass,
-- then escalate instead of thrashing\") and its report line, verbatim: \"Report
-- where you are, what you tried, and what you need\".
stillRemainsNote :: Text
stillRemainsNote =
  [wft|
  {remainsNote} This is the bounded-attempt condition firing: the same criteria
  have now objected as many times as this run was given, which the skill's own
  rule says to escalate rather than thrash. Do a root-cause pass on the
  outstanding objection, and then report where you are, what you tried, and what
  you need.|]

-- | The @AbandonedOn@ arm.
--
-- /Source:/ 'Workflows.Escalation.blockedNote', closed with the
-- stop-and-escalate condition an empty verdict actually means here:
-- @resources\/stop-and-escalate.md@'s second, \"requirements are ambiguous, or
-- appear to have changed other than by a revision the user stated\".
cannotJudgeNote :: Text
cannotJudgeNote =
  [wft|
  {blockedNote} For this loop that reading is specific: the evaluator could not
  judge the work against the plan it was given, which is the skill's
  "requirements are ambiguous, or appear to have changed" condition. The work
  in the tree is committed and is not lost. Report what the plan does not
  settle, and what a person would have to decide before another round could
  help.|]

-- | The brief the report act is given.
--
-- /Source:/ @skills\/halt\/SKILL.md@, @## Hand-off@ — \"Whether the loop ends
-- done, stopped, or halted, close the final report with the hand-off\" — which
-- the Wiggum skill loads at a done exit and which
-- @resources\/stop-and-escalate.md@ names for every escalation report (\"written
-- as the @halt@ skill's Hand-off says for every final report\"). Its reader
-- rule (\"for a reader who did not watch the run … plain words and full
-- sentences rather than labels coined during the work\") and its list of
-- human-owned steps are transcribed as far as a program can state them: the
-- report act names the steps and the evidence it was given, and is told to take
-- none of them — the program has no push, submit or rewrite argv of its own. The
-- shape is "Workflows.Report"'s — one act, a @{provenance}@ parameter the arms
-- differ in, and the run's own artefact.
wiggumReportBrief :: Text
wiggumReportBrief =
  [wft|
  Write the report for an autonomous work loop. It is read by the person who
  started it and walked away, and it is the only account they get: write it
  for a reader who did not watch the run. Lead with where things stand, use
  plain words and full sentences rather than labels coined during the work, and
  give the specifics that reader needs -- branch, commit SHAs, paths, commands,
  and what was not done or not verified.

  Open with the provenance line you were given, verbatim, on its own line. It
  is the run's own statement of how it ended and it is not yours to soften, to
  restate or to reorder. In particular: if it says the run is blocked, do not
  describe the work as finished, and if it says nothing was started, do not
  describe any work at all.

  Then, from the material below and nothing else:

  - what is done, and which commit carries each item;
  - what remains, and what the next run starts with;
  - every gate, each with its one verdict -- PASS, FAIL, SKIPPED, NO-COVERAGE
    or INCOMPLETE -- quoted, including its failing lines; never a pass count,
    and only PASS as evidence;
  - what the audit found, category by category, with `none` left as `none`;
  - what was not done or not verified, including any medium or low finding
    left deferred and any issue still to be filed.

  Do not add work the material does not show. Do not report a count you were
  not given.

  Close with the hand-off: each step this loop may not take that the person
  now owns, with its exact command and the evidence it rests on. That is
  pushing the branch or submitting the stack (`git push`, or `gt submit
  --stack`); the force-push that publishes a local restack of a branch already
  pushed; a squash or fold compaction, or any other history rewrite the
  project gates; `bugbot` for bot comments on the pull request; and any script
  left for the person to run. Name these steps without running them. Name only
  the ones the material supports, and where it does not show something the
  step depends on -- whether the branch was already pushed, say -- say so
  rather than guess. Where nothing was started, the hand-off is the fix the
  provenance line names. Then reply DONE.|]

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | One round: advance a unit, commit it, and account for it over receipts.
--
-- Two parameters. @plan@ is the frozen plan, which every round reads; @standing@
-- is what the round is starting from — the orchestration for the first round and
-- the previous round's own account for the second, so a round is told where the
-- work stands by the round that left it there.
--
-- Five statements and an answer, and it is called __twice__. A function rather
-- than two copies for "Workflows.Report"'s reason: @rhsAsks@ prices a call at
-- the callee's own @bodyAsks@ with the arguments ignored and @graft@ splices the
-- callee's node rather than adding one, so the second call site is free and the
-- two rounds cannot drift.
--
-- __The commit is a call and not a copy.__ @skills\/wiggum\/SKILL.md@ loop
-- item 2 says \"Commit it in a clean, logical sequence, as @resources\/git.md@
-- (Commits) says\", and that file says to commit yourself rather than through
-- the @commit@ skill, whose \"commit all work\" and @git add -p@ do not fit a
-- shared tree — which is a request to reproduce a procedure faithfully, from
-- memory, every round. @call_ commitFn@ is where that sentence ends here, with
-- the file's own rules handed over as the caller's style ('roundCommitStyle').
--
-- __Built from the trunk__ because @git log@'s range is an argv and an argv is
-- part of the printed program: it cannot arrive through a parameter handle. A
-- 'Agentic.Workflow.Fn' is an ordinary Haskell value, so the base is captured
-- here and 'wiggumTable' is a function of it too — which is
-- @'Workflows.ExpenseReport.expenseBuildFn'@'s arrangement.
wiggumRoundFn :: Text -> Fn '[ 'CodeText, 'CodeText] 'CodeText
wiggumRoundFn = loopRoundFn "wiggum.round" reasoning

-- | 'wiggumRoundFn''s body, with the function's name and the account's rung as
-- parameters.
--
-- __Why the body is a parameter of two things and not two bodies.__
-- "Workflows.WiggumDuet" is the same round put to a /routed/ pane: one pin changes and
-- nothing else does. Two copies of this body would duplicate its briefs and
-- the refocus call, and the drift would be silent because each copy would
-- pass its own canned table. @'Workflows.Report.reportFn'@'s argument at a
-- different granularity: the second call site is free and the two rounds cannot
-- disagree.
--
-- Both loop variants receive the same refocus call and work cadence here;
-- the account's serving rung and function name remain their only differences.
loopRoundFn ::
  -- | the name this loop's round is declared under
  Text ->
  -- | the rung the round's account is put on
  (Party 'IsModel -> Party 'IsModel) ->
  -- | the base @git log@'s range is taken against
  Text ->
  Fn '[ 'CodeText, 'CodeText] 'CodeText
loopRoundFn name rung trunk =
  function
    name
    ( takes @"plan" Text
        . takes @"standing" Text
        $ noParams
    )
    \plan standing -> W.do
      focus <- call refocusFn (arg plan :> arg standing :> noArgs)

      act worker [wf|
          {workBrief}

          The frozen plan this loop is working to. It is not yours to edit:

          {plan}

          Where the work stands, and what this round is to advance:

          {standing}

          The current goal and scope checkpoint; use its next required step:

          {focus}|]

      -- The commit discipline, called, with `resources/git.md`'s Commits rules
      -- as this caller's style.
      call_ commitFn (arg standing :> arg roundCommitStyle :> noArgs)

      -- What the world now holds. The account below is written over these bytes.
      series <- ask (gitLogSeries trunk) [wf|{roundSeriesBrief}|]

      account <- ask (rung (model "round-account")) [wf|
          {roundAccountBrief}

          The frozen plan:

          {plan}

          Where the work stood when this round began:

          {standing}

          The refocus checkpoint this round received:

          {focus}

          The commit series this branch now carries:

          {series}|]
      answer account

-- | The checkpoint: drain the observations, commit them, gate the tree, audit
-- the whole branch, and assemble the handoff.
--
-- One parameter, @standing@: the last round's account, which is the thing the
-- handoff is built around.
--
-- Five obligations, and every one of them is a Definition-of-Done conjunct:
--
--   1. the partner cycle — @call_ cleanupRoundFn@ and then @call_ commitFn@,
--      because the consumer role of @resources\/partner-review.md@ makes one
--      commit for a completed batch (none when every observation was deferred
--      or proven inapplicable) and the cleanup is not part of the work commits;
--   2. the green gate, at __verdict__, so its failing line survives into the
--      handoff instead of ending the run;
--   3. the change and the receipts, as bytes;
--   4. the final audit — eleven independent stances over that dossier, the
--      frozen plan folded into every one of them by
--      'Workflows.Fess.requesting', ending in @call_ fessReportFn@;
--   5. the handoff itself, assembled from all of it.
--
-- __Built from the trunk, the directory and the roster__ for
-- 'wiggumRoundFn''s reason: two of the three are argv and the third is folded in
-- ordinary Haskell before the 'Agentic.Builder.Program' exists.
--
-- __The audit's provenance is the passing one and not a choice.__ It can be, and
-- this is the only place in the tree where that is true: both gates are this
-- program's preconditions rather than steps inside it, so by the time this
-- function is reachable the engine has been read and the sentinel probe has
-- passed. The arms where either did not are terminals that never get here.
--
-- @provenance@ is therefore a Haskell parameter and not a constant:
-- 'Workflows.Fess.verifiedIndependence' states the engine fact as well as
-- the probe's answer, and that fact belongs to the run rather than to this
-- function. Folded in before the 'Agentic.Builder.Program' exists, like the
-- trunk and the roster beside it, so it costs the same nothing they do.
wiggumCheckpointFn :: Text -> Text -> Roster -> Text -> Text -> Fn '[ 'CodeText] 'CodeText
wiggumCheckpointFn = loopCheckpointFn "wiggum.checkpoint" reasoning

-- | 'wiggumCheckpointFn''s body, with the function's name and the handoff's rung
-- as parameters. See 'loopRoundFn' for why the body is shared rather than
-- copied.
--
-- __The rung is the handoff's and not the audit's__, and that asymmetry is
-- deliberate where a routed loop takes it: the eleven @fess@ stances inside keep
-- their own three serving rungs and therefore land on the run's default, while
-- the handoff is a /judgment about/ the work. The audit is evidence-gathering
-- and reads the work in the pane that did it; the verdict the definition of done
-- turns on is the thing that must be elsewhere, and only that is pinned there.
loopCheckpointFn ::
  -- | the name this loop's checkpoint is declared under
  Text ->
  -- | the rung the handoff is assembled on
  (Party 'IsModel -> Party 'IsModel) ->
  Text ->
  Text ->
  Roster ->
  Text ->
  -- | the frozen plan governing partner cleanup
  Text ->
  Fn '[ 'CodeText] 'CodeText
loopCheckpointFn name rung trunk dir roster provenance plan =
  function
    name
    (takes @"standing" Text $ noParams)
    \standing -> W.do
      -- Loop item 4: the observations directory, as bytes, and the consumer
      -- role of `resources/partner-review.md`, called.
      listing <- ask (mdFilesIn dir) [wf|{observationsBrief}|]
      drained <- call cleanupRoundFn
        ( arg [wf|
            This batch is drained under the consumer role of the partner
            review, inside a Wiggum run. Fix every Critical or High observation
            in this cycle and never defer one: a blocking observation left
            unfixed blocks the run's definition of done. A valid Medium or Low
            observation may be deferred instead, with a title and summary for
            the issue to be filed for it, and an obsolete or false-positive one
            is resolved with its evidence. Keep required dependencies and
            verification; do not expand into unrelated work, and do not lower
            a required completion criterion.

            Frozen goal:
            {plan}

            {refocusCadence}

            Latest evidenced standing:
            {standing}

            Observation files:
            {listing}|]
            :> arg dir :> noArgs
        )
      call_ commitFn
        ( arg [wf|
            The observation files, as listed before the drain:

            {listing}

            The main agent's review of the round:

            {drained}|]
            :> arg drainCommitStyle
            :> noArgs
        )

      -- The second conjunct, as the gate's own verdict rather than as a claim.
      suite <- ask (nixFlakeCheck) [wf|{suiteBrief}|] `answering` Verdict

      -- The dossier the audit reads.
      changes <- ask (gitDiff [trunk]) [wf|{checkpointChangesBrief}|]
      evidence <-
        panelText
          [ ("worktree", ask gitStatus [wf|{checkpointWorktreeBrief}|]),
            ("history", ask (gitLogSeries trunk) [wf|{checkpointHistoryBrief}|])
          ]

      -- The final audit, over the whole branch against its base, which is
      -- `resources/fess-audit.md`'s standing obligation: its range covers the
      -- last work commit and every fix, cleanup or rewritten commit after it.
      -- Eleven stances, three serving rungs, one fenced document.
      findings <- panelText (zip (lensNames roster) (withEvidence roster fessClosing changes evidence))
      call_ fessReportFn (arg findings :> arg evidence :> arg provenance :> noArgs)

      handoff <- ask (rung (model "handoff")) [wf|
          {handoffBrief}

          Where the last round left the work:

          {standing}

          What the cleanup cycle did with the partner observations it found:

          {drained}

          What the green gate said:

          {suite}

          The currency step's ancestry check: `git symbolic-ref HEAD` and
          `git merge-base --is-ancestor {trunk} HEAD` both exited 0 before
          this checkpoint ran -- this checkpoint is reached on no other arm.
          The currency step's range-diff is its own report and is not among
          these receipts.

          The receipts:

          {evidence}

          What the audit found, category by category:

          {findings}|]
      answer handoff

-- | The report every ending calls.
--
-- Two parameters, provenance first, for 'Workflows.Report.reportFn''s reason: it
-- is the thing a report must not omit, and it is the one argument the nine arms
-- differ in. Nine endings, nine provenance lines, __one__ report — so no ending
-- can quietly describe itself as another, and in particular a blocked run cannot
-- come out reading like a finished one.
--
-- It is the only entry in 'wiggumRefusalTable' as well as the last in
-- 'wiggumTable', because the ending the engine fact closes is a program of its
-- own and still owes its operator an account.
wiggumReportFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
wiggumReportFn = loopReportFn "wiggum.report"

-- | 'wiggumReportFn''s body, with the function's name as its one parameter. See
-- 'loopRoundFn' for why the body is shared rather than copied.
--
-- No rung here: the report is an @'Agentic.Workflow.act'@ through
-- @'Workflows.Parties.reporter'@, which is a /tool/, and a tool is not served by
-- a model — so a routed loop's report lands on the default, with the work, which
-- is where the artefact belongs.
loopReportFn :: Text -> Fn '[ 'CodeText, 'CodeText] 'CodeAck
loopReportFn name =
  function
    name
    ( takes @"provenance" Text
        . takes @"state" Text
        $ noParams
    )
    \provenance state -> W.do
      act reporter [wf|
          {wiggumReportBrief}

          Provenance:

          {provenance}

          What this run has to show:

          {state}|]
      done

-- | The table 'wiggumProgram' hands @'Agentic.Workflow.defining'@.
--
-- Eight entries, and the order is the one @defining@ checks: a function may call
-- a function the table declared __earlier__. So the five callees this row does
-- not own come first — @refocusFn@, @commitFn@, @cleanupRoundFn@ and @fessReportFn@ are
-- all called from inside a body below, which is why they cannot be listed after
-- it — then this module's round and checkpoint, then the report every arm ends
-- in.
--
-- @resolveFn@ is called from the program rather than from a body, so its
-- position is free; it sits with the other borrowed callees because that is
-- where a reader looks for them.
wiggumTable :: Text -> Text -> Roster -> Text -> Text -> [SomeFn]
wiggumTable trunk dir roster provenance plan =
  [ SomeFn commitFn,
    SomeFn refocusFn,
    SomeFn cleanupRoundFn,
    SomeFn fessReportFn,
    SomeFn resolveFn,
    SomeFn (wiggumRoundFn trunk),
    SomeFn (wiggumCheckpointFn trunk dir roster provenance plan),
    SomeFn wiggumReportFn
  ]

-- | The table the __refused program__ hands @'Agentic.Workflow.defining'@: one
-- entry.
--
-- 'sharedSessionNote''s arm is a different program and not a different path — it
-- is chosen in Haskell, before there is anything to fold — and the only function
-- it can reach is the report. Declaring the other seven would print seven function
-- bodies, and therefore their prompts, into a program that cannot call one of
-- them: @wf plan@ would show them, Lean would check them, and @wf cost@ would
-- price a loop this program has already refused to start. A refusal should be
-- the size of a refusal.
--
-- The terminals /inside/ the loop keep 'wiggumTable', because they are
-- arms of that program and reached over the very functions it declares.
wiggumRefusalTable :: [SomeFn]
wiggumRefusalTable = [SomeFn wiggumReportFn]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | How many rounds of judgment the verdict loop is given.
--
-- /Source:/ @skills\/wiggum\/resources\/stop-and-escalate.md@'s first
-- condition — \"the same failing signature or gate persists after a bounded
-- number of attempts (default 3) without intervening progress\" — at the
-- granularity this
-- loop actually has. Two amendments of the handoff plus the first judgment is
-- three readings of the criteria, which is that default; and
-- @'Agentic.Plan.costSummary'@ prices it before the run, where the Markdown
-- states it and has no way to hold to it.
verdictTrips :: Bound
verdictTrips = atMost 2

-- | The loop: one free gate, a probe, a baseline, two rounds, one currency step
-- with three postconditions, one checkpoint, one bounded verdict, nine endings.
--
-- Four inputs the operator gives, and four the runner gives
-- (@run.backends@, @run.engine@, @run.routes@, @run.sentinel@).
-- @plan@ is the frozen plan and its done-criteria — read-only by
-- construction, since it is an input; @base@ is what the branch is measured
-- against and brought up to date with (@origin\/main@, the remote-tracking
-- ref, when absent — 'trunkOf'); @observations@ is
-- the partner directory (@doc\/observations@ when absent); @parity@ is the
-- reference target, and an absent one is a different last conjunct rather than a
-- missing one ('parityClause').
--
-- __The first gate is not a step and costs nothing.__ 'sharedSessionNote' is
-- taken in ordinary Haskell, over the @run.engine@ and @run.routes@ inputs,
-- before this function has built a 'Agentic.Builder.Program' at all — so it is
-- not a path through the
-- loop, it is a different and much smaller program. Read that note for why the
-- loop needs it and why the probe underneath cannot do its job. The consequence
-- for the numbers is that there are two programs here and @wf plan@ prints
-- whichever the given engine selects; with the fact unbound, which is every
-- @plan@ and every @cost@, the answer is the loop — the shape a run with an
-- unknown engine takes, and the shape that keeps every check.
--
-- __Where the price comes from, top to bottom.__ One probe and one baseline
-- flag; then one or two rounds, each an act, a called commit discipline, a
-- receipt and an account; then a currency act, a called resolution doctrine and
-- three exit codes (@git diff --check@, @git symbolic-ref HEAD@, then
-- @git merge-base --is-ancestor@);
-- then the checkpoint's drain, commit, gate, three receipts, eleven stances and
-- report; then a bounded three-way verdict over the handoff; then one report.
-- Six of the nine endings ask for nothing beyond the point they are reached
-- at, the shared-session one asks for nothing at all, and the
-- two cheapest of the rest — an inherited sentinel and a red baseline — spend two
-- consultations between them and change nothing.
--
-- __Why the tail is written twice.__ The second round is entered behind a free
-- test over the first round's own last line, and a bind is a statement rather
-- than a value, so the two arms cannot rejoin. 'Workflows.Git.Stack' states the
-- other half of the reason: a Haskell helper for the shared tail does not
-- typecheck, because @'Agentic.Builder.KnownIx' h s@ is weakened one entry at a
-- time and a helper binding four more names cannot state its own constraint
-- without spelling the exact shape of the scope at every use. Inlining is what
-- the language asks for; the /work/ in both tails is two calls and a loop, so
-- what is duplicated is six lines and no prompt.
wiggumProgram :: Parameterized
wiggumProgram =
  taking
    ( input "plan"
        :> input "base"
        :> input "observations"
        :> input "parity"
        :> input "run.backends"
        :> input "run.engine"
        :> input "run.routes"
        :> input "run.sentinel"
        :> noInputs
    )
    \plan base obs parity backends engine routes sentinel ->
      -- Tier 1, all of them: the argv, the directory, the roster the audit
      -- fans out over with the frozen plan folded in, the last conjunct of
      -- the definition of done, the probe's prompt at this run's own sentinel,
      -- and the provenance every ending is stated on. Ordinary Haskell, before
      -- the `Program` exists, so none of them costs a question or a path.
      let trunk = trunkOf base
          dir = observationsDir obs
          roster = requesting plan fessRoster
          criteria = doneCriteriaBrief plan (parityClause parity)
          currency = currencyBrief trunk
          doctrine = rungSpecialists Restack ""
          attestation = independenceAttestation sentinel
          onThisRun = runProvenance backends engine
          -- Tier 1 as well, and the one that decides which program this is: the
          -- two facts the checkpoint's audit states about itself.
          provenance = verifiedIndependence engine
       in -- The first gate, and it asks nobody. `run.engine` says whether every
          -- question of this run lands in one conversation and `run.routes` says
          -- which pin reaches which backend; between them they decide whether a
          -- separate evaluator is reachable at all -- and they are read here, in
          -- Haskell, so the refusing arm is a program with one function in it
          -- rather than a path with a cost. `sharedSessionNote` is why the probe
          -- below cannot answer this.
          --
          -- `Workflows.Deciders.judgeIsElsewhere` is the general form, shared
          -- with `Workflows.WiggumDuet` for `sharesOneSession`'s own reason: two gates
          -- spelled twice are two gates that stop agreeing, and the drift would
          -- be silent because each spelling would pass its own tests. HERE IT
          -- COMPUTES EXACTLY WHAT THE BLANKET REFUSAL DID, and that is checkable
          -- rather than hopeful: this row's judge is `model "done-criteria"` and
          -- its round account is `model "round-account"`, both on `reasoning`,
          -- both therefore served by `opus` -- so the judge's pin is ALSO a
          -- work-side pin, it is in the list below, `judge` is one of `works`
          -- under every route table there is, and the predicate reduces to
          -- `not (sharesOneSession engine)`. `ci/workflows.sh` pins the
          -- consequence: 38 paths and a ceiling of 50 since the currency step
          -- gained its on-branch postcondition.
          --
          -- `ladderPins` and not `[opus]`, though the two compute the same answer
          -- here: it is the four names `wf list --json` reports under `pins` for
          -- this row, so the list says what it means -- every pin this row's work
          -- reaches -- rather than the one name that happens to be sufficient
          -- while the round account sits on `reasoning`. `ci/workflows.sh` checks
          -- the list against that array, which the shorter one would fail.
          --
          -- A `case` and not an `if`, because under `RebindableSyntax` an `if`
          -- in this module is `Agentic.Workflow.ifThenElse` and takes a flag
          -- bound in a program. This choice is between two *programs*, and
          -- there is no program yet for a flag to live in.
          case judgeIsElsewhere routes engine opus ladderPins of
            False -> defining wiggumRefusalTable W.do
              call_
                wiggumReportFn
                ( arg (onThisRun sharedSessionNote)
                    :> arg (sharedSessionState engine)
                    :> noArgs
                )
              stop
            True -> defining (wiggumTable trunk dir roster provenance plan) W.do
              -- The second precondition, over the residual the engine fact
              -- cannot see: an adapter that resumed a conversation behind the
              -- client's back, or a fan-out that leaked one prompt into
              -- another. See `notIndependentNote` for why this is a terminal
              -- here and a downgrade in `fess`.
              probe <- ask (broad (model "independence")) [wf|{attestation}|]
              attested <- tested historyAbsent probe

              if attested
                then W.do
                  -- `Refresh after compaction`'s baseline, asked of the gate
                  -- rather than of whoever is about to start work.
                  ready <- passes nixFlakeCheck [wf|{baselineBrief}|]

                  if ready
                    then W.do
                      -- Round one. The orchestration it is handed is the sorted
                      -- obligation graph -- tier 1, and `run-orchestrator`'s
                      -- steps 5 and 6 already answered.
                      first <- call (wiggumRoundFn trunk) (arg plan :> arg orchestration :> noArgs)

                      -- The loop's own condition, for zero questions: the round's
                      -- last line, which `roundAccountBrief` demanded.
                      complete <- tested saysComplete first

                      if complete
                        then W.do
                          -- One round was enough. The cadence step still runs:
                          -- "the branch is current with its base, locally" is a
                          -- conjunct, not an optimisation.
                          act restacker [wf|
                              {currency}

                              {first}|]

                          resolved <- call resolveFn (arg doctrine :> noArgs)
                          clean <- passes gitDiffCheck [wf|{markersBrief}|]

                          if clean
                            then W.do
                              onBranch <- passes gitOnBranch [wf|{onBranchBrief}|]

                              if onBranch
                                then W.do
                                  current <- passes (gitIsAncestor trunk) [wf|{currentBrief}|]

                                  if current
                                    then W.do
                                      handoff <- call (wiggumCheckpointFn trunk dir roster provenance plan) (arg first :> noArgs)

                                      judged <-
                                        escalating
                                          (reasoning (model "done-criteria"))
                                          criteria
                                          (reasoning (model "continuation"))
                                          continuationBrief
                                          handoff
                                          verdictTrips

                                      case judged of
                                        SettledOn final -> W.do
                                          call_ wiggumReportFn (arg (onThisRun doneNote) :> arg final :> noArgs)
                                          stop
                                        UnsettledOn final -> W.do
                                          call_ wiggumReportFn (arg (onThisRun stillRemainsNote) :> arg final :> noArgs)
                                          stop
                                        AbandonedOn final -> W.do
                                          call_ wiggumReportFn (arg (onThisRun cannotJudgeNote) :> arg final :> noArgs)
                                          stop
                                    else W.do
                                      call_ wiggumReportFn (arg (onThisRun notCurrentNote) :> arg resolved :> noArgs)
                                      stop
                                else W.do
                                  call_ wiggumReportFn (arg (onThisRun stoppedNote) :> arg resolved :> noArgs)
                                  stop
                            else W.do
                              call_ wiggumReportFn (arg (onThisRun conflictNote) :> arg resolved :> noArgs)
                              stop
                        else W.do
                          -- Round two, entered because the first round's own last
                          -- line said the work remains.
                          second <- call (wiggumRoundFn trunk) (arg plan :> arg first :> noArgs)

                          act restacker [wf|
                              {currency}

                              {second}|]

                          resolved <- call resolveFn (arg doctrine :> noArgs)
                          clean <- passes gitDiffCheck [wf|{markersBrief}|]

                          if clean
                            then W.do
                              onBranch <- passes gitOnBranch [wf|{onBranchBrief}|]

                              if onBranch
                                then W.do
                                  current <- passes (gitIsAncestor trunk) [wf|{currentBrief}|]

                                  if current
                                    then W.do
                                      handoff <- call (wiggumCheckpointFn trunk dir roster provenance plan) (arg second :> noArgs)

                                      judged <-
                                        escalating
                                          (reasoning (model "done-criteria"))
                                          criteria
                                          (reasoning (model "continuation"))
                                          continuationBrief
                                          handoff
                                          verdictTrips

                                      case judged of
                                        SettledOn final -> W.do
                                          call_ wiggumReportFn (arg (onThisRun doneNote) :> arg final :> noArgs)
                                          stop
                                        UnsettledOn final -> W.do
                                          call_ wiggumReportFn (arg (onThisRun stillRemainsNote) :> arg final :> noArgs)
                                          stop
                                        AbandonedOn final -> W.do
                                          call_ wiggumReportFn (arg (onThisRun cannotJudgeNote) :> arg final :> noArgs)
                                          stop
                                    else W.do
                                      call_ wiggumReportFn (arg (onThisRun notCurrentNote) :> arg resolved :> noArgs)
                                      stop
                                else W.do
                                  call_ wiggumReportFn (arg (onThisRun stoppedNote) :> arg resolved :> noArgs)
                                  stop
                            else W.do
                              call_ wiggumReportFn (arg (onThisRun conflictNote) :> arg resolved :> noArgs)
                              stop
                    else W.do
                      call_ wiggumReportFn (arg (onThisRun brokenBaseNote) :> arg probe :> noArgs)
                      stop
                else W.do
                  call_ wiggumReportFn (arg (onThisRun notIndependentNote) :> arg probe :> noArgs)
                  stop

-- ---------------------------------------------------------------------------
-- The registry's two other columns
-- ---------------------------------------------------------------------------

-- | The one line @wf list@ prints beside this row.
wiggumDoc :: Text
wiggumDoc =
  "wiggum/SKILL.md and resources: two work rounds, one checkpoint audit, and a bounded done-criteria verdict"

-- | The page @wf help wiggum@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __The caveat about the two cheapest endings is load-bearing__, and it is the
-- reason this row's floor is worth as much to an operator as its ceiling: the
-- two are a sentinel probe that says this runner cannot be held to a parent
-- history, and a baseline that was already red. Both report and stop, and
-- neither touches the tree — so a number near the floor is not a cheap run of
-- the loop, it is a run that did not happen.
--
-- __And the @--session@ refusal is not in that range at all.__ It is taken in
-- ordinary Haskell over @run.engine@ and @run.routes@ before a
-- 'Agentic.Builder.Program' exists, and only @run@ binds a run fact — so @plan@,
-- @cost@ and every @--scripted@ run price the /loop/, which is the shape a run
-- with an unknown table keeps every check for. Saying so is this page's job,
-- because no number above it can.
--
-- __It states no price.__ The header carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
wiggumHelp :: Text
wiggumHelp =
  [wft|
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
  |]

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction: every receipt's question opens with its own brief, the
-- round's account with 'roundAccountBrief', the handoff with 'handoffBrief'.
--
-- __Five of the six tables below are other rows' own__, spliced rather than
-- transcribed: 'Workflows.Refocus.refocusScript' answers the focus checkpoint,
-- 'Workflows.Git.Commit.commitScript' answers the commit
-- discipline, 'Workflows.Git.Stack.stackScript' answers the resolution doctrine,
-- 'Workflows.Partner.partnerScript' answers the cleanup round's two questions,
-- and 'Workflows.Fess.fessScript' answers the sentinel probe and, with one
-- entry, all eleven audit stances. A callee's canned answers belong to the
-- module that owns the callee's defines; keyed any other way they would go stale
-- the first time one of those files was reworded. Rows in those tables that this
-- program never asks are harmless — @'Agentic.Exec.scriptedReply'@ takes the
-- first key that is a prefix of the prompt — and this module's own rows come
-- first, so an overlap resolves here.
--
-- __The two rows that steer the run steer it down the two-round arm__ —
-- @billFresh 46@ against the ceiling of 50; the 50-fold paths need a
-- reviewer objection this table deliberately does not can.
-- 'roundAccountBrief' answers with @WORK REMAINS@ on its last line, so
-- 'Workflows.Deciders.saysComplete' says the work is not done and the __second__
-- round runs; change that last line to @WORK COMPLETE@ and the run rehearses the
-- one-round arm instead. Everything after it rides on the scripted defaults,
-- which is reachability evidence — exactly what this gate claims, and no
-- more: a flag is @yes@, so the baseline is green, @git diff --check@ is clean,
-- @HEAD@ is on a branch and the branch is current; a verdict is @APPROVE@, so the green gate passes
-- and the done-criteria judge settles on its first reading — which is the
-- @SettledOn@ arm, this program's WORK COMPLETE.
--
-- The four arms nobody reaches by default are reached by one edit each, and
-- that is the point of writing them: delete @fessScript@'s probe row and the run
-- takes the inherited-sentinel terminal; add @(baselineBrief, \"no\")@ and it
-- takes the broken-base terminal; add @(markersBrief, \"no\")@ and it takes the
-- conflict terminal; add @(currentBrief, \"no\")@ and it takes the
-- not-current terminal. All of them exit 0.
--
-- __The fifth arm is not reachable from this table at all__, and that is the
-- shape of the gate rather than a gap in the rehearsal. 'sharedSessionNote' is
-- chosen from @run.engine@ in Haskell, so a @--scripted@ run cannot be steered
-- into it by canning an answer: the scripted engine reaches no session, states
-- exactly that, and takes the loop. What reaches it is a command line —
-- @wf run wiggum --session \<pane\>@, whose engine says every question shares one
-- @agent-deck@ conversation — and the run then puts no question at all, which is
-- the one outcome no canned table can rehearse because there is nothing to can.
wiggumScript :: [(Text, Text)]
wiggumScript =
  [ (roundSeriesBrief, series),
    (roundAccountBrief, account),
    (observationsBrief, listing),
    (checkpointChangesBrief, changed),
    (checkpointWorktreeBrief, worktree),
    (checkpointHistoryBrief, series),
    (handoffBrief, handoff),
    (continuationBrief, amended)
  ]
    <> refocusScript
    <> commitScript Commit
    <> stackScript Restack
    <> partnerScript Cleanup
    <> fessScript
  where
    -- fixture bytes, not prose: fake `git log --oneline` stdout. The fence
    -- carries the exact bytes, one commit a line.
    series =
      [wft|
      a1b2c3d Extract token validation into a module
      e4f5a6b Add unit tests for token validation
      c7d8e9f Implement refresh token rotation|]

    worktree = ""

    -- fixture bytes, not prose: a unified diff, trailing newline and all. The
    -- fence carries the exact bytes; the trailing newline is spliced, because a
    -- fence never ends in one.
    changed =
      [wft|
      --- a/src/token.rs
      +++ b/src/token.rs
      @@
      -    let _ = validate(tok);
      +    validate(tok)?;|]
        <> "\n"

    listing = observationsDir "" <> "/2026-08-19T09:14:02.117Z.md"

    -- Ends WORK REMAINS, so the free test between rounds says there is a second
    -- round to run. That one line is what makes the scripted run evidence about
    -- the long path.
    account =
      [wft|
      Done: token validation is extracted and tested (a1b2c3d, e4f5a6b), and
      refresh rotation now calls it (c7d8e9f).
      Remains: the rotation path has no test for an expired refresh token.
      Resume with: `cargo test refresh::` in the repository root.
      Repeated objections: none. No gate has objected twice.
      Latest evidenced refocus checkpoint:
      {refocusExample}
      Later in-turn checks are not evidenced here; refocus immediately on resume.
      WORK REMAINS|]

    handoff =
      [wft|
      1. Extracted token validation into a module -- a1b2c3d.
      2. Added its unit tests -- e4f5a6b.
      3. Implemented refresh token rotation over the validator -- c7d8e9f.
      Remains: nothing the frozen plan names.
      Resume with: nothing; the plan's objectives are advanced.
      Green gate: exited 0 over the tree as the rounds left it.
      Audit: none in every category, each checked against the diff.
      Repeated objections: none.
      Latest evidenced refocus checkpoint:
      {refocusExample}
      Later in-turn checks are unverified; refocus immediately on resume.|]

    amended =
      [wft|
      The objection is that the rotation path's expired-token case is untested.
      That work has not been done, so it stays in `Remains` rather than being
      written up as done: the test is `cargo test refresh::expired`, and it does
      not exist yet.
      Latest evidenced refocus checkpoint:
      {refocusExample}
      Later in-turn checks remain unverified; refocus immediately on resume.|]
