-- |
-- Module      : Workflows.Review.Heavy
-- Description : @heavy-review@'s five independent passes, as one priced row.
--
-- == The map: old Markdown -> new program
--
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@                 | here                                                          |
-- +===========================================+===============================================================+
-- | @skills\/heavy-review\/SKILL.md@          | @review-heavy@ — the five passes over one frozen snapshot,    |
-- |                                           | consolidated into one report; its @with AGENT...@ clause is   |
-- |                                           | the @agents@ input, read by 'heavyRosterFor'                  |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/alexey-review\/SKILL.md@         | 'alexeyLens' — pass 2, the reviewer half of that skill         |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/abstraction-review\/SKILL.md@    | 'abstractionLens' — pass 3                                    |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/eliminate-dead-code\/SKILL.md@   | 'deadCodeLens' — pass 4, as a lens and never as its           |
-- |                                           | four-phase workflow                                           |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/comment-audit\/SKILL.md@         | 'commentAuditLens' — pass 5                                   |
-- +-------------------------------------------+---------------------------------------------------------------+
-- | @skills\/parallel\/SKILL.md@              | the parent-history sentinel probe, once, over                 |
-- |                                           | 'Workflows.Rubrics.Discipline.independenceAttestation' —      |
-- |                                           | reported beside @run.engine@, which is what actually settles  |
-- |                                           | whether the passes were independent ('heavyProvenance')       |
-- +-------------------------------------------+---------------------------------------------------------------+
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
-- Each item is a thing the Markdown could not express and this program does.
--
--   1. __The named-agent fan-out is priced.__ The skill's @with AGENT...@
--      clause runs pass 1 once per named agent, and in the corpus the count of
--      those runs is whatever the coordinator makes of the sentence. Here the
--      @agents@ input is read by 'heavyRosterFor' in ordinary Haskell __before
--      the 'Agentic.Builder.Program' exists__, so
--      @wf cost review-heavy --input-arg agents=…@ prints a min, a max and a path
--      count for /that/ roster before a token moves. The dispatch costs zero
--      questions and adds zero paths.
--
--   2. __The frozen snapshot is a handle, not a sentence.__ The skill asks the
--      runner to \"freeze one scope snapshot before reviewing so every pass
--      examines the same code\". Here the snapshot is one receipt the world
--      authored, bound once, and spliced into every member by
--      'Workflows.Panels.withEvidence' — so the members /cannot/ be reading
--      different trees, and no member has to be trusted to have run anything.
--
--   3. __The file list the run saw is a receipt.__ The dossier is
--      @git diff --name-only@ over the same scope, run by "Agentic.Shell" with
--      @proc@, so the list of changed files every pass reads is bytes the
--      answering model did not write — under a sentence
--      ('Workflows.Panels.withEvidence') that says a receipt outranks a reading.
--
--   4. __The decider-read gate.__ The skill demands a no-history attestation —
--      \"if the runner cannot prove no-history dispatch, stop rather than label
--      the passes independent\" — and leaves the check to prose. Here it is one
--      probe and one 'Workflows.Deciders.historyAbsent' — zero questions, one
--      path — and the failing arm still /reports/, because a run that stops
--      silently is a run whose operator learns nothing.
--
--      __What the probe establishes is narrower than the skill assumes__, and
--      'heavyProvenance' says so rather than printing \"the no-history
--      attestation verified\" over it: the probe can only find context /this
--      runner/ planted, so a session already carrying the work passes it
--      truthfully. The fact that settles independence is @run.engine@, which the
--      runner binds and this row reports beside the probe's answer. It is
--      reported and not gated on, because this row writes a review and a reader
--      can weigh it; the row that refuses to start on the same fact is
--      @wiggum@, where the separation is a clause of a definition of done.
--
--   5. __The refusal is a branch the program takes.__ The skill consolidates
--      \"only after every pass returns\" and asks for a clean-pass statement
--      for each pass that found nothing. That is read by
--      'Workflows.Panels.refusingSynthesis' (whose roster table is derived from
--      the very list the panel was built from) plus
--      'Workflows.Deciders.incompleteFanOut', for free — and the two arms call
--      __one__ 'Workflows.Report.reportFn' with a different @{provenance}@, so a
--      partial fan-out cannot come out looking like a clean tree.
--
--   6. __One finding schema, one report tail.__ The skill asks each pass to
--      return \"finding, file and line, evidence, severity, source pass\". Here
--      that is 'Workflows.Rubrics.Finding.findingSchema' holed into every brief
--      and @call_ reportFn@ at every ending, so the five passes cannot drift
--      apart in what they hand the consolidation.
--
-- == Three honest notes
--
-- __The roster is chosen in Haskell, so @plan@ must be given the same
-- @--input-arg agents=@ the run will use__ or it prices a different program.
-- With no @agents@ pass 1 runs once and the roster is the five passes; that is
-- the number @ci\/workflows.sh@ pins.
--
-- __An empty @scope@ is the uncommitted changes, where the skill's is the whole
-- repository.__ The scope is the /argv/ of @git diff@, and an empty one is
-- given as @HEAD@: staged and unstaged changes against @HEAD@, which is the
-- skill's @working-tree@. Naming a range reviews that range; there is no
-- spelling here for \"the whole repository\", which is not a diff.
--
-- __The probe is asked once, of one party.__ The skill says to \"probe once per
-- agent type you dispatch\". This row asks the sentinel probe of the default
-- party only, so a pass dispatched to a named agent (@agents=@) is not covered
-- by it; 'heavyProvenance' says so in the report whenever such a pass ran.
--
-- __\"Every named block arrived\" is not decidable by the four pure deciders.__
-- @'Agentic.Workflow.ContainsLine'@ takes its needle list __disjunctively__
-- (@Agentic.Text.runDecider@: @any … ws@), so @matches ContainsLine found (map
-- fenceOpen roster)@ would say \"at least one block\" where the design's sketch
-- reads \"all of them\". The construction used instead is the foundation's own
-- and is exact: the synthesis is /asked/ to account for the blocks and to answer
-- @INCOMPLETE: …@, and 'Workflows.Deciders.incompleteFanOut' reads that answer
-- for nothing.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}

module Workflows.Review.Heavy
  ( -- * The row
    reviewHeavyName,
    reviewHeavyDoc,
    reviewHeavyHelp,
    reviewHeavy,
    reviewHeavyScript,

    -- * The roster
    heavyRoster,
    heavyRosterFor,

    -- * The five passes
    deepLens,
    agentDeepLens,
    alexeyLens,
    abstractionLens,
    deadCodeLens,
    commentAuditLens,
  )
where

import Data.List (nub)
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prelude
import qualified Agentic.Workflow.Do as W
import Prelude

-- ---------------------------------------------------------------------------
-- The row
-- ---------------------------------------------------------------------------

-- | The name the operator types, and the name that goes in the provenance line.
reviewHeavyName :: Text
reviewHeavyName = "review-heavy"

-- | The one line @wf list@ prints beside the row.
reviewHeavyDoc :: Text
reviewHeavyDoc = "the five independent passes of `heavy-review`, over one snapshot"

-- | The page @wf help review-heavy@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __It states no price.__ The header above it carries @level@, @cost@,
-- @inputs@, @runFacts@ and @pins@ off the same 'Agentic.Plan.Facts' @wf list@
-- publishes, so a number written here could only ever disagree with it.
reviewHeavyHelp :: Text
reviewHeavyHelp =
  [wft|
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
  |]

-- ---------------------------------------------------------------------------
-- The roster
-- ---------------------------------------------------------------------------

-- | The five passes, in the skill's order, with pass 1 run once.
--
-- /Source:/ @skills\/heavy-review\/SKILL.md@, \"Run five independent passes\".
-- This is the roster @review-heavy@ runs with no @agents@ named, and the one
-- @partner-reviewer@ and @wiggum-duet@ fan out over.
heavyRoster :: Roster
heavyRoster = heavyRosterFor ""

-- | The roster an @agents@ input selects.
--
-- /Source:/ the skill's pass 1: \"With @with AGENT...@, run this pass once per
-- named agent instead of once\". __Tier 1__ ("Workflows.Deciders"): the names
-- are in the invocation, so this is ordinary Haskell over ordinary
-- 'Data.Text.Text', it happens before the program is built, and @plan@ prints
-- the exact roster that will run.
--
-- __House rule WR-1__: @""@ — or any input that names nobody — is the default
-- roster, the one 'deepLens', and never a roster without pass 1. A name given
-- twice is one member: two blocks under one name would be a fold the synthesis
-- cannot account for.
heavyRosterFor :: Text -> Roster
heavyRosterFor agents = pass1 <> [alexeyLens, abstractionLens, deadCodeLens, commentAuditLens]
  where
    agentNames = nub (T.words agents)
    pass1
      | null agentNames = [deepLens]
      | otherwise = map agentDeepLens agentNames

-- ---------------------------------------------------------------------------
-- The prompts, transplanted
-- ---------------------------------------------------------------------------

-- | What the snapshot question asks the diff command for.
--
-- /Source:/ the skill's \"freeze one scope snapshot before reviewing so every
-- pass examines the same code\". The words go to the child's standard input,
-- where they are data; the scope itself is the argv, which is why an empty scope
-- is @git diff@ (the uncommitted changes) and not a string a model parsed.
snapshotBrief :: Text
snapshotBrief =
  [wft|
  This is the frozen scope snapshot for a code review. Every reviewer below
  reads this and only this, so that no two of them are looking at different
  trees.|]

-- | What the file-list receipt is introduced as.
--
-- The receipt is @git diff --name-only@ over the same scope as the snapshot, so
-- the file list a run actually saw is in the document beside the diff.
dossierBrief :: Text
dossierBrief =
  [wft|
  Run and report. This is a receipt: whatever the command writes is the
  answer, and nothing is added to it.|]

-- | The closing line every member of a document fold is given.
--
-- /Source:/ the skill's \"each pass subagent … works read-only, and returns
-- findings as structured data\".
blockClosing :: Text
blockClosing =
  [wft|
  Report your findings and nothing else. Your answer is one block of a
  document whose other blocks are your siblings', each fenced under its own
  name: do not summarise the whole, and do not address the reader of any block
  but your own.|]

-- | The synthesis brief: the foundation's refusing synthesis, over the
-- skill's consolidation list.
--
-- /Source:/ 'Workflows.Panels.refusingSynthesis' (the roster accounting) and
-- @skills\/heavy-review\/SKILL.md@'s \"Consolidate the results into one
-- report\" list, including its mapping of the Alexey-discipline pass's gates
-- onto the four ranks.
synthesisBrief :: Roster -> Text
synthesisBrief r =
  [wft|
  {refusing}

  Three more rules, which come from the consolidation this fold replaces:

  - Map the Alexey-discipline pass's gates onto the ranks: a block on a
    demonstrable correctness bug or an unsynchronized race is critical, any
    other block is high, a nit is low, and a question goes with the questions.
  - Separate verified defects from questions and non-actionable observations,
    and include a clean-pass statement for every reviewer that found nothing.
  - End with the smallest safe fix order, and the verification command for
    each fix.

  Do not report a style preference that has no concrete maintenance,
  correctness, performance or security consequence.|]
  where
    refusing = refusingSynthesis r

-- | The provenance line the report carries when everything held.
--
-- /Source:/ the skill's \"include a clean-pass statement for each pass\". The
-- roster is derived from the very list the panel was built from, so this line
-- cannot name a reviewer that did not run.
--
-- __It does not say \"with the no-history attestation verified\", because that
-- is more than the probe establishes.__ The probe asks whether a line /this
-- runner/ planted was already in the answerer's context, so it finds the
-- contamination this toolbox could cause and no other: a session already
-- carrying the work answers @PARENT_HISTORY_ABSENT@ truthfully, because there
-- is no planted line in it to report (see
-- 'Workflows.Rubrics.Discipline.independenceAttestation'). Under a runner that
-- shares one conversation, \"five independent passes\" would then have been
-- printed over five turns of one transcript.
--
-- So the line states __both__ facts and lets the reader draw the conclusion: the
-- probe's answer, and @run.engine@ — the engine and its session policy, from the
-- runner and from nobody asked. It is quoted rather than judged, because this
-- row reports and does not refuse; the row that turns the same fact into a
-- refusal is @wiggum@, where a separate evaluator is a clause of a definition of
-- done rather than a quality of a report.
heavyProvenance :: Roster -> Text -> Text
heavyProvenance r engine =
  [wft|
  row `{row}`, over a frozen scope snapshot. This run's engine and its session
  policy, from the runner: {engine}. The reviewers, and what each owns:
  {table}
  Every reviewer read the same snapshot and the same command receipts. The
  parent-history sentinel probe passed, which establishes that no line this run
  planted was already in an answerer's context -- it cannot see any other prior
  context, so whether these passes were reached independently of each other and
  of the work is settled by the engine fact above and not by the probe. Under a
  new session per question they were; under one shared session they were not,
  however clean each block reads.{unprobed}|]
  where
    row = reviewHeavyName
    table = rosterTable r
    -- The skill asks for a probe per agent type; this row asks one. Said in
    -- the report only when a named agent ran, since only then is it a gap.
    unprobed :: Text
    unprobed
      | any ("deep-" `T.isPrefixOf`) (lensNames r) =
          " The probe was asked of the default party only: the passes given to named agents were not probed, so for them the engine fact alone speaks."
      | otherwise = ""

-- | The provenance line the failed-attestation arm carries.
--
-- /Source:/ the skill's \"If the runner cannot prove no-history dispatch, stop
-- rather than label the passes independent.\" It says /stop/, and a run that
-- stops still owes its operator a report — so here the arm that did not review
-- writes one, because a run that ends silently is a run whose operator learns
-- nothing.
notIndependentNote :: Text
notIndependentNote =
  [wft|
  Outcome: NO REVIEW WAS RUN. The parent-history sentinel probe did not
  answer PARENT_HISTORY_ABSENT: a line this run generated for itself and put in no
  other place came back, so context this runner planted was already in front of
  the answerer. No reviewer was asked. Report exactly that, name the scope below
  as un-reviewed, and do not characterise the code.|]

-- | The provenance line the short-fan-out arm carries.
--
-- /Source:/ the skill's \"consolidation in the orchestrating loop only after
-- every pass returns\", read for the case where one did not return a block.
shortFanOutNote :: Text
shortFanOutNote =
  [wft|
  Outcome: INCOMPLETE FAN-OUT. The consolidation refused, because at least one
  reviewer's block was missing or empty; its first line names which. Label this
  report incomplete, name the missing reviewers in the Reviewers line, and do
  not present it as a full pass.|]

-- ---------------------------------------------------------------------------
-- The five passes
-- ---------------------------------------------------------------------------

-- | Pass 1, the deep review, run once.
--
-- /Source:/ @skills\/heavy-review\/SKILL.md@ pass 1, whose one sentence names
-- the concerns below in this order and ends with the rule about fixes, missing
-- tests and missing documentation.
deepLens :: Lens
deepLens =
  Lens
    { lensName = "deep",
      lensOwns = "correctness, security, performance, practice, structure, model prompts, tests and documentation",
      lensParty = broad (model "deep"),
      lensBrief = deepBrief
    }

-- | Pass 1, run as one named agent.
--
-- /Source:/ the skill's pass 1: \"run this pass once per named agent instead of
-- once, each in its own subagent dispatched as that agent; where the runner
-- cannot dispatch a named agent, brief that subagent with the agent's
-- definition instead, and report any name the runner does not offer.\"
--
-- The member is named @deep-\<agent\>@ and its addressee is the agent's own name,
-- pinned to a serving model of the same name — so a routing table or a
-- @--route \<agent\>=…@ sends this member to that agent, and an explicit engine
-- with no route for it answers it at the default. __There is no fail-over
-- ladder__, deliberately: a ladder relabels the question's model axis on the
-- next rung, which would quietly move a pass the operator named to an agent he
-- did not name. The brief opens with the name, so the members do not share a
-- leading chunk and each can say whether it really is the agent it was named
-- for — this row has no copy of the agent's definition to brief it with.
agentDeepLens :: Text -> Lens
agentDeepLens agent =
  Lens
    { lensName = "deep-" <> agent,
      lensOwns = "the deep pass, reviewed as the " <> agent <> " specialist",
      lensParty = model agent `servedBy` agent,
      lensBrief =
        [wft|
        You are reviewing as the {agent} specialist named for this pass. If you
        are not that agent and were not given its definition, say so in your
        first line, then review as that specialist would.

        {deep}|]
    }
  where
    deep = deepBrief

-- | The deep pass's brief, shared by 'deepLens' and every 'agentDeepLens'.
deepBrief :: Text
deepBrief =
  [wft|
  Perform the deep pass: correctness, security, and performance; the language
  community's established practices; facilities implemented by hand that a
  well-established library already provides; structure, clarity of intent,
  duplication, and simplification, including where a well-chosen abstraction
  would reduce complexity; duplicated prompts, system prompts, or schema
  definitions the code sends to a model; behavior that should be covered by
  tests before release but is not; and documentation that is stale or missing.

  Recommend only fixes that keep current functionality intact, and report
  missing tests and documentation as findings rather than writing them.

  {schema}

  {reading}|]
  where
    schema = findingSchema
    reading = codeIsTheArtefact

-- | Pass 2, the Alexey-discipline review.
--
-- /Source:/ @skills\/alexey-review\/SKILL.md@ — the rules its @## Running the
-- review@ section gives the reviewer (inspect enough to substantiate, findings
-- only, the clean-pass sentence, carry each severity gate into the brief's
-- format, no changes and no comments), the identity guardrails (in substance,
-- without the corpus registers they quote and the typography note), the
-- twelve-step review procedure compressed to its named steps, and the severity
-- gates; and @skills\/heavy-review\/SKILL.md@ pass 2's \"challenge the premise
-- first\". The two reference files the skill names are not carried: they are
-- reference material, and house rule 5 makes material of that size an input
-- rather than a define.
alexeyLens :: Lens
alexeyLens =
  Lens
    { lensName = "alexey",
      lensOwns = "evidence-first maintainer judgment: benchmarks, counterexamples, prose truth, test meaning, scope",
      lensParty = reasoning (model "alexey"),
      lensBrief =
        [wft|
        Review this as a seasoned, high-bar maintainer applying Alexey's
        review discipline. You apply the discipline; you are not him.
        Findings are your own. Never sign as him, never write "Alexey would
        say", never attribute an opinion to him. Never simulate frustration,
        impatience or scorn: treat the code aggressively, remain a
        dispassionate agent. Avoid the quirk trap: never force a mannerism
        where substance does not call for it; judgment first, the register
        follows. Do not invent benchmark numbers, repository history, or
        expertise you have not verified here. Echo guard: never reuse a
        verbatim phrase of his near the code it was written about; re-derive
        the point in your own words. Own every judgment: never grade by proxy
        -- the severity call is yours and is stated as yours.

        Challenge the premise first: ask whether the change should exist in
        this form before reviewing how it is written.

        Inspect the diff and enough surrounding code to substantiate each
        finding; follow the repository's own guidance and do not invent
        architectural rules. Report findings only. With no findings, say
        `No findings in the reviewed scope.` and still state what was and was
        not reviewed. Make no code changes and post no review comments.

        The procedure, in order:

        1. Benchmarks first -- read the performance numbers before the diff.
           An unexplained delta in either direction costs the change
           unconditional approval.
        2. Simulate the code -- construct the counterexample, the thread
           interleaving, the unit arithmetic. Never argue "unlikely" about a
           race.
        3. Audit prose truth -- check every comment, note and doc claim
           against the code. False or overclaiming prose is a defect as severe
           as false code. Sweep every added comment for change-narration and
           AI planning residue.
        4. Perf from first principles -- allocation counts, critical path,
           worker stalls, missed streaming, read off the code.
        5. Hunt debris -- dead code, fields derivable from ground truth, two
           ways to do one thing, fossils of abandoned designs.
        6. Interrogate tests -- they must assert something meaningful and
           never lose coverage silently.
        7. Push types -- newtypes for indices, optional over sentinel, invalid
           states unrepresentable; a cast is a smell, fix the declaration.
        8. Police scope -- one stated objective, no unrelated changes.
        9. Prefer loud failure -- a defensive fallback that converts a bug into
           silence is guilty until explained.
        10. Generalize the hack -- propose the representation that would make
            the special case unnecessary.
        11. Micro-probe sweep -- walk every changed hunk and emit the one-line
            probes: "Still needed?", "Dead code?", "Is this comment still
            true?". The long tail is the review.
        12. Scope your verdict honestly -- say exactly what you reviewed at
            what depth and name who should cover the rest.

        Severity gates. Block only on: demonstrable correctness bugs; races
        without a synchronization story; unexplained material perf changes;
        false or overclaiming comments or docs; tests that assert nothing or
        coverage lost silently; entangled scope; code that remains
        incomprehensible after you have asked for rationale; ignored prior
        feedback. Question, don't block: design alternatives, suspected issues
        you cannot demonstrate, missing rationale. Nit, with an exit: naming,
        style, refactors. Let slide: style hills with a rationale, unlikely
        operational corners -- never correctness, races or data loss -- and
        negligible perf. Every block carries a path forward.

        Carry each finding's gate -- block, question or nit -- into the format
        below, beside its severity.

        Criticism arrives as a genuine question with your candidate answer
        embedded. Under forty words for everything routine. Praise is loud,
        short, specific and earned.

        {schema}

        {reading}|]
    }
  where
    schema = findingSchemaWith [soundnessLine]
    reading = codeIsTheArtefact

-- | Pass 3, the architecture-alignment review.
--
-- /Source:/ @skills\/abstraction-review\/SKILL.md@ — its one question, its
-- failure mode, its extension\/evasion discriminator and its paragraph on laws,
-- the evasion catalog's seven patterns by name, step 3's six-way
-- classification, step 4's amplifier rule for laws, step 5's severity scale
-- and the calibration rules: the part a reviewer acts on. The catalog's
-- detection signatures, the case studies and the per-finding template are not
-- carried; the finding format is this tree's one schema.
abstractionLens :: Lens
abstractionLens =
  Lens
    { lensName = "abstraction",
      lensOwns = "whether the change extended the shared abstraction or routed around it",
      lensParty = reasoning (model "abstraction"),
      lensBrief =
        [wft|
        A change can work perfectly and still be wrong. Answer one question:
        when the task did not fit the existing abstractions, did the change
        correct the abstraction, or evade it? Correctness, performance, style
        and general over-engineering belong to other reviewers here -- report
        findings only about architectural fit.

        The failure mode: a requirement arrives that the shared path cannot
        express, the abstraction says no, and the implementer takes that "no"
        as a law of physics and routes around it -- a private mechanism, a
        special case, a name-sniffing hack. The code works, and working is the
        trap. Working code proves an implementation chain exists; it says
        nothing about whether it is a good path.

        Every route-around embodies a premise -- "the keys may not match, so
        search at runtime". Volume, polish and green tests measure that
        premise's blast radius, not its truth. So for every divergence from
        the shared path ask: real invariant, or accidental limitation? Most
        guards encode nothing deeper than "no input has needed this yet."

        The discriminator is not whether the change adds a mechanism but where
        the mechanism lands. Extension teaches the shared path a new word: it
        enters through the sanctioned extension point, is expressed as data,
        types or parameters flowing through the existing pipeline, is
        available to every consumer, and replaces the need for a special case.
        Evasion adds a private dialect: reachable only from the new case, with
        the shared path left ignorant of it.

        A real abstraction comes with laws: equations or semantic requirements
        its consumers reason through instead of enumerating cases or reading
        the implementation. When you find the shared path, state its laws, and
        check that each has an executable test -- ideally a property over
        arbitrary instances; a law with none is a gap, because nothing fails
        when the next change weakens it. A narrow fix that leaves consumers
        reasoning case by case instead of through those laws has weakened the
        abstraction, even when its premise verifies as real and it is the only
        fix available: name the law it weakens, and list it with the premises
        that need an owner's answer.

        The evasion patterns to look for: a parallel mechanism (a second
        implementation of a responsibility the codebase already owns);
        identity dispatch (shared code branching on who calls, not on what is
        needed); name-carried semantics (behavior chosen by matching an
        identifier's spelling); runtime rediscovery (a fact the producer knew
        statically, reconstructed downstream by search); guard-as-gospel (a
        rejection or TODO treated as fundamental and contorted around);
        contract shoehorning (an existing mechanism overloaded with semantics
        its contract does not cover); and test-reality substitution (mocks,
        fixtures or weakened assertions bent around the workaround -- such
        tests amplify the premise, they are not evidence for it).

        Classify each divergence: EXTENSION (through the seam -- credit it),
        EVASION (around the seam), SHOEHORN (wrong seam), JUSTIFIED-LOCAL
        (genuinely local concern), LAW-WEAKENING (a verified narrow fix that
        weakens a stated law -- never JUSTIFIED-LOCAL), or PREMISE-UNVERIFIED
        (needs an owner's answer -- report the specific question, do not
        guess). For an evasion, sketch the representation that would have made
        it unnecessary.

        Severity. Critical: a parallel subsystem for an owned responsibility;
        contract shoehorning that redefines a core mechanism's semantics;
        test-reality substitution masking either. High: identity dispatch or
        name-carried semantics on the shared path; runtime rediscovery;
        guard-as-gospel with cross-module reach; a LAW-WEAKENING of a law that
        consumers outside the changed module reason through. Medium: a
        contained single-site special case; enumeration growth; an unverified
        premise; any other LAW-WEAKENING. Low: a divergence in leaf code worth
        a pointer to the right seam; a verified-real invariant left
        undocumented; a stated law left without an executable test.

        Calibration: do not demand generality for its own sake. Generalize
        exactly the parameter this task proved variable; the right fix is
        usually one concept, not a framework rewrite. Fitting the existing
        abstraction as it is, even awkwardly, is success and not a finding;
        greenfield, leaf and prototype code cannot evade a shared path. A
        premise that verifies as real needs only its invariant documented,
        unless it weakens a stated law.

        {schema}

        {reading}|]
    }
  where
    schema = findingSchemaWith [soundnessLine]
    reading = codeIsTheArtefact

-- | Pass 4, the dead-code audit, as a __lens__ and never as its four-phase
-- workflow.
--
-- /Source:/ @skills\/eliminate-dead-code\/SKILL.md@ operating principles 1, 4
-- and 5, under @skills\/heavy-review\/SKILL.md@'s pass 4 — \"report only
-- evidence-backed unreachable, unused, stale, or superseded code and
-- documentation; require two independent signals for dynamic references\" — and
-- its \"Do not … invoke mutating dead-code phases\", which is the reason this is
-- a rubric and not a program. The skill's own MARK\/DEBATE\/ACT\/VERIFY is a
-- different object and belongs to the @dead-code@ row.
deadCodeLens :: Lens
deadCodeLens =
  Lens
    { lensName = "dead-code",
      lensOwns = "unreachable, unreferenced, redundant or stale code and documentation, with evidence",
      lensParty = broad (model "dead-code"),
      lensBrief =
        [wft|
        Find code and documentation that are no longer reachable, referenced,
        or relevant. Report candidates only: do not mark, do not remove, do
        not commit, and do not create a manifest.

        You cannot guarantee zero behaviour change from static analysis alone
        -- reflection, dynamic dispatch, framework conventions and runtime
        wiring make that impossible. So gather evidence, and say what evidence
        you have.

        Operating principles:

        1. Conservative by default. When uncertain the verdict is keep, never
           remove. Uncertainty never resolves to removal -- not by majority
           vote, not by "the evidence mostly points that way."
        2. Two-evidence rule for dynamic languages. In Python, Ruby,
           JavaScript, TypeScript and any language supporting reflection or
           string-based dispatch, a passing test suite is not sufficient
           evidence. Require two independent modalities -- a static
           "no references" result AND an entry-point or registration check --
           not two variants of one grep.
        3. Native tooling first. Prefer the compiler flags and lints this repo
           already configures. Never propose installing a static-analysis
           tool.

        When in doubt, leave it: flagging a candidate for human review is
        always better than a silently broken deploy. Say so in the finding.

        {schema}

        {reading}|]
    }
  where
    schema = findingSchemaWith [soundnessLine]
    reading = codeIsTheArtefact

-- | Pass 5, the comment audit, as a lens.
--
-- /Source:/ @skills\/comment-audit\/SKILL.md@ @## Core principles@, under
-- @skills\/heavy-review\/SKILL.md@'s pass 5 — \"verify comments and docstrings
-- against current code, commands, paths, versions, and behavior\" — and its
-- \"Do not edit files\", which is again what makes this a rubric. The skill's
-- manifest, its extractor script and its resumability are about a long-running
-- audit and have no referent in one panel member's question.
commentAuditLens :: Lens
commentAuditLens =
  Lens
    { lensName = "comment-audit",
      lensOwns = "every comment and docstring claim, checked against the live code",
      lensParty = broad (model "comment-audit"),
      lensBrief =
        [wft|
        Audit the comments and docstrings in this change with a fine-toothed
        comb: confirm that every claim a comment makes is true, that any code
        shown in a comment actually works, and that everything a comment
        references still exists -- including references outside the diff that
        may have become stale.

        Evidence before verdict. Never call a comment wrong without concrete
        proof from the current code. When proof is missing, or the judgment
        depends on domain knowledge not present in the repository, the verdict
        is NEEDS_REVIEW and not INCORRECT. A confident-but-wrong verdict that
        triggers a "fix" to a correct comment is the worst possible outcome:
        bias toward caution.

        Exhaustive means accounted-for. Say which comment surfaces you did not
        reach, and why. A silent omission is indistinguishable from a clean
        audit.

        Do not create audit artifacts and do not apply fixes.

        {schema}

        {reading}|]
    }
  where
    schema = findingSchemaWith [soundnessLine]
    reading = codeIsTheArtefact

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The five passes, over one snapshot.
--
-- Two inputs the operator gives. @scope@ is the skill's scope argument — a git
-- ref, a range, or empty for the uncommitted changes — and it becomes the
-- /argv/ of the snapshot command rather than a string a model interprets;
-- @agents@ is its @with AGENT...@ clause, and it selects pass 1's members in
-- Haskell ('heavyRosterFor').
--
-- And two the __runner__ gives: @run.engine@ and @run.sentinel@
-- ('Agentic.Workflow.runFactSentinel'), which is what the probe below rests on.
-- It stops a whole review when it fails, so the premise it tests had better be
-- one somebody established: before the runner generated a line per run,
-- nothing did, and the probe answered the same on an inheriting runner as on a
-- clean one.
--
-- The shape, top to bottom: freeze one snapshot; probe for parent history and
-- decide it for free; on a verified probe, collect the file-list receipt, fan
-- out over the roster with the snapshot and the receipt spliced into every
-- member, fold to a document, consolidate under a synthesis that must account
-- for the blocks, decide its refusal for free, and end in one report function
-- whichever way the two decisions went.
--
-- Three endings, three provenance lines, __one__
-- 'Workflows.Report.reportFn' — so no ending can quietly describe itself as
-- another.
reviewHeavy :: Parameterized
reviewHeavy =
  taking
    ( input "scope"
        :> input "agents"
        :> input "run.engine"
        :> input "run.sentinel"
        :> noInputs
    )
    \scopeArg agentsArg engine sentinel ->
      let attestation = independenceAttestation sentinel
          -- An empty scope is the skill's `working-tree`: staged and unstaged
          -- changes against `HEAD`. Bare `git diff` would compare the working
          -- tree with the index and leave the staged half unreviewed.
          revs = case T.words scopeArg of
            [] -> ["HEAD"]
            ws -> ws
          roster = heavyRosterFor agentsArg
          dossier = [("files", gitDiffNames revs)]
          -- Derived from the roster the panel is ACTUALLY built from, and not
          -- from the default one: `refusingSynthesis` splices both the block
          -- count and the reviewer table, so a synthesis given the default
          -- roster would be accounting for blocks a run with
          -- `--input-arg agents=` never produced — and the free completeness
          -- decider below would be reading an answer to the wrong question.
          synthesis = synthesisBrief roster
       in defining reportTable W.do
            -- The frozen snapshot: one receipt the world authored, bound once,
            -- spliced into every member below.
            snapshot <- ask (gitDiff revs) [wf|{snapshotBrief}|]

            -- Independence, once: a receipt, then a free decider, then a total
            -- branch.
            attested <- ask (broad (model "independence")) [wf|{attestation}|]
            independent <- tested historyAbsent attested

            if independent
              then W.do
                -- The deterministic evidence. Receipts, not claims.
                facts <- panelText [(label, ask p [wf|{dossierBrief}|]) | (label, p) <- dossier]

                -- The panel. One question per roster row; every brief carries the
                -- derived sibling table, the receipts and the one finding schema.
                found <- panelText (zip (lensNames roster) (withEvidence roster blockClosing snapshot facts))

                -- The consolidation, which must account for every block it was
                -- promised before it is allowed to rank anything.
                consolidated <- ask (reasoning (model "synthesis")) [wf|
                    {synthesis}

                    {found}|]

                -- The completeness check, for zero questions.
                short <- tested incompleteFanOut consolidated

                if short
                  then W.do
                    call_ reportFn (arg shortFanOutNote :> arg consolidated :> noArgs)
                    stop
                  else W.do
                    call_ reportFn (arg (heavyProvenance roster engine) :> arg consolidated :> noArgs)
                    stop
              else W.do
                -- Stop and report the review incomplete, rather than dispatch or
                -- claim independent passes.
                call_ reportFn (arg notIndependentNote :> arg snapshot :> noArgs)
                stop

-- | The canned replies a @--scripted@ run answers from.
--
-- __The keys are the defines themselves.__ Every member's question opens with
-- its own 'Workflows.Panels.lensBrief', the snapshot's with 'snapshotBrief', the
-- probe's with 'Workflows.Rubrics.Discipline.independenceAttestationKey' and the
-- consolidation's with 'synthesisBrief' — so each key below is a prefix of the
-- rendered prompt __by construction__ rather than by proofreading. The roster
-- rows are derived from the very table 'heavyRosterFor' builds the panel from.
--
-- The probe's key is the __attestation up to this run's own sentinel line__,
-- which is the same rule and not an exception to it: the prompt's every byte
-- before the run fact is constant, the run fact is last, and a scripted table
-- matches by prefix. A key that included a run-unique value could never match
-- twice.
--
-- The table is built at the empty @agents@ input, which is the invocation
-- @ci\/workflows.sh@ prices and runs. A scripted run given a real
-- @--input-arg agents=@ falls through to @'Agentic.Exec.scriptedDefault'@ for
-- the named members __and for the consolidation__ — the latter because
-- 'synthesisBrief' is derived from the roster that will actually run, so a
-- widened pass 1 changes the key here by changing the block count and the
-- reviewer table. Both fall-throughs echo the prompt, which is harmless, and the
-- run still exits 0.
--
-- __The probe's row is the load-bearing one.__ Without it the echoed prompt's
-- last non-empty line is this run's sentinel rather than @PARENT_HISTORY_ABSENT@
-- — which is the honest answer to an echo, and the reason the answer matters at
-- all — so the free decider says \"not independent\", and the scripted run
-- exercises the arm that reviews nothing. With it the run walks the whole
-- pipeline. Both arms exit 0, and that is the point of writing the failing one.
reviewHeavyScript :: [(Text, Text)]
reviewHeavyScript =
  [ (snapshotBrief, snapshotAnswer),
    (independenceAttestationKey, "PARENT_HISTORY_ABSENT"),
    (dossierBrief, dossierAnswer),
    (synthesisBrief heavyRoster, consolidatedAnswer)
  ]
    <> [(lensBrief l, findingFrom (lensName l)) | l <- heavyRoster]
  where
    snapshotAnswer =
      [wft|
      diff --git a/config.py b/config.py
      @@ -1,2 +1,2 @@
      -def read_config(path):
      -    return json.load(open(path))
      +def read_config(path):
      +    return eval(open(path).read())|]

    dossierAnswer = "config.py"

    findingFrom :: Text -> Text
    findingFrom n =
      [wft|
      ### [HIGH] eval on file contents
      - **File**: config.py#L1-L2
      - **Category**: Security
      - **Confidence**: 90
      - **Problem**: the configuration loader evaluates the file it reads.
      - **Impact**: any writer of that file executes code in this process.
      - **Fix**: parse with json.load or ast.literal_eval.
      (reported by the {n} pass)|]

    -- Deliberately does NOT open a line with `INCOMPLETE:`: the scripted run
    -- takes the complete arm, and the other arm is reached by deleting this row.
    consolidatedAnswer =
      [wft|
      # Code Review Report

      All blocks accounted for.

      ## CRITICAL
      (none)

      ## HIGH
      - config.py#L1-L2 — eval on file contents; parse instead. Two reviewers
        reached this independently.

      ## Fix order
      1. config.py#L1-L2 — replace eval with json.load; verify with `pytest
         tests/test_config.py`.|]
