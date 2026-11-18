-- |
-- Module      : Workflows.Account
-- Description : The three accounts of a run — halt, sitrep, report — over
--               receipts, and one artefact function.
--
-- == The map: old Markdown -> new program
--
-- +---------------------------------+-----------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@       | here                                                      |
-- +=================================+===========================================================+
-- | @commands\/halt.md@             | @account-halt@ — its four numbered steps, in order:        |
-- |                                 | @call_ journalFn@, @call_ commitFn@, the push, the report  |
-- |                                 | panel, and one act writing to @~\/dl@                     |
-- +---------------------------------+-----------------------------------------------------------+
-- | @commands\/sitrep.md@           | @account-sitrep@ — eight sections over a receipt-backed    |
-- |                                 | dossier, and the filename scheme computed here             |
-- +---------------------------------+-----------------------------------------------------------+
-- | @commands\/report.md@           | @account-report@ — seven categories as seven panel members, |
-- |                                 | and the estimate as a separate question on another engine   |
-- +---------------------------------+-----------------------------------------------------------+
-- | @commands\/journal.md@          | 'journalFn', called by @account-halt@                      |
-- +---------------------------------+-----------------------------------------------------------+
-- | @commands\/commit.md@           | @'Workflows.Git.Commit.commitFn'@, called                   |
-- +---------------------------------+-----------------------------------------------------------+
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __\"Write from the current state of the project, not from memory alone\"
--      is structural.__ That is @sitrep.md@'s own sentence, and it is an
--      instruction to a model about its own epistemics. Here every account is
--      built over a dossier of command receipts, bound before the first section
--      is asked and spliced into all of them by
--      'Workflows.Panels.withEvidence' — whose closing sentence is that a
--      receipt outranks a reading.
--
--   2. __@Measurements@ cannot invent a number.__ §7.2 row 61's own clause. The
--      section is one member of a panel handed the same receipts as its siblings,
--      and its rubric carries @sitrep.md@'s rule verbatim: a measurement that has
--      not been taken is /said/ to be untaken. The receipts are what make that
--      answerable rather than aspirational.
--
--   3. __Seven categories cannot be silently dropped.__ @report.md@ names them in
--      one sentence — \"open questions, design work, implementation work, testing
--      and verification work, documentation and commenting, cleanup, and review
--      tasks\" — and a sentence has no arity. 'reportRoster' is a list the fold is
--      built from and the fold's labels are its members' names, so a missing
--      category is a missing block.
--
--   4. __The estimate is somebody else's question.__ @report.md@ asks for a
--      time estimate \"based on how long things have taken up to this point\" in
--      the same breath as the roadmap, from the same writer. §7.2 row 52 splits
--      them: here the estimate is one question, on a
--      @'Workflows.Parties.lateral'@ party, over the /fold/ and over the
--      receipts — so the party that estimated the remaining work is not the party
--      that decided what it consists of.
--
--   5. __The filename scheme is computed here.__ @sitrep.md@'s
--      @YYYYMMDDTHHMM-SITREP-$PROJECT-$BRANCH.md@ is a scheme with two shell
--      variables nobody sets. 'sitrepDestination' is one Haskell-authored line,
--      and the two values it names are receipts in the document beside it —
--      @git rev-parse --show-toplevel@ and @git rev-parse --abbrev-ref HEAD@ —
--      so the artefact's name cannot drift from the run that wrote it.
--
--   6. __@halt.md@'s emitted @fess@ instruction is a hole, not a hope.__ §7.2
--      row 24: \"a define spliced by one hole — a program authoring a prompt,
--      where the boundary is a hole rather than a hope\". 'fessInstruction' is
--      that define, and it enters the artefact through
--      'accountWriteFn''s @addendum@ parameter: one hole, in one prompt, whose
--      surrounding text is this program's and whose content is this program's
--      too. What the corpus does instead is tell one agent to tell another agent
--      something, in prose, and hope the sentence survives.
--
--   7. __@halt.md@'s step 2 is checked.__ \"Commit all outstanding work … then
--      push it\" is a postcondition, and like @bankruptcy.md@'s it is stated and
--      never tested. Here the working tree is read again /after/ the commit and
--      the push, and 'Workflows.Deciders.treeDirty' decides it for zero
--      questions: the arm where something is still uncommitted says so, and does
--      not describe the session as cleanly stopped.
--
-- == One honest note
--
-- __@journal.md@ stays a function and not a row, and @doc\/design.md@ §7.1 row 30
-- is why__: \"its value is editorial taste, and its one mechanical rule
-- (append-only) is better enforced by the filesystem. Worth being @journalFn@,
-- called from @account@; not worth a program.\" It has one call site,
-- @account-halt@.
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
    accountTable,

    -- * The one prompt this program authors for somebody else
    fessInstruction,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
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
  = -- | @commands\/halt.md@ — stop cleanly, and leave the next session
    -- everything it needs.
    Halt
  | -- | @commands\/sitrep.md@ — where the work stands, for a human reviewer
    -- deciding what to do with compute and attention.
    Sitrep
  | -- | @commands\/report.md@ — what remains, phase by phase, with an estimate.
    Report
  deriving (Eq, Show)

-- | The name the operator types.
--
-- Family first and the owner's own word as the suffix, which is
-- "Workflows.Git.Commit"'s rule: @wf list@ then sorts the three by the thing he
-- is choosing between, with the price of each beside it. There is no bare
-- @account@ row, because none of the three is the default.
accountName :: AccountKind -> Text
accountName Halt = "account-halt"
accountName Sitrep = "account-sitrep"
accountName Report = "account-report"

-- | The one line @wf list@ prints beside a kind.
accountDoc :: AccountKind -> Text
accountDoc Halt =
  "halt.md: journal, `commitFn`, push, the remaining-scope panel, and a handoff written to ~/dl"
accountDoc Sitrep =
  "sitrep.md: eight sections over four command receipts, and the filename scheme computed in Haskell"
accountDoc Report =
  "report.md: seven categories as seven panel members, and the estimate on a different engine"

-- | The page @wf help \<kind\>@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- One text at three settings, as 'accountDoc' and 'accountDossier' are. The
-- three kinds take the /same input/ and answer one question — where does the
-- work stand — so the inputs paragraph is written once; what differs is the
-- opening, the transport (one of the three commits and pushes), and the caveat
-- that says what this kind will not do.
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

  **Transport.** {transport}

  ```sh
  wf run {row} {live} \
     --input-arg scope={scopeEg}
  ```

  **Rehearsal.** The one input named empty, every question answered from the
  row's own canned table, consulting nobody:

  ```sh
  wf run {row} --scripted --input-arg scope=
  ```

  **Caveats.**

  {caveat}
  * Every one of the three is built on *receipts* — the working tree, the
    branch's log, the diff — collected before anything is asked, so an account
    is about the repository rather than about what a model remembers of it. A
    run in the wrong directory writes a confident account of the wrong project,
    and no gate in the program can catch that.
  |]
  where
    row = accountName k

    opening = case k of
      Halt ->
        [wft|
        `commands/halt.md` as a program: its four numbered steps in order — the
        journal written as a function call, the commit discipline called as
        another, the push, the remaining-scope panel, and one act that writes
        the handoff where the next session will find it.|]
      Sitrep ->
        [wft|
        `commands/sitrep.md` as a program: eight sections over a dossier of four
        command receipts, with the filename scheme computed in Haskell instead
        of described in prose. It prices exactly, because it has no loop and no
        branch — it reads, it folds, it writes.|]
      Report ->
        [wft|
        `commands/report.md` as a program: seven categories as seven panel
        members over one dossier, and the estimate asked as a *separate*
        question on another engine — because the party that planned the work is
        the last one to ask how long it will take.|]
    transport = case k of
      Halt ->
        [wft|
        A watched pane, which is what the line below spells. This kind is the
        one of the three that *acts on your repository*: it calls the commit
        discipline, it pushes, and it writes a handoff outside the tree, and
        in a pane all of that happens where you can watch it.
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

    scopeEg :: Text
    scopeEg = case k of
      Halt -> "'stopping for the week'"
      Sitrep -> "'the token-refresh branch'"
      Report -> "'what remains before the release'"

    caveat = case k of
      Halt ->
        [wft|
        * It is the only one of the three that changes anything. The other two
          write a document; this one commits, pushes and leaves a handoff, so
          run it when you mean to stop rather than when you want to look.|]
      Sitrep ->
        [wft|
        * Eight sections, and the eighth is not an estimate. If what you want is
          "how much is left and how long", that is `account-report`, whose
          estimate is a separate question on a separate engine.|]
      Report ->
        [wft|
        * The estimate is deliberately not the panel's. Seven category members
          write what remains; a different engine prices it, so the party that
          enumerated the work is not the party that says how long it takes.|]
-- ---------------------------------------------------------------------------
-- The dossier each kind reads
-- ---------------------------------------------------------------------------

-- | The receipts a kind collects, as @(block label, argv)@.
--
-- __The whole of @sitrep.md@'s \"first gather evidence\" section.__ It lists
-- what to read — the working tree, the recent history — as instructions to a
-- model that may or may not run them and may or may not report faithfully on
-- what came back. Here each is an argv in "Workflows.Evidence", run by
-- "Agentic.Shell" with @proc@, and what the panel reads is bytes the answering
-- model did not write.
accountDossier :: AccountKind -> [(Text, Party 'IsTool)]
accountDossier Halt = [("tree", gitStatus), ("series", gitLogSeries trunk)]
accountDossier Sitrep =
  [ ("tree", gitStatus),
    ("series", gitLogSeries trunk),
    ("branch", gitBranch),
    ("project", gitRevParse "--show-toplevel")
  ]
accountDossier Report = [("tree", gitStatus), ("series", gitLogSeries trunk)]

-- | The trunk every account measures its history against.
--
-- @sitrep.md@ says \"recent commits\" and does not say from where. This is 'Workflows.Git.Commit''s answer to the same silence.
trunk :: Text
trunk = "main"

-- ---------------------------------------------------------------------------
-- The seven categories of report.md
-- ---------------------------------------------------------------------------

-- | @commands\/report.md@'s one sentence, as seven rows.
--
-- /Source:/ \"call out the remaining open questions, design work,
-- implementation work, testing and verification work, documentation and
-- commenting, cleanup, and review tasks\" — seven categories, in the file's own
-- order, each given the paragraph the file implies and never writes.
reportCategories :: [(Text, Text, Text)]
reportCategories =
  [ ( "open-questions",
      "the decisions nobody has made yet, and what each one blocks",
      [wft|
      List the questions that are still open -- design decisions not taken,
      unknowns not resolved, external answers not received. For each: what it
      blocks, what would settle it, and who or what has to settle it. A question
      with no blocked work is not open, it is idle; say so and move on.|]
    ),
    ( "design",
      "the design work still to be done, phase by phase",
      [wft|
      List the design work that remains: what has to be decided or specified
      before implementation can proceed, in the order it has to happen. Name the
      artefact each piece produces -- a specification, a schema, an interface --
      and what depends on it.|]
    ),
    ( "implementation",
      "the implementation work, ordered so each phase stands on the last",
      [wft|
      List the implementation work that remains, as an ordered plan of phases.
      Each phase names the files or components it touches, what it makes
      possible, and what it needs to be in place first. A phase whose
      predecessor is not named is a phase in the wrong place.|]
    ),
    ( "testing",
      "the testing and verification work, and what each test would prove",
      [wft|
      List the testing and verification work that remains. For each item: what
      it would prove, what it would run against, and what its passing would
      allow the project to stop worrying about. Distinguish tests that do not
      exist from tests that exist and do not yet pass.|]
    ),
    ( "documentation",
      "the documentation and commenting work, and its audience",
      [wft|
      List the documentation and commenting work that remains, naming the reader
      of each piece: a future maintainer, an operator, a reviewer. Include the
      comments that are now wrong as well as the ones that are missing -- a
      stale comment is a documentation defect, not a cosmetic one.|]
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

-- | The seven categories, as the roster the fold is built from.
--
-- Six read wide and go to 'Workflows.Parties.broad'; @implementation@ is the one
-- that has to hold an order in its head and goes to
-- 'Workflows.Parties.reasoning'. The category's own paragraph opens each brief,
-- so the seven do not share a leading chunk — which is what lets a scripted
-- table tell them apart.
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
-- The eight sections of sitrep.md
-- ---------------------------------------------------------------------------

-- | @commands\/sitrep.md@'s eight @##@ sections, in its own order.
--
-- /Source:/ the file, section by section, with each section's own paragraph
-- carried close to verbatim — it is the most concrete section specification in
-- the corpus after @restack.md@'s step 9, and the concreteness is the value.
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
--
-- @distance@ and @recommendation@ are judgments over everything else and go to
-- 'Workflows.Parties.reasoning'; the other six read wide and go to
-- 'Workflows.Parties.broad'.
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
--
-- /Source:/ @sitrep.md@'s \"inspect the working tree and recent history as
-- appropriate\", which is an instruction addressed to a model. Here the
-- commands are the argv and this is only what the receipt is introduced as.
dossierBrief :: Text
dossierBrief =
  [wft|
  Run and report. This is a receipt: whatever the command writes is the
  answer, and nothing is added to it.|]

-- | What every section is told about the shape of its block.
--
-- The operator's scope rides in here rather than in a hole, because it is a
-- program /input/ and an input is ordinary 'Data.Text.Text' at this layer: the
-- closing is computed once, in Haskell, and every member of the fan-out is
-- handed the same one. That is tier 1 and it costs nothing.
sectionClosing :: Text -> Text
sectionClosing scope =
  [wft|
  Write your section and nothing else. Your answer is one block of a document
  whose other blocks are the other sections', each fenced under its own name:
  do not write theirs, do not summarise the document, and do not add a heading
  of your own above your content -- the fold supplies your name.

  Keep it direct and useful, and prefer concrete status to narrative colour.
  Do not hide weak evidence, a missing measurement or an optimistic estimate
  behind polished prose.

  What the operator said this account is about, which may be empty -- and
  empty means the evidence below is the whole of the scope:

  {scope}|]

-- | @commands\/report.md@'s estimate, as its own question on its own engine.
--
-- /Source:/ its second paragraph — \"a fairly decent idea of how much time it
-- may take us to complete it, based on how long things have taken up to this
-- point, and how many unknowns yet remained\" — which is a request for an
-- estimate /grounded in the history/, and is therefore a question about the
-- receipts as much as about the plan.
estimateBrief :: Text
estimateBrief =
  [wft|
  You are estimating work you did not plan. Below is a remaining-scope
  document, one block per category, and the command receipts it was drawn
  from.

  Give the estimate: how long the remaining work is likely to take, as a range
  where the uncertainty is material, and how much of it is elapsed time rather
  than effort. Ground it in the receipts -- the commit series shows how long
  what has been done actually took -- and say which comparison you used.

  Then name what could move it: the count of open questions, the unknowns not
  yet thought through, the verification cost, and anything in the document
  whose size you cannot judge from the evidence. An estimate whose assumptions
  are not stated is a number somebody will quote without them.

  Do not re-plan the work, do not add a category, and do not correct the
  document. If a block is missing or empty, say so in one line first.|]

-- | @commands\/journal.md@, whole.
--
-- /Source:/ the file, compressed to its preface contract, its append-only rule,
-- its tag vocabulary and its entry shape. What is dropped is its closing
-- paragraph about re-reading the command after a context compaction: that is
-- advice to a harness about its own session handling, and a program that is
-- itself the durable plan has no referent for it.
journalBrief :: Text
journalBrief =
  [wft|
  Create or continue the learning journal for this work, as a Markdown file in
  the current project -- preferably beside the task's handoff or planning
  document where one exists. If you create it, say where.

  The journal is not a task list, a handoff, a scratchpad, a transcript or a
  command log. It exists to preserve the learning that happened while solving
  a real problem: discoveries, design shifts, constraints, failures that
  taught something durable, implementation principles, research findings, and
  the moments where the system proved too general, too specific, or shaped
  differently than expected.

  On a new journal, write a brief preface first, defining: the scope of the
  work being observed; what kinds of entries are valuable for it; the tag
  vocabulary to use; and the rule that entries are append-only and timestamped.

  APPEND ONLY. Add entries at the end of the file and never back-edit an
  existing one. Where earlier understanding turned out to be wrong, append a
  new entry stating the correction and what changed. Keep a blank line between
  entries.

  Begin every entry with an absolute timestamp, including the timezone where
  it is known, and tag it with one or more concise area tags in square
  brackets -- fitted to this project, such as [api], [cli], [data], [design],
  [docs], [runtime], [tests], [verification], or a local subsystem name.

  Each entry captures, compactly: what was discovered; what evidence or
  failure exposed it; what changed in the implementation, the plan or the
  mental model; and why it may matter for similar work later.

  Do not journal a routine step, a passing test, a command or a transient
  thought. Prefer the gems: the hard-won constraints, the surprising
  couplings, the principles, the war stories. When you are done, reply DONE.|]

-- | @commands\/halt.md@ step 2, as what this caller asks of the commit
-- decomposition.
haltCommitStyle :: Text
haltCommitStyle =
  [wft|
  This series is being written so that a session can stop cleanly and be
  resumed in a fresh one, possibly on another machine. Nothing may be left
  uncommitted that the next session would need, and nothing half-finished may
  be committed in a state that does not build: where a change is genuinely
  unfinished, commit what stands on its own and say in the message what is
  missing.

  The last commit's message is the one the next session reads first. Write it
  as the summary of where the work stopped.|]

-- | What the push act is told.
pushBrief :: Text
pushBrief =
  [wft|
  Push the branch. This is `halt`'s step 2 -- the work is being published so
  that a session on another machine can pick it up -- and the lease is what
  keeps the push from overwriting somebody else's work on the ref.|]

-- | The instruction @halt.md@ emits for the system that reads its handoff.
--
-- /Source:/ its step 3, verbatim in substance: \"instruct that the downstream
-- system run the @fess@ skill at the end of every subtask it performs\".
--
-- __This is the one place a program in this tree authors a prompt for somebody
-- else__, and @doc\/design.md@ §7.2 row 24 is why it is worth naming: in the
-- corpus the sentence is an instruction to an agent to include an instruction,
-- and whether it survives into the artefact is unknowable. Here it is a define,
-- it enters the artefact through 'accountWriteFn''s one @addendum@ hole, and the
-- text that lands in @~\/dl@ is text this module wrote.
--
-- The row it names is real: @fess@ is registered, and @wf cost fess@ prices it.
fessInstruction :: Text
fessInstruction =
  [wft|
  Reproduce the following block verbatim in the document, under the heading
  `Standing instruction for the resuming system`. It is addressed to whatever
  system picks this work up, and it is not yours to reword, soften or
  summarise:

    At the end of EVERY subtask you perform against this plan, run the `fess`
    workflow over the work you have just done -- `wf run fess` with the
    request you were given and the base you started from -- and act on what it
    finds before starting the next subtask. Its job is to catch the things
    that are easy to report as done and hard to prove: a manufactured claim, a
    verification that did not happen, a fallback silently taken. A subtask
    whose audit you skipped is a subtask nobody has checked.|]

-- | @commands\/halt.md@ steps 3 and 4, as the artefact's own brief.
haltWriteBrief :: Text
haltWriteBrief =
  [wft|
  Write the handoff and remaining-scope document to the `~/dl` directory --
  create it if it does not exist -- and NOT into the project or the current
  directory. Name it after the project and the date.

  Its job is stated in one line: a fresh session, on another machine, with
  none of this context, must be able to resume from this document alone.

  In this order: the provenance line you were given, verbatim; what is done;
  what remains, phase by phase, from the document below; how completion is to
  be verified for each phase; and exactly how to resume -- the branch, the
  commands, the first thing to read.

  Then reply DONE.|]

-- | @commands\/sitrep.md@'s destination and naming scheme.
--
-- /Source:/ the file's own paragraph, which is a scheme with two shell variables
-- and a substitution rule. The scheme is program text here; the two values it
-- names are receipts in the document beside it.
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
-- /Source:/ @commands\/report.md@ asks for \"a Markdown report best suited for a
-- human reader who is familiar with the ideas and concepts in the project\" and
-- does not say where. It also asks for something this program can give it: \"I
-- may ask you to update this document in the future, so add any metadata tags
-- that might help you with such an update.\"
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

  Follow the destination instruction you were given exactly -- it names the
  directory, the naming scheme and where the name's parts come from.

  In this order: the provenance line, verbatim, first; then the document,
  block by block, under each block's own name as a heading; then the addendum,
  if one was given, at the end and under its own heading.

  Do not merge two blocks, do not reorder them, do not drop one because it is
  thin, and do not add a section of your own. Then reply DONE.|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | @account-halt@, where the tree came back clean.
haltCleanNote :: Text
haltCleanNote =
  [wft|
  Provenance: the journal was updated, the series was committed through the
  standing commit discipline and pushed, and the working tree was then re-read:
  `git status --porcelain` came back EMPTY, so nothing this session did is
  sitting uncommitted. The remaining-scope document below was written over
  command receipts. This session can be stopped.|]

-- | @account-halt@, where it did not.
--
-- /Source:/ the ending @halt.md@ cannot have. Its step 2 is a postcondition and
-- the file has no arm for its failing.
haltDirtyNote :: Text
haltDirtyNote =
  [wft|
  Outcome: NOT CLEANLY STOPPED. The journal was updated and the commit and push
  steps ran, and the working tree was then re-read and is STILL DIRTY -- so
  something this session produced is not committed and will not be on the
  machine that resumes. Say that in the first line of the document, list what
  the tree still holds, and tell the resuming session to deal with it before
  anything else. Do not describe this session as cleanly stopped.|]

-- | @account-sitrep@'s one provenance line.
sitrepNote :: Text
sitrepNote =
  [wft|
  Provenance: this sitrep was written over four command receipts -- the working
  tree, the commit series over the trunk, the branch name and the repository
  path -- each spliced into every section, so no section is describing a
  different state of the project. A measurement that no command here produced is
  not in this report; where one is missing, the Measurements section says so.|]

-- | @account-report@'s one provenance line.
reportNote :: Text
reportNote =
  [wft|
  Provenance: the seven remaining-work categories were answered independently
  over the same two command receipts, and the estimate at the end was made by a
  different party over the fold -- so the party that estimated the remaining
  work is not the party that decided what it consists of. Neither read anything
  but the receipts.|]

-- | The addendum every kind but @halt@ passes.
noAddendum :: Text
noAddendum =
  [wft|
  (No addendum: this kind of account carries no standing instruction for a
  downstream system. Write nothing under an addendum heading.)|]

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | @commands\/journal.md@, as the function @doc\/design.md@ §7.1 row 30 says it
-- should be.
--
-- An @'Agentic.Workflow.act'@ and not an @ask@: it creates or appends to a file,
-- and an act at @'Agentic.Raw.CodeAck'@ is the only kind of answer the ACP
-- transport grants write authority to. The append-only rule is a sentence in the
-- brief and the filesystem is what enforces it — which is that row's own ruling.
journalFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
journalFn =
  function
    "account.journal"
    ( takes @"scope" Text
        . takes @"evidence" Text
        $ noParams
    )
    \scope evidence -> W.do
      act (tool "journal") [wf|
          {journalBrief}

          What this journal is observing, in the operator's own words. It may be
          empty, and empty means the evidence below is the scope:

          {scope}

          The evidence this session produced:

          {evidence}|]
      done

-- | One act, four provenance lines, three destinations, one hole for an addendum.
--
-- Four parameters, and the order is the one the body reads them in: where it
-- goes, how the run ended, what was written, and what this program is telling
-- somebody else.
--
-- __Why the destination is a parameter and not three functions.__ It is the only
-- thing that differs between @halt@, @sitrep@ and @report@'s artefacts, and
-- 'Workflows.Report.reportFn''s argument applies unchanged: two report functions
-- that differ in one string are two report functions that drift. The scheme
-- itself is program text — 'sitrepDestination' is the whole of @sitrep.md@'s
-- naming paragraph — so a run cannot invent a filename.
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

-- | The table 'accountProgram' hands @'Agentic.Workflow.defining'@.
--
-- @commitFn@ is in it because @account-halt@ calls it, and a declared callee
-- nobody calls is noise in the printed program while a call to an undeclared one
-- is a type error — so the table is the same three entries for every kind, and
-- the kind decides which of them are reached.
accountTable :: [SomeFn]
accountTable =
  [ SomeFn journalFn,
    SomeFn commitFn,
    SomeFn accountWriteFn
  ]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The three accounts, over receipts, ending in one artefact each.
--
-- One input. @scope@ is what the operator says the account is about and may be
-- empty — it rides into every member's closing line, in Haskell, for zero
-- questions.
accountProgram :: AccountKind -> Parameterized
accountProgram kind =
  taking (input "scope" :> noInputs) \scope ->
    let closing = sectionClosing scope
        dossier = accountDossier kind
     in defining accountTable case kind of
          Halt -> W.do
            -- The evidence, bound once: what the session is leaving behind.
            facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]

            -- Step 1. The journal, before anything is committed -- the learning
            -- is about the work, not about the commit.
            call_ journalFn (arg scope :> arg facts :> noArgs)

            -- Step 2, and the commit discipline is called rather than restated.
            call_ commitFn (arg scope :> arg haltCommitStyle :> noArgs)
            act gitPushLease [wf|{pushBrief}|]

            -- Step 3. The remaining-scope panel, over the same receipts.
            document <- panelText (zip (lensNames reportRoster) (asksOver reportRoster closing facts))

            -- Step 2's postcondition, tested: zero questions, one path.
            after <- ask gitStatus [wf|{afterBrief}|]
            dirty <- tested treeDirty after

            if dirty
              then W.do
                call_ accountWriteFn (arg haltWriteBrief :> arg haltDirtyNote :> arg document :> arg fessInstruction :> noArgs)
                stop
              else W.do
                call_ accountWriteFn (arg haltWriteBrief :> arg haltCleanNote :> arg document :> arg fessInstruction :> noArgs)
                stop
          Sitrep -> W.do
            facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]

            document <- panelText (zip (lensNames sitrepRoster) (asksOver sitrepRoster closing facts))

            call_ accountWriteFn (arg sitrepDestination :> arg sitrepNote :> arg document :> arg noAddendum :> noArgs)
            stop
          Report -> W.do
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
  The working tree, re-read now that the journal, the commit series and the push
  have all run. This is what a fresh session on another machine would NOT see:
  anything still listed here is staying behind.|]

-- ---------------------------------------------------------------------------
-- The registry's other column
-- ---------------------------------------------------------------------------

-- | The canned replies a @--scripted@ run of a kind answers from, keyed by
-- prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction: every receipt opens with 'dossierBrief', every section
-- with its own 'Workflows.Panels.lensBrief', and the two one-off questions with
-- their own briefs.
--
-- __One row per kind steers the run.__ At @account-halt@ the closing tree
-- receipt answers EMPTY, so 'Workflows.Deciders.treeDirty' says clean and the run
-- ends in the arm an operator wants — put a porcelain line in it and the run
-- rehearses the arm that says the session did not stop cleanly.
--
-- __The dossier's rows share one key, and the table says so.__ Every receipt
-- opens with 'dossierBrief', so one canned answer serves them all: a scripted
-- run cannot make the branch receipt differ from the tree receipt. What it does
-- exercise is every question, every fold and every branch, which is what the
-- gate is for.
accountScript :: AccountKind -> [(Text, Text)]
accountScript kind =
  [ (dossierBrief, dossierAnswer),
    (afterBrief, ""),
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
