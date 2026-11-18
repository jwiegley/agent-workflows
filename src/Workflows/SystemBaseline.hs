-- |
-- Module      : Workflows.SystemBaseline
-- Description : A machine's read-only baseline — fixed probes, measured
--               symptoms against suspected causes, and an audit elsewhere.
--
-- == The map: the skill -> this program
--
-- +----------------------------------------------+------------------------------------------------------------+
-- | @skills\/system-analysis\/SKILL.md@          | here                                                       |
-- +==============================================+============================================================+
-- | step 1, \"Establish the question and         | four of 'baselineProbes': local time and zone, OS version  |
-- | environment\"                                | and build, power source, uptime and CPU count; and the     |
-- |                                              | operator's @symptom@, read in Haskell by 'symptomOf'       |
-- +----------------------------------------------+------------------------------------------------------------+
-- | step 2, \"Take the cheapest useful           | the rest of 'baselineProbes' (power settings, thermal      |
-- | baseline\"                                   | warnings, memory pressure), then the CPU sample, ordered   |
-- |                                              | after them by reading their receipts                       |
-- +----------------------------------------------+------------------------------------------------------------+
-- | step 2, \"If a candidate persists, extend to | a triage reading whose last line is a sentinel, a free     |
-- | about a minute rather than drawing a         | decider over it ('candidatePersists'), and the longer      |
-- | conclusion from a spike\"                    | @top@ on one arm only                                      |
-- +----------------------------------------------+------------------------------------------------------------+
-- | the description's \"Separate measured        | the diagnosis is written under two fixed headings, and a   |
-- | symptoms from suspected causes\"             | party pinned to another primary model checks every number  |
-- |                                              | in it against the receipts                                 |
-- +----------------------------------------------+------------------------------------------------------------+
-- | \"## Report contract\", items 1–5            | 'diagnosisBrief', verbatim in its five items               |
-- +----------------------------------------------+------------------------------------------------------------+
-- | \"obtain authorization before remediation\"  | an __absence__: this program contains no @act@             |
-- +----------------------------------------------+------------------------------------------------------------+
-- | steps 3–5                                    | __not carried__; see \"What stays with the skill\"         |
-- +----------------------------------------------+------------------------------------------------------------+
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The prohibition is an absence
--
-- The skill's safety boundary opens \"Start read-only. Do not quit
-- applications, kill processes, restart services, disable agents, change power
-- or network settings, clear caches or databases, reboot, install tools, or
-- activate system configuration without authorization.\" In the corpus that is
-- a list addressed to a model that also holds a shell.
--
-- Here it is two facts about the printed program, and neither is a sentence in
-- a prompt:
--
--   1. __Every command is one of nine constant argv__ in "Workflows.Evidence"
--      (@localNow@ through @topExtended@), each an Apple binary by absolute path,
--      none taking an argument, none writing. No input, no answer and no earlier
--      receipt reaches an argv, so no model can choose what runs.
--   2. __There is no @act@ anywhere in the row__, not even a report. The program
--      is @'ParameterizedOf' ''CodeText'@ and every ending is
--      @'Agentic.Workflow.answer'@, so the report is the run's typed result.
--      @Agentic.Acp.permissionByIntent@ grants a mid-turn permission request
--      only to an effect, and this row has none: every permission a model asks
--      for while answering is refused.
--
-- So \"obtain authorization before remediation\" is not a step this row skips;
-- it is a step this row /cannot reach/. Its \"Next test\" item names what
-- consent the next step would need, and carrying that step out is somebody
-- else's authorized run. The skill's \"Keep raw diagnostics out of Git\" is
-- the same absence seen from the other side: the row writes no file at all.
--
-- == The leveling-up, item by item
--
--   1. __A number cannot be invented.__ The report contract asks for \"observed
--      values, measurement window, and units\". Every one of those is in a
--      receipt — bytes the answering model did not write — bound once and
--      spliced into the diagnosis and into its audit, so the two cannot be
--      reading different measurements.
--   2. __The initialization sample is in the argv.__ \"Discard initialization
--      samples whose counters have no measurement interval\" is why
--      'Workflows.Evidence.topSample' takes three samples and not two: the
--      first has no interval behind it, and both briefs say to discard it.
--   3. __A spike cannot become a finding.__ The longer sample is reachable only
--      through the arm where a triage reading said a candidate persists, and
--      the provenance line of each arm says which window the report rests on.
--   4. __Fact is separated from inference by somebody else.__ The diagnosis is
--      a @'Workflows.Parties.reasoning'@ question; its audit is a
--      @'Workflows.Parties.lateral'@ one, whose primary serving model is a
--      different one, given the diagnosis /and/ the receipts. The two
--      fail-over ladders share models, so a fail-over can put both on one; the
--      trace records which model answered each question, and 'sourcedNote'
--      says so rather than claiming more. Its answer is a
--      verdict, so @'Agentic.Workflow.caseVerdict'@ has three arms the compiler
--      makes the author write, and each carries its own provenance line. That is
--      a sourcing gate — a party that did not write the claims checks each one
--      against the receipts — carried to a machine.
--
-- == What stays with the skill
--
-- __Steps 3–5 are not here, and the help page says so.__ Following an anomaly
-- (\"Identify each suspect's executable, owner … parent, elapsed time\") means
-- @\/bin\/ps -p \"$PID\"@ and @\/usr\/bin\/sample \"$PID\"@ over a PID chosen
-- from an answer; an argv built from a model's answer is exactly what this tree
-- forbids. Bounded unified-log summaries (@log show@), sleep-history accounting
-- (@pmset -g log@), sleep assertions (@pmset -g assertions@), battery health
-- (@system_profiler@, @ioreg@) are, by the skill's own reference, to be
-- \"captured … through an in-memory parser, not an unfiltered tool result\",
-- with an allowlist before anything is printed — and a receipt here is
-- unfiltered bytes. This tree has no such parser, so those probes are left out
-- rather than run raw. Sleep inhibitors and battery health are therefore
-- __unmeasured__ in this row, and the diagnosis brief says to name them so.
--
-- == Deviations from the row's first sketch, recorded rather than absorbed
--
--   * __One input, not two.__ The sketch had @symptom@ and @hypothesis@; this
--     row takes @symptom@ only, as commissioned. An article's claimed signature
--     can be written into @symptom@, and the diagnosis brief carries the skill's
--     \"Treat an article's diagnosis as a hypothesis\".
--   * __The extension is a sentinel and a free decider, not an asked flag.__
--     The sketch wrote @persists <- ask … \`answering\` Flag@. No literal needle
--     over @top@'s output can measure persistence — the deciders compare lines,
--     not numbers — so the judgment is still one question; but its answer is a
--     short reading whose last line is @EXTEND@ or @ENOUGH@, and
--     'candidatePersists' decides over that for nothing. An answer without the
--     sentinel takes the shorter arm, which reads less and claims less.
--   * __The audit brief is this module's own__, not a generic half factored out
--     of the prose sourcing brief this row was modelled on: that brief carried
--     an it-voice register check, which is about prose and not about a
--     machine. That brief has since been retired with its row, so this one
--     stands alone.
--   * __The report is the typed result__, as the sketch had it: a writer
--     question in each arm puts the provenance first and answers. No file is
--     written.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.SystemBaseline
  ( -- * The row
    systemBaselineProgram,
    systemBaselineDoc,
    systemBaselineHelp,
    systemBaselineScript,

    -- * The pieces
    baselineProbes,
    candidatePersists,
    symptomOf,

    -- * The rubrics, transplanted
    triageBrief,
    diagnosisBrief,
    baselineSourcingBrief,

    -- * The function
    baselineReportFn,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The receipts
-- ---------------------------------------------------------------------------

-- | The low-volume probes, in the reference's own order, each under the block
-- name the diagnosis cites it by.
--
-- /Source:/ @skills\/system-analysis\/references\/macos.md@ @## Baseline@ —
-- \"Run these low-volume probes directly where available\" — which lists exactly
-- these seven. The CPU sample is __not__ in this panel: it is the measurement,
-- and step 2 says \"Run expensive probes sequentially when their load would
-- contaminate CPU, disk, or power measurements\", so it is asked on its own,
-- and its words splice the panel's receipts: the interpreter starts questions
-- that read no earlier answer together, and reading the panel's is what makes
-- the sample wait until every probe has answered.
baselineProbes :: [(Text, Party 'IsTool)]
baselineProbes =
  [ ("clock", localNow),
    ("os", swVers),
    ("power-source", pmsetBatt),
    ("power-settings", pmsetCustom),
    ("thermal", pmsetTherm),
    ("kernel", sysctlBaseline),
    ("memory-pressure", memoryPressure)
  ]

-- | What a probe's receipt is introduced as — its block name first, so each is
-- a distinct question and a scripted table can answer each with its own bytes.
probePrompt :: Text -> Text
probePrompt label = "Baseline probe " <> label <> ". " <> probeBrief

-- | /Source:/ @references\/macos.md@ @## Baseline@, \"Run these low-volume
-- probes directly\". The words go to the command's standard input, which none
-- of these reads.
probeBrief :: Text
probeBrief =
  [wft|
  Run and report. This is a receipt: whatever the command writes is the
  answer, and nothing is added to it.|]

-- | What the CPU sample is introduced as.
--
-- /Source:/ @references\/macos.md@ @## CPU, process identity, and memory@,
-- \"Take an initial repeated sample, then extend only if an anomaly persists\".
sampleBrief :: Text
sampleBrief =
  [wft|
  CPU sample: three samples five seconds apart, the top twenty-five processes
  by CPU. A receipt; nothing is added to it.|]

-- | What the extension is introduced as.
--
-- /Source:/ the same block's second command: \"The longer command supplies six
-- subsequent intervals of roughly ten seconds each.\"
extendedBrief :: Text
extendedBrief =
  [wft|
  Extended CPU sample: seven samples ten seconds apart, the top twenty-five
  processes by CPU. A receipt; nothing is added to it.|]

-- ---------------------------------------------------------------------------
-- Tier 1 and tier 2
-- ---------------------------------------------------------------------------

-- | The operator's symptom, and the one place an absent one is given a meaning.
--
-- __Tier 1__, and total on @\"\"@: an empty symptom is a general baseline, said
-- in words, so @wf plan system-baseline --raw@ prints what the diagnosis will be
-- told. It shapes no roster and selects no argv — the probes are the same nine
-- whatever is typed, because no input may reach an argv.
symptomOf :: Text -> Text
symptomOf s
  | T.null (T.strip s) =
      "(No symptom was named. This is a general baseline: report what the receipts show, and do not invent a complaint to answer.)"
  | otherwise = T.strip s

-- | A candidate persists: the triage reading's last line is exactly @EXTEND@.
--
-- /Source:/ step 2, \"If a candidate persists, extend to about a minute rather
-- than drawing a conclusion from a spike.\" __Tier 2 over a sentinel the asking
-- brief spelled out__ ('triageBrief' dictates the two last lines), in the
-- arrangement of 'Workflows.Deciders.notCompressible'. 'LastNonEmptyLineIs' is
-- exact equality on that line, so @EXTENDED@, @EXTEND?@ or a missing sentinel
-- all take the shorter arm — the one that reads less and claims less.
--
-- A decider with one caller is that caller's, so it lives here and not in
-- "Workflows.Deciders".
candidatePersists :: (Decider, [Text])
candidatePersists = (LastNonEmptyLineIs, ["EXTEND"])

-- ---------------------------------------------------------------------------
-- The rubrics, transplanted
-- ---------------------------------------------------------------------------

-- | Whether the first sample shows a candidate worth a minute more.
--
-- /Source:/ step 2's second paragraph, whole, and @references\/macos.md@'s
-- \"Discard the first per-process sample\" and \"Treat 100% process CPU as
-- approximately one logical CPU's full utilization\". The last-line contract
-- is this program's, for 'candidatePersists'.
triageBrief :: Text
triageBrief =
  [wft|
  You are reading a CPU sample to decide one thing: whether a longer sample is
  worth taking. You are not diagnosing the machine.

  The sample below is three `top` samples five seconds apart, the top
  twenty-five processes by CPU in each. The first is an initialization sample
  whose counters have no measurement interval: discard it and read the other
  two. A candidate persists when the same process, by name and PID, is
  elevated in both, or when system-wide CPU stays high in both; a single
  sample's spike does not persist. A process absent from a top-twenty-five
  list has an unknown value, not zero. Treat 100% process CPU as approximately
  one logical CPU's full utilization. If the only candidate is the
  investigation's own tooling -- the terminal, the agent, `top` itself -- say
  so, because the investigation must account for its own load.

  Answer in at most five lines: the candidate, if any, with its readings and
  units. Then, as your last line, exactly one word: EXTEND if a candidate
  persists, or ENOUGH if none does. Write nothing after that line.|]

-- | The diagnosis: two fixed headings, then the skill's report contract.
--
-- /Source:/ the skill's description (\"Separate measured symptoms from
-- suspected causes\"), its opening paragraph, step 2's reading rules, step 3's
-- correlation rule and last paragraph, the @## Report contract@ verbatim in its
-- five items, and @references\/macos.md@'s interpretation sentences, each
-- carried as one bullet. Under sixty lines, which is house rule 5's line for a
-- define.
diagnosisBrief :: Text
diagnosisBrief =
  [wft|
  Diagnose this machine from the probe receipts below and from nothing else.
  They are the output of fixed, read-only commands this program ran just now;
  you did not run them and you may not add to them. Treat an article's or a
  bug report's diagnosis as a hypothesis, not a finding about this machine.

  Write two parts first, under exactly these headings:

  ## Measured symptoms
  Only what a receipt shows. Each item names the receipt it comes from, quotes
  the observed value with its units, and gives the measurement window. Record
  AC versus battery explicitly. For every CPU figure give the sample count,
  duration, units and selection limits.

  ## Suspected causes
  Each one labelled as a hypothesis, with the measured symptoms it rests on
  and what it does not establish. Correlate at least two independent
  observations before calling activity abnormal. Distinguish direct
  observations, plausible explanations, and untested causes.

  Then the report contract, in this order:

  1. Verdict: confirmed symptom, likely contributor, or insufficient evidence.
  2. Evidence: process/component, observed values, measurement window, and units.
  3. Alternatives checked: original bug signatures, battery health, workload,
     sleep behavior, or other relevant competing explanations -- and name as
     unchecked every one these receipts cannot speak to.
  4. Next test: one concrete action, its consent requirement, and what outcome
     would support or weaken the hypothesis.
  5. Limits and changes: unmeasured conditions, inaccessible evidence,
     uncertainty about root cause, and exactly what was changed -- here,
     nothing: this run has no step that can change the machine.

  Reading rules:
  - Discard the first sample of each `top` receipt; it has no interval.
  - A process absent from a top-N list has an unknown value, not zero.
  - 100% process CPU is about one logical CPU; multi-threaded processes can
    exceed it. Keep system-wide CPU separate from per-process percentages.
  - Do not equate `top`'s POWER column with watts.
  - Do not infer memory exhaustion from low free RAM alone, or a CPU fault
    from load average alone. Large compressed memory or cumulative swap
    counters are not sufficient evidence of current thrashing.
  - An absence of recorded thermal warnings is not a temperature measurement
    or proof that the machine is cool.
  - An AC-attached battery that is not charging may reflect charging policy
    rather than failure. On AC, report excess-power suspects, not measured
    unplugged drain.
  - Heavy media, trading software, remote desktops, builds, and inference can
    consume power legitimately. Account for the investigation's own terminal
    and agent.
  - Sleep assertions, sleep history, battery health and logs were not
    probed: they are unmeasured, not healthy. An empty receipt or a
    permission failure is a coverage limit, not evidence of health.

  Propose no change as a thing to do now: every remediation needs the owner's
  authorization, and this report is where it is asked for. Quote no process
  arguments, environments or hardware serials.|]

-- | The sourcing gate — the skill's \"Separate measured symptoms from suspected
-- causes\", asked of somebody who did not write the diagnosis.
--
-- /Source:/ that clause, @references\/macos.md@'s interpretation sentences (the
-- first sample, the POWER column, the top-N selection, the thermal note), and
-- the safety boundary's list of changes, which is what an objection to a
-- remediation step names. The arrangement: a party that did not write the
-- diagnosis checks it against the receipts, approves nothing it cannot trace,
-- and quotes the sentence in every objection.
baselineSourcingBrief :: Text
baselineSourcingBrief =
  [wft|
  You are auditing a machine diagnosis you did not write, against the probe
  receipts it was supposed to be drawn from. You are not improving it and not
  rewriting it.

  Check every number in it. For each, find the receipt that carries it, and
  object if no receipt carries it; if it is misquoted, rounded into a
  different claim, or given the wrong unit; if it was read from the first
  sample of a `top` receipt, which has no measurement interval; or if it
  treats `top`'s POWER column as watts, a process absent from a top-N list as
  zero, or an absence of thermal warnings as a temperature.

  Then check the line between the two parts. Object to a suspected cause
  stated as a measured symptom, to a measured symptom no receipt shows, and to
  a verdict stronger than the evidence -- a confirmed symptom from a single
  spike, or a cause asserted from one observation.

  Object, too, to any step that would change the machine -- quitting,
  killing, restarting, disabling, reconfiguring, clearing, installing,
  rebooting -- written as done, or as a thing to do without the owner's
  authorization.

  Quote the sentence in every objection; an objection without a quotation is
  not actionable. Approve only if every number is carried by a receipt and
  every cause is labelled as one.|]

-- | What the report is assembled through.
--
-- /Source:/ the @## Report contract@'s \"Return a concise report\", and
-- the writer rule that an objection is not a licence to
-- rewrite the text it is about.
baselineReportBrief :: Text
baselineReportBrief =
  [wft|
  You are assembling the report of a read-only system baseline, and you are
  transcribing rather than composing: the diagnosis below was written by one
  party and audited by another.

  In this order: the provenance below, verbatim, as the first paragraph; then,
  where the provenance says the audit objected, its objection lines, verbatim,
  under the heading `Sourcing audit: objections`; then the diagnosis as
  written, under its own headings.

  Do not change a number, a unit, a receipt name or a heading in the
  diagnosis; do not add a measurement, a cause or a recommendation; do not
  soften a limit. Reply with the report and nothing else.|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | Every report's first sentence: what produced the receipts.
receiptsNote :: Text
receiptsNote =
  [wft|
  Provenance: a read-only baseline. Every receipt came from a fixed command --
  Apple's own binary by absolute path, taking no argument a model wrote -- and
  nothing on this machine was changed: the program that produced this report
  contains no step that can change it.|]

-- | The window, where the triage reading said a candidate persisted.
extendedNote :: Text
extendedNote =
  [wft|
  CPU window: three samples five seconds apart, then -- because a triage
  reading judged that a candidate persisted -- seven samples ten seconds
  apart; the first sample of each is discarded.|]

-- | The window, where it did not.
shortNote :: Text
shortNote =
  [wft|
  CPU window: three samples five seconds apart, the first discarded. A triage
  reading judged that no candidate persisted, so the sample was not extended
  to about a minute; nothing here rests on a longer window.|]

-- | The audit approved.
sourcedNote :: Text
sourcedNote =
  [wft|
  A second party, pinned to a different primary model from the diagnosis's,
  checked every number in the diagnosis against the receipts and approved.
  The two parties' fail-over ladders share models, so a fail-over can have put
  both on one; the run's trace records which model answered each.|]

-- | The audit objected.
objectedNote :: Text
objectedNote =
  [wft|
  The sourcing audit OBJECTED. Its objection lines come next, verbatim, and
  they are about the diagnosis, not the machine. Leave the diagnosis as
  written and describe no figure in it as verified.|]

-- | The audit did not answer.
silentNote :: Text
silentNote =
  [wft|
  The sourcing audit was put to a second party and it did not answer, so the
  diagnosis is UNVERIFIED against the receipts. Say so in one sentence at the
  top, and describe no figure in it as verified.|]

-- | One provenance, from the window and the audit's ending, in Haskell.
provenanceOf :: Text -> Text -> Text
provenanceOf window audit = T.intercalate "\n\n" [receiptsNote, window, audit]

-- ---------------------------------------------------------------------------
-- The function
-- ---------------------------------------------------------------------------

-- | The report, as the typed text every ending returns.
--
-- Three parameters, in the order the body reads them: the provenance first, for
-- "Workflows.Report"'s reason; then the audit, a @'Agentic.Workflow.Verdict'@
-- for one reason — a verdict interpolates, so the objecting
-- arm splices the audit's own objection lines rather than a paraphrase; then
-- the diagnosis.
--
-- __An @ask@, not an @act@.__ Every sibling report function ends in
-- @act reporter@ and writes a file. This one answers, so the row stays without
-- an @act@ and writes nothing; the report reaches the operator as the run's
-- result.
baselineReportFn :: Fn '[ 'CodeText, 'CodeVerdict, 'CodeText] 'CodeText
baselineReportFn =
  function
    "system-baseline.report"
    ( takes @"provenance" Text
        . takes @"audit" Verdict
        . takes @"diagnosis" Text
        $ noParams
    )
    \provenance audit diagnosis -> W.do
      report <- ask (broad (model "baseline-report")) [wf|
          {baselineReportBrief}

          Provenance:

          {provenance}

          What the independent sourcing audit answered:

          {audit}

          The diagnosis:

          {diagnosis}|]
      answer report

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | Seven low-volume receipts, a CPU sample, a free choice of window, a
-- diagnosis, an audit elsewhere, and a typed report — and no @act@.
--
-- __Why the tail is written twice.__ The extension is entered behind a free
-- test, and a bind is a statement rather than a value, so the two arms cannot
-- rejoin; @Workflows.Wiggum@ and @Workflows.Git.Stack@ record why a Haskell
-- helper for the shared tail does not typecheck. What is duplicated is two
-- questions and a three-way case; every prompt is a define written once.
systemBaselineProgram :: ParameterizedOf 'CodeText
systemBaselineProgram =
  taking (input "symptom" :> noInputs) \symptomArg ->
    let symptom = symptomOf symptomArg
     in defining [SomeFn baselineReportFn] W.do
          -- Step 1 and the low-volume half of step 2, bound once.
          facts <-
            panelText
              [ (label, ask p [wf|{prompt}|])
                | (label, p) <- baselineProbes,
                  let prompt = probePrompt label
              ]

          -- The measurement, on its own, after the probes have finished. Its
          -- words splice `facts`, and that is load-bearing: questions that
          -- read no earlier answer start together, so without the splice the
          -- sample would run while the probes do. `top` does not read its
          -- standard input, where the words go.
          sample <- ask topSample [wf|
              {sampleBrief}

              Taken after these probes had answered:

              {facts}|]

          -- One reading, and a free test over its last line.
          triage <- ask (broad (model "triage")) [wf|
              {triageBrief}

              The symptom the operator named:

              {symptom}

              The CPU sample:

              {sample}|]
          persists <- tested candidatePersists triage

          if persists
            then W.do
              extended <- ask topExtended [wf|{extendedBrief}|]

              diagnosis <- ask (reasoning (model "diagnosis")) [wf|
                  {diagnosisBrief}

                  The symptom the operator named:

                  {symptom}

                  The baseline receipts:

                  {facts}

                  The CPU sample:

                  {sample}

                  The extended CPU sample:

                  {extended}|]

              audit <-
                ask (lateral (model "sourcing")) [wf|
                    {baselineSourcingBrief}

                    The diagnosis:

                    {diagnosis}

                    The receipts it was supposed to be drawn from:

                    {facts}

                    The CPU sample:

                    {sample}

                    The extended CPU sample:

                    {extended}|]
                  `answering` Verdict

              caseVerdict
                audit
                ( W.do
                    report <- call baselineReportFn (arg (provenanceOf extendedNote sourcedNote) :> arg audit :> arg diagnosis :> noArgs)
                    answer report
                )
                ( W.do
                    report <- call baselineReportFn (arg (provenanceOf extendedNote objectedNote) :> arg audit :> arg diagnosis :> noArgs)
                    answer report
                )
                ( W.do
                    report <- call baselineReportFn (arg (provenanceOf extendedNote silentNote) :> arg audit :> arg diagnosis :> noArgs)
                    answer report
                )
            else W.do
              diagnosis <- ask (reasoning (model "diagnosis")) [wf|
                  {diagnosisBrief}

                  The symptom the operator named:

                  {symptom}

                  The baseline receipts:

                  {facts}

                  The CPU sample (not extended):

                  {sample}|]

              audit <-
                ask (lateral (model "sourcing")) [wf|
                    {baselineSourcingBrief}

                    The diagnosis:

                    {diagnosis}

                    The receipts it was supposed to be drawn from:

                    {facts}

                    The CPU sample (not extended):

                    {sample}|]
                  `answering` Verdict

              caseVerdict
                audit
                ( W.do
                    report <- call baselineReportFn (arg (provenanceOf shortNote sourcedNote) :> arg audit :> arg diagnosis :> noArgs)
                    answer report
                )
                ( W.do
                    report <- call baselineReportFn (arg (provenanceOf shortNote objectedNote) :> arg audit :> arg diagnosis :> noArgs)
                    answer report
                )
                ( W.do
                    report <- call baselineReportFn (arg (provenanceOf shortNote silentNote) :> arg audit :> arg diagnosis :> noArgs)
                    answer report
                )

-- ---------------------------------------------------------------------------
-- The registry's columns
-- ---------------------------------------------------------------------------

systemBaselineDoc :: Text
systemBaselineDoc =
  "system-analysis steps 1-2: fixed read-only macOS probes, measured symptoms against suspected causes, an audit pinned to another model, no remediation"

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction. Each probe has a key of its own ('probePrompt'), so
-- each receipt is its own fixture rather than one shared answer.
--
-- __Two rows steer the run.__ The triage reading ends @EXTEND@, so
-- 'candidatePersists' takes the extension arm and the extended sample is
-- answered; change it to @ENOUGH@ and the run rehearses the shorter arm. The
-- audit's row is the approving verdict @'Agentic.Exec.scriptedDefault'@ would
-- give anyway, written out so the arm is visible here; @OBJECT: …@ in its place
-- rehearses the objecting ending.
--
-- The fixtures are synthetic bytes in each command's shape, not any machine's
-- state, and a scripted run executes none of the commands.
systemBaselineScript :: [(Text, Text)]
systemBaselineScript =
  [ (probePrompt "clock", clockFixture <> "\n"),
    (probePrompt "os", osFixture <> "\n"),
    (probePrompt "power-source", battFixture <> "\n"),
    (probePrompt "power-settings", customFixture <> "\n"),
    (probePrompt "thermal", thermFixture <> "\n"),
    (probePrompt "kernel", kernelFixture <> "\n"),
    (probePrompt "memory-pressure", memoryFixture <> "\n"),
    (sampleBrief, sampleFixture <> "\n"),
    (triageBrief, triageAnswer),
    (extendedBrief, extendedFixture <> "\n"),
    (diagnosisBrief, diagnosisAnswer),
    (baselineSourcingBrief, "APPROVE"),
    (baselineReportBrief, reportAnswer)
  ]
  where
    -- fixture bytes, not prose: each in its command's shape, abbreviated where
    -- the command prints more than a rehearsal needs. `sw_vers` and `pmset -g
    -- batt` separate fields with tabs, and the fences carry them verbatim.
    clockFixture = "2026-11-17 09:30:00 -0800"

    osFixture =
      [wft|
      ProductName:		macOS
      ProductVersion:		27.0.1
      BuildVersion:		26A434|]

    battFixture =
      [wft|
      Now drawing from 'AC Power'
       -InternalBattery-0 (id=1234567)	64%; AC attached; not charging present: true|]

    customFixture =
      [wft|
      Battery Power:
       displaysleep         2
       lowpowermode         1
       sleep                1
       tcpkeepalive         1
      AC Power:
       displaysleep         10
       lowpowermode         0
       sleep                1
       tcpkeepalive         1|]

    thermFixture =
      [wft|
      Note: No thermal warning level has been recorded
      Note: No performance warning level has been recorded
      Note: No CPU power status has been recorded|]

    kernelFixture =
      [wft|
      kern.boottime: {{ sec = 1793817380, usec = 0 } Wed Nov  4 10:36:20 2026
      hw.logicalcpu: 14
      vm.swapusage: total = 0.00M  used = 0.00M  free = 0.00M  (encrypted)|]

    memoryFixture =
      [wft|
      The system has 25769803776 (1572864 pages with a page size of 16384).
      System-wide memory free percentage: 61%|]

    -- Three samples, each abbreviated to its CPU line and three processes; the
    -- first sample's per-process figures are the initialization zeros.
    sampleFixture =
      [wft|
      CPU usage: 0.0% user, 0.0% sys, 100.0% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   0.0  0.0   212M  12:40.08
      88     WindowServer     0.0  0.0   402M  95:11.40
      701    Terminal         0.0  0.0   88M   00:31.02
      CPU usage: 7.9% user, 3.1% sys, 89.0% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   92.4 61.0  214M  12:44.70
      88     WindowServer     14.2 8.7   402M  95:12.11
      701    Terminal         3.2  1.1   88M   00:31.18
      CPU usage: 8.2% user, 2.9% sys, 88.9% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   95.0 62.4  215M  12:49.45
      88     WindowServer     12.8 7.9   402M  95:12.75
      701    Terminal         2.9  1.0   88M   00:31.33|]

    -- Seven samples, each abbreviated to its CPU line and one process.
    extendedFixture =
      [wft|
      CPU usage: 0.0% user, 0.0% sys, 100.0% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   0.0  0.0   215M  12:50.01
      CPU usage: 8.0% user, 3.0% sys, 89.0% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   93.1 61.5  216M  12:59.33
      CPU usage: 7.7% user, 3.2% sys, 89.1% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   90.1 59.8  216M  13:08.35
      CPU usage: 8.4% user, 2.8% sys, 88.8% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   96.2 63.0  217M  13:17.97
      CPU usage: 8.1% user, 3.0% sys, 88.9% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   94.0 62.1  217M  13:27.37
      CPU usage: 7.9% user, 3.1% sys, 89.0% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   92.7 61.2  218M  13:36.64
      CPU usage: 8.0% user, 3.0% sys, 89.0% idle
      PID    COMMAND          %CPU POWER MEM   TIME
      731    photoanalysisd   93.5 61.7  218M  13:45.99|]

    triageAnswer =
      [wft|
      Candidate: photoanalysisd, PID 731, at 92.4 and 95.0 %CPU in the two
      samples after the initialization sample -- about one logical CPU.
      EXTEND|]

    diagnosisAnswer =
      [wft|
      ## Measured symptoms
      - power-source: drawing from AC Power; battery 64%, AC attached, not
        charging.
      - CPU sample and extended sample: photoanalysisd (PID 731) at 92.4-95.0
        %CPU over two five-second intervals and 90.1-96.2 %CPU over six
        ten-second intervals, top 25 by CPU, first sample of each discarded.
      - memory-pressure: system-wide memory free percentage 61%.
      - thermal: no thermal or performance warning recorded.

      ## Suspected causes
      - Hypothesis: sustained photo analysis is an excess-power contributor
        while on AC. It rests on one kind of observation, CPU; whether it is
        ordinary library indexing or a fault is not established.

      1. Verdict: likely contributor.
      2. Evidence: as measured above.
      3. Alternatives checked: workload only; battery health, sleep behavior
         and logs were not probed and are unchecked.
      4. Next test: with the owner's consent, repeat the same samples after
         the photo library's import finishes; a fall supports ordinary work.
      5. Limits and changes: on AC, so no unplugged drain was measured; the
         absence of thermal warnings is not a temperature. Nothing was changed.|]

    reportAnswer =
      [wft|
      Provenance: a read-only baseline. Every receipt came from a fixed command,
      and nothing on this machine was changed. A second party checked every
      number in the diagnosis against the receipts and approved.

      ## Measured symptoms
      (the diagnosis follows, as written)|]

-- | The page @wf help system-baseline@ prints below its computed header.
systemBaselineHelp :: Text
systemBaselineHelp =
  [wft|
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
  |]
