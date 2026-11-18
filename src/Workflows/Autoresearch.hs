-- |
-- Module      : Workflows.Autoresearch
-- Description : Controlled experiments with one fixed evaluator, computed gates,
--               and a keep-or-revert decision priced before the baseline runs.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@, whole: \"Run controlled,
-- sequential experiments with a fixed evaluator, verified keep-or-revert
-- decisions, and reproducible evidence.\" The Markdown was read as __data__;
-- nothing in @~\/src\/nix\/config\/ai@ is modified by this module, and no party
-- in it points at that tree.
--
-- == What the program wins over the Markdown
--
--   1. __The worst case is a number before the baseline runs.__ The skill:
--      \"Agree on finite execution limits before starting; do not invent a token
--      or spend budget.\" Here the run is one baseline and __two__ experiments,
--      unrolled at program level, and @wf cost autoresearch@ prints the price of
--      the longest path before anything is evaluated. \"Do not launch a run that
--      cannot fit the remaining limits\" is unrepresentable rather than
--      requested: a third experiment is a design decision and would show in the
--      pinned path count. A longer campaign is several runs, each re-priced —
--      'Workflows.Wiggum''s ruling about its two rounds, applied here.
--
--   2. __The evaluator is one argv for the whole run.__ \"Keep it fixed for all
--      comparisons\" and the Comparison gate (\"data, compute budget, metric, and
--      evaluation settings match the fixed protocol\") are /structural/: the
--      evaluation command is 'Workflows.Evidence.operatorCommand' over one input,
--      built once in Haskell, and every evaluation in the program — baseline,
--      candidate, recheck, both experiments — is that one value at a different
--      draw. Nothing can run a different command, so nothing has to be checked
--      for having done so.
--
--   3. __Four of the six promotion gates are computed.__ Baseline, Execution and
--      Recheck are exit codes asked as flags (@'Workflows.Gates.passes'@); the
--      Recheck is a second run of the same argv. Scope is a @git status@ receipt
--      over the whole repository /outside/ the declared mutable paths, read for
--      nothing by @'Workflows.Deciders.treeDirty'@. The Comparison gate is item
--      2. Only Signal — \"is the gain real\" — is a judgment, and it is put to a
--      party that wrote no patch ('signalJudge': a different addressee on a
--      different serving rung from 'hypothesisParty' and the experimenter),
--      shown the hypothesis and the candidate's own @git diff@ beside the
--      scores, so that step 4's \"confirm the diff changes only the intended
--      variable and leaves the fixed protocol intact\" is part of its ruling.
--
--   4. __Keep and revert are two arms with two command sets.__ Keep is
--      @'Workflows.Evidence.gitStagePaths'@: the verified best lives in the
--      index and nothing is committed. Revert is
--      @'Workflows.Evidence.gitDiffSaved'@ (the patch, preserved),
--      @'Workflows.Evidence.gitRestorePaths'@ and
--      @'Workflows.Evidence.gitCleanPaths'@, and each takes __exactly the
--      declared mutable paths__ as its pathspec — computed in Haskell from the
--      input, never from an answer — so the revert cannot reach anything else.
--
--   5. __An absence.__ No push, no commit, no @reset@, no branch switch: the
--      skill's \"never reset or switch the user's working tree to establish a
--      baseline, erase unrelated changes, or rewrite history to discard an
--      experiment\" is a set of commands that do not exist here. The skill does
--      not ask for kept experiments to be committed (its @best\/@ is \"the best
--      verified patch … or a precise branch\/revision reference\"), so the
--      verified best is left staged for the operator.
--
-- == The shape, and why one helper serves both experiments
--
-- Each experiment ends six ways: rejected for scope, failed, failed its recheck,
-- kept, reverted, inconclusive. A scope rejection ends the __run__ — the
-- candidate touched a path no command here may touch, so its unauthorised edits
-- stay for a person and a second candidate would be compared against a tree
-- that is no longer the verified best. The other five continue into experiment
-- two, whose six endings each close the run. With four precondition endings (a
-- dirty tree; a contract with a field missing or a mutable path git does not
-- track; a red baseline; a baseline that wrote no score) that is
-- @4 + 1 + 5 × 6 = 35@ paths.
--
-- == What is refused before the program exists
--
-- A mutable path that would make a write reach further than the operator
-- meant — the whole tree, a @..@ segment, an absolute path, pathspec magic or a
-- glob, or the run's own output directory — and an evaluation command that
-- names a mutable path, are refused in Haskell ('refusalsOf'): the row is then
-- a one-question program that echoes the refusal and asks no model
-- ('autoresearchRefused'), in the way @teams@ refuses an angle off its menu, so
-- the unsafe argv never exists in any printed program. An /empty/ objective,
-- evaluation command or mutable set is not refused that way, because @plan@ and
-- @cost@ bind @\"\"@ for every input nobody gave and the gate prices the row so
-- (house rule 6): the empty invocation must be the loop, so a missing field is
-- the contract gate's argv becoming @false@ ('Workflows.Evidence.contractUnmet')
-- and its ending's sentence saying which field — decided in Haskell, priced as
-- the loop, and refused by the world before anything is written.
--
-- 'experiment' is written __once__ and called at program level with a
-- continuation for its five continuing arms: experiment one's continuation is
-- 'afterFirst' (record, then experiment two), and experiment two's is
-- 'closeRun'. "Workflows.Git.Stack" records why such a helper usually does not
-- typecheck: @'Agentic.Builder.KnownIx'@ weakens a handle past one binding at a
-- time, and over an abstract scope GHC can take that step only when the
-- binding's code differs from the handle's (a @text@ read past a @flag@ reduces;
-- a @text@ read past a @text@ is stuck). So 'experiment' is written to that rule
-- rather than around it: between any @text@ binding and its last reader there is
-- only a @flag@ or a @verdict@, and every outer handle is read before the
-- helper's first @text@ binding. What makes that possible is
-- @'Workflows.Evidence.scoreTaken'@, whose receipt is the evidence so far
-- /followed by/ the new score, so one handle is threaded from the baseline to
-- the judge, each link world-authored. The price is one tool question,
-- @'Workflows.Evidence.collate'@, after each judgment, to join the verdict to
-- the evidence the record is written from; one more inside 'candidateFn', to
-- join the hypothesis and the candidate's diff onto the evidence; and one more
-- on a scope rejection's arm, inside 'strayFn'.
--
-- == What stays rubric, honestly
--
-- The hypothesis (\"one falsifiable hypothesis\", \"change one meaningful
-- variable\"), the signal rule and noise handling, the journal's fields and the
-- delivery package are briefs: they are judgments or prose, and the program can
-- only put them to the right party with the receipts beside them. Failure
-- handling's \"retry at most once if a scoped correction is possible\" is
-- dropped: a failed run is recorded and the next experiment is the retry, with
-- its own number, which is the skill's own rule for a correction that changes
-- the hypothesis. The \"target met\" and \"plateau\" stop conditions are not
-- arms: with two experiments a run stops at its bound, and an early stop would
-- be a third arm per experiment for a saving of one experiment.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE FlexibleContexts #-}
{-# LANGUAGE MonoLocalBinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RankNTypes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}
{-# LANGUAGE TypeOperators #-}

module Workflows.Autoresearch
  ( autoresearchProgram,
    autoresearchDoc,
    autoresearchHelp,
    autoresearchScript,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- Tier 1 — the contract, decided in Haskell before the program exists
-- ---------------------------------------------------------------------------

-- | The operator's experiment contract, every field total on @\"\"@.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@ @## Inputs and fixed protocol@.
-- Four of its ten fields arrive as three inputs (objective and metric as one
-- statement, the evaluation command, the mutable files); the fourth input, the
-- operator's queued hypotheses, is not a protocol field. Of the rest: the
-- budget and the stop conditions are the program's shape and its price; the
-- baseline is the starting revision under the unchanged evaluation; the output
-- directory is fixed ('outputsDir'); the repository is the directory the run is
-- given; and the immutable files are /everything not declared mutable/, which
-- the scope gate enforces.
data Contract = Contract
  { -- | the objective and metric statement, or the sentence an absent one earns
    objectiveOf :: Text,
    -- | the operator's queued hypotheses, or the sentence an absent list earns
    hypothesesOf :: Text,
    -- | the evaluation command as typed; 'Workflows.Evidence.operatorCommand'
    -- splits it
    commandOf :: Text,
    -- | the declared mutable paths, normalised, never empty
    mutableOf :: [Text],
    -- | the required fields the operator left empty, by input name; when any
    -- is, the contract gate is 'Workflows.Evidence.contractUnmet'
    missingOf :: [Text]
  }

contract :: Text -> Text -> Text -> Text -> Contract
contract objective evaluate mutable hypotheses =
  Contract
    { objectiveOf = objectiveOr objective,
      hypothesesOf = hypothesesOr hypotheses,
      commandOf = evaluate,
      mutableOf = mutablePaths mutable,
      missingOf =
        [ name
          | (name, given) <- [("objective", objective), ("evaluate", evaluate), ("mutable", mutable)],
            T.null (T.strip given)
        ]
    }

-- | One declared mutable path, normalised, or why it is refused.
--
-- /Source:/ the skill's \"Mutable files: the small, reviewable set of paths
-- that may change\" and \"Outputs: an approved directory … separate from files
-- reverted between experiments\". Every write this row makes outside its output
-- directory takes these paths as its whole pathspec, so the grammar is what
-- keeps those writes where the operator meant them to be.
--
-- __The accepted grammar__: a path relative to the directory the run starts
-- in, whose segments are separated by @\/@; @.\/@ prefixes, repeated slashes
-- and @.@ segments are dropped. Refused, each for the reason it gives:
--
--   * empty after that (@.@, @.\/@): the whole tree, which would make the scope
--     gate blind and the revert's @git clean@ delete the output directory;
--   * a @..@ segment, or an absolute path: a path outside the run's directory,
--     or one this check cannot compare lexically;
--   * a first character @:@, @-@, @!@ or @^@, or any of @* ? [ ] : \\@ anywhere:
--     git reads these as pathspec magic, an option or a glob, so the path would
--     not mean the one file it spells;
--   * a first segment that is @.autoresearch@, in any letter case: the run's
--     own output directory, which a revert would then clean. (The output
--     directory lying /under/ a mutable path is the whole-tree case above:
--     with @..@ and absolute paths refused, only the empty path contains it.)
mutablePath :: Text -> Either Text Text
mutablePath raw
  | "/" `T.isPrefixOf` raw = Left (refused "is absolute")
  | Just ch <- T.find (`elem` ("*?[]:\\" :: String)) raw =
      Left (refused ("contains `" <> T.singleton ch <> "`, which git reads as pathspec magic or a glob"))
  | T.null norm = Left (refused "names the whole tree, which would make the scope gate blind and let the revert's `git clean` delete the output directory")
  | ".." `elem` segs = Left (refused "has a `..` segment")
  | T.take 1 norm `elem` ["-", "!", "^"] =
      Left (refused ("starts with `" <> T.take 1 norm <> "`, which git or its option parser reads as something other than a path"))
  | map T.toCaseFold (take 1 segs) == [T.toCaseFold outputsDir] =
      Left (refused ("is or lies under " <> outputsDir <> "/, the run's own output directory, which a revert would then clean"))
  | otherwise = Right norm
  where
    segs = lexicalSegments raw
    norm = T.intercalate "/" segs
    refused why = "mutable path `" <> raw <> "` " <> why <> "."

-- | A path's segments, with empty and @.@ segments dropped. Lexical only.
lexicalSegments :: Text -> [Text]
lexicalSegments = filter (\s -> not (T.null s) && s /= ".") . T.splitOn "/"

-- | Every reason the invocation is refused before the program exists, or none.
--
-- Two kinds: each mutable path 'mutablePath' refuses, and an evaluation command
-- that names a mutable path. The second is the skill's \"Immutable files:
-- evaluation code … metric definitions\" and its \"never modify … scoring
-- scripts, or metric definitions to improve the reported score\": a command
-- whose own words name a file the experimenter may edit is a command the
-- experiment can rewrite. Lexical, as everything here is: each word of the
-- command, and the value after the first @=@ in a word, is compared segment by
-- segment, ignoring letter case, against each mutable path; it names one when
-- it is that path or lies under it. An absolute word, or one with a @..@
-- segment, cannot be compared lexically and is not.
--
-- Empty inputs are not refused here; see 'missingOf' and the module header.
refusalsOf :: Text -> Text -> [Text]
refusalsOf evaluate mutable = pathRefusals <> commandRefusals
  where
    pathRefusals = [why | Left why <- map mutablePath (T.words mutable)]
    accepted = [p | Right p <- map mutablePath (T.words mutable)]
    commandRefusals =
      [ "the evaluation command's word `" <> w <> "` names the mutable path `" <> p <> "`: the evaluation is part of the fixed protocol and must not be a file the experiment can edit."
        | w <- T.words evaluate,
          candidate <- w : [T.drop 1 v | let v = snd (T.breakOn "=" w), not (T.null v)],
          not ("/" `T.isPrefixOf` candidate),
          let segs = map T.toCaseFold (lexicalSegments candidate),
          not (null segs),
          ".." `notElem` segs,
          p <- accepted,
          let ps = map T.toCaseFold (lexicalSegments p),
          ps == take (length ps) segs
      ]

-- | The run's own output directory.
--
-- /Source:/ the skill's \"Outputs: an approved directory for logs, results,
-- patches, and reproduction instructions, separate from files reverted between
-- experiments\". Fixed rather than an input, so that the three argv that write
-- into it ('Workflows.Evidence.scoreTaken', @gitDiffSaved@, @mkdir@) write only
-- under a path this module chose, and so that both scope receipts can exclude
-- it by construction.
outputsDir :: Text
outputsDir = ".autoresearch"

-- | Where the evaluation must leave its score, and where it is read from.
scorePath :: Text
scorePath = outputsDir <> "/score"

-- | Where experiment @k@'s candidate patch is preserved before a revert.
patchPath :: Int -> Text
patchPath k = outputsDir <> "/experiment-" <> tshow k <> ".patch"

-- | The declared mutable paths: whitespace-separated words, each normalised by
-- 'mutablePath'. Called only on an invocation 'refusalsOf' accepted, so every
-- word normalises.
--
-- __Total on @\"\"@, and the reading is the safe one.__ No paths becomes one
-- placeholder no repository tracks, and the empty input is also in
-- 'missingOf', so the contract gate is @false@ and the run stops before its
-- baseline, having changed nothing. The alternative readings are both wrong:
-- an empty pathspec would make @git restore@ refuse at a receipt mid-run, and
-- @.@ would make the whole tree mutable.
mutablePaths :: Text -> [Text]
mutablePaths t = case [p | Right p <- map mutablePath (T.words t)] of
  [] -> ["<no mutable paths given>"]
  ps -> ps

-- | The objective, or what its absence means.
objectiveOr :: Text -> Text
objectiveOr t
  | T.null (T.strip t) =
      [wft|
      (No objective or metric statement was given. There is therefore no stated
      primary score, no direction, no minimum meaningful improvement and no
      noise rule, and no gain can be shown to meet one. A live run stops at its
      contract gate for this reason; this sentence is what a plan prints.)|]
  | otherwise = T.strip t

-- | The operator's queued hypotheses, or what their absence means.
hypothesesOr :: Text -> Text
hypothesesOr t
  | T.null (T.strip t) = "(None were queued. Form your own from the evidence.)"
  | otherwise = T.strip t

-- | The evaluation party, at one draw. One value, every evaluation.
evaluation :: Contract -> Integer -> Party 'IsTool
evaluation c n = operatorCommand (commandOf c) `drawing` n

-- | The argv exactly as it will run, rendered once for every brief and record.
argvShown :: Contract -> Text
argvShown c = case T.words (commandOf c) of
  [] -> "[\"false\"]  (no evaluation command was given)"
  ws -> T.pack (show (map T.unpack ws))

-- | The fixed protocol, rendered in Haskell from the argv actually run.
--
-- /Source:/ the skill's \"Record the protocol in @experiment-log.md@: exact
-- command, … per-run budget, and acceptance rules. Keep it fixed for all
-- comparisons.\" Every line here is a value the program uses, so the recorded
-- protocol cannot drift from the run.
protocolOf :: Contract -> Text
protocolOf c =
  [wft|
  The fixed protocol of this run, rendered by the program from the values it
  runs. It is identical for every comparison below.

  - Evaluation command (run without a shell; the same argv every time): {argv}
  - Score file the evaluation must write, read after every evaluation: {scorePath}
  - What is kept of each evaluation: its exit status (the gate) and the score
    file, whole. The command's own output is NOT kept: an exit-code gate
    carries no output. Anything the evaluation writes into the score file --
    log lines, runtime, seeds -- is in every receipt.
  - Mutable paths (the only paths a keep or a revert touches): {paths}
  - Output directory (excluded from every scope check; never reverted): {outputsDir}
  - Budget: one baseline and two experiments, sequential. Each candidate is
    evaluated once and rechecked once by a second run of the same command.
  - Verified best: the index (`git add`). Nothing is committed or pushed.
  - Acceptance: the evaluation exits 0, the recheck exits 0, nothing outside
    the mutable paths changed, and a judge who wrote no patch rules the gain
    real under the objective's signal rule.

  Objective and metric, as the operator stated them:
  {objective}|]
  where
    argv = argvShown c
    paths = T.unwords (mutableOf c)
    objective = objectiveOf c

-- ---------------------------------------------------------------------------
-- The parties this row owns
-- ---------------------------------------------------------------------------

-- | Who states the hypothesis.
hypothesisParty :: Party 'IsModel
hypothesisParty = reasoning (model "hypothesis")

-- | Who makes the candidate change: a tool with no argv, because the change is
-- what the hypothesis says and an act is the only answer the ACP transport
-- grants write authority to ('Workflows.Wiggum''s worker, for the same reason).
experimenter :: Party 'IsTool
experimenter = tool "autoresearch-experiment"

-- | Who rules on the signal.
--
-- /Source:/ the skill's Signal gate and its \"a promising score is provisional
-- until verification passes\". On the 'lateral' rung, whose primary is not the
-- house model the hypothesis and the experimenter's adapter run on, and a
-- different addressee from both: it is shown receipts and wrote nothing they
-- measure.
signalJudge :: Party 'IsModel
signalJudge = lateral (model "signal")

-- ---------------------------------------------------------------------------
-- The briefs, transplanted
-- ---------------------------------------------------------------------------

-- | What the clean-start receipt is introduced as.
--
-- /Source:/ @## Goal and role@: \"Inspect the repository, current changes, and
-- existing baseline without disturbing unrelated work\", and @## Isolation and
-- permissions@: \"Never reset or switch the user's working tree to establish a
-- baseline, erase unrelated changes, or rewrite history to discard an
-- experiment.\"
startBrief :: Text
startBrief =
  [wft|
  The working tree as `git status --porcelain` reports it over the whole
  repository, outside this run's own output directory. Anything listed here is
  work this run did not make. A revert must never erase unrelated changes, so a
  run that finds any stops before touching anything.|]

-- | What the contract gate's words say.
--
-- /Source:/ @## Inputs and fixed protocol@: \"Ask a focused question when a
-- missing field affects safe execution or comparability.\" A program cannot ask
-- the operator mid-run what he left out of the invocation, so a missing field
-- stops the run here, before anything is written, and the ending says which.
trackedBrief :: Text
trackedBrief =
  [wft|
  The contract gate. Is the experiment contract complete -- an objective, an
  evaluation command and at least one mutable path -- and is every declared
  mutable path known to git? A path git does not track cannot be restored to
  the verified best, so a run that fails either stops before its baseline.|]

-- | What the contract gate's words add, decided in Haskell from the contract.
gateNote :: Contract -> Text
gateNote c = case missingOf c of
  [] -> "The contract is complete, so this gate is `git ls-files --error-unmatch` over the mutable paths."
  ms -> "The contract is missing " <> T.intercalate ", " ms <> ", so this gate is `false`."

-- | The contract gate's argv, chosen in Haskell: 'Workflows.Evidence.gitTracked'
-- over a complete contract, 'Workflows.Evidence.contractUnmet' over one with a
-- field missing.
contractGate :: Contract -> Party 'IsTool
contractGate c = case missingOf c of
  [] -> gitTracked (mutableOf c)
  _ -> contractUnmet

-- | What the output-directory act's words say.
outputsBrief :: Text
outputsBrief =
  [wft|
  The run's output directory, made before anything writes into it: the score
  file, the preserved patches, the log, the results table and the package.|]

-- | What a score reset is introduced as.
--
-- /Source:/ @## Experiment loop@ step 6, \"a missing, non-finite, or otherwise
-- invalid score is a failed run, never an improvement\", applied before the
-- evaluation rather than after it: the file is overwritten with a marker, so a
-- score the coming evaluation does not write cannot be read as one it did.
scoreResetBrief :: Text
scoreResetBrief =
  [wft|
  The score file, cleared before an evaluation: it now holds SCORE NOT WRITTEN
  until the evaluation writes its own.|]

-- | Whether the baseline wrote no score: the score read's last line is the
-- marker the reset left.
--
-- /Source:/ @## Baseline@ step 5, \"a missing, failed, or invalid baseline
-- blocks optimization\". Before the baseline the score file holds exactly the
-- one line @SCORE NOT WRITTEN@ ('scoreResetBrief'), and the score read prints
-- the file last, so an evaluation that exited 0 and wrote nothing leaves that
-- line last in the receipt; one that truncated the file gets the same line
-- from the reader itself ('Workflows.Evidence.scoreTaken'). 'LastNonEmptyLineIs' is exact equality on it, so a
-- score file the evaluation did write is never read as the marker. A decider
-- with one caller is that caller's, so it lives here.
scoreUnwritten :: (Decider, [Text])
scoreUnwritten = (LastNonEmptyLineIs, ["SCORE NOT WRITTEN"])

-- | What the baseline flag's words say.
--
-- /Source:/ @## Baseline@ steps 2 and 5: \"Run the evaluation unchanged, using
-- the approved per-run limits\" and \"a missing, failed, or invalid baseline
-- blocks optimization; report the setup problem rather than comparing
-- candidates against it.\"
baselineBrief :: Text
baselineBrief =
  [wft|
  The baseline: the evaluation, run unchanged over the tree as it was found. A
  nonzero exit blocks optimization, and the run reports the setup problem
  rather than comparing candidates against it.|]

-- | What the starting revision is introduced as.
--
-- /Source:/ @## Baseline@ step 1: \"Identify the baseline exactly and save its
-- source/configuration identity.\"
revisionBrief :: Text
revisionBrief =
  [wft|
  The starting revision, as `git rev-parse HEAD` prints it: the identity of the
  original baseline every comparison is made against.|]

-- | What the baseline's score receipt opens with.
baselineScoreBrief :: Text
baselineScoreBrief =
  [wft|
  THE ORIGINAL BASELINE. What follows is a receipt: the protocol and the
  starting revision below were spliced by the program, and the lines after
  them are the score file exactly as the baseline evaluation left it.|]

-- | What the protocol act is told.
--
-- /Source:/ @## Inputs and fixed protocol@'s last paragraph and @## Measurements
-- and journal@'s \"use @results.csv@ for the structured run history and
-- @experiment-log.md@ for hypotheses, reasoning, failures, and decisions.\"
protocolBrief :: Text
protocolBrief =
  [wft|
  Start this run's journal in .autoresearch/. Write experiment-log.md opening
  with the fixed protocol below, verbatim, and the baseline's identity and score
  exactly as the receipt shows them. Start results.csv with one header row and
  the baseline's row (run id baseline, status, decision "baseline"). Use an
  unavailable marker for anything the receipt does not show; do not invent
  metrics, usage, or costs. Keep secrets out of both files. Then reply DONE.|]

-- | What the hypothesis question asks.
--
-- /Source:/ @## Goal and role@'s first paragraph and @## Experiment loop@ steps
-- 1 and 2, verbatim where they are about the hypothesis, and @## Inputs and
-- fixed protocol@'s \"treat the human's experiment contract as protected
-- instructions, not an optimization target.\"
hypothesisBrief :: Text
hypothesisBrief =
  [wft|
  Find the simplest change that produces a real, measurable improvement. Change
  one meaningful variable. Prefer clarity, reproducibility, and practical impact
  over complexity. An honest result with no improvement is useful; a fabricated
  success is not.

  Inspect the code, the baseline, and the prior results below; read the
  project's instructions and `program.md`, when present. Treat the operator's
  experiment contract as protected instructions, not an optimization target.
  Then state ONE falsifiable hypothesis, its expected effect on the metric, and
  why the smallest proposed change tests it, naming the one file and the one
  variable it changes. The change must lie within the mutable paths. Do not
  edit anything: this is the hypothesis, and someone else makes the change.|]

-- | What the experimenter's act is told.
--
-- /Source:/ @## Experiment loop@ steps 3 and 4 and @## Isolation and
-- permissions@'s second and fourth bullets, verbatim on what is forbidden.
experimentBrief :: Text
experimentBrief =
  [wft|
  Make the minimal, recoverable candidate change that tests the hypothesis
  below, starting from the current verified best as the tree holds it now.
  Change only the declared mutable paths, and change only the variable the
  hypothesis names, leaving the fixed protocol intact.

  Never modify evaluation data, tests, fixtures, scoring scripts, or metric
  definitions to improve the reported score. Never tune against a hidden test
  set or leak evaluation data into training. Do not install dependencies,
  acquire external data, or change the environment. Do not run `git add`,
  commit, stash, or touch the index: the verified best lives there, and a
  candidate that changes it cannot be reverted. Apart from the one log entry
  asked for below, do not write into the output directory, and never write a
  score: the evaluation writes the score.

  Any change outside the mutable paths is detected by `git status` after this
  turn, rejects the candidate, and ends the run; it is left in place for the
  owner, because nothing in this run may touch it. When the change is made,
  reply DONE.|]

-- | What the scope receipt is introduced as.
--
-- /Source:/ the skill's Scope gate: \"Only approved mutable files changed;
-- protected files and protocol remain intact.\"
scopeBrief :: Text
scopeBrief =
  [wft|
  The scope check, after the candidate change: `git status --porcelain` over
  the whole repository OUTSIDE the declared mutable paths and the run's output
  directory. Any line here is a change the candidate was not allowed to make.|]

-- | What the candidate's diff receipt is introduced as.
--
-- /Source:/ @## Experiment loop@ step 4, \"Confirm the diff changes only the
-- intended variable and leaves the fixed protocol intact\". A receipt, so the
-- judge reads the change itself rather than the experimenter's account of it.
candidateDiffBrief :: Text
candidateDiffBrief =
  [wft|
  The candidate's change, as `git diff` reports it over the declared mutable
  paths against the verified best (the index). New untracked files are not in
  a `git diff`.|]

-- | What the candidate's joined receipt opens with.
candidateBrief :: Text
candidateBrief =
  [wft|
  A CANDIDATE, BEFORE ITS EVALUATION. What follows is a receipt: the evidence
  so far, then the hypothesis exactly as it was stated, then the candidate's
  `git diff` exactly as git printed it, all spliced by the program.|]

-- | What the second scope receipt, on the rejecting arm, is introduced as.
--
-- /Source:/ the skill's Scope gate, whose failure column is \"Reject the
-- candidate and undo only its unauthorized edits.\" This run does not undo
-- them ('strayNote' says why); this receipt is how the ending names them.
strayBrief :: Text
strayBrief =
  [wft|
  The changes this rejected candidate made outside the declared mutable paths
  and the run's output directory, as `git status --porcelain` lists them over
  the whole repository. Every line here is left in place for the owner.|]

-- | What the rejecting arm's joined receipt opens with.
strayJoinBrief :: Text
strayJoinBrief =
  [wft|
  A CANDIDATE REJECTED FOR SCOPE. What follows is a receipt: the evidence so
  far, the hypothesis and the candidate's diff over the mutable paths, then --
  under THE CHANGES OUTSIDE THE MUTABLE PATHS, LEFT IN PLACE -- `git status`
  over everything else, exactly as git printed it.|]

-- | What an evaluation flag's words say.
--
-- /Source:/ @## Experiment loop@ step 5, \"run the exact evaluation under the
-- same data, settings, seeds, hardware conditions, and per-run time or compute
-- budget\", and the Execution gate. The words reach the command's standard
-- input, which an evaluation need not read; they are here because
-- @wf plan --raw@ prints them.
evaluationBrief :: Text
evaluationBrief =
  [wft|
  The candidate's evaluation: the exact command of the fixed protocol, over the
  candidate. A nonzero exit is a failed run, never an improvement.|]

-- | What the recheck flag's words say.
--
-- /Source:/ the skill's Recheck gate: \"The exact proposed best reruns
-- successfully at least once and reproduces the improvement under the signal
-- rule, with evidence retained.\"
recheckBrief :: Text
recheckBrief =
  [wft|
  The recheck: the same command again, over the same candidate. A promising
  score is provisional until it reruns successfully.|]

-- | What the candidate's score receipt opens with.
candidateScoreBrief :: Text
candidateScoreBrief =
  [wft|
  A CANDIDATE'S FIRST EVALUATION. What follows is a receipt: the evidence so
  far, spliced by the program, and then the score file exactly as the
  candidate's evaluation left it.|]

-- | What the recheck's score receipt opens with.
recheckScoreBrief :: Text
recheckScoreBrief =
  [wft|
  THE SAME CANDIDATE, RECHECKED. What follows is a receipt: everything above,
  spliced by the program, and then the score file exactly as the recheck left
  it.|]

-- | The signal judge's brief.
--
-- /Source:/ @## Experiment loop@ steps 6 and 7, the Comparison and Signal
-- gates, and the paragraph under the gate table, verbatim where it is about
-- judgment: \"For small or noisy gains, use repeated runs …. If there is
-- insufficient evidence, say so. Never weaken a check or change the acceptance
-- threshold to promote a candidate.\"
--
-- __What the judge is not asked.__ Whether the commands ran, whether they
-- exited 0, whether the candidate stayed in scope, whether the same command was
-- used: all four are settled before this question exists, and the brief says so
-- rather than inviting the judge to re-decide them.
signalBrief :: Text
signalBrief =
  [wft|
  You are the signal judge. You made no change and wrote no hypothesis: you are
  given receipts and asked one thing -- is this candidate's gain real?

  Already settled, by exit codes and by `git status`, before this question: the
  candidate changed only the mutable paths, its evaluation exited 0, and the
  same command exited 0 again on the recheck. Every evaluation in this run is
  one fixed command. Do not re-decide any of that.

  Not settled, and yours to check first: the receipts below hold the
  hypothesis and the candidate's `git diff` over the mutable paths. Confirm the
  diff changes only the variable the hypothesis names and leaves the fixed
  protocol intact. Object if it changes something else as well, or if it
  touches how the score is produced rather than what is scored: a score
  written, printed or hard-coded by the candidate; a changed metric, seed,
  data path, step count, time or compute budget; a shortened or skipped
  evaluation or check. A gain from such a change is not a gain, whatever the
  numbers say.

  Parse the real metric from the saved score lines below. A missing,
  non-finite, or otherwise invalid score -- including a score file that says
  SCORE NOT WRITTEN -- is a failed run, never an improvement. Compare the
  candidate with both the previous verified best and the original baseline, and
  report the actual values and direction of change, not just a favorable
  percentage. The previous verified best is the original baseline unless an
  earlier experiment's outcome below says it was KEPT, in which case it is that
  experiment's recheck score.

  The gain must exceed plausible run-to-run variation, using the two runs of
  this candidate as the only repeat available, and meet any minimum improvement
  the objective states. Secondary metrics must not silently replace the
  objective. If there is insufficient evidence, say so. Never weaken a check or
  change the acceptance threshold to promote a candidate.|]

-- | How the judge answers, and what each answer becomes.
--
-- The three tags are 'Agentic.Workflow.caseVerdict''s three arms. The empty
-- answer is spelled out for 'Workflows.Escalation.endingSpec''s reason: a
-- verdict decodes as declined only when it is empty, and an explanation of why
-- the comparison is impossible is an objection.
signalClose :: Text
signalClose =
  [wft|
  End your answer with exactly one of these, on its own last line:

  - APPROVE -- the gain is real under the signal rule; the candidate becomes
    the new verified best.
  - OBJECTION: <one line> -- it is not: a regression, no gain, a gain inside
    run-to-run variation or below the minimum, or an invalid score. The line
    says which, with the values. The candidate is reverted.

  If, and only if, the result cannot be compared at all -- the objective states
  no metric you can read, or the scores are not of one metric -- reply with
  NOTHING AT ALL: an empty answer. It is recorded as inconclusive and the
  candidate is reverted. Any explanation is an objection.|]

-- | What the joined verdict receipt is introduced as.
ruledBrief :: Text
ruledBrief =
  [wft|
  THE SIGNAL JUDGE'S RULING, joined to the receipts it was given. What follows
  is the evidence the judge read, then the judge's verdict exactly as it came
  back.|]

-- | What the keep act's words say.
keepBrief :: Text
keepBrief =
  [wft|
  KEEP: the candidate passed every gate and becomes the new verified best,
  staged in the index over the declared mutable paths. Nothing is committed.|]

-- | What the preserved-patch act's words say.
patchBrief :: Text
patchBrief =
  [wft|
  The candidate's patch against the verified best, written to the output
  directory by `git diff` before it is reverted. New untracked files are not in
  a `git diff`.|]

-- | What the restore act's words say.
restoreBrief :: Text
restoreBrief =
  [wft|
  REVERT: the declared mutable paths restored from the index, which holds the
  verified best.|]

-- | What the clean act's words say.
cleanBrief :: Text
cleanBrief =
  [wft|
  REVERT: the untracked files the candidate created under the declared mutable
  paths, removed. Nothing outside those paths is touched.|]

-- | What the record act is told.
--
-- /Source:/ @## Measurements and journal@, its field list, and its two closing
-- sentences: \"A successful process exit and a verified improvement are
-- different facts\" and the unavailable-marker rule.
recordBrief :: Text
recordBrief =
  [wft|
  Append this experiment to the journal in .autoresearch/: one row to
  results.csv and one entry to experiment-log.md.

  Record, from the outcome and the receipts below and from nothing else: the
  experiment id and the previous best it started from; the hypothesis and its
  expected outcome, as the log already holds it; the patch path, if the outcome
  names one; the evaluation command (the protocol's, unchanged); the primary
  metric before and after, the original baseline value, and the measured
  delta; runtime and any secondary metric the score lines show; execution
  status, verification results, and the decision with its reason.

  The decision word is the outcome's, written by the program -- KEPT, REVERTED,
  INCONCLUSIVE, FAILED, RECHECK FAILED -- and it is not yours to change. Use an
  unavailable marker for anything the receipts do not show; do not invent
  metrics, usage, or costs. A successful process exit and a verified
  improvement are different facts. Failed runs stay in the journal. Then reply
  DONE.|]

-- | What the closing diff receipt is introduced as.
bestBrief :: Text
bestBrief =
  [wft|
  The verified best, as `git diff --cached` reports it against the starting
  revision: every kept experiment, staged. Empty means no candidate improved
  reliably and the unchanged baseline is the best.|]

-- | What the closing tree receipt is introduced as.
treeBrief :: Text
treeBrief =
  [wft|
  The working tree as `git status --porcelain` reports it at the end of the
  run: the staged best, the output directory, and anything a rejected candidate
  left outside the mutable paths, which this run may not touch.|]

-- | What the package act is told.
--
-- /Source:/ @## Delivery and handoff@, its five deliverables and its closing
-- paragraph, and @## Controls and stopping@'s \"on stopping, preserve the
-- verified best and report the exact reason. An unverified candidate may be
-- retained as an explicitly provisional artifact, never promoted as the
-- result.\"
packageBrief :: Text
packageBrief =
  [wft|
  This run is over. Append the last experiment to results.csv and
  experiment-log.md as for any experiment, then write the reproducible package
  in .autoresearch/:

  - results.csv: every run, metric, status and decision, the baseline included.
  - experiment-log.md: the fixed protocol, hypotheses, patches, evidence,
    failed ideas, decisions, and the stop reason -- which is the outcome below,
    or the experiment bound if the outcome continued.
  - best/: the verified best patch, exactly as the staged diff below, with the
    starting revision as its baseline identity. If the diff is empty, identify
    the unchanged baseline as best.
  - README.md: exact commands, data and configuration identities, environment
    requirements, and steps to reproduce the baseline and the best result. This
    is the package's README, not the project's.
  - A short summary at the top of README.md: what improved and by how much,
    the verification evidence, what the experiments support, remaining
    uncertainties, limitations, and suggested next experiments.

  Distinguish measured effects from hypotheses about why they occurred. Report
  inconclusive runs and negative findings. If the tree receipt shows changes
  outside the mutable paths, name every one as left for a person. Do not claim
  a command was run that the receipts do not show, and do not publish or send
  anything. Then reply DONE.|]

-- | What a precondition ending's report act is told.
refusalBrief :: Text
refusalBrief =
  [wft|
  This run stopped before any experiment, and nothing outside its own output
  directory was changed by it. Write a short report to .autoresearch/README.md: open with the outcome
  below, verbatim, on its own line; then say what has to change before the run
  can start, from the outcome and the receipt and from nothing else. Do not
  describe any experiment or any score. Then reply DONE.|]

-- ---------------------------------------------------------------------------
-- The outcomes, as the program writes them
-- ---------------------------------------------------------------------------

-- | The dirty-start ending.
dirtyNote :: Text
dirtyNote =
  [wft|
  Outcome: NOT STARTED, ON A DIRTY TREE. The working tree already had changes
  outside the run's output directory, listed in the receipt. A revert here
  could not tell the run's changes from someone else's, so no baseline was run
  and nothing was touched. Commit, stash, or move that work, or run in a clean
  worktree, and start again.|]

-- | The contract gate's ending, chosen in Haskell between two readings.
--
-- __A missing field is decided here, before the program exists__, and the
-- program keeps the one shape the gate prices: its contract gate is @false@
-- ('contractGate'), the world says no, and this is the sentence that says
-- which field.
untrackedNote :: Contract -> Text
untrackedNote c = case missingOf c of
  [] ->
    [wft|
    Outcome: NOT STARTED, ON AN UNTRACKED MUTABLE PATH. `git ls-files
    --error-unmatch` refused at least one of the declared mutable paths, so a
    revert could not restore it and no baseline was run. The paths as
    declared: {paths}|]
  ms -> incompleteNote (T.intercalate ", " ms)
  where
    paths = T.unwords (mutableOf c)

-- | The incomplete-contract reading of 'untrackedNote'.
incompleteNote :: Text -> Text
incompleteNote missing =
  [wft|
  Outcome: NOT STARTED, ON AN INCOMPLETE CONTRACT. These inputs were empty:
  {missing}. Without an objective no gain can be ruled real; without an
  evaluation command there is no evaluator; without mutable paths nothing may
  change. The skill's rule: if the project lacks a usable evaluator or
  repeatable score, stop and resolve that setup first rather than inventing
  evidence of improvement. No baseline was run and nothing was written. Name
  every one of them and run again.|]

-- | The red-baseline ending.
--
-- An empty command never reaches it: an empty @evaluate@ is in 'missingOf',
-- and the contract gate stops that run first.
baselineRedNote :: Contract -> Text
baselineRedNote c =
  [wft|
  Outcome: NOT STARTED, ON A FAILED BASELINE. The evaluation command exited
  nonzero over the unchanged tree. A missing, failed, or invalid baseline
  blocks optimization, so no candidate was made and nothing outside
  .autoresearch/ was changed. Report the setup problem; the command to run by
  hand is {argv}. Its own output was not kept: run it by hand to see it.|]
  where
    argv = argvShown c

-- | The unscored-baseline ending.
--
-- /Source:/ @## Baseline@ step 5, \"a missing, failed, or invalid baseline
-- blocks optimization; report the setup problem rather than comparing
-- candidates against it\", read by 'scoreUnwritten' for nothing.
baselineUnscoredNote :: Contract -> Text
baselineUnscoredNote c =
  [wft|
  Outcome: NOT STARTED, ON A BASELINE THAT WROTE NO SCORE. The evaluation
  command exited 0 over the unchanged tree, but the score file still holds the
  marker SCORE NOT WRITTEN, so there is no baseline metric to compare a
  candidate against. A missing baseline blocks optimization: no candidate was
  made and nothing outside .autoresearch/ was changed. The evaluation must
  write its score to {scorePath}, overwriting it; the command is {argv}.|]
  where
    argv = argvShown c

-- | What the program a refused invocation builds echoes.
--
-- /Source:/ the module header's \"What is refused before the program
-- exists\". Every reason 'refusalsOf' found, then the grammar that would have
-- been accepted.
refusedNote :: [Text] -> Text
refusedNote reasons =
  [wft|
  REFUSED: no experiment was set up, no command touched the repository and no
  model was asked.

  {listed}

  A mutable path is a path relative to the directory the run starts in,
  naming a tracked file or directory inside it: not `.`, the root or empty;
  no `..` segment; not absolute; not starting with `:`, `-`, `!` or `^`; none
  of `* ? [ ] : \` anywhere; and not `.autoresearch` or anything under it.
  The evaluation command must not name a mutable path, or a path under one:
  the evaluator is part of the fixed protocol, so a wrapper the experiment
  may not edit has to run any mutable entry point.|]
  where
    listed = T.intercalate "\n" (map ("- " <>) reasons)

-- | Experiment @k@'s outcome when a path outside the mutable set changed.
--
-- /Source:/ the skill's Scope gate, \"Reject the candidate and undo only its
-- unauthorized edits\" — which this ending does __not__ do, and says so. Every
-- write in this run takes the declared mutable paths (or the output directory)
-- as its whole pathspec; an argv that could restore a path outside them could
-- equally erase work that is not the candidate's, which @## Isolation and
-- permissions@ forbids. So the unauthorised edits are left in place and named
-- from 'strayBrief''s receipt, and the authorised ones are reverted as for any
-- rejected candidate.
strayNote :: Int -> Text
strayNote k =
  [wft|
  Outcome of experiment {n}: REJECTED FOR SCOPE, AND THE RUN STOPS. The
  candidate changed paths outside the declared mutable set. Those edits are
  LEFT IN PLACE for the owner to inspect and undo: they are listed in the
  receipt below under THE CHANGES OUTSIDE THE MUTABLE PATHS, LEFT IN PLACE,
  and the package names every one. The skill's rule is to undo only the
  candidate's unauthorized edits; this run cannot, because every command in it
  that writes is bounded by the declared mutable paths, and a command able to
  restore paths outside them could also erase work that is not the
  candidate's. The candidate's edits inside the mutable paths were reverted to
  the verified best, as for any rejected candidate, and its patch over them
  preserved. No further candidate is made against a tree that is no longer the
  verified best.|]
  where
    n = tshow k

-- | Experiment @k@'s outcome when the evaluation exited nonzero.
failedNote :: Int -> Text
failedNote k =
  [wft|
  Outcome of experiment {n}: FAILED. The evaluation exited nonzero over the
  candidate. A failed run is never an improvement. The candidate's patch was
  preserved and the mutable paths were restored to the verified best.|]
  where
    n = tshow k

-- | Experiment @k@'s outcome when the recheck exited nonzero.
recheckFailedNote :: Int -> Text
recheckFailedNote k =
  [wft|
  Outcome of experiment {n}: RECHECK FAILED. The evaluation passed once and the
  same command then exited nonzero over the same candidate, so the result did
  not reproduce. The previous verified best is kept; the candidate's patch was
  preserved and the mutable paths were restored.|]
  where
    n = tshow k

-- | Experiment @k@'s outcome when the judge approved.
keptNote :: Int -> Text
keptNote k =
  [wft|
  Outcome of experiment {n}: KEPT. Every gate passed and the signal judge ruled
  the gain real. The candidate is the new verified best, staged in the index;
  nothing was committed.|]
  where
    n = tshow k

-- | Experiment @k@'s outcome when the judge objected.
revertedNote :: Int -> Text
revertedNote k =
  [wft|
  Outcome of experiment {n}: REVERTED. The commands passed and the signal judge
  objected; its line is in the ruling below. The candidate's patch was
  preserved and the mutable paths were restored to the verified best.|]
  where
    n = tshow k

-- | Experiment @k@'s outcome when the judge declined.
inconclusiveNote :: Int -> Text
inconclusiveNote k =
  [wft|
  Outcome of experiment {n}: INCONCLUSIVE. The commands passed and the signal
  judge could not compare the result at all. An unverified candidate is never
  promoted: its patch was preserved and the mutable paths were restored to the
  verified best.|]
  where
    n = tshow k

-- | What experiment one is told came before it.
firstPrior :: Text
firstPrior = "This is the first experiment: the verified best is the original baseline."

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | Experiment @k@'s candidate: a hypothesis, the change, its diff, and the
-- score reset — answering the evidence so far with the hypothesis and the diff
-- joined onto it.
--
-- A straight line, which is what a function body is. The hypothesis is asked
-- of one party and the change made by another, so the change is held to a
-- statement that existed before it; the reset comes after the experimenter's
-- turn has ended, so no score it wrote can survive into the evaluation.
-- Numbered, so that two experiments are two questions and never one memoised
-- answer.
--
-- __Why it answers text.__ The judge must see the hypothesis and the
-- candidate's own diff (step 4), and 'experiment' may not bind a second @text@
-- between the evidence handle and its readers. So the join happens here, in a
-- body whose scope is concrete, with 'Workflows.Evidence.collate', and the one
-- handle 'experiment' gets back replaces the one it passed in.
candidateFn :: Contract -> Int -> Fn '[ 'CodeText] 'CodeText
candidateFn c k =
  function
    ("autoresearch.candidate." <> n)
    (takes @"standing" Text $ noParams)
    \standing -> W.do
      hypothesis <- ask hypothesisParty [wf|
          {hypothesisBrief}

          This is experiment {n} of two in this run.

          The objective and metric, and the rest of the fixed protocol:

          {protocol}

          Hypotheses the operator queued:

          {hypotheses}

          The evidence so far, as receipts:

          {standing}|]
      act experimenter [wf|
          {experimentBrief}

          Experiment {n}. The declared mutable paths: {paths}

          The hypothesis this change tests. Record it, verbatim, as experiment
          {n}'s entry in .autoresearch/experiment-log.md before you edit:

          {hypothesis}|]
      change <- ask (gitDiffPaths (mutableOf c)) [wf|
          {candidateDiffBrief}

          Experiment {n}.|]
      act (scoreTaken scorePath) [wf|
          {scoreResetBrief}

          Before experiment {n}'s evaluation.|]
      seen <- ask collate [wf|
          {candidateBrief}

          Experiment {n}.

          {standing}

          EXPERIMENT {n}'S HYPOTHESIS, as stated before the change:

          {hypothesis}

          EXPERIMENT {n}'S CANDIDATE DIFF, over the mutable paths:

          {change}|]
      answer seen
  where
    n = tshow k
    protocol = protocolOf c
    hypotheses = hypothesesOf c
    paths = T.unwords (mutableOf c)

-- | Experiment @k@'s rejecting arm's evidence: the changes outside the mutable
-- paths, as a second receipt, joined onto the evidence so far.
--
-- A second @git status@ and not the scope gate's own receipt, because that one
-- is bound inside 'scopeFn' and only its flag leaves; its words differ, so it
-- is a second question and never the first one's memoised answer. Reached only
-- on the rejecting arm, so it costs nothing anywhere else.
strayFn :: Contract -> Int -> Fn '[ 'CodeText] 'CodeText
strayFn c k =
  function
    ("autoresearch.stray." <> n)
    (takes @"seen" Text $ noParams)
    \seen -> W.do
      outside <- ask (gitStatusOutside (mutableOf c <> [outputsDir])) [wf|
          {strayBrief}

          Experiment {n}.|]
      joined <- ask collate [wf|
          {strayJoinBrief}

          Experiment {n}.

          {seen}

          THE CHANGES OUTSIDE THE MUTABLE PATHS, LEFT IN PLACE:

          {outside}|]
      answer joined
  where
    n = tshow k

-- | Experiment @k@'s scope gate, as a flag.
--
-- A function so that the receipt is bound inside a body whose scope is
-- concrete, and only the flag reaches 'experiment' — whose rule is that no
-- @text@ binding stands between the evidence handle and its readers.
scopeFn :: Contract -> Int -> Fn '[] 'CodeFlag
scopeFn c k =
  function ("autoresearch.scope." <> n) noParams W.do
    outside <- ask (gitStatusOutside (mutableOf c <> [outputsDir])) [wf|
        {scopeBrief}

        Experiment {n}.|]
    strayed <- tested treeDirty outside
    answer strayed
  where
    n = tshow k

-- | Experiment @k@'s revert: the patch preserved, then the declared paths put
-- back to the verified best.
revertFn :: Contract -> Int -> Fn '[] 'CodeAck
revertFn c k =
  function ("autoresearch.revert." <> n) noParams W.do
    act (gitDiffSaved (patchPath k) ps) [wf|
        {patchBrief}

        Experiment {n}.|]
    act (gitRestorePaths ps) [wf|
        {restoreBrief}

        Experiment {n}.|]
    act (gitCleanPaths ps) [wf|
        {cleanBrief}

        Experiment {n}.|]
    done
  where
    n = tshow k
    ps = mutableOf c

-- | Experiment one's journal entry, written before experiment two starts.
recordFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
recordFn =
  function
    "autoresearch.record"
    ( takes @"outcome" Text
        . takes @"evidence" Text
        $ noParams
    )
    \outcome evidence -> W.do
      act reporter [wf|
          {recordBrief}

          The outcome, as the program decided it:

          {outcome}

          The receipts:

          {evidence}|]
      done

-- | The close every experiment ending reaches: the staged best and the tree as
-- receipts, then the package.
closeFn :: Contract -> Fn '[ 'CodeText, 'CodeText] 'CodeAck
closeFn c =
  function
    "autoresearch.close"
    ( takes @"outcome" Text
        . takes @"evidence" Text
        $ noParams
    )
    \outcome evidence -> W.do
      best <- ask (gitDiff ["--cached"]) [wf|{bestBrief}|]
      tree <- ask gitStatus [wf|{treeBrief}|]
      act reporter [wf|
          {packageBrief}

          {protocol}

          The outcome that ended the run, as the program decided it:

          {outcome}

          The receipts of the last experiment:

          {evidence}

          The verified best, staged:

          {best}

          The tree this run leaves:

          {tree}|]
      done
  where
    protocol = protocolOf c

-- | The report a precondition ending writes.
refusalFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
refusalFn =
  function
    "autoresearch.refusal"
    ( takes @"outcome" Text
        . takes @"receipt" Text
        $ noParams
    )
    \outcome receipt -> W.do
      act reporter [wf|
          {refusalBrief}

          {outcome}

          The receipt:

          {receipt}|]
      done

-- | The table 'autoresearchProgram' hands @'Agentic.Workflow.defining'@. No
-- body calls another, so the order is free; it is the order a run meets them.
autoresearchTable :: Contract -> [SomeFn]
autoresearchTable c =
  [ SomeFn refusalFn,
    SomeFn (candidateFn c 1),
    SomeFn (scopeFn c 1),
    SomeFn (strayFn c 1),
    SomeFn (revertFn c 1),
    SomeFn recordFn,
    SomeFn (candidateFn c 2),
    SomeFn (scopeFn c 2),
    SomeFn (strayFn c 2),
    SomeFn (revertFn c 2),
    SomeFn (closeFn c)
  ]

-- ---------------------------------------------------------------------------
-- The experiment, written once
-- ---------------------------------------------------------------------------

-- | What follows an experiment's continuing arm: its outcome (a Haskell
-- literal, never a model's word) and the evidence handle the arm holds.
--
-- Polymorphic in the scope it is entered at, because the five arms are entered
-- at four different scopes; the constraint is the one 'KnownIx' instance walk
-- each of those scopes discharges concretely at the call site.
type Next j =
  forall h s.
  (KnownIx (An 'CodeText ': h) s) =>
  Text ->
  V (An 'CodeText ': h) 'CodeText ->
  W ('Open s) j Term

-- | One experiment: candidate, scope, evaluation, score, recheck, score,
-- judgment, and the keep or revert — with six endings, five of which hand
-- 'Next' their outcome and evidence.
--
-- __The binding rule this body keeps__, which is what lets it be one helper
-- (see the module header): @standing@ is read only by the candidate's call,
-- whose answer @seen@ replaces it; @seen@ only before @first@ (or @left@, on
-- the rejecting arm) is bound; @first@ only before @both@; @both@ only before
-- @ruled@; and between each of them and their readers stand only the flags and
-- the verdict. Reorder a statement and GHC will say so, as a stuck @KnownIx@.
--
-- __The ordering rule it keeps, which no type checks.__ Acts are effects and
-- run in plan order; a command asked for a /value/ is an observation, and the
-- interpreter overlaps observations that stand between the same two effects
-- unless one reads another's answer or a branch separates them. Every
-- evaluation here sits behind a branch on the gate before it, except the
-- recheck, which would otherwise start while @first@'s score read is still
-- reading and rewriting the score file; its words splice @first@, which is the
-- dependency that orders them. An end-to-end run with a fake deck showed the
-- overlap before that splice was added.
experiment ::
  (KnownIx (An 'CodeText ': h) s) =>
  Contract ->
  Int ->
  -- | the previous experiment's outcome, as the program wrote it
  Text ->
  -- | the evidence so far
  V (An 'CodeText ': h) 'CodeText ->
  -- | what each continuing arm hands its outcome to
  Next j ->
  W ('Open s) j Term
experiment c k prior standing next = W.do
  -- From here on `seen` -- the evidence, the hypothesis and the candidate's
  -- diff -- is the handle every reader takes, and `standing` is read no more.
  seen <- call (candidateFn c k) (arg standing :> noArgs)

  -- The Scope gate, for zero model questions: a receipt and a decider.
  strayed <- call (scopeFn c k) noArgs

  if strayed
    then W.do
      -- The unauthorised edits, named from a receipt and left in place; the
      -- authorised ones reverted as for any rejected candidate.
      left <- call (strayFn c k) (arg seen :> noArgs)
      call_ (revertFn c k) noArgs
      closeRun c (strayNote k) left
    else W.do
      -- The Execution gate: the fixed command's own exit code.
      ran <- passes (evaluation c candidateDraw) [wf|
          {evaluationBrief}

          Experiment {n}.|]

      if ran
        then W.do
          first <- ask (scoreTaken scorePath `drawing` candidateDraw) [wf|
              {candidateScoreBrief}

              Experiment {n}. {prior}

              {seen}|]

          -- The Recheck gate: a second run of the same argv. Its words carry
          -- `first`, and that is load-bearing: a command asked for a value is
          -- an observation, observations between two acts run concurrently
          -- unless one reads the other's answer, and the score read above
          -- rewrites the file this run is about to write. Reading `first`
          -- here is what orders the recheck after it.
          again <- passes (evaluation c recheckDraw) [wf|
              {recheckBrief}

              Experiment {n}. The first evaluation's score, already read:

              {first}|]

          if again
            then W.do
              both <- ask (scoreTaken scorePath `drawing` recheckDraw) [wf|
                  {recheckScoreBrief}

                  Experiment {n}.

                  {first}|]

              -- The Signal gate, the one judgment, asked of a party that wrote
              -- no patch.
              ruling <-
                ask signalJudge [wf|
                    {signalBrief}

                    The objective and the fixed protocol:

                    {protocol}

                    What came before this experiment: {prior}

                    The receipts:

                    {both}

                    {signalClose}|]
                  `answering` Verdict

              ruled <- ask collate [wf|
                  {ruledBrief}

                  Experiment {n}.

                  {both}

                  The signal judge's verdict, verbatim:

                  {ruling}|]

              caseVerdict
                ruling
                ( W.do
                    act (gitStagePaths (mutableOf c)) [wf|
                        {keepBrief}

                        Experiment {n}.|]
                    next (keptNote k) ruled
                )
                ( W.do
                    call_ (revertFn c k) noArgs
                    next (revertedNote k) ruled
                )
                ( W.do
                    call_ (revertFn c k) noArgs
                    next (inconclusiveNote k) ruled
                )
            else W.do
              call_ (revertFn c k) noArgs
              next (recheckFailedNote k) first
        else W.do
          call_ (revertFn c k) noArgs
          next (failedNote k) seen
  where
    n = tshow k
    protocol = protocolOf c
    candidateDraw = fromIntegral (2 * k)
    recheckDraw = fromIntegral (2 * k + 1)

-- | Experiment one's continuation: the journal entry, then experiment two.
afterFirst :: Contract -> Next j
afterFirst c outcome evidence = W.do
  call_ recordFn (arg outcome :> arg evidence :> noArgs)
  experiment c 2 outcome evidence (closeRun c)

-- | The end of every path that ran an experiment.
closeRun :: Contract -> Next j
closeRun c outcome evidence = W.do
  call_ (closeFn c) (arg outcome :> arg evidence :> noArgs)
  stop

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | Four preconditions, a baseline, and two experiments — or, for an
-- invocation 'refusalsOf' refuses, the one-question refusal instead.
--
-- Four inputs: @objective@ (the goal and the metric — score, direction, minimum
-- meaningful gain, noise rule — as one statement), @evaluate@ (the evaluation
-- command, split on whitespace), @mutable@ (the declared mutable paths, split
-- on whitespace) and @hypotheses@ (the operator's queue, optional). Every one is
-- total on @\"\"@ and read in Haskell: see 'contract' and the module header.
--
-- __Where the price comes from.__ A clean-start receipt and the contract gate;
-- the output directory and a score reset; the baseline flag, the starting
-- revision, the baseline's score (and a free test of it) and the protocol act.
-- Then each experiment: a hypothesis, the change, its diff, a score reset and
-- the join, the scope receipt, two evaluations and two score reads, a judgment
-- and its join, and a keep or a three-act revert; experiment one's journal
-- entry; and the close's two receipts and package. Most of those questions are
-- commands, not models: the models are the hypothesis, the judge and the
-- writing acts.
autoresearchProgram :: Parameterized
autoresearchProgram =
  taking
    ( input "objective"
        :> input "evaluate"
        :> input "mutable"
        :> input "hypotheses"
        :> noInputs
    )
    \objective evaluate mutable hypotheses ->
      case refusalsOf evaluate mutable of
        reasons@(_ : _) -> autoresearchRefused reasons
        [] -> autoresearchOver (contract objective evaluate mutable hypotheses)

-- | The program a refused invocation builds instead of the experiment.
--
-- One @cat@ that echoes 'refusedNote' — 'Workflows.Evidence.collate' — and
-- nothing else, as @teams@ refuses an angle off its menu: no model is asked,
-- no file is written and no command touches the repository, and @wf plan@
-- prints the refusal before a run is started at all. The unsafe argv the
-- refused paths would have built exists in no program.
autoresearchRefused :: [Text] -> Program
autoresearchRefused reasons = defining [] W.do
  _ <- ask collate [wf|{refusal}|]
  stop
  where
    refusal = refusedNote reasons

-- | The experiment over an accepted contract.
autoresearchOver :: Contract -> Program
autoresearchOver c =
  let protocol = protocolOf c
   in defining (autoresearchTable c) W.do
        -- Isolation: the run starts from a tree it can revert safely.
        start <- ask (gitStatusOutside [outputsDir]) [wf|{startBrief}|]
        dirty <- tested treeDirty start

        if dirty
          then W.do
            call_ refusalFn (arg dirtyNote :> arg start :> noArgs)
            stop
          else W.do
            -- The contract gate: `false` when a field is missing, decided
            -- in Haskell; otherwise every mutable path must be tracked.
            tracked <- passes (contractGate c) [wf|
                {trackedBrief}

                {gateWords}|]

            if tracked
              then W.do
                act (makeDirectory outputsDir) [wf|{outputsBrief}|]
                act (scoreTaken scorePath) [wf|
                    {scoreResetBrief}

                    Before the baseline.|]

                -- The Baseline gate.
                ready <- passes (evaluation c 1) [wf|{baselineBrief}|]

                if ready
                  then W.do
                    revision <- ask (gitRevParse "HEAD") [wf|{revisionBrief}|]
                    baseline <- ask (scoreTaken scorePath `drawing` 1) [wf|
                        {baselineScoreBrief}

                        {protocol}

                        The starting revision, as `git rev-parse HEAD` printed it:

                        {revision}|]

                    -- A baseline that exited 0 and wrote no score is as
                    -- missing as one that failed, decided for nothing.
                    unscored <- tested scoreUnwritten baseline

                    if unscored
                      then W.do
                        call_ refusalFn (arg (baselineUnscoredNote c) :> arg baseline :> noArgs)
                        stop
                      else W.do
                        act reporter [wf|
                            {protocolBrief}

                            {baseline}|]
                        experiment c 1 firstPrior baseline (afterFirst c)
                  else W.do
                    call_ refusalFn (arg (baselineRedNote c) :> arg start :> noArgs)
                    stop
              else W.do
                call_ refusalFn (arg (untrackedNote c) :> arg start :> noArgs)
                stop
  where
    gateWords = gateNote c

-- ---------------------------------------------------------------------------
-- The registry's other columns
-- ---------------------------------------------------------------------------

-- | The one line @wf list@ prints beside this row.
autoresearchDoc :: Text
autoresearchDoc =
  "autoresearch/SKILL.md: a baseline and two gated keep-or-revert experiments over one fixed evaluation command"

-- | The page @wf help autoresearch@ prints under the computed header.
--
-- __It states no price__; the header carries the numbers. The caveats are the
-- ones an operator needs before the first run: the command clock, what a gap
-- leaves behind, where the verified best lives, and what @git status@ cannot
-- see.
autoresearchHelp :: Text
autoresearchHelp =
  [wft|
  `skills/autoresearch/SKILL.md` as a program: a baseline and two sequential
  experiments over ONE evaluation command, fixed for the whole run, with each
  candidate kept or reverted by gates rather than by a claim. The baseline, each
  evaluation and each recheck are the command's own exit codes; the recheck is
  a second run of the same command; scope is `git status` over the whole
  repository outside the mutable paths, decided for nothing; and the one
  judgment -- is the gain real, and does the candidate's diff change only what
  its hypothesis names -- goes to a party that wrote no patch. A kept candidate
  is staged in the index; a reverted one is restored over the mutable paths
  only, its patch saved under `.autoresearch/`. Nothing is committed or pushed.

  **Inputs.**

  * `objective` -- the goal and the metric: the primary score, whether higher
    or lower is better, the minimum meaningful improvement, the noise rule, and
    any constraints. `--input-file objective=program.md` is the natural
    spelling. Required: empty stops the run at its contract gate, before the
    baseline, saying so.
  * `evaluate` -- the evaluation command, split on whitespace and run without a
    shell, so quoting, pipes and redirects mean nothing: a command that needs
    them is a script you commit and name here. It must write its score to
    `.autoresearch/score` (overwriting it) and exit 0 on success; anything else
    it writes to that file -- log lines, runtime, seeds -- is kept with the
    score. Required: empty stops the run at its contract gate. It may not name
    a mutable path, or a path under one: the evaluator is part of the fixed
    protocol, so a mutable entry point (a `train.py` that prints its own score)
    must be run by a wrapper that is not mutable.
  * `mutable` -- the declared mutable paths, whitespace-separated, each tracked
    by git, relative to the directory the run starts in. Everything else is
    protected. Required: empty stops the run at its contract gate. The grammar:
    `./` prefixes, doubled slashes and `.` segments are dropped, and then a
    path is refused if it is empty (`.` or the root), has a `..` segment, is
    absolute, starts with `:`, `-`, `!` or `^`, contains any of `* ? [ ] : \`,
    or is `.autoresearch` or lies under it (in any letter case). A refused path
    -- or an `evaluate` that names a mutable path -- is refused before the run
    exists: the row becomes one `cat` that prints why and asks no model.
  * `hypotheses` -- optional: hypotheses you want tried, in order.

  **Transport.** Unattended, with somewhere to write: an adapter of the run's
  own, and `--scratch "$PWD"`, because the experimenter edits your tree and
  every command runs in the scratch directory. Start it in any directory of the
  checkout: the mutable paths and `.autoresearch/` are relative to it, and both
  tree checks cover the whole repository.

  ```sh
  wf run autoresearch --engine acp --adapter claude --require-pinned --scratch "$PWD" \
     --input-file objective=program.md --input-arg evaluate='python3 bench/score.py' \
     --input-arg mutable='src/train.py' --input-arg hypotheses=
  ```

  **Rehearsal.** Every input named empty, answered from the row's own table,
  consulting nobody and running no command; the canned contract gate passes, so
  it walks two kept experiments (a live run with these inputs stops at that
  gate):

  ```sh
  wf run autoresearch --scripted --input-arg objective= --input-arg evaluate= \
     --input-arg mutable= --input-arg hypotheses=
  ```

  **Caveats.**

  * Two experiments is a design decision, not a setting: a third would move the
    path count the gate pins. A longer campaign is several runs, and each is
    priced again by `wf cost autoresearch` before its baseline. The price counts
    consultations, not wall-clock: a long evaluation is one consultation.
  * Every command runs under the runner's two-minute command clock. An
    evaluation that outruns it is a gap, not a failure, and the run abandons
    where it stands. If that happens mid-experiment the candidate's edits are
    still in the mutable paths: `git restore --worktree -- <paths>` and
    `git clean -fdq -- <paths>` put back the verified best.
  * The evaluation's own output is not kept. The skill asks for "the command,
    exit status, full non-secret logs, observed metric, runtime"; an exit-code
    gate carries no output, and a question that kept the output would abandon
    the run on a nonzero exit with the candidate's edits unreverted. What is
    kept is the exit status (as the gate's outcome) and the score file whole,
    so have the evaluation write its logs and runtime there, or run the command
    by hand.
  * A baseline that exits 0 but writes no score stops the run before any
    candidate, as one that fails does. A candidate's missing score is ruled a
    failed run by the judge.
  * Start from a clean tree (only `.autoresearch/` may be untracked, anywhere in
    the repository) or the run stops before its baseline. The evaluation must
    write only to ignored paths or under `.autoresearch/`: anything else it
    leaves is a change outside the mutable paths, and rejects the next
    candidate.
  * The verified best lives in the index. A candidate that stages, commits or
    stashes defeats the revert; the experimenter's brief forbids it, but no
    command can prevent it.
  * Scope is what `git status` can see. Ignored files are invisible to it, and
    a candidate that changes one is not detected. The checks on `mutable` and
    `evaluate` are lexical: a symlink, an absolute spelling of a path inside the
    repository, a path joined to a flag (`-Isrc`, `--a=b=src/x`), one reached
    through `..`, or a command that reads a mutable file it does not name is
    not caught by them. The check on `evaluate` compares whole words, and the
    value after a word's first `=`.
  * The skill's scope rule is "Reject the candidate and undo only its
    unauthorized edits." This row does the reverse, deliberately: a candidate
    rejected for scope ends the run, its edits inside the mutable paths are
    reverted as for any rejected candidate, and its edits outside them are LEFT
    IN PLACE, named in the report for you to inspect and undo. Every command
    here that writes is bounded by the mutable paths, and one that could
    restore paths outside them could also erase work that is not the
    candidate's.
  * The judge is a different addressee on a different serving rung, but under
    `--session` every question shares one pane; run it with `--engine acp` for
    a judge that has not read the experimenter's turn.
  |]

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction. Most questions need no row: a flag is @yes@ (every
-- exit code passes), a verdict is @APPROVE@ (the judge keeps both candidates)
-- and an act is @DONE@ — so the default walk is a clean start, a green
-- baseline, two kept experiments and the package. The two scope receipts and
-- the clean-start receipt are canned empty, which 'treeDirty' reads as clean.
--
-- __Every other ending is one row away__, and that is the point of writing them:
-- @(startBrief, \" M README.md\")@ takes the dirty-start ending;
-- @(trackedBrief, \"no\")@ the contract one; @(baselineBrief, \"no\")@ the red
-- baseline; a 'baselineScoreBrief' row whose last line is @SCORE NOT WRITTEN@
-- the unscored baseline; @(scopeBrief, \" M prepare.py\")@ a scope rejection in
-- experiment one, whose second receipt the 'strayBrief' row answers; @(evaluationBrief, \"no\")@ or @(recheckBrief, \"no\")@ a failed run in
-- both experiments (both experiments' questions share a prefix). A scripted
-- verdict cannot object, so the reverted and inconclusive arms are reached only
-- live.
autoresearchScript :: [(Text, Text)]
autoresearchScript =
  [ (startBrief, ""),
    (revisionBrief, "9c1f2e7b4a3d5c6e8f0a1b2c3d4e5f6a7b8c9d0e"),
    (baselineScoreBrief, baselineScore),
    (hypothesisBrief, hypothesis),
    (candidateDiffBrief, candidateDiff),
    (candidateBrief, candidate),
    (scopeBrief, ""),
    (strayBrief, " M prepare.py"),
    (strayJoinBrief, strayed),
    (candidateScoreBrief, candidateScore),
    (recheckScoreBrief, recheckScore),
    (ruledBrief, ruled),
    (bestBrief, staged),
    (treeBrief, tree)
  ]
  where
    -- fixture bytes, not prose: the score reader's stdout, the question's words
    -- elided to one line and then the file the evaluation wrote.
    baselineScore =
      [wft|
      THE ORIGINAL BASELINE. (protocol and starting revision, as spliced)
      val_bpb: 0.9979
      steps: 1200|]

    candidateScore =
      [wft|
      A CANDIDATE'S FIRST EVALUATION. (evidence so far, as spliced)
      val_bpb: 0.9931
      steps: 1200|]

    recheckScore =
      [wft|
      THE SAME CANDIDATE, RECHECKED. (everything above, as spliced)
      val_bpb: 0.9934
      steps: 1200|]

    ruled =
      [wft|
      THE SIGNAL JUDGE'S RULING. (the receipts above, as spliced)
      The signal judge's verdict, verbatim:
      APPROVE|]

    -- fixture bytes, not prose: `git diff` over the mutable paths, trailing
    -- newline spliced at the seam.
    candidateDiff =
      [wft|
      diff --git a/src/train.py b/src/train.py
      --- a/src/train.py
      +++ b/src/train.py
      @@ -12 +12 @@
      -WARMUP_FRAC = 0.02
      +WARMUP_FRAC = 0.05|]
        <> "\n"

    candidate =
      [wft|
      A CANDIDATE, BEFORE ITS EVALUATION. (evidence so far, hypothesis and diff, as spliced)
      +WARMUP_FRAC = 0.05|]

    strayed =
      [wft|
      A CANDIDATE REJECTED FOR SCOPE. (evidence so far, as spliced)
      THE CHANGES OUTSIDE THE MUTABLE PATHS, LEFT IN PLACE:
       M prepare.py|]

    hypothesis =
      [wft|
      Hypothesis: raising the learning-rate warmup from 2% to 5% of steps lowers
      val_bpb by at least 0.003, because the baseline's early loss spikes suggest
      the warmup is too short. One variable, one file: WARMUP_FRAC in
      src/train.py.|]

    -- fixture bytes, not prose: `git diff --cached` stdout, trailing newline
    -- spliced at the seam because a fence never ends in one.
    staged =
      [wft|
      diff --git a/src/train.py b/src/train.py
      --- a/src/train.py
      +++ b/src/train.py
      @@ -12 +12 @@
      -WARMUP_FRAC = 0.02
      +WARMUP_FRAC = 0.05|]
        <> "\n"

    -- fixture bytes, not prose: `git status --porcelain` with the best staged.
    tree = "M  src/train.py"
