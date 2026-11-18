-- |
-- Module      : Workflows.Account
-- Description : The three accounts of a run — halt, sitrep, report — over
--               receipts, and the journal function.
--
-- == The map: the skills -> this program
--
-- +---------------------------------+-----------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@       | here                                                      |
-- +=================================+===========================================================+
-- | @skills\/halt\/SKILL.md@        | @account-halt@ — the Halt section's six steps and the      |
-- |                                 | Hand-off; its Stop and Pause as the @mode@ input           |
-- +---------------------------------+-----------------------------------------------------------+
-- | @skills\/halt\/SKILL.md@ step 3 | @account-report@ — the remaining-scope plan's seven phases |
-- |                                 | as seven panel members, written to a file, with an         |
-- |                                 | estimate on another engine                                 |
-- +---------------------------------+-----------------------------------------------------------+
-- | @skills\/sitrep\/SKILL.md@      | @account-sitrep@ — eight sections over a receipt-backed    |
-- |                                 | dossier, and the filename scheme computed here             |
-- +---------------------------------+-----------------------------------------------------------+
-- | @skills\/journal\/SKILL.md@     | 'journalFn', called by @account-halt@ when a journal is    |
-- |                                 | kept                                                       |
-- +---------------------------------+-----------------------------------------------------------+
-- | @skills\/commit\/SKILL.md@      | @'Workflows.Git.Commit.commitFn'@, called by halt step 2   |
-- +---------------------------------+-----------------------------------------------------------+
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __A push is unreachable unless it was asked for.__ The halt skill pushes
--      \"only when the halt request names it ('and push')\", and then \"a plain
--      push only\". Here @push@ is an input read in Haskell before the program
--      exists ('pushAsked'): without an affirmative there is no push argv in
--      the program at all, and with one there is exactly one, @git push@, with
--      no force flag. A force-push or a submit is only ever /named/, in the
--      Hand-off, for the human. The push names no refspec, so where it goes is
--      the repository's push configuration: on a branch with no upstream git
--      refuses it unless @push.autoSetupRemote@ (or @push.default=current@) is
--      set, and then git creates the remote branch and publishes it. That is
--      still a plain push — no force, no submit — which is what the skill's
--      \"a plain push only\" authorizes; the skill does not distinguish a
--      push that creates the remote branch, and neither does this row. A
--      refused push is a nonzero exit of an @act@, which abandons the run at
--      that step, before the report: no Hand-off is written.
--
--   2. __The mode is decided before the program exists.__ The skill's Stop and
--      Pause record the state and commit nothing; its Halt commits finished
--      units. @mode@ is read in Haskell ('haltModeOf'), so @stop@ and @pause@
--      build a program that has no commit and no plan in it, rather than one
--      that is asked not to use them. An unrecognised word is read as @stop@,
--      the mode that commits nothing.
--
--   3. __The journal is opt-in, and so is its call.__ The journal skill keeps
--      one \"only when the user asks for one … or when the work already has
--      one\". Here @journal@ is the kept journal's path, read in Haskell:
--      empty, and 'journalFn' is unreachable; a path, and it is called before
--      step 4's commit, which then stages it by that path. The path is the
--      earliest the fact exists — the journal skill records it in the handoff,
--      and the operator halting the run is the one who knows it.
--
--   4. __\"Write from the current state of the project, not from memory
--      alone\" is structural.__ That is the sitrep skill's own sentence. Every
--      account is built over a dossier of command receipts, bound before the
--      first section is asked and spliced into all of them by
--      'Workflows.Panels.withEvidence' — whose closing sentence is that a
--      receipt outranks a reading.
--
--   5. __Seven phases cannot be silently dropped.__ Halt step 3 names them in
--      one parenthesis — \"open questions, design, implementation,
--      verification, documentation, cleanup, review\" — and a parenthesis has
--      no arity. 'reportRoster' is a list the fold is built from, so a missing
--      phase is a missing block.
--
--   6. __The sitrep's filename scheme is computed here.__ Its
--      @YYYYMMDDTHHMM-SITREP-$PROJECT-$BRANCH.md@ names two values, and they
--      are receipts in the document beside the scheme — @git rev-parse
--      --show-toplevel@ and @git rev-parse --abbrev-ref HEAD@.
--
--   7. __Halt step 6's warning is decided, not remembered.__ \"When a half-done
--      unit stays uncommitted, the report itself names its paths and warns
--      that they are lost\". The tree is read again after the last record, and
--      'Workflows.Deciders.treeDirty' chooses the report's opening for zero
--      questions: a dirty tree is an allowed ending, and it is the one whose
--      report leads with the warning.
--
-- == What a program cannot do here
--
-- The skill's Stop also has \"a request to touch nothing at all\", which skips
-- even the record: that is not a mode here, because every program of this row
-- writes the record. Pause's resume — \"resume … from the recorded state when
-- the user says so\" — is a later run, not this one. Whether the project keeps
-- its handoff in @obr@ or in a file is read by the recording turn, not decided
-- by a receipt.
--
-- __@account-report@'s estimate has no live source.__ The retired
-- @report.md@ asked for one; halt step 3 does not. It is kept because the
-- owner keeps the row, and the sitrep skill's \"Distance To Completion\" is the
-- live statement of the same request.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Account
  ( -- * The kinds
    AccountKind (..),
    accountName,
    accountDoc,
    accountHelp,

    -- * The halt's settings, decided in Haskell
    HaltMode (..),
    haltModeOf,
    pushAsked,
    journalKept,

    -- * The program
    accountProgram,
    accountScript,

    -- * The two rosters
    reportRoster,
    reportCategories,
    sitrepRoster,
    sitrepSections,

    -- * The dossier each kind reads
    accountDossier,

    -- * The functions
    journalFn,
    accountWriteFn,
    haltReportFn,
    accountTable,

    -- * The steps the human owns
    handOff,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Git.Commit (commitFn)
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The kinds
-- ---------------------------------------------------------------------------

-- | The three accounts the owner asks a run to give of itself.
--
-- They are three rows and not one with a flag because they differ in every
-- thing a row should differ in: which receipts are collected, which roster reads
-- them, whether anything is committed, and what it costs.
data AccountKind
  = -- | @skills\/halt\/SKILL.md@ — stop cleanly, and leave the next session
    -- everything it needs.
    Halt
  | -- | @skills\/sitrep\/SKILL.md@ — where the work stands, for a human
    -- reviewer deciding what to do with compute and attention.
    Sitrep
  | -- | @skills\/halt\/SKILL.md@ step 3 — what remains, phase by phase, as a
    -- document, with an estimate.
    Report
  deriving (Eq, Show)

-- | The name the operator types.
accountName :: AccountKind -> Text
accountName Halt = "account-halt"
accountName Sitrep = "account-sitrep"
accountName Report = "account-report"

-- | The one line @wf list@ prints beside a kind.
accountDoc :: AccountKind -> Text
accountDoc Halt =
  "skills/halt: record, commit finished units, plan what remains, record again, push only on push=yes, hand off"
accountDoc Sitrep =
  "skills/sitrep: eight sections over command receipts, and the filename scheme computed in Haskell"
accountDoc Report =
  "skills/halt step 3: seven phases as seven panel members, and the estimate on a different engine"

-- ---------------------------------------------------------------------------
-- The halt's settings, decided in Haskell
-- ---------------------------------------------------------------------------

-- | The three requests the halt skill answers.
data HaltMode
  = -- | \"Halt … is the clean stop\": commit finished units, plan, record.
    HaltClean
  | -- | \"Stop … is immediate: record the current state … then end.\"
    StopNow
  | -- | \"Pause … is a stop that expects a resume.\"
    PauseNow
  deriving (Eq, Show)

-- | The @mode@ input, read before the program exists.
--
-- /Source:/ @skills\/halt\/SKILL.md@: \"Invoked directly, this skill is a halt
-- unless the user's words ask for a stop or a pause.\" Empty and @halt@ are a
-- halt; @stop@ and @pause@ are those; __anything else is a stop__, because a
-- word nobody recognised must not be read as permission to commit.
haltModeOf :: Text -> HaltMode
haltModeOf m = case T.toLower (T.strip m) of
  "" -> HaltClean
  "halt" -> HaltClean
  "pause" -> PauseNow
  _ -> StopNow

-- | Did the halt request name the push?
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 5, \"Push only when the halt request
-- names it (\'and push\')\". @yes@, @push@ and the skill's own @and push@ are
-- affirmative; everything else, empty included, is not, and the program then
-- holds no push argv at all.
pushAsked :: Text -> Bool
pushAsked p = T.toLower (T.strip p) `elem` ["yes", "push", "and push"]

-- | The kept journal's path, or nothing when no journal is kept.
--
-- /Source:/ @skills\/journal\/SKILL.md@: \"Keep a journal only when the user
-- asks for one … or when the work already has one; otherwise keep none.\"
journalKept :: Text -> Maybe Text
journalKept j
  | T.null (T.strip j) = Nothing
  | otherwise = Just (T.strip j)

-- | The page @wf help \<kind\>@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __It states no price.__ The header above it carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
accountHelp :: AccountKind -> Text
accountHelp k =
  [wft|
  {opening}

  **Inputs.**

  * `scope` — what the account is *about*: a branch, a milestone, a week. It is
    an input and therefore a define, so it rides into every member's closing
    line for zero extra questions. Empty is legal and costs nothing — the
    account is then about the work the receipts found.
  {inputs}

  **Transport.** {transport}

  ```sh
  wf run {row} {live} \
     --input-arg scope={scopeEg}
  ```

  **Rehearsal.** Every input named empty, every question answered from the
  row's own canned table, consulting nobody:

  ```sh
  wf run {row} --scripted {rehearsal}
  ```

  **Caveats.**

  {caveat}
  * Every one of the three is built on *receipts* — the working tree, the
    branch's log — collected before anything is asked, so an account is about
    the repository rather than about what a model remembers of it. A run in
    the wrong directory writes a confident account of the wrong project, and
    no gate in the program can catch that.
  |]
  where
    row = accountName k

    opening = case k of
      Halt ->
        [wft|
        `skills/halt/SKILL.md` as a program. A halt: record the state at
        once, commit finished units only through the commit discipline, write
        the remaining-scope plan phase by phase into the work's tracker or
        handoff, update the journal when one is kept, record the state again
        and commit the records locally, push only when asked, and close the
        report with the Hand-off — the steps the human owns. A stop or a pause
        records the state and commits nothing.|]
      Sitrep ->
        [wft|
        `skills/sitrep/SKILL.md` as a program: eight sections over a dossier
        of command receipts — and the learnings journal when one is kept —
        written for a reviewer who has not watched the session, with the
        filename scheme computed in Haskell instead of described in prose.|]
      Report ->
        [wft|
        The remaining-scope plan of `skills/halt/SKILL.md` step 3 as a
        document of its own: seven phases — open questions, design,
        implementation, verification, documentation, cleanup, review — as
        seven panel members over one dossier, each task with the evidence that
        will prove it done, and an estimate asked as a *separate* question on
        another engine.|]

    inputs = case k of
      Halt ->
        [wft|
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
          in the halt's record commit.|]
      Sitrep ->
        [wft|
        * `journal` — the path of the learnings journal, when one is kept. It
          becomes one more receipt, read with `cat`; empty reads none.|]
      Report -> ""

    transport = case k of
      Halt ->
        [wft|
        A watched pane, which is what the line below spells. This kind is the
        one of the three that *acts on your repository*: it records state,
        commits, and may push, and in a pane all of that happens where you can
        watch it.
        {paneNote}
        Under `--engine acp` instead, give it `--scratch "$PWD"` so the run
        edits the tree you meant. The two are not interchangeable flags:
        `--scratch` is `acp`'s, and a run that names it beside `--session` is
        refused before anything starts.|]
      _ ->
        [wft|
        Fine anywhere: it reads receipts, fans out over them and writes one
        report. An adapter of the run's own is the usual shape, and `--scratch`
        is worth giving only if you mean to keep the file.|]

    live = case k of
      Halt -> [wft|--session "$PANE" --require-pinned|]
      _ -> [wft|--engine acp --adapter claude --require-pinned|]

    rehearsal :: Text
    rehearsal = case k of
      Halt ->
        [wft|
        --input-arg scope= --input-arg push= --input-arg mode= \
             --input-arg journal=|]
      Sitrep -> "--input-arg scope= --input-arg journal="
      Report -> "--input-arg scope="

    scopeEg :: Text
    scopeEg = case k of
      Halt -> "'stopping for the week'"
      Sitrep -> "'the token-refresh branch'"
      Report -> "'what remains before the release'"

    caveat = case k of
      Halt ->
        [wft|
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
          mode writes the record.|]
      Sitrep ->
        [wft|
        * Eight sections, and the eighth is not an estimate. If what you want is
          "how much is left and how long", that is `account-report`, whose
          estimate is a separate question on a separate engine.|]
      Report ->
        [wft|
        * The estimate is deliberately not the panel's, and it has no live
          source: halt step 3 asks for the phases and their evidence, not for a
          time. It is kept from the retired command this row came from, and
          the sitrep skill's "Distance To Completion" asks the same question.
        * It writes a file and touches nothing else; `account-halt` is the
          one that puts the plan into the tracker.|]
-- ---------------------------------------------------------------------------
-- The dossier each kind reads
-- ---------------------------------------------------------------------------

-- | The receipts a kind collects, as @(block label, argv)@.
--
-- __The whole of the sitrep skill's \"First gather evidence\" section that a
-- command can answer.__ It lists what to read — the working tree, the recent
-- history — as instructions to a model that may or may not run them. Here each
-- is an argv in "Workflows.Evidence", and what the panel reads is bytes the
-- answering model did not write. The kept journal, which the sitrep skill also
-- names, is added by the program when the @journal@ input names one — see
-- 'journalReceipt'.
accountDossier :: AccountKind -> [(Text, Party 'IsTool)]
accountDossier Halt = [("tree", gitStatus), ("series", gitLogSeries trunk)]
accountDossier Sitrep =
  [ ("tree", gitStatus),
    ("series", gitLogSeries trunk),
    ("branch", gitBranch),
    ("project", gitRevParse "--show-toplevel")
  ]
accountDossier Report = [("tree", gitStatus), ("series", gitLogSeries trunk)]

-- | The kept journal as one more receipt, or none.
--
-- /Source:/ @skills\/sitrep\/SKILL.md@'s first evidence bullet (\"… journal,
-- or handoff document that defines the present goal\") and
-- @skills\/journal\/SKILL.md@'s \"The @sitrep@ skill may read it as a goal
-- source\". Read with @cat@, so it is read-only; asked only when a path was
-- given, so a work with no journal takes no receipt and cannot fail on one.
journalReceipt :: Text -> [(Text, Party 'IsTool)]
journalReceipt j = case journalKept j of
  Nothing -> []
  Just path -> [("journal", fileContents path)]

-- | The trunk every account measures its history against.
--
-- The sitrep skill says \"recent commits\" and does not say from where. This
-- is 'Workflows.Git.Commit''s answer to the same silence.
trunk :: Text
trunk = "main"

-- ---------------------------------------------------------------------------
-- The seven phases of halt step 3
-- ---------------------------------------------------------------------------

-- | @skills\/halt\/SKILL.md@ step 3's seven phases, as seven rows.
--
-- /Source:/ \"Write the remaining-scope plan: every remaining task, phase by
-- phase -- open questions, design, implementation, verification,
-- documentation, cleanup, review -- each with the evidence that will prove it
-- done.\" Seven phases, in the skill's own order, each given the paragraph the
-- sentence implies and never writes; the evidence rule is in every member's
-- closing ('phaseRule').
reportCategories :: [(Text, Text, Text)]
reportCategories =
  [ ( "open-questions",
      "the open questions, and what each one blocks",
      [wft|
      List the questions that are still open -- design decisions not taken,
      unknowns not resolved, external answers not received. For each: what it
      blocks, what would settle it, and who or what has to settle it. A question
      with no blocked work is not open, it is idle; say so and move on.|]
    ),
    ( "design",
      "the design work still to be done",
      [wft|
      List the design work that remains: what has to be decided or specified
      before implementation can proceed, in the order it has to happen. Name the
      artefact each piece produces -- a specification, a schema, an interface --
      and what depends on it.|]
    ),
    ( "implementation",
      "the implementation work, ordered so each task stands on the last",
      [wft|
      List the implementation work that remains, as an ordered plan of tasks.
      Each task names the files or components it touches, what it makes
      possible, and what it needs to be in place first. A task whose
      predecessor is not named is a task in the wrong place.|]
    ),
    ( "verification",
      "the verification work, and what each check would prove",
      [wft|
      List the verification work that remains. For each item: what it would
      prove, what it would run against, and what its passing would allow the
      project to stop worrying about. Distinguish tests that do not exist from
      tests that exist and do not yet pass.|]
    ),
    ( "documentation",
      "the documentation work, and its audience",
      [wft|
      List the documentation work that remains, naming the reader of each
      piece: a future maintainer, an operator, a reviewer. Include the comments
      that are now wrong as well as the ones that are missing -- a stale comment
      is a documentation defect, not a cosmetic one.|]
    ),
    ( "cleanup",
      "the cleanup: dead code, scaffolding, temporary shapes",
      [wft|
      List the cleanup that remains: scaffolding that was always temporary, code
      that is now dead, duplicated shapes that were tolerated to get moving,
      names that no longer describe what they name. Say for each what makes it
      safe to remove now, or what would have to be true first.|]
    ),
    ( "review",
      "the review tasks, and who has to do each",
      [wft|
      List the review work that remains: what has to be read by whom before it
      can be relied on, and what each reviewer is being asked to judge. A review
      with no question is a formality; name the question.|]
    )
  ]

-- | The seven phases, as the roster the fold is built from.
--
-- Six read wide and go to 'Workflows.Parties.broad'; @implementation@ is the one
-- that has to hold an order in its head and goes to
-- 'Workflows.Parties.reasoning'. The phase's own paragraph opens each brief, so
-- the seven do not share a leading chunk — which is what lets a scripted table
-- tell them apart.
reportRoster :: Roster
reportRoster =
  [ Lens
      { lensName = n,
        lensOwns = owns,
        lensBrief = brief,
        lensParty = rungFor n (model ("report-" <> n))
      }
  | (n, owns, brief) <- reportCategories
  ]
  where
    rungFor n
      | n == "implementation" = reasoning
      | otherwise = broad

-- ---------------------------------------------------------------------------
-- The eight sections of the sitrep skill
-- ---------------------------------------------------------------------------

-- | @skills\/sitrep\/SKILL.md@'s eight @##@ sections, in its own order.
--
-- /Source:/ the skill, section by section, with each section's own paragraph
-- carried close to verbatim.
sitrepSections :: [(Text, Text, Text)]
sitrepSections =
  [ ( "aim",
      "the full objective the run is presently trying to accomplish",
      [wft|
      Restate the full objective, and name its source where the evidence shows
      one -- a user request, an issue, a pull request, a handoff, a plan. Do NOT
      shrink the aim to the work already completed: an aim narrowed to fit the
      progress is the one error this section exists to prevent.|]
    ),
    ( "accomplishments",
      "what has been accomplished, with the artefacts that prove it",
      [wft|
      Give a full accounting of what has been accomplished so far, naming the
      concrete artefacts that prove the work moved: files, commits, tests,
      documents, runtime changes. Distinguish completed work from work that is
      merely started, and both from work you are inferring happened.|]
    ),
    ( "next-steps",
      "the next actions, in the order they should be taken",
      [wft|
      List the next actions in the order they should be taken, specific enough
      that another agent could resume from this report without rediscovering
      anything. A step that assumes context this report does not carry is not a
      step.|]
    ),
    ( "blockers",
      "what is preventing, slowing or endangering progress",
      [wft|
      Call out anything preventing progress, slowing it, or carrying material
      risk. Separate hard blockers from ordinary uncertainty, technical debt,
      flaky signals, missing context, environmental failures, reviewer decisions
      and unverified assumptions -- they are seven different things and
      collapsing them is how a report reads as calmer than the work is.|]
    ),
    ( "measurements",
      "the measurements that show progress, and the ones not taken",
      [wft|
      Report the recent measurements that best show progress toward the goal,
      and name the command, artefact or observation that produced each. Take
      them from the receipts below and from nowhere else. If a measurement would
      be useful but has not been taken, say so plainly rather than inventing
      one, and say what would have to be run to take it. A number that no
      command in the evidence produced does not go in this section at all.|]
    ),
    ( "distance",
      "how far the goal is, in time and effort, with the assumptions named",
      [wft|
      Estimate how far away the goal is in both time and effort, as a range
      wherever the uncertainty is material. State the assumptions the estimate
      rests on: remaining task count, known unknowns, expected verification
      cost, external dependencies, review time, computational cost.|]
    ),
    ( "parallel",
      "the work that could safely proceed alongside the current path",
      [wft|
      Identify upcoming work that could be done in parallel without disrupting
      the current path. For each: why it is safe to parallelize, what inputs it
      needs, what output it should produce, and what conflicts or coordination
      risks to watch. If nothing should be parallelized yet, say that, and name
      the dependency that has to be resolved first.|]
    ),
    ( "recommendation",
      "the one thing the reviewer should do next",
      [wft|
      End with a short recommendation for the reviewer: continue with the
      current agent, allocate another agent to a named parallel task, pause for
      a decision, run a specific verification step, or change course. Base it on
      the evidence above and on nothing else, and say which part of the evidence
      decides it.|]
    )
  ]

-- | The eight sections, as the roster the fold is built from.
sitrepRoster :: Roster
sitrepRoster =
  [ Lens
      { lensName = n,
        lensOwns = owns,
        lensBrief = brief,
        lensParty = rungFor n (model ("sitrep-" <> n))
      }
  | (n, owns, brief) <- sitrepSections
  ]
  where
    rungFor n
      | n `elem` ["distance", "recommendation"] = reasoning
      | otherwise = broad

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | What each dossier row's question asks for.
dossierBrief :: Text
dossierBrief =
  [wft|
  Run and report. This is a receipt: whatever the command writes is the
  answer, and nothing is added to it.|]

-- | What every member is told about the shape of its block, with one rule of
-- the kind's own and the operator's scope.
--
-- The scope rides in here rather than in a hole, because it is a program
-- /input/: the closing is computed once, in Haskell, and every member of the
-- fan-out is handed the same one.
sectionClosing :: Text -> Text -> Text
sectionClosing rule scope =
  [wft|
  Write your section and nothing else. Your answer is one block of a document
  whose other blocks are the other sections', each fenced under its own name:
  do not write theirs, do not summarise the document, and do not add a heading
  of your own above your content -- the fold supplies your name.

  Keep it direct and useful, and prefer concrete status to narrative colour.
  Do not hide weak evidence, a missing measurement or an optimistic estimate
  behind polished prose. {rule}

  What the operator said this account is about, which may be empty -- and
  empty means the evidence below is the whole of the scope:

  {scope}|]

-- | The sitrep's closing rule.
--
-- /Source:/ @skills\/sitrep\/SKILL.md@'s last sentence: \"Write for a reviewer
-- who has not watched the session: plain words in full sentences, no labels or
-- abbreviations coined during the work, and the paths, commands, and numbers
-- they would need to check a claim.\"
reviewerRule :: Text
reviewerRule =
  [wft|
  Write for a reviewer who has not watched the session: plain words in full
  sentences, no labels or abbreviations coined during the work, and the paths,
  commands, and numbers they would need to check a claim.|]

-- | The remaining-scope phases' closing rule.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 3: \"each with the evidence that will
-- prove it done\".
phaseRule :: Text
phaseRule =
  [wft|
  Give every task you list the evidence that will prove it done: the command,
  the test, or the artefact a reader can check.|]

-- | The closing a kind's members are handed.
closingFor :: AccountKind -> Text -> Text
closingFor Sitrep = sectionClosing reviewerRule
closingFor _ = sectionClosing phaseRule

-- | @account-report@'s estimate, as its own question on its own engine.
--
-- /Source:/ the retired @report.md@'s request for \"a fairly decent idea of
-- how much time it may take us to complete it, based on how long things have
-- taken up to this point\", whose live counterpart is the sitrep skill's
-- \"Distance To Completion\".
estimateBrief :: Text
estimateBrief =
  [wft|
  You are estimating work you did not plan. Below is a remaining-scope
  document, one block per phase, and the command receipts it was drawn from.

  Give the estimate: how long the remaining work is likely to take, as a range
  where the uncertainty is material, and how much of it is elapsed time rather
  than effort. Ground it in the receipts -- the commit series shows how long
  what has been done actually took -- and say which comparison you used.

  Then name what could move it: the count of open questions, the unknowns not
  yet thought through, the verification cost, and anything in the document
  whose size you cannot judge from the evidence. An estimate whose assumptions
  are not stated is a number somebody will quote without them.

  Do not re-plan the work, do not add a phase, and do not correct the
  document. If a block is missing or empty, say so in one line first.|]

-- | @skills\/journal\/SKILL.md@, as the brief of the one act that appends.
--
-- /Source:/ the skill's role statement, its \"When and where\", its preface
-- contract, its append-only rule, its timestamp and tag rules, its entry shape
-- and its timing rule. Its @## Resuming@ section is advice to a session about
-- its own memory and has no referent in a program.
journalBrief :: Text
journalBrief =
  [wft|
  Continue the learnings journal at the path below -- or create it there if it
  does not exist yet. It is an append-only, timestamped record of what the
  work taught: not a task list, a handoff, a scratchpad, a transcript or a
  command log. The plan and the handoff hold the work's state and decide what
  comes next; the journal never does.

  On a new journal, write a brief preface first, defining: the scope of the
  work being observed; the kinds of entries that are valuable for it; the tag
  vocabulary for entries; and the rule that entries are append-only and
  timestamped.

  APPEND ONLY. Add entries at the end of the file, with a blank line between
  entries, and never edit an earlier one. When understanding has changed,
  append a new entry that states the correction and what changed.

  Begin each entry with the timestamp below, read from a clock, then one or
  more short area tags in square brackets from the preface's vocabulary --
  for example [api], [cli], [data], [design], [docs], [runtime], [tests],
  [verification], or a local subsystem's name.

  Capture the durable lesson compactly: what was discovered; what evidence or
  failure exposed it; what changed in the implementation, the plan, or the
  mental model; and why it may matter for similar work later.

  Journal the gems someone continuing or reviewing the work would otherwise
  miss: hard-won constraints, surprising couplings, design shifts, principles,
  research findings, failures that taught something durable. Never journal
  routine steps, commands, passing tests, or transient thoughts, and do not
  write an end-of-run summary: an entry is written when its lesson lands. If
  the evidence below holds no lesson the journal does not already carry,
  append nothing. Do not stage or commit the file; the halt's record commit
  carries it. When you are done, reply DONE.|]

-- | What the clock receipt is introduced as.
clockBrief :: Text
clockBrief =
  [wft|
  The time now, in UTC, from the clock: the journal entry's timestamp.|]

-- | Halt step 2, as what this caller asks of the commit decomposition.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 2, whole in substance.
haltCommitStyle :: Text
haltCommitStyle =
  [wft|
  The work is halting, and a fresh session -- possibly on another machine --
  will resume it. Commit finished units only: each finished unit that builds
  and passes gets its commit, as one coherent change per commit, staged by
  explicit path or by hunk (no blanket staging), with `git diff --cached` read
  before committing, with the signing the project requires, and with no hook
  bypassed.

  Never commit a half-done unit, not even as a WIP commit, since every commit
  must build, pass, and revert on its own: leave it in the tree. If nothing is
  finished, the plan is empty and nothing is committed.|]

-- | Halt step 5, as what the push act is told.
pushBrief :: Text
pushBrief =
  [wft|
  Push the branch with a plain push, which the halt request named. Nothing is
  forced and no refspec is named, so the repository's push configuration
  decides where it goes. A refusal -- a remote that moved, or a branch with no
  upstream where nothing sets one up -- is a nonzero exit, and it abandons the
  run here, before the report: it is not worked around. Then reply DONE.|]

-- | The act that records state in the work's handoff.
--
-- An act and not an ask: it writes the record, and an act at
-- @'Agentic.Raw.CodeAck'@ is the only kind of answer the ACP transport grants
-- write authority to.
recorder :: Party 'IsTool
recorder = tool "record-state"

-- | Where the record goes, which every recording turn is told.
--
-- /Source:/ @skills\/halt\/SKILL.md@'s Stop and its \"Outside a run\": the
-- state is recorded \"in the work's handoff document\", \"keeping the handoff
-- on the work's active @obr@ issue or in a handoff file\".
recordWhere :: Text
recordWhere =
  [wft|
  Record it where the work keeps its handoff: as a comment on the work's
  active `obr` issue when the project uses obr (a PLAN.org at doc/, docs/ or
  the project root), otherwise in the work's handoff document, creating one
  beside the plan if there is none.|]

-- | Step 1 of a halt, and the whole of a stop or a pause.
--
-- /Source:/ @skills\/halt\/SKILL.md@'s Stop: \"record the current state … with
-- what is done, what remains, exactly how to resume, every uncommitted path,
-- and every open question\".
recordBrief :: HaltMode -> Text
recordBrief mode =
  [wft|
  {why}

  {wherever}

  The record says what is done, what remains, exactly how to resume, every
  uncommitted path, and every open question. Commit nothing and push nothing.
  When the record is written, reply DONE.|]
  where
    wherever = recordWhere
    why = case mode of
      HaltClean ->
        [wft|
        The work is halting. Record its current state now, before anything is
        committed, so that a crash in the middle of the halt loses nothing.|]
      StopNow ->
        [wft|
        The work is stopping now. Record its current state and nothing else:
        no commit, no remaining-scope plan, no push.|]
      PauseNow ->
        [wft|
        The work is pausing, and expects to be resumed from what you record.
        Record its current state and nothing else: no commit, no
        remaining-scope plan, no push. Say in the record that it is a pause.|]

-- | Halt step 4.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 4, with the journal's path where one
-- is kept: \"with the @journal@ skill's file when one is kept\".
rerecordBrief :: Maybe Text -> Text
rerecordBrief kept =
  [wft|
  Record the state again, naming the commits this halt made, every commit
  still awaiting its `fess` audit when a Wiggum run is active, and where the
  remaining-scope plan below now lives.

  {wherever}

  Then commit the records locally. With obr: run `obr sync --flush-only` and
  `obr sync --status`, then stage PLAN.org by explicit path, your own hunks
  only. Without obr: stage the handoff file by explicit path. {journal}

  Make this commit even while a half-done unit stays in the tree, staging only
  those records by explicit path, with the signing the project requires and no
  hook bypassed. Do not push. Reply DONE.|]
  where
    wherever = recordWhere
    journal = case kept of
      Nothing -> "No learnings journal is kept, so there is none to stage." :: Text
      Just path ->
        "Stage the learnings journal at `" <> path <> "` by explicit path in the same commit, and name that path in the record."

-- | Where the halt's remaining-scope plan is written.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 3: \"With obr, each is an open child
-- of the run's issue, or outside a run of the work's active issue, with its
-- dependencies recorded (create any that are missing); without obr, list them
-- in the handoff file.\"
planDestination :: Text
planDestination =
  [wft|
  This is the remaining-scope plan, and it goes where the work keeps its
  state, never into a file of its own and never outside the project. When the
  project uses obr (a PLAN.org at doc/, docs/ or the project root), make every
  task an open obr child of the work's active issue, with its dependencies
  recorded, creating any that are missing, and put the provenance line in the
  parent issue's comment. Otherwise list the tasks, phase by phase, in the
  work's handoff file, under the provenance line. Commit nothing; the record
  that follows commits it.|]

-- | @account-sitrep@'s destination and naming scheme.
--
-- /Source:/ @skills\/sitrep\/SKILL.md@'s own paragraph, which is a scheme with
-- two shell variables and a substitution rule.
sitrepDestination :: Text
sitrepDestination =
  [wft|
  Write the sitrep as a Markdown file in the `~/Documents/Obsidian` directory
  -- create it if it does not exist -- and NEVER into the project or the
  current directory.

  Its name follows this scheme exactly:

    YYYYMMDDTHHMM-SITREP-PROJECT-BRANCH.md

  where YYYYMMDDTHHMM is the local time now in that format; PROJECT is the
  basename of the repository path in the `project` receipt below; and BRANCH is
  the branch name in the `branch` receipt below, with every `/` replaced by
  `-`. Take both from the receipts and from nowhere else: a name assembled from
  memory is a name that does not match the run.|]

-- | Where @account-report@ writes.
--
-- /Source:/ none live. Halt step 3 puts the plan in the tracker, which is
-- @account-halt@'s; this row keeps the retired @report.md@'s document, which
-- named no place, so it writes into the current directory with a metadata
-- block a later update can read.
reportDestination :: Text
reportDestination =
  [wft|
  Write the report as a Markdown file in the current directory, named
  `remaining-scope-<date>.md`.

  Open it with a metadata block -- the date, the branch, the commit at HEAD
  from the receipts, and the scope this account was given -- so that a later
  run asked to update this document can tell what it was written against.
  Write it for a reader who already knows the project's ideas and concepts: no
  introduction to the problem, no glossary, no recapitulation.|]

-- | The brief every artefact is written through.
accountWriteBrief :: Text
accountWriteBrief =
  [wft|
  You are writing an account of a run, and you are transcribing rather than
  composing: the blocks below were written by the parties that own them.

  Follow the destination instruction you were given exactly -- it names where
  the account goes and how it is shaped there.

  In this order: the provenance line, verbatim, first; then the document,
  block by block, under each block's own name as a heading; then the addendum,
  if one was given, at the end and under its own heading.

  Do not merge two blocks, do not reorder them, do not drop one because it is
  thin, and do not add a section of your own. Then reply DONE.|]

-- | The halt's final report.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 6 and the first paragraph of its
-- Hand-off: \"Write the final report for a reader who did not watch the run:
-- lead with where things stand, use plain words and full sentences rather than
-- labels coined during the work, and give the specifics that reader needs --
-- branch, commit SHAs, paths, commands, and what was not done or not
-- verified.\"
haltReportBrief :: Text
haltReportBrief =
  [wft|
  Write the final report of this halt, stop or pause as your reply -- print
  it whole, write no file -- and then end with DONE on a line of its own.

  Write it for a reader who did not watch the run: lead with where things
  stand, use plain words and full sentences rather than labels coined during
  the work, and give the specifics that reader needs -- branch, commit SHAs,
  paths, commands, and what was not done or not verified.

  In this order: the outcome line you were given, verbatim, first; where things
  stand; what remains, from the plan below and where it now lives; exactly how
  to resume; and last, under the heading "Hand-off", the steps below.|]

-- | The Hand-off: the steps the human owns, named and never run.
--
-- /Source:/ @skills\/halt\/SKILL.md@ \"## Hand-off\", second paragraph, item
-- for item. Decided in Haskell from the @push@ input, so the line about the
-- push says what this run actually did.
handOff :: Bool -> Text
handOff pushed =
  [wft|
  Close the report with each step this run may not take that the human now
  owns, with its exact command and the evidence it rests on. Name these steps;
  do not run them. Leave out a step that does not apply rather than listing it
  as nothing.

  - {pushLine}
  - Submitting the stack (`gt submit --stack`, or the `restack` skill), where
    the branch is on a Graphite stack.
  - The force-push that publishes a local restack of a branch already pushed.
  - A squash or fold compaction, or any other gated history rewrite.
  - `bugbot`, for bot comments on the pull request.
  - Any script left for the human to run.

  A halt "and push" authorizes a plain push only; a force-push or a submit is
  named here, never run.|]
  where
    pushLine
      | pushed =
          [wft|
          The plain push this halt was asked for was made and exited 0 -- a
          refusal would have ended the run before this report. Say where it
          went, from the branch's upstream. Anything beyond it is named
          below.|]
      | otherwise =
          [wft|
          Pushing the branch (`git push`): this run left every commit local,
          because the halt request did not say "and push".|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | A halt whose tree came back clean.
haltCleanNote :: Text
haltCleanNote =
  [wft|
  Outcome: HALTED. The state was recorded, finished units were committed
  through the commit discipline, the remaining-scope plan was written where the
  work keeps its state, and the state was recorded again and committed
  locally. The working tree was then re-read: `git status --porcelain` came
  back EMPTY, so nothing this session did is sitting uncommitted.|]

-- | A halt that left a half-done unit in the tree.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 6: \"When a half-done unit stays
-- uncommitted, the report itself names its paths and warns that they are lost
-- if this machine goes away before a session resumes them.\"
haltHalfDoneNote :: Text
haltHalfDoneNote =
  [wft|
  Outcome: HALTED, WITH UNCOMMITTED WORK IN THE TREE. The state was recorded,
  finished units were committed, the remaining-scope plan was written and the
  records committed locally -- and the working tree, re-read afterwards, is
  not clean. That is allowed: a half-done unit is never committed. Put the
  warning first: name every uncommitted path from the receipt below, and say
  that these paths are lost if this machine goes away before a session resumes
  them.|]

-- | A stop or a pause.
stopNote :: HaltMode -> Text
stopNote mode =
  [wft|
  Outcome: {word}. The state was recorded in the work's handoff and nothing
  else was done: no commit, no remaining-scope plan, no push. {after} Name
  every uncommitted path the receipts below show.|]
  where
    word = case mode of
      PauseNow -> "PAUSED" :: Text
      _ -> "STOPPED"
    after = case mode of
      PauseNow -> "The work resumes from that record when the user says so." :: Text
      _ -> "Resuming is a new session's choice, from that record."

-- | What the halt report receives in place of a plan when there is none.
noPlan :: Text
noPlan =
  [wft|
  None. A stop or a pause writes no remaining-scope plan; what remains is in
  the record.|]

-- | The provenance line of the halt's plan.
planNote :: Text
planNote =
  [wft|
  Provenance: written by a halt, over command receipts; every task carries the
  evidence that will prove it done.|]

-- | @account-sitrep@'s one provenance line.
sitrepNote :: Bool -> Text
sitrepNote withJournal =
  [wft|
  Provenance: this sitrep was written over {count} -- the working tree, the
  commit series over the trunk, the branch name and the repository path{journal}
  -- each spliced into every section, so no section is describing a different
  state of the project. A measurement that no command here produced is not in
  this report; where one is missing, the Measurements section says so.|]
  where
    count
      | withJournal = "five command receipts" :: Text
      | otherwise = "four command receipts"
    journal
      | withJournal = ", and the learnings journal" :: Text
      | otherwise = ""

-- | @account-report@'s one provenance line.
reportNote :: Text
reportNote =
  [wft|
  Provenance: the seven remaining-scope phases were answered independently
  over the same two command receipts, and the estimate at the end was made by a
  different party over the fold -- so the party that estimated the remaining
  work is not the party that decided what it consists of. Neither read anything
  but the receipts.|]

-- | The addendum a kind with nothing to add passes.
noAddendum :: Text
noAddendum =
  [wft|
  (No addendum. Write nothing under an addendum heading.)|]

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | @skills\/journal\/SKILL.md@, as a function: a clock receipt, then one act
-- that appends.
--
-- Three parameters: the journal's path, what it is observing, and the evidence
-- this session produced. The timestamp is __not__ a parameter: it is
-- @'Workflows.Evidence.utcNow'@, asked inside, so every entry's time is read
-- from a clock as the skill requires rather than written by a model.
--
-- An @'Agentic.Workflow.act'@ for the writing: it creates or appends to a file,
-- and an act at @'Agentic.Raw.CodeAck'@ is the only kind of answer the ACP
-- transport grants write authority to. The append-only rule is a sentence in
-- the brief and the filesystem is what enforces it.
journalFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText] 'CodeAck
journalFn =
  function
    "account.journal"
    ( takes @"path" Text
        . takes @"scope" Text
        . takes @"evidence" Text
        $ noParams
    )
    \path scope evidence -> W.do
      stamp <- ask utcNow [wf|{clockBrief}|]
      act (tool "journal") [wf|
          {journalBrief}

          The journal's path:

          {path}

          The timestamp:

          {stamp}

          What this journal is observing, in the operator's own words. It may be
          empty, and empty means the evidence below is the scope:

          {scope}

          The evidence this session produced:

          {evidence}|]
      done

-- | One act, a destination, a provenance line, a document and an addendum.
--
-- __Why the destination is a parameter and not one function per kind.__ It is
-- the thing that differs between the halt's plan, the sitrep and the report,
-- and two report functions that differ in one string are two report functions
-- that drift. The sitrep's scheme is program text — 'sitrepDestination' — so a
-- run cannot invent a filename.
accountWriteFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText, 'CodeText] 'CodeAck
accountWriteFn =
  function
    "account.write"
    ( takes @"destination" Text
        . takes @"provenance" Text
        . takes @"document" Text
        . takes @"addendum" Text
        $ noParams
    )
    \destination provenance document addendum -> W.do
      act reporter [wf|
          {accountWriteBrief}

          Where it goes:

          {destination}

          Provenance:

          {provenance}

          The document:

          {document}

          The addendum:

          {addendum}|]
      done

-- | The halt's closing report: halt step 6, and the Hand-off.
--
-- Four parameters in the order the body reads them: the tree as it was left,
-- the plan, the outcome line, and the steps the human owns.
haltReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText, 'CodeText] 'CodeAck
haltReportFn =
  function
    "account.halt-report"
    ( takes @"tree" Text
        . takes @"plan" Text
        . takes @"outcome" Text
        . takes @"handoff" Text
        $ noParams
    )
    \tree plan outcome handoff -> W.do
      act reporter [wf|
          {haltReportBrief}

          The outcome:

          {outcome}

          The working tree as this run leaves it:

          {tree}

          The remaining-scope plan:

          {plan}

          The Hand-off:

          {handoff}|]
      done

-- | The table 'accountProgram' hands @'Agentic.Workflow.defining'@.
--
-- The same four entries for every kind but a halt's stop or pause, whose table
-- is 'haltReportFn' alone; the kind — and for @account-halt@ its inputs —
-- decide which of them are reached.
accountTable :: [SomeFn]
accountTable =
  [ SomeFn journalFn,
    SomeFn commitFn,
    SomeFn accountWriteFn,
    SomeFn haltReportFn
  ]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The three accounts, over receipts.
accountProgram :: AccountKind -> Parameterized
accountProgram Halt =
  taking (input "scope" :> input "push" :> input "mode" :> input "journal" :> noInputs)
    \scope push mode journal ->
      let pushed = pushAsked push
          kept = journalKept journal
          rerecord = rerecordBrief kept
          closing = closingFor Halt scope
          dossier = accountDossier Halt
       in case haltModeOf mode of
            HaltClean -> defining accountTable W.do
              facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]

              -- Step 1. Record the state at once.
              act recorder [wf|
                  {recordNow}

                  The receipts:

                  {facts}|]

              -- Step 2. Finished units only, through the commit discipline.
              call_ commitFn (arg scope :> arg haltCommitStyle :> noArgs)

              -- Step 3. The remaining-scope plan, phase by phase, written where
              -- the work keeps its state.
              document <- panelText (zip (lensNames reportRoster) (asksOver reportRoster closing facts))
              call_ accountWriteFn (arg planDestination :> arg planNote :> arg document :> arg noAddendum :> noArgs)

              let -- Step 6. The tree re-read, and the report its state chooses.
                  reporting = W.do
                    after <- ask gitStatus [wf|{afterBrief}|]
                    dirty <- tested treeDirty after

                    if dirty
                      then W.do
                        call_ haltReportFn (arg after :> arg document :> arg haltHalfDoneNote :> arg (handOff pushed) :> noArgs)
                        stop
                      else W.do
                        call_ haltReportFn (arg after :> arg document :> arg haltCleanNote :> arg (handOff pushed) :> noArgs)
                        stop

                  -- Step 4, then step 5 -- which exists only when it was asked.
                  recording = W.do
                    act recorder [wf|
                        {rerecord}

                        The remaining-scope plan:

                        {document}|]
                    case pushed of
                      True -> W.do
                        act gitPush [wf|{pushBrief}|]
                        reporting
                      False -> reporting

              -- The journal, when one is kept, before the record commit that
              -- carries it.
              case kept of
                Just path -> W.do
                  call_ journalFn (arg path :> arg scope :> arg facts :> noArgs)
                  recording
                Nothing -> recording
            -- A stop or a pause: the record, and the report. Its table holds
            -- the report alone, so no commit, plan or push exists in this
            -- program, reachable or not.
            other ->
              let recordOnly = recordBrief other
               in defining [SomeFn haltReportFn] W.do
                    facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]
                    act recorder [wf|
                        {recordOnly}

                        The receipts:

                        {facts}|]
                    call_ haltReportFn (arg facts :> arg noPlan :> arg (stopNote other) :> arg (handOff False) :> noArgs)
                    stop
  where
    recordNow = recordBrief HaltClean
accountProgram Sitrep =
  taking (input "scope" :> input "journal" :> noInputs) \scope journal ->
    let closing = closingFor Sitrep scope
        dossier = accountDossier Sitrep <> journalReceipt journal
        withJournal = not (null (journalReceipt journal))
     in defining accountTable W.do
          facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]

          document <- panelText (zip (lensNames sitrepRoster) (asksOver sitrepRoster closing facts))

          call_ accountWriteFn (arg sitrepDestination :> arg (sitrepNote withJournal) :> arg document :> arg noAddendum :> noArgs)
          stop
accountProgram Report =
  taking (input "scope" :> noInputs) \scope ->
    let closing = closingFor Report scope
        dossier = accountDossier Report
     in defining accountTable W.do
          facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]

          document <- panelText (zip (lensNames reportRoster) (asksOver reportRoster closing facts))

          -- The estimate: a different party, over the fold and the receipts.
          estimate <- ask (lateral (model "estimate")) [wf|
              {estimateBrief}

              The remaining-scope document:

              {document}

              The receipts it was drawn from:

              {facts}|]

          call_ accountWriteFn (arg reportDestination :> arg reportNote :> arg document :> arg estimate :> noArgs)
          stop

-- | What the closing tree receipt is introduced as, at @account-halt@.
afterBrief :: Text
afterBrief =
  [wft|
  The working tree, re-read now that the records are committed. This is what a
  fresh session on another machine would NOT see: anything still listed here is
  staying behind.|]

-- ---------------------------------------------------------------------------
-- The registry's other column
-- ---------------------------------------------------------------------------

-- | The canned replies a @--scripted@ run of a kind answers from, keyed by
-- prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction.
--
-- __One row per kind steers the run.__ At @account-halt@ the closing tree
-- receipt answers EMPTY, so 'Workflows.Deciders.treeDirty' says clean — put a
-- porcelain line in it and the run rehearses the half-done ending. The
-- rehearsal names every input empty, so it walks a halt with no journal and no
-- push; the clock row is the answer a run with a journal would read.
--
-- __The dossier's rows share one key__: every receipt opens with
-- 'dossierBrief', so one canned answer serves them all.
accountScript :: AccountKind -> [(Text, Text)]
accountScript kind =
  [ (dossierBrief, dossierAnswer),
    (afterBrief, ""),
    (clockBrief, "2026-11-17T14:05:00Z"),
    (estimateBrief, estimateAnswer)
  ]
    <> [(lensBrief l, blockFrom l) | l <- roster]
  where
    roster = case kind of
      Sitrep -> sitrepRoster
      _ -> reportRoster

    -- fixture bytes, not prose: fake `git status --porcelain` and `git log
    -- --oneline` stdout. The fence carries the exact bytes: the porcelain
    -- column's leading space survives common-strip, because the `??` line sets
    -- the common prefix at the fence margin.
    dossierAnswer =
      [wft|
       M src/Lex.hs
      ?? doc/handoff.md
      a1b2c3d Add the boundary case to the lexer tests
      e4f5a6b Hoist the position reset out of the success arm|]

    blockFrom l =
      [wft|
      On {owns}: drawn from the receipts above and nothing else. Where the
      receipts are silent this section says so rather than filling the gap.
      (the {name} section)|]
      where
        owns = lensOwns l
        name = lensName l

    estimateAnswer =
      [wft|
      All blocks accounted for.
      Estimate: two to four working days of effort, spread over a calendar week
      if review time is counted. Comparison used: the two commits in the series
      receipt cover roughly a third of the implementation blocks and were
      written over two days.
      What could move it: the two open questions are both design decisions the
      implementation blocks depend on; if either goes the other way, the
      implementation estimate doubles. Verification cost is not estimable from
      these receipts -- no test run appears in them.|]
