-- |
-- Module      : Workflows.Partner
-- Description : The two-agent partnership — the reviewing half, and the
--               draining half that consumes what it writes.
--
-- == The map: Markdown -> program
--
-- +--------------------------------------+-----------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@            | here                                                      |
-- +======================================+===========================================================+
-- | @skills\/wiggum\/resources\/@        | @partner-reviewer@ — the observation entry contract, over  |
-- | @partner-review.md@, Reviewer role   | @heavy-review@'s five passes, which is the review skill    |
-- |                                      | that role names                                            |
-- +--------------------------------------+-----------------------------------------------------------+
-- | the same file, Consumer role         | @partner-cleanup@ — the drain, two rounds, each behind a   |
-- |                                      | free test over a @find@ receipt, then @call_ commitFn@     |
-- +--------------------------------------+-----------------------------------------------------------+
-- | @skills\/heavy-review\/SKILL.md@     | @'Workflows.Review.Heavy.heavyRoster'@ — the roster, not a |
-- |                                      | prose reference to a skill                                |
-- +--------------------------------------+-----------------------------------------------------------+
-- | @skills\/commit\/SKILL.md@           | @'Workflows.Git.Commit.commitFn'@, called                   |
-- +--------------------------------------+-----------------------------------------------------------+
--
-- Both roles were @commands\/partner-reviewer.md@ and
-- @commands\/partner-cleanup.md@ until nix @b08b81dd@ (2026-10-31) folded them
-- into the Wiggum skill's @resources\/partner-review.md@; the corpus's
-- @commands\/@ directory has been empty since @9d654160@.
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- __Two roles, two rows.__ The reviewing half and the draining half differ in
-- roster, in receipts and in price, which is what @README@ house rule 7 says a
-- row differs in.
--
-- == The one channel this program does not carry: @obr@
--
-- @partner-review.md@ publishes observations in @obr@ when the project uses
-- it — one issue per finding, titled @Observation: …@ and labelled
-- @partner-observation@ — and as files under @doc\/observations\/@ otherwise;
-- the consumer drains whichever the project uses. __This program reads and
-- writes observation files only.__ @obr@ is a tool outside this repository with
-- no argv in "Workflows.Evidence", so in a project that tracks observations in
-- @obr@ the @find@ receipts here see none of them: the reviewer still writes
-- files, and the cleanup drains only files (which that file also says to
-- process as files when they appear in an @obr@ project). Filing a deferred
-- finding's follow-up issue and closing an observation issue are likewise not
-- steps this program takes; the cleanup's report names each deferral for the
-- operator to file. The help page says the same under Caveats.
--
-- == The leveling-up, item by item
--
--   1. __\"Use @heavy-review@; if it is not available, perform the same
--      multi-pass review manually\" becomes a roster.__ The reviewer role
--      delegates to a review skill by name and then supplies a fallback for its
--      absence. The skill is "Workflows.Review.Heavy" and its roster is a
--      value, so 'partnerRoster' /is/ @heavy-review@'s five passes at
--      @partner-reviewer@. The fallback disappears because the passes cannot be
--      unavailable.
--
--   2. __The observation count is a receipt.__ The reviewer role ends by
--      reporting \"the number of actionable observations written\" and \"the
--      observation filenames … written\" — a report by the writer about its own
--      writing. Here the directory is read back with
--      @'Workflows.Evidence.mdFilesIn'@ and
--      'Workflows.Deciders.observationsPending' decides it for zero questions, so
--      the arm that wrote nothing says so and cannot say otherwise.
--
--   3. __The watch loop dissolves, and the unit is one commit.__ The reviewer
--      role is a polling loop: read the last-reviewed SHA from
--      @.git\/partner-reviewer\/@, sleep fifteen seconds, compare against @HEAD@.
--      A program here is a /bounded, priced/ run — there is no sleep, no
--      persistent watcher state, and nothing to poll — and §7.2 row 38 says the
--      unit plainly: \"two panels over __one commit__\". So the commit is an
--      input, the run reviews it, and the cadence is the operator's @wf run@ or a
--      timer outside this repository. What the loop bought — never reviewing a
--      commit twice, never flooding on a rebase, the author's stagger before a
--      history rewrite — is a fact about a file in @.git@, and a program that
--      priced it would be pricing somebody else's bookkeeping.
--
--   4. __The rescan-before-committing is a decider, not a discipline.__ The
--      consumer role says to rescan for newly arrived observations before
--      committing, twice — Cleanup loop step 4 and Main-agent review step 5.
--      Here each round is entered behind
--      'Workflows.Deciders.observationsPending' over a fresh @find@ receipt —
--      zero questions per round — which is the honest reading of a design cell
--      that sketched a @revisingOn@. See the note below.
--
-- == How to invoke it so the review is somebody else's
--
-- A partner review is worth having because it is /not/ the party that wrote the
-- code. Nothing in this module can secure that: the program says which questions
-- to put and to whom, and where they are put is the invocation's business. So it
-- is written here, where an operator reading the row will meet it.
--
-- Two spellings give a reviewing run a context the work does not share:
--
--   * @wf run partner-reviewer --session \<pane\>@ — a live @agent-deck@ pane
--     __other than the one doing the work__. Every question of the run shares
--     that one pane, which is fine and is the point: what matters is that the
--     pane is not the work's. Naming the working pane here is the failure mode,
--     and it is a quiet one, because the run succeeds and reads like a review.
--   * @wf run partner-reviewer --engine acp@ — an adapter this run starts, with
--     @acpFreshPerQuestion@ opening a session before every question. Each seat
--     then sees its own prompt and nothing else, which is the stronger of the
--     two.
--
-- The same does not hold of @partner-cleanup@, for a different reason: the
-- cleanup /edits/, so it wants the working tree, and it has no business being
-- put somewhere else.
--
-- __Neither spelling is checked here, and the report says which was used.__
-- @run.engine@ ('Agentic.Workflow.runFacts') reaches this row's report, so a
-- reader can see whether the run shared one conversation; the row that turns that
-- fact into a refusal is @wiggum@, because there a separate evaluator is a clause
-- of a definition of done rather than a quality of a report.
--
-- == Two honest notes
--
-- __@partner-cleanup@ is not a @revisingOn@, and §7.2 row 37 sketches one.__ That
-- cell reads \"the drain loop is @revisingOn@ settled by an @ls@ receipt read by
-- a decider\". It is still not writable, for one of the two reasons this note
-- used to give. A bounded revision's review clause is a __verdict__ question, so
-- a @'Agentic.Workflow.matches'@ — which yields a flag — cannot be one; that
-- stands. The other reason — that a revision's amendment had to be a single
-- question, so a per-round pipeline (assign the batch, then review what came
-- back) could not stand in it — is __no longer true__: agent-cat's
-- @'Agentic.Workflow.amendWith' (call cleanupRoundFn …)@ makes a called
-- pipeline the amendment ("Workflows.Gates" says so in its grammar notes).
-- What remains is the review and the branch: the drain's trips end in two
-- different places — commit once the directory is empty, report and stop when it
-- is not — and a revision's trips cannot branch. So the replacement is still the
-- one "Workflows.Gates" names: K unrolled rounds, each a @call_@ behind a
-- @matches@ on the previous round's receipt. K is 2 here, which is the consumer
-- role's own two rescans, and the design's \"zero questions per trip\" survives
-- intact — it is the /decider/ that is free, in either spelling. Converting
-- would also need a verdict-valued review (a @running@ tool asked at
-- @verdict@, as 'Workflows.Gates.gate' does), and nothing here was restructured
-- when the grammar grew.
--
-- __\"The sub-agent runs no git\" is half structural, and this says which
-- half.__ §7.2 row 37 reads: \"\'the sub-agent must not commit\' becomes
-- @CodeText@, which has no write authority\". The part that is exactly right is
-- the __review__: the main agent's inspection of what came back is an
-- @'Agentic.Workflow.ask'@ at @'Agentic.Raw.CodeText'@ over a @git diff@ receipt,
-- and @Agentic.Acp.permissionByIntent@ cancels every tool call a consultation
-- asks for, so the reviewing half of that loop /cannot/ commit whatever it is
-- told.
--
-- The part that is not is the __worker__: addressing an observation means editing
-- files, so it is an @'Agentic.Workflow.act'@, an effect, and
-- @Agentic.Acp.permissionByIntent@ grants every tool call its turn asks for —
-- including @git commit@. No
-- type keeps an editing party away from the index. What replaces the corpus's
-- hope is arrangement rather than authority: the program itself calls
-- @'Workflows.Git.Commit.commitFn'@, exactly once, after the drain has finished
-- and only on the arm where the directory came back empty __and__ every
-- review that ran ended @RESOLVED@ ('reviewResolved') — so a run that ends
-- committing has committed through the standing discipline, a batch the review
-- found unresolved is not committed as resolved ('unresolvedNote'), and the
-- round's instruction to run no git is a request whose /purpose/ the program no
-- longer depends on. The commit is handed the batch's filenames, read before
-- the drain, and every review that ran — not the drained listing, which is
-- empty by then.
--
-- __When there is nothing to commit.__ @partner-review.md@'s Commit rules make
-- no cleanup commit \"when every observation was deferred or proven
-- inapplicable\". @commitFn@ has no empty-tree arm of its own — it asks a model
-- for a commit plan and an act to create it — so that rule reaches it as this
-- caller's @style@ ('cleanupCommitStyle': plan no commit and say so), and the
-- drained ending ('drainedNote') does not claim a commit it holds no receipt
-- for.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Partner
  ( -- * The roles
    PartnerRole (..),
    partnerRoleName,
    partnerDoc,
    partnerHelp,

    -- * The program
    partnerProgram,
    partnerScript,

    -- * The contract, once, where the corpus has it twice
    observationCategories,
    observationContract,

    -- * The three defines a review that publishes observations elsewhere holes
    --
    -- $borrowed
    defectClosing,
    publishBrief,
    publishedBrief,

    -- * The roster each reviewing role fans out over
    partnerRoster,

    -- * The functions
    cleanupRoundFn,
    partnerReportFn,
    partnerTable,

    -- * The two places an absent input is given a meaning
    observationsDir,
    commitRev,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Git.Commit (commitFn)
import Workflows.Prelude
import Workflows.Review.Heavy (heavyRoster)
import Prelude

-- $borrowed
--
-- The observation-file contract is already this module's to state once
-- ('observationContract'); these three are the rest of the same contract — what
-- a defect pass is told to report, what the publishing act is told above the
-- contract, and how the directory is read back. "Workflows.WiggumDuet" runs a
-- five-seat review /inside/ a work loop and publishes through exactly this
-- protocol, so it holes these three rather than saying the same thing again in
-- its own words: two spellings of one contract is a contract that drifts, and
-- the drift would be invisible because each spelling would pass its own canned
-- table.

-- ---------------------------------------------------------------------------
-- The roles
-- ---------------------------------------------------------------------------

-- | The two roles of the partnership, as one program's two settings.
data PartnerRole
  = -- | @skills\/wiggum\/resources\/partner-review.md@, Reviewer role —
    -- defects only, over @heavy-review@'s passes.
    Reviewer
  | -- | The same file, Consumer role — the other half: drain the directory
    -- the reviewer fills, then commit once, or not at all when nothing changed.
    Cleanup
  deriving (Eq, Show)

-- | The name the operator types — the owner's own two, unchanged.
partnerRoleName :: PartnerRole -> Text
partnerRoleName Reviewer = "partner-reviewer"
partnerRoleName Cleanup = "partner-cleanup"

-- | The one line @wf list@ prints beside a role.
partnerDoc :: PartnerRole -> Text
partnerDoc Reviewer =
  "wiggum/resources/partner-review.md reviewer: heavy-review's passes over one commit, published as observation files"
partnerDoc Cleanup =
  "wiggum/resources/partner-review.md consumer: two drain rounds behind a free `find` test, then one `commitFn` call"

-- | The page @wf help \<role\>@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- One text at two settings, as 'partnerDoc' is. Both take the same two inputs
-- and publish into or drain from one directory, so the inputs paragraph is
-- written once.
--
-- __The transport paragraph is per-role because the truth is.__ The reviewer is
-- worth having only because it is /not/ the party that wrote the code, and
-- nothing in the program can secure that; the cleanup edits, so it belongs in
-- the work's own tree. A shared paragraph would give exactly the wrong advice
-- to one of the two.
--
-- __It states no price.__ The header above it carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
partnerHelp :: PartnerRole -> Text
partnerHelp r =
  [wft|
  {opening}

  **Inputs.**

  * `commit` — the revision under review, as the *argv* of the git commands and
    not a phrase a model interprets. Empty is `HEAD`.
  * `observations` — the directory observation files are published into, or
    drained from. It is an argv too. Empty is `doc/observations`, which is where
    both look by default, so the reviewing half and the draining half meet
    without either being told twice.

  **Transport.** {transport}
  {paneNote}

  ```sh
  wf run {row} {live} \
     --input-arg commit=HEAD --input-arg observations=doc/observations
  ```

  **Rehearsal.** Both inputs named empty, every question answered from the
  row's own canned table, consulting nobody:

  ```sh
  wf run {row} --scripted --input-arg commit= --input-arg observations=
  ```

  **Caveats.**

  {caveat}
  * One observation file per finding is the contract, and it is one contract
    for every row that publishes or drains observations, so a category added
    reaches all of them by being added.
  * Files only. In a project that tracks partner observations in `obr`, the
    skill publishes them as issues labelled `partner-observation`; this
    program neither writes nor reads those issues, because `obr` has no argv
    here. Its `find` receipts see only the observation directory's files.
  |]
  where
    row = partnerRoleName r

    opening = case r of
      Reviewer ->
        [wft|
        The reviewer role of `skills/wiggum/resources/partner-review.md` as a
        program, over one commit: the observation entry contract over
        `heavy-review`'s five passes — which is the review skill that role
        names — publishing one file per verified, actionable defect with its
        rank carried into the entry's Severity, and priced exactly because it
        neither loops nor branches.|]
      Cleanup ->
        [wft|
        The consumer role of `skills/wiggum/resources/partner-review.md` as a
        program: the other half of the partnership. Two drain rounds, each
        behind a *free* test over a `find` receipt — bytes the answering model
        did not write. Each round's sub-agent fixes every Critical and High
        observation and may defer a valid Medium or Low one, and the main
        agent's review of it ends RESOLVED or UNRESOLVED. Only a drained batch
        whose every review says RESOLVED reaches the commit discipline, called once,
        to make one cleanup commit, or none when every observation was
        deferred or proven inapplicable.|]

    transport = case r of
      Cleanup ->
        [wft|
        The work's own pane, or an adapter with `--scratch "$PWD"`. This is the
        role of the two that *edits*: it drains the observation files into
        changes and calls the commit discipline, so it belongs in the tree the
        observations are about.|]
      Reviewer ->
        [wft|
        Somewhere that is **not** the work. A partner review is worth having
        because it is not the party that wrote the code, and nothing in the
        program can secure that — so name a pane that is not the work's, or use
        `--engine acp`, whose fresh session per question is the stronger of the
        two. Naming the working pane is the quiet failure: the run succeeds and
        reads like a review. Every ending quotes `run.engine`, so the report
        says which you did.|]

    live = case r of
      Reviewer -> [wft|--session "$PANE_R" --require-pinned|]
      Cleanup -> [wft|--session "$PANE_W" --require-pinned|]

    caveat = case r of
      Reviewer ->
        [wft|
        * It publishes; it does not fix. The files it writes are consumed by
          `partner-cleanup`, and running the reviewer without ever draining the
          directory is how an observations directory becomes an archive.
        * One commit per run, from no watcher state. The skill's role watches
          `HEAD` and resumes from `.git/partner-reviewer/last-reviewed`; this
          program reviews the one commit it is given and keeps no state, so the
          cadence, and the author's wait before a history rewrite, are the
          operator's.
        * It never stages or commits, and neither may the publishing act: the
          files are coordination, not changes.|]
      Cleanup ->
        [wft|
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
          resolved, and the report says so first.|]

-- ---------------------------------------------------------------------------
-- The two places an absent input is given a meaning
-- ---------------------------------------------------------------------------

-- | The observations directory.
--
-- __Tier 1__: the fact is in the invocation. @partner-review.md@'s consumer
-- role, @**Scope.**@, says \"use @obr@ if it is being used, else
-- @doc\/observations\/@\" — so unlike every other absent input in this tree,
-- this one has a documented default, and it is taken. @obr@ is not: it is a
-- tool outside this repository with no argv here, and a program that named it
-- would be pointing at something the printed plan cannot show (see the module
-- header). The skill no longer takes the directory as an argument; this
-- program still does, so a run can be pointed at another one.
observationsDir :: Text -> Text
observationsDir d
  | T.null (T.strip d) = "doc/observations"
  | otherwise = T.dropWhileEnd (== '/') (T.strip d)

-- | The commit under review.
--
-- __Tier 1__, and the default is the reviewer role's own: \"Empty: resume from
-- the recorded last-reviewed commit when watcher state exists; otherwise start
-- from the current @HEAD@\". This program keeps no watcher state, so the second
-- half is the one that applies: a run given no commit reviews @HEAD@.
commitRev :: Text -> Text
commitRev c
  | T.null (T.strip c) = "HEAD"
  | otherwise = T.strip c

-- ---------------------------------------------------------------------------
-- The contract, once
-- ---------------------------------------------------------------------------

-- | The @**Category**@ vocabulary of the observation file.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@'s
-- @**Observation entry contract.**@ (six categories).
--
-- __Deliberately not @'Workflows.Rubrics.Finding.categories'@__, and the reason
-- is worth one line: that vocabulary is the /review report's/ — ten rows
-- including @Simplification@ and @Dead Code@ — and this one is the /observation
-- file's/, six rows including @Maintainability@, which the review vocabulary
-- does not carry. They are two artefacts with two schemas, and the difference
-- between them and @Rubrics.Finding@ is not drift, it is a difference;
-- "Workflows.Rubrics.Finding"'s header is where the review one is argued.
observationCategories :: [Text]
observationCategories =
  [ "Bug",
    "Security",
    "Performance",
    "Test Coverage",
    "Documentation",
    "Maintainability"
  ]

-- | The observation file contract, once.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@'s
-- @**Observation entry contract.**@ and @**Atomic write requirement.**@, whose
-- file shape is carried exactly — the header block, the five prose sections,
-- the timestamp filename scheme, and the temp-then-rename rule — together with
-- the reviewer role's Setup step 5, \"Never stage or commit observation files.
-- The reviewer only produces coordination files.\" The category line is
-- derived from 'observationCategories'. The file's @obr@ form (one issue per
-- finding, labelled @partner-observation@) is not carried; see the module
-- header.
observationContract :: Text
observationContract =
  [wft|
  Publish each finding as its own observation entry: one file per finding, and
  a file must be COMPLETE before it appears in the observations directory.

  Use this shape exactly:

  # Observation: <short imperative title>

  - **Source commit**: `<full-sha>`
  - **Observed at**: `<ISO-8601 UTC timestamp with milliseconds>`
  - **Severity**: Critical | High | Medium | Low
  - **Category**: {categoryLine}
  - **File**: `path/to/file.ext:line`
  - **Confidence**: <0-100>

  ## Problem

  <Concrete description of what is wrong.>

  ## Impact

  <Why this matters.>

  ## Suggested Fix

  <Specific remediation. Include code when useful.>

  ## Verification

  <Tests, commands, or manual checks that should prove the fix.>

  The filename is the full ISO timestamp, in UTC, and nothing else:
  `<dir>/YYYY-MM-DDTHH:MM:SS.mmmZ.md`. No counters, no titles, no SHA
  fragments. If a name already exists for the current millisecond, wait for the
  next millisecond and generate a new one.

  ATOMIC WRITE. Never stream a partial observation into its final pathname.
  Build the whole content first; write it to a hidden temporary file in the same
  directory on the same filesystem, for example `.<stamp>.md.tmp.<pid>`; flush
  and close it; then rename it into place. If the final path already exists,
  discard the temp file and try again with a fresh timestamp. A half-written
  observation is worse than a missing one, because the draining half will read
  it.

  Never stage or commit observation files, and stage or commit nothing else
  either: this half of the partnership only produces coordination files.|]
  where
    categoryLine = T.intercalate " | " observationCategories

-- ---------------------------------------------------------------------------
-- The roster each reviewing role fans out over
-- ---------------------------------------------------------------------------

-- | The review each role runs, as the roster of the command that role names.
--
-- /Source:/ the reviewer role of @partner-review.md@ — \"Use the
-- @heavy-review@ skill\".
-- The draining role reviews nothing, so its roster is empty and no panel is
-- built from it.
partnerRoster :: PartnerRole -> Roster
partnerRoster Reviewer = heavyRoster
partnerRoster Cleanup = []

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | What the commit receipt is introduced as.
--
-- /Source:/ the reviewer role's @**Review procedure.**@ step 3, which names
-- this exact command as what to read when the @heavy-review@ skill will not
-- take a @\<sha\>^!@ argument. Here it is the only reading, which is the point — see
-- @'Workflows.Evidence.gitShowCommit'@.
commitBrief :: Text
commitBrief =
  [wft|
  One commit, with its stat and its patch, as `git show` wrote it. This is the
  whole subject of this review: the commit before it is context you do not
  have, and the commit after it does not exist yet.|]

-- | What every defect member is told about the shape of its block, and what it
-- must leave alone.
--
-- /Source:/ the reviewer role's @**Review procedure.**@ steps 4 to 6 — the
-- actionable-defect list, the exclusion of coordination-only changes (PLAN.org
-- issue state, the observations directory, a learnings journal), and the
-- prefer-silence rule, which is the best sentence in the file.
defectClosing :: Text
defectClosing =
  [wft|
  Report your findings and nothing else. Your answer is one block of a document
  whose other blocks are your siblings', each fenced under its own name.

  Report only ACTIONABLE DEFECTS: correctness bugs, security problems,
  regressions, missing required tests, broken public contracts, unsafe
  migrations, serious performance issues, and documentation errors that could
  mislead a future change.

  Exclude coordination-only changes -- PLAN.org issue state, anything under
  the observations directory itself, and a learnings journal -- unless they
  affect executable behaviour or this workflow.

  Drop vague preferences, style nits, low-confidence concerns and duplicates.
  Prefer ZERO observations over noisy observations: this review's output
  becomes files somebody else has to read and drain, so a finding that is not
  worth acting on is worse here than elsewhere.|]

-- | What the publishing act is told, above the contract.
--
-- /Source:/ the reviewer role of @partner-review.md@: \"From a @heavy-review@
-- report, publish only verified defects, never its questions or non-actionable
-- observations, and carry each defect's critical, high, medium, or low rank
-- into the entry's Severity.\"
publishBrief :: Text
publishBrief =
  [wft|
  Publish the findings below as observation entries, in the observations
  directory named for you, one file per finding.

  Publish only verified defects, never a pass's questions or non-actionable
  observations, and carry each defect's critical, high, medium, or low rank
  into the entry's Severity.

  Judge each finding against the contract before writing it: a block that
  reported nothing produces no file, and a finding that does not name a file
  and a line produces no file either. Do not merge two findings into one
  observation and do not split one into two.

  When you are done, reply DONE.|]

-- | What the closing directory receipt is introduced as.
--
-- /Source:/ the reviewer role's @**Per-commit report.**@, which asks the
-- writer how many observations it wrote and their filenames. These bytes are the
-- answer, and they are not the writer's.
publishedBrief :: Text
publishedBrief =
  [wft|
  The observation files that now stand in the directory, one path per line, as
  `find` reports them. This is the count and the filenames both reporting
  sections ask for, and it is a receipt rather than a claim.|]

-- | The consumer role's @**Sub-agent assignment.**@ block, whole.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@, that fenced @text@
-- block, verbatim in substance: its seven numbered steps and its handoff
-- demand. Two departures, both forced by what this program is. The batch is a
-- list of observation /files/, so step 5's @obr@ parenthesis (\"report the
-- resolution instead; touch no obr state\") is not carried — this program has
-- no @obr@ channel (module header). And step 7 names the coordinator's
-- environment without the resource path the skill cites, because the answering
-- party is handed this text and not that file.
--
-- __No 'Workflows.Rubrics.Discipline.fixAllRule' splice, deliberately.__ This
-- assignment used to close with that rule — then the deleted @fix-all@ skill's
-- \"No exceptions, no excuses, no deferrals\" — which now contradicts the
-- assignment itself: @resources\/reviews.md@ rung 2 says the cleanup sub-agent
-- \"works to its own assignment …, which keeps the bans on weakening tests and
-- hardcoding outputs but lets it defer a valid Medium or Low finding to an
-- issue, and fix without adding a new test or stating a reason, while it must
-- fix every Critical and High finding in the cleanup cycle\". Every one of
-- those clauses is in step 3 below, in the file's own words.
--
-- __Two clauses of the role are not carried, and for reasons.__ Spawning a
-- sub-agent is what this function /is/ (one act per round). And \"run cleanup
-- sub-agents one at a time, never in parallel\" is the program's shape: the
-- rounds are sequential calls, so there is nothing to parallelise and nothing to
-- forbid. Whether a round's question lands in a separate /context/ is the
-- engine's business — @--engine acp@ opens a session per question, @--session@
-- puts every question in one live pane — and @run.engine@
-- ('Agentic.Workflow.runFacts') is the authority on which.
assignmentBrief :: Text
assignmentBrief =
  [wft|
  You are addressing partner review observations in this repository. Process
  the observation files listed below, in the order they are given.

  For each observation:

  1. Read the observation completely.
  2. Verify that the finding is still applicable.
  3. If it is valid, implement the smallest correct fix at its upstream cause,
     and add or update focused tests where you judge the risk warrants them;
     you need not explain a fix that adds none. A valid Medium or Low finding
     you may instead defer: leave its code alone and report it as deferred,
     with a title and summary for the issue the main agent will file. Fix every
     Critical or High finding in this cycle; never defer one. Never weaken,
     skip, or delete existing tests, and never hardcode outputs to satisfy a
     check.
  4. If it is obsolete or false positive, document the evidence in your
     handoff instead of changing code.
  5. Remove the observation file only after the item has been fixed, deferred,
     or proven inapplicable.
  6. Do not run git at all. Leave all changes in the working tree, unstaged,
     for the main agent to review.
  7. Use the project's environment the way the coordinator does: its toolchain
     entry point (`direnv exec .` unless the project prescribes another), no
     installs, build products where the coordinator's location policy puts
     them.

  Return a concise handoff listing each observation file, the resolution
  (fixed, deferred, or inapplicable), changed files, and verification
  performed.

  When you are done, reply DONE.|]

-- | What the round's own review receipt is introduced as.
reviewEvidenceBrief :: Text
reviewEvidenceBrief =
  [wft|
  The working tree's diff, as `git diff` wrote it, now that the round has
  finished. This is what the round actually changed, as against what it said it
  changed.|]

-- | The consumer role's @**Main-agent review.**@, as the one question in this
-- program that reads without any authority to write.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@, that section's
-- five items, compressed to the three that are about /judgment/, with item 1's
-- resolutions — fixed, deferred, or inapplicable — and its two deferral rules:
-- a Critical or High observation reported as deferred is not resolved, and a
-- deferred Medium or Low one is filed as its own issue. This question cannot
-- file anything (it is asked at @text@), so it names each deferral for the
-- report to hand on. Items 4 and 5 — \"ensure no captured observation files
-- remain\" and \"rescan for newly arrived observation files\" — are deliberately
-- absent: they are the program's, they are @find@ receipts read by a decider,
-- and asking a model to confirm them is what the corpus does instead of testing
-- them. Item 3's \"run the verification commands named by the sub-agent\" is a
-- thing a reading question cannot do, so it is asked as which commands are
-- named and which the diff makes plausible.
--
-- __Its last line is a sentinel the program reads for nothing.__ Item 1 says a
-- Critical or High observation reported as deferred \"is not resolved: give it
-- to the next cleanup sub-agent\", and the Commit rules make the one commit
-- only \"for the completed batch\". So the review ends in exactly @RESOLVED@
-- or @UNRESOLVED@, and 'reviewResolved' decides from it whether
-- @partner-cleanup@ commits at all ('unresolvedNote' is the other arm).
-- Inside Wiggum's checkpoint, whose function body cannot branch, the same line
-- reaches the commit step as an instruction ('Workflows.Wiggum.drainCommitStyle').
mainReviewBrief :: Text
mainReviewBrief =
  [wft|
  Review what the round just did. You are reading, not writing: report only,
  and do not edit, stage or commit anything.

  Against the diff and the round's own handoff:

  - Confirm that every observation file in the batch was removed and that the
    handoff gives each one's resolution: fixed, deferred, or inapplicable with
    its evidence. Name any file that was neither removed nor resolved.
  - A Critical or High observation reported as deferred is NOT resolved: name
    it first, as unresolved. List each deferred Medium or Low finding with its
    severity, title and summary, as the issue that must be filed for it. Do
    not accept a superficial deletion -- an observation file removed without a
    corresponding change in the diff and without an explicit deferral or
    evidence of inapplicability is the failure this review exists to catch;
    an explicit deferral of a Medium or Low finding, with its title and
    summary, is not one.
  - Re-read any fix that looks uncertain and say what makes it uncertain.
  - Say which verification commands the handoff names, which of them the diff
    makes plausible, and which further check the risk warrants.
  - Say whether the diff carries any code, test or documentation change at
    all. When it carries none because every observation was deferred or
    proven inapplicable, no cleanup commit is due.

  Answer with those findings and nothing else, and end with one line that is
  exactly RESOLVED or exactly UNRESOLVED, and nothing after it. RESOLVED means
  every observation in the batch was removed and is fixed, proven
  inapplicable with its evidence, or -- for a Medium or Low one only --
  deferred with a title and summary. UNRESOLVED means anything else: a
  Critical or High reported as deferred, a file neither removed nor resolved,
  or a deletion with no change, deferral or evidence behind it. That line is
  read mechanically: it decides whether this batch is committed.|]

-- | The brief the report act is given.
partnerWriteBrief :: Text
partnerWriteBrief =
  [wft|
  Write the report for a partner run. It is read by whoever is running the
  other half of the partnership.

  Open with the provenance line you were given, verbatim, on its own line.
  Then, from the evidence below and nothing else: what was reviewed or
  drained, what now stands in the observations directory -- by filename, from
  the receipt -- and what the other half should do next.

  Do not describe an observation the evidence does not carry, and do not count
  files the receipt does not list. Then reply DONE.|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | The reviewing arm where files were written.
--
-- __\"Each pass answering independently\" is now what the program can promise,
-- and no more.__ It used to say the passes answered \"independently over the same
-- bytes\", which reads as a claim about their /contexts/ and is one this module
-- cannot make: a 'Agentic.Workflow.panel' puts each member once and tells no
-- member what another said, and that is separateness of /question/. Whether it is
-- separateness of context is the engine's business — see this module's header for
-- the two invocations that get it — and 'onThisRun' appends the fact rather than
-- letting the word carry it.
publishedNote :: Text
publishedNote =
  "Provenance: one commit was read as a `git show` receipt and reviewed by "
    <> "`heavy-review`'s five passes"
    <> [wft|
       , each pass put as a separate question over the same bytes and told
       nothing of what the others said|]
    <> [wft|
       . The observation files were then published under the standing contract,
       and the directory was read back with `find`: the receipt below is the
       count and the filenames, and it is not the writer's account of its own
       work. Nothing was staged and nothing was committed.|]

-- | The run's own engine, appended to whichever ending was reached.
--
-- __Two roles, every ending, one statement about the run.__ Same shape and
-- same reason as @wiggum@'s: the endings differ in what happened and not in what
-- this run /was/, so the fact goes on once here instead of once in every
-- note, which would then have to be kept in step.
--
-- __Why this row owes the reader it.__ A partner review is worth having because
-- it is not the party that wrote the code, and nothing in this module can secure
-- that — the invocation decides it (see the module header). @run.engine@
-- ('Agentic.Workflow.runFacts') is the runner's own statement of which invocation
-- was made, and without it the report's word \"separate\" would be the only thing
-- a reader had, which is a word and not a fact.
--
-- Free in both folds: an input is a define, so this adds no question and no path.
onThisRun :: Text -> Text -> Text
onThisRun engine note =
  [wft|
  {note} This run's engine, from the runner and from no party asked above: {engine}.
  A new session per question means every question above was put to a party
  that had seen no other; one session for the run means they all landed in
  one conversation, in program order, each having read what came before --
  and if that conversation is also where the reviewed work was done, a review
  in it is the work reviewing itself. Say which of the two this was, in one
  sentence, before anything else.|]

-- | The reviewing arm where nothing was written.
--
-- /Source:/ the reviewer role's \"Prefer zero observations over noisy
-- observations\", which is an instruction with no ending. This is the ending.
nothingPublishedNote :: Text
nothingPublishedNote =
  [wft|
  Outcome: NOTHING PUBLISHED. The commit was reviewed and the observations
  directory was read back with `find`, which listed no file -- so either every
  pass came back clean or every finding was judged not worth an observation.
  That is a legitimate result and this workflow's own rule prefers it to a noisy
  one: report the commit as reviewed and clean, and do not describe a finding
  that produced no file.|]

-- | The draining arm where the directory was already empty.
nothingToDrainNote :: Text
nothingToDrainNote =
  [wft|
  Outcome: NOTHING TO DO. The observations directory was read before any work
  was planned and `find` listed no regular, non-hidden Markdown file in it, so
  no round ran, nothing was asked of anybody and nothing was committed. Report
  that, and name the directory that was read.|]

-- | The draining arm where the directory came back empty.
--
-- /Source:/ the consumer role's @**Commit rules.**@ and @**Completion
-- report.**@ — \"the commit SHA, or why no commit was made\" — and its closing
-- rule that the reviewing partner may react to the cleanup commit.
--
-- __It claims no commit.__ What this arm holds is the @find@ receipt that the
-- directory is empty and the review of every round that ran; the commit step after it
-- ('cleanupCommitStyle') was told to make one commit, or none when the batch
-- changed nothing, and there is no receipt of which it did. It is reached only
-- when every review's last line was @RESOLVED@ ('reviewResolved'). So the note says
-- what was handed over and which way the review points, and names @git log@ as
-- the check, rather than reporting a commit as made.
drainedNote :: Text
drainedNote =
  [wft|
  Outcome: DRAINED. The directory was re-read from disk and `find` listed no
  observation file -- a test over the filesystem's own bytes and not a claim by
  whoever did the work -- and the main agent's review of every round that ran
  ended RESOLVED. The batch's filenames, as listed before the drain, and those
  reviews were then handed to the standing commit discipline with this workflow's
  rule: exactly ONE cleanup commit, or none at all when every observation was
  deferred or proven inapplicable and nothing changed. This run holds no
  receipt of which happened. From the reviews below, say which it should have
  been, and say that `git log` is the check.

  List every deferred Medium or Low finding, from every round, with its title and summary, as an
  issue still to be filed; this run files none. If the reviewing
  half has since reacted to the cleanup, another cleanup cycle is available;
  say so, and do not start it.|]

-- | The draining arm where observations survived both rounds.
--
-- /Source:/ the ending the consumer role cannot have: its cleanup loop says
-- \"repeat until the observations directory has no regular, non-hidden @*.md@
-- files\", and a prose loop has no arm for not getting there.
notDrainedNote :: Text
notDrainedNote =
  [wft|
  Outcome: OBSERVATIONS REMAIN. Both rounds this run was given have been spent
  and `find` still lists observation files in the directory. NOTHING WAS
  COMMITTED: this workflow's rule is at most one commit, for a completed
  batch, and the batch is not complete. Name every file still standing, say what
  each round's review below said about it, list every deferred Medium or Low
  finding from either round as an issue still to be filed, and say what the
  next run would have to start with.|]

-- | The main agent's review said the batch is resolved: its last non-empty line
-- is exactly @RESOLVED@ ('mainReviewBrief' dictates it).
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@'s Main-agent review
-- item 1 and its Commit rules. Read for nothing, and fail-safe: anything but
-- that exact line — @UNRESOLVED@, a missing line, a line with more on it — is
-- \"not resolved\", and the batch is not committed. One caller, one owner,
-- for 'Workflows.Git.Stack.commitUnmatched''s reason.
reviewResolved :: (Decider, [Text])
reviewResolved = (LastNonEmptyLineIs, ["RESOLVED"])

-- | The draining arm where the directory is empty and the review is not
-- satisfied.
--
-- /Source:/ the consumer role's Main-agent review item 1 (\"A Critical or High
-- observation reported as deferred is not resolved: give it to the next cleanup
-- sub-agent to fix\") and its Commit rules (one commit \"for the completed
-- batch\"). This run has no round left to give it to, so it commits nothing and
-- says what remains.
unresolvedNote :: Text
unresolvedNote =
  [wft|
  Outcome: DRAINED, NOT RESOLVED -- NOTHING COMMITTED. `find` lists no
  observation file any more, but a round's review by the main agent did
  not end RESOLVED: by its reading at least one observation is not resolved --
  a Critical or High reported as deferred, a file removed without a fix, a
  deferral or evidence, or one neither removed nor resolved. The consumer
  role commits only a completed batch, so commitFn was not called and every
  change the rounds made is still in the working tree, unstaged. List what
  remains, item by item, from every review below, naming the round; say that the next step is a
  further cleanup round that gives those items to a sub-agent to fix, and
  that the one cleanup commit comes after it. Do not describe the batch as
  resolved.|]

-- | What this caller asks of the commit decomposition.
--
-- /Source:/ the consumer role's @**Commit rules.**@, including its no-commit
-- clause and its message shape. The no-commit clause is here because
-- @'Workflows.Git.Commit.commitFn'@ has no empty-tree arm of its own: it is told,
-- through the one argument a caller has, that a batch with nothing to commit
-- gets no commit. The file's @obr@ clause — the flushed PLAN.org rides in this
-- commit — is not carried; this program has no @obr@ channel.
cleanupCommitStyle :: Text
cleanupCommitStyle =
  [wft|
  This is a cleanup of partner review observations, and it is exactly ONE
  commit for the whole completed batch -- not one per observation -- unless
  there are no code, test, or documentation changes because every observation
  was deferred or proven inapplicable. Then make NO commit, plan none, and say
  that none was due. Commit only the cleanup changes and the removal of any
  tracked observation files; do not add untracked observation files to the
  repository.

  The message is of this shape:

    Address partner review observations

    Resolve observations from <first timestamp> through <last timestamp>.

  with the timestamps taken from the filenames the batch actually held, which
  are listed below as they stood before the drain. The main agent's review of
  every round that ran is below as well: what they say was fixed, deferred or
  inapplicable is what this commit resolves, and their combined changes decide
  whether one is due -- a later round that changed nothing does not undo an
  earlier round's fixes.|]

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | One drain round: assign the batch, then review what came back.
--
-- Three statements, and it is called twice — the consumer role's cleanup loop
-- and its rescan. A function rather than two copies for "Workflows.Report"'s reason: the
-- second call site is free and the two rounds cannot drift.
--
-- __The round answers @'Agentic.Raw.CodeText'@__, and that is the half of §7.2
-- row 37 that /is/ structural: what it answers with is the main agent's review,
-- and a question at @text@ is a consultation, whose tool calls
-- @Agentic.Acp.permissionByIntent@ cancels — so the reviewing half of this
-- loop cannot
-- commit what the working half produced, whatever either is told. See the module
-- header for the half that is arrangement rather than authority.
cleanupRoundFn :: Fn '[ 'CodeText, 'CodeText] 'CodeText
cleanupRoundFn =
  function
    "partner.round"
    ( takes @"batch" Text
        . takes @"directory" Text
        $ noParams
    )
    \batch directory -> W.do
      act (tool "observation-worker") [wf|
          {assignmentBrief}

          The observations directory:

          {directory}

          The batch, in the order it is to be processed -- which is
          lexicographic, and therefore chronological, because the filenames are
          timestamps:

          {batch}|]

      changed <- ask (gitDiff []) [wf|{reviewEvidenceBrief}|]

      review <- ask (reasoning (model "cleanup-review")) [wf|
          {mainReviewBrief}

          The batch that was assigned:

          {batch}

          What the round changed:

          {changed}|]
      answer review

-- | The report every ending calls.
--
-- Three parameters, and the middle one is the load-bearing one: the /listing/ is
-- always the @find@ receipt, so every ending reports the
-- directory's own bytes rather than somebody's count of them. The third is
-- whatever that ending has to show — the defect document at the reviewing role,
-- the review of every round that ran at the draining one — and the arms differ
-- in the first.
partnerReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText] 'CodeAck
partnerReportFn =
  function
    "partner.report"
    ( takes @"provenance" Text
        . takes @"listing" Text
        . takes @"notes" Text
        $ noParams
    )
    \provenance listing notes -> W.do
      act reporter [wf|
          {partnerWriteBrief}

          Provenance:

          {provenance}

          What the observations directory now holds:

          {listing}

          What this run has to show:

          {notes}|]
      done

-- | The table 'partnerProgram' hands @'Agentic.Workflow.defining'@.
--
-- @commitFn@ precedes nothing that calls it from a body — @partner-cleanup@
-- calls it from the program — and the order is otherwise the order of the
-- definitions above.
partnerTable :: [SomeFn]
partnerTable =
  [ SomeFn cleanupRoundFn,
    SomeFn commitFn,
    SomeFn partnerReportFn
  ]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | Two roles, one contract, and a receipt at every ending.
--
-- Two inputs. @commit@ is the revision under review and defaults to @HEAD@;
-- @observations@ is the directory and defaults to @doc\/observations@.
--
-- And one the __runner__ gives: @run.engine@, which every ending carries through
-- 'onThisRun'. It is spliced and never branched on, so it moves no fold: this row
-- reports how the run was made and leaves what to do about it to the operator who
-- made it.
partnerProgram :: PartnerRole -> Parameterized
partnerProgram role =
  taking
    ( input "commit"
        :> input "observations"
        :> input "run.engine"
        :> noInputs
    )
    \sha obs engine ->
      let rev = commitRev sha
          dir = observationsDir obs
          roster = partnerRoster role
          contract = observationContract
          stated = onThisRun engine
       in defining partnerTable case role of
            Cleanup -> W.do
              -- The batch, as bytes. Every decision below reads a receipt like
              -- this one, taken fresh.
              batch <- ask (mdFilesIn dir) [wf|{batchBrief}|]
              work <- tested (observationsPending dir) batch

              if work
                then W.do
                  -- Round one: the cleanup loop's first trip.
                  first <- call cleanupRoundFn (arg batch :> arg dir :> noArgs)

                  after <- ask (mdFilesIn dir) [wf|{afterBrief}|]
                  again <- tested (observationsPending dir) after

                  if again
                    then W.do
                      -- Round two: the rescan the consumer role asks for twice.
                      second <- call cleanupRoundFn (arg after :> arg dir :> noArgs)

                      final <- ask (mdFilesIn dir) [wf|{finalBrief}|]
                      left <- tested (observationsPending dir) final

                      if left
                        then W.do
                          call_ partnerReportFn
                            ( arg (stated notDrainedNote)
                                :> arg final
                                :> arg [wf|
                                    The main agent's review of the first round:

                                    {first}

                                    The main agent's review of the second round:

                                    {second}|]
                                :> noArgs
                            )
                          stop
                        else W.do
                          -- Both rounds' reviews, each by its own last line,
                          -- for nothing. Round one's is read too: an
                          -- observation it calls unresolved may already be
                          -- deleted, so it is not in the listing round two
                          -- reviewed, and round two's RESOLVED says nothing
                          -- about it.
                          firstResolved <- tested reviewResolved first

                          if firstResolved
                            then W.do
                              resolved <- tested reviewResolved second

                              if resolved
                                then W.do
                                  call_ commitFn
                                    ( arg [wf|
                                        The batch, as listed before the drain:

                                        {batch}

                                        Arrived before the second round:

                                        {after}

                                        The main agent's review of the first round:

                                        {first}

                                        The main agent's review of the second round:

                                        {second}|]
                                        :> arg cleanupCommitStyle
                                        :> noArgs
                                    )
                                  call_ partnerReportFn
                                    ( arg (stated drainedNote)
                                        :> arg final
                                        :> arg [wf|
                                            The main agent's review of the first round:

                                            {first}

                                            The main agent's review of the second round:

                                            {second}|]
                                        :> noArgs
                                    )
                                  stop
                                else W.do
                                  call_ partnerReportFn
                                    ( arg (stated unresolvedNote)
                                        :> arg final
                                        :> arg [wf|
                                            The main agent's review of the first round:

                                            {first}

                                            The main agent's review of the second round:

                                            {second}|]
                                        :> noArgs
                                    )
                                  stop
                            else W.do
                              -- Round one's review did not end RESOLVED. Round
                              -- two's is not read for the decision, and the
                              -- report still carries both.
                              call_ partnerReportFn
                                ( arg (stated unresolvedNote)
                                    :> arg final
                                    :> arg [wf|
                                        The main agent's review of the first round:

                                        {first}

                                        The main agent's review of the second round:

                                        {second}|]
                                    :> noArgs
                                )
                              stop
                    else W.do
                      resolved <- tested reviewResolved first

                      if resolved
                        then W.do
                          call_ commitFn
                            ( arg [wf|
                                The batch, as listed before the drain:

                                {batch}

                                The main agent's review of the round:

                                {first}|]
                                :> arg cleanupCommitStyle
                                :> noArgs
                            )
                          call_ partnerReportFn (arg (stated drainedNote) :> arg after :> arg first :> noArgs)
                          stop
                        else W.do
                          call_ partnerReportFn (arg (stated unresolvedNote) :> arg after :> arg first :> noArgs)
                          stop
                else W.do
                  call_ partnerReportFn (arg (stated nothingToDrainNote) :> arg batch :> arg noRoundRan :> noArgs)
                  stop
            Reviewer -> W.do
              -- One commit, bound once, and every pass below reads these bytes.
              commit <- ask (gitShowCommit rev) [wf|{commitBrief}|]

              defects <- panelText (zip (lensNames roster) (asksOver roster defectClosing commit))

              act (tool "observations") [wf|
                  {publishBrief}

                  {contract}

                  The observations directory:

                  {dir}

                  The commit these findings are about:

                  {commit}

                  The defect passes:

                  {defects}|]

              written <- ask (mdFilesIn dir) [wf|{publishedBrief}|]
              wrote <- tested (observationsPending dir) written

              if wrote
                then W.do
                  call_ partnerReportFn (arg (stated publishedNote) :> arg written :> arg defects :> noArgs)
                  stop
                else W.do
                  call_ partnerReportFn (arg (stated nothingPublishedNote) :> arg written :> arg defects :> noArgs)
                  stop

-- | What the report is told when no round ran.
--
-- A 'Data.Text.Text' argument where the other endings pass a handle, which is
-- what @'Agentic.Workflow.arg'@ accepts either of: the arm that did no work has
-- no review to show, and saying so is better than passing the batch twice.
noRoundRan :: Text
noRoundRan =
  [wft|
  (No round ran, so there is no review of one. The listing above was the first
  and only thing this run read.)|]

-- | What the opening batch receipt is introduced as.
batchBrief :: Text
batchBrief =
  [wft|
  The observation files standing in the directory before any work has been done
  to them, one path per line, as `find` reports them. Sorted lexicographically
  this is chronological, because every filename is an ISO timestamp.|]

-- | The same directory, re-read after the first round.
afterBrief :: Text
afterBrief =
  [wft|
  The same directory, re-read from disk now that the first round has finished.
  This is what stands there, not an account of what was done: anything still
  listed is still to be addressed, including a file the reviewing half added
  while the round was running.|]

-- | The same directory, re-read after the second round.
finalBrief :: Text
finalBrief =
  [wft|
  The same directory, re-read from disk after the second round. This is the last
  look this run takes at it, and it is what decides whether the batch is
  complete.|]

-- ---------------------------------------------------------------------------
-- The registry's other column
-- ---------------------------------------------------------------------------

-- | The canned replies a @--scripted@ run of a role answers from, keyed by
-- prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction: each pass opens with its own
-- 'Workflows.Panels.lensBrief', and every receipt with its own brief.
--
-- __The receipts steer both halves, and they steer them down the long arms.__ At
-- the reviewing role 'publishedBrief' answers with two paths under the default
-- directory, so 'Workflows.Deciders.observationsPending' says files were written;
-- empty that row and the run rehearses the arm that published nothing. At
-- @partner-cleanup@ the three directory receipts answer with two files, then one,
-- then none — so the run works both rounds and ends in the /drained/ arm, which
-- is the one that reaches @commitFn@, because the canned review ends
-- @RESOLVED@. Leave a file in the last one and the run ends in the arm that
-- commits nothing; end the review @UNRESOLVED@ and it ends in the other.
partnerScript :: PartnerRole -> [(Text, Text)]
partnerScript role =
  case role of
    Cleanup ->
      [ (batchBrief, twoFiles),
        (afterBrief, oneFile),
        (finalBrief, ""),
        (reviewEvidenceBrief, diffAnswer),
        (mainReviewBrief, reviewAnswer)
      ]
    Reviewer ->
      [ (commitBrief, commitAnswer),
        (publishedBrief, twoFiles)
      ]
        <> [(lensBrief l, blockFrom l) | l <- partnerRoster role]
  where
    dir = observationsDir ""

    twoFiles =
      dir <> "/2026-08-19T09:14:02.117Z.md\n" <> dir <> "/2026-08-19T09:14:02.884Z.md"

    oneFile = dir <> "/2026-08-19T09:14:02.884Z.md"

    -- fixture bytes, not prose: fake `git show --stat` stdout with its diff. The
    -- fence carries the exact bytes: the stat line keeps its leading space (the
    -- `commit` line sets the common prefix at the margin), the blank line
    -- between stat and diff is interior and rides the fence, and the trailing
    -- newline is spliced.
    commitAnswer =
      [wft|
      commit 9f1c2ab Cache the parsed header
       src/Header.hs | 12 ++++++++++--

      --- a/src/Header.hs
      +++ b/src/Header.hs
      @@ -85,6 +85,9 @@
      +parsedCache :: IORef (Map ByteString Header)
      +parsedCache = unsafePerformIO (newIORef mempty)|]
        <> "\n"

    blockFrom l =
      [wft|
      ### [MEDIUM] {owns}
      - **File**: src/Header.hs#L85-L90
      - **Category**: Maintainability
      - **Confidence**: 80
      - **Problem**: the cache is unbounded.
      - **Impact**: a long-lived process retains every header it has ever
        parsed.
      - **Fix**: bound the map, or key it on a digest with an eviction policy.
      (reported by the {name} pass)|]
      where
        owns = lensOwns l
        name = lensName l

    -- fixture bytes, not prose: a unified diff, trailing newline and all. The
    -- fence carries the exact bytes; the trailing newline is spliced, because a
    -- fence never ends in one.
    diffAnswer =
      [wft|
      --- a/src/Header.hs
      +++ b/src/Header.hs
      @@
      -parsedCache = unsafePerformIO (newIORef mempty)
      +parsedCache = unsafePerformIO (newIORef (bounded 4096))|]
        <> "\n"

    reviewAnswer =
      [wft|
      Both observation files in the batch were removed, and the handoff
      resolves each as fixed: the unbounded map is now bounded, and the second
      observation's missing test is present. No observation was deferred, and
      none was found inapplicable.
      Uncertain: the bound of 4096 is not justified anywhere in the diff or the
      handoff -- it is a number somebody chose.
      Verification: the handoff names `make test`; the diff makes that
      plausible. A test that the eviction actually evicts is the further check
      the risk warrants, and it is not there.
      The diff carries code and test changes, so one cleanup commit is due.
      RESOLVED|]
