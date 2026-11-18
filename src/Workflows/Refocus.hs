-- |
-- Module      : Workflows.Refocus
-- Description : One clock-backed check of ongoing work against its frozen goal.
--
-- /Source:/ @skills\/refocus\/SKILL.md@, \"When to check\", \"The check\" and
-- \"Boundaries\". A call is one checkpoint. Long-turn timing belongs to the
-- acting agent; this finite program starts no scheduler and interrupts no opaque
-- tool call.
--
-- __What the skill asks that a program cannot do, said rather than implied.__
-- The skill's clock runs across a whole session: the check is due \"at least
-- once every 60 minutes of wall-clock time during active work\", an overdue one
-- is run at once, and the timestamps persist in a handoff that outlives the
-- session. A @wf@ run is one bounded program, so what it can do is read a clock
-- receipt at each checkpoint it is called at (before each Wiggum work round) and
-- tell the acting agent the rest — which is 'refocusCadence'. Whether a long turn
-- actually checks on time is that agent's to keep, and the help says so under
-- Caveats.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Refocus
  ( refocusFn,
    refocusProgram,
    refocusDoc,
    refocusHelp,
    refocusScript,
    refocusCadence,
    refocusExample,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import Workflows.Prelude
import Prelude

-- | /Source:/ @skills\/refocus\/SKILL.md@, \"When to check\" (every bullet),
-- step 5 of \"The check\", and \"Boundaries\", closely transcribed. Shared with
-- Wiggum's acting prompts; the caller owns the durable task state.
refocusCadence :: Text
refocusCadence =
  [wft|
  Keep refocusing throughout active work, including long turns: at least once
  every 60 minutes of wall-clock time during active work, sooner when work
  branches into an unplanned investigation, repeated retries, or optional
  polish, and whenever the user asks you to refocus. Compare the full goal,
  latest user corrections and completion criteria with current work, drop
  detours, and choose the shortest sound required next step. Preserve required
  dependencies, fixes, tests and verification. Do not lower the goal or discard
  work to finish sooner.

  Read the current time from a clock, and persist the last completed check and
  the next deadline as timestamps in the existing task state or handoff, with
  the check time, goal, scope correction and next step; the next deadline is no
  later than 60 minutes after the check. Give a brief progress update if the
  plan changes. Never estimate elapsed time from turns or token counts. The
  clock governs this check; Git cadence stays anchored to work units.

  Before advancing work in each step, compare the clock with the recorded
  deadline; if the check is due, run it first. Check the clock at work-unit
  boundaries and before and after long tool calls or waits. Use bounded waits
  so a running build or test does not postpone the check until it finishes --
  start a long build or test in the background, or cap each wait at the time
  left before the deadline. Do not cancel useful work just to refocus. If you
  find a check overdue, run it at once and note the lateness in the checkpoint.

  On resume or after compaction, re-read these instructions and the recorded
  state, including the last checkpoint, and refocus before any new work. If a
  timestamp is missing or no clock is available, refocus immediately and at
  every work-unit boundary until timing is available, and never claim the
  hourly deadline was verified without clock evidence.

  Refocusing does not require renewed permission for already authorized work,
  and it relaxes no boundary: preserve the user's stop requests, which override
  any loop, and the active workflow's approval boundaries, such as Wiggum's
  human gate on pushes, submits, and destructive or irreversible actions.|]

-- | /Source:/ @skills\/refocus\/SKILL.md@, "When to check", clock clause.
clockBrief :: Text
clockBrief = "Read the current UTC time for this focus checkpoint."

-- | /Source:/ @skills\/refocus\/SKILL.md@, \"The check\", steps 1-5, and
-- \"When to check\"'s overdue rule.
--
-- __Two of the skill's verbs become words in the record__, because this is an
-- assessment asked at @text@ and has no authority to write. Step 3's \"record
-- useful unrelated findings briefly in the existing tracker (with @obr@, as an
-- issue linked discovered-from)\" becomes a line naming each one /as/ such an
-- issue, for the acting agent to record; and step 4's \"state the specific
-- blocker and ask\" becomes naming the blocker, since asking is the caller's
-- (under Wiggum, the stop-and-escalate resource's).
focusBrief :: Text
focusBrief =
  [wft|
  Refocus the current work against the full frozen goal and completion criteria.
  Re-read the supplied plan and standing account, including the user's latest
  corrections, and preserve the full requested outcome. Which unmet requirement
  does the current action satisfy or unblock? Identify unrelated cleanup,
  speculative features, widening inquiries, repeated checks without new
  evidence, and polish beyond the requested result. Stop pursuing detours that
  satisfy or unblock no requirement. Keep required dependencies, fixes and
  verification in scope; do not discard work or lower completion criteria.
  Name each useful unrelated finding in one line, as an issue to record in the
  existing tracker (with obr, linked discovered-from the work), and do not let
  it grow into another task.

  Return only a few lines: check time from the clock receipt, the goal, any
  scope correction, the shortest sound next step toward an unmet requirement,
  and a next deadline no later than 60 minutes from that receipt. If the
  standing shows a previous deadline that the clock receipt has passed, the
  check was overdue: say so and by how much. If every requirement has
  evidence, say finish; do not invent verification. If progress needs a user
  decision, state the specific blocker; under Wiggum it is escalated as the
  stop-and-escalate rules direct. Preserve approvals and stop requests; do not
  seek renewed permission for authorized work. This is an assessment: do not
  edit files, update trackers, commit, or ask the user questions. The caller
  carries this record forward. Missing timing evidence must be named, never
  replaced with an estimate. If no goal was supplied, report that omission
  rather than inventing one.|]

-- | A clock receipt followed by one judgment, returned for another workflow.
-- The request includes the checkpoint context: observations are memoized by
-- question, so the two Wiggum rounds must not ask one context-free clock question.
refocusFn :: Fn '[ 'CodeText, 'CodeText] 'CodeText
refocusFn =
  function
    "refocus.check"
    ( takes @"plan" Text
        . takes @"standing" Text
        $ noParams
    )
    \plan standing -> W.do
      checkedAt <- ask utcNow [wf|
          {clockBrief}

          Frozen plan for this checkpoint:
          {plan}

          Current standing and previous checkpoint:
          {standing}|]
      assessment <- ask (reasoning (model "refocus")) [wf|
          {focusBrief}

          Clock receipt:
          {checkedAt}

          Frozen plan:
          {plan}

          Current standing and latest user corrections:
          {standing}|]
      answer assessment

-- | The standalone row returns the same assessment Wiggum receives.
refocusProgram :: ParameterizedOf 'CodeText
refocusProgram =
  taking (input "plan" :> input "standing" :> noInputs) \plan standing ->
    defining [SomeFn refocusFn] W.do
      assessment <- call refocusFn (arg plan :> arg standing :> noArgs)
      answer assessment

refocusDoc :: Text
refocusDoc = "check goal alignment against a clock receipt and choose the next required step"

refocusScript :: [(Text, Text)]
refocusScript =
  [ (clockBrief, "2026-09-09T12:00:00Z"),
    (focusBrief, refocusExample)
  ]

-- | The same checkpoint carried by the standalone and Wiggum rehearsals.
refocusExample :: Text
refocusExample =
  [wft|
  Checked: 2026-09-09T12:00:00Z; next deadline: 2026-09-09T13:00:00Z.
  Goal: complete the frozen plan with its required verification.
  Scope correction: stop unrelated polish; preserve required fixes and tests.
  Next step: finish the next unmet requirement, respecting existing approvals.|]

refocusHelp :: Text
refocusHelp =
  [wft|
  One focus checkpoint from `skills/refocus/SKILL.md`: read a UTC clock receipt,
  assess current work against the full goal, and return a brief typed text record
  with the next required step and deadline. The caller preserves that record.

  **Inputs.** `plan` is the frozen goal, accepted plan and completion criteria.
  `standing` is current progress, recent work, latest user corrections, approvals
  and any previous focus timestamps. Supply their contents with input files.

  **Transport.** ACP with the existing reasoning ladder; this assessment reads
  the clock and supplied context and requires no write permission.

  ```sh
  wf run refocus --engine acp --adapter claude --require-pinned \
    --input-file plan=PLAN.org --input-file standing=HANDOFF.md
  ```

  **Rehearsal.** Fixed replies replace both the clock and model; this checks
  wiring, not current time, hourly compliance or the quality of an assessment.

  ```sh
  wf run refocus --scripted --input-arg plan= --input-arg standing=
  ```

  **Caveats.** Wiggum calls this function before each work round. Agents carrying
  out long turns remain responsible for the cadence below: the hourly clock, a
  check run at once when it is found overdue, a check whenever the user asks,
  and waits bounded so a long build does not postpone it. A standalone
  invocation makes one checkpoint; it starts no background scheduler, cannot
  interrupt an opaque tool call, and cannot carry a deadline from one session
  to the next — the caller persists the timestamps it returns. It makes no
  edits, commits, tracker entries or permission requests: an unrelated finding
  comes back as one line naming the discovered-from issue to record.

  Clock observations include the checkpoint context so Wiggum's two rounds
  read it separately. Identical context within one memo scope can reuse a
  receipt; this function is not a universally fresh clock primitive.

  {refocusCadence}|]
