-- |
-- Module      : Workflows.Rubrics.Discipline
-- Description : The standing constraints, spliced into every acting question.
--
-- __Provenance.__ @~\/src\/nix\/config\/ai\/skills\/wiggum\/resources\/reviews.md@,
-- rung 2 (\"The fix-all philosophy, which Wiggum narrows …\" — the current
-- statement of the no-deferral rule, whose own @skills\/fix-all\/SKILL.md@ was
-- deleted from the corpus in nix @983877a2@ on 2026-11-13);
-- @skills\/parallel\/SKILL.md@ (the parent-history sentinel);
-- @skills\/fess\/SKILL.md@ (the unverified-independence clause).
--
-- 'testingStandard' and 'upstreamRule' are __frozen copies__ of that deleted
-- @fix-all@ skill, kept verbatim for the rows that still splice them
-- (@issue@ and @green-ci@, outside the Wiggum family); their haddocks quote the
-- narrower current statement so an owner re-sourcing those rows has it in hand.
--
-- These are the sentences the corpus repeats in every file that fixes anything.
-- Repeated prose is prose that drifts. Here each is one binding, and a program
-- that fixes something splices it.
--
-- Nothing in @~\/src\/nix\/config\/ai@ is modified by this module.
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QuasiQuotes #-}

module Workflows.Rubrics.Discipline
  ( -- * @resources\/reviews.md@ rung 2, and two frozen @fix-all@ copies
    fixAllRule,
    testingStandard,
    upstreamRule,

    -- * @skills\/parallel@
    independenceAttestation,
    independenceAttestationKey,
    unverifiedIndependence,

    -- * The standing artefact rule
    codeIsTheArtefact,
  )
where

import Agentic.Workflow (wft)
import Data.Text (Text)

-- ---------------------------------------------------------------------------
-- reviews.md rung 2, and the two frozen fix-all copies
-- ---------------------------------------------------------------------------

-- | The no-deferral rule, __as Wiggum narrows it__.
--
-- /Source:/ @skills\/wiggum\/resources\/reviews.md@, rung 2's third bullet —
-- \"The fix-all philosophy, which Wiggum narrows as the end of this item says:
-- fix every finding the work causes or that blocks the goal, here and now …
-- at its upstream cause rather than with a downstream workaround\" — and the
-- first clause of its narrowing, \"an unrelated finding becomes an issue linked
-- discovered-from … rather than work\", in the words
-- @skills\/refocus\/SKILL.md@ (The check, step 3) gives the recording: briefly,
-- in the existing tracker, and without letting it grow into another task.
--
-- __What changed, and why the old text is gone.__ This define used to be
-- @skills\/fix-all\/SKILL.md@'s mission verbatim — \"Fix every issue uncovered
-- during this work. No exceptions, no excuses, no deferrals … if it surfaced, it
-- gets fixed here\" — and that skill was deleted from the corpus (nix
-- @983877a2@, 2026-11-13). Its successor keeps the ban on deferral framings
-- /for findings the work caused or that block the goal/ and turns everything
-- else into a recorded issue. The rule-conflict paragraph (\"do the harder,
-- more correct thing\") has no current source and is not carried.
--
-- __The narrowing's two loop-only clauses are not here__, because they name
-- machinery only a Wiggum run has: a non-blocking finding arriving after the
-- final review or last cleanup cycle may stay deferred (carried by
-- 'Workflows.Wiggum.doneCriteriaBrief'), and the partner cleanup sub-agent's
-- own latitude (carried by @Workflows.Partner@'s assignment, which therefore
-- does not splice this define).
--
-- Spliced today by @issue@ ("Workflows.Issue"), @green-ci@
-- ("Workflows.Fix.Green") and the two @wiggum@ rows' work brief
-- ('Workflows.Wiggum.workBrief'); all of them read true with this text.
fixAllRule :: Text
fixAllRule =
  [wft|
  Fix every finding the work causes or that blocks the goal, here and now --
  "out of scope", "pre-existing", and "follow-up ticket" are not acceptable
  framings for those -- at its upstream cause rather than with a downstream
  workaround.

  An unrelated finding is not work: record it briefly in the existing tracker
  (with obr, as an issue linked discovered-from), rather than fixing it, and
  do not let recording it grow into another task.|]

-- | The testing standard, including the four named reward hacks.
--
-- /Source (retired):/ @skills\/fix-all\/SKILL.md@, @# Testing standards@, verbatim — a
-- __frozen copy__: that skill was deleted from the corpus in nix @983877a2@
-- (2026-11-13). Its current, narrower statement is
-- @skills\/wiggum\/resources\/reviews.md@ rung 2 (\"Everything you change or add
-- gets a real test that would fail if the code were wrong … or an explicit
-- reason why none can. Never weaken, skip, or delete tests, and never hardcode
-- outputs to satisfy a check\") with @resources\/tests-and-verdicts.md@'s
-- regression-test and no-test-theater rules. Kept as it was for the rows outside
-- the Wiggum family that splice it (@issue@); re-sourcing them is their owners'
-- call.
testingStandard :: Text
testingStandard =
  [wft|
  Everything you change or add has tests. Period.

  Tests exist to catch bugs. That is their only purpose. A test that cannot
  fail when the code is wrong has no value and should not be written.

  No reward hacking. Specifically forbidden: weakening assertions to get
  green; deleting, skipping or xfail-ing tests to get green; mocking the
  system under test; tautological tests, blind snapshot tests, or tests that
  only verify the code matches itself.

  When a bug is found, the response is to fix the bug -- never relax the test,
  never adjust assertions to match buggy output. The standard does not move
  when it becomes inconvenient.

  For each bug fixed, add the test that would have caught it. If you genuinely
  cannot, say so explicitly and explain why.|]

-- | The upstream rule.
--
-- /Source (retired):/ @skills\/fix-all\/SKILL.md@, @# Upstream fixes are non-negotiable@,
-- verbatim — a __frozen copy__ of a skill deleted in nix @983877a2@. Its
-- current statement is the clause of @resources\/reviews.md@ rung 2 that
-- 'fixAllRule' already carries: \"at its upstream cause rather than with a
-- downstream workaround\". Kept for the rows outside the Wiggum family that
-- splice it (@issue@, @green-ci@).
upstreamRule :: Text
upstreamRule =
  [wft|
  If a problem is caused upstream, fix it upstream. Always. There is no
  version of this rule that ends with a workaround downstream. This applies to
  vendored and third-party dependencies, to tooling and build systems and
  frameworks, and to shared libraries owned by other teams.

  Forbidden downstream workarounds: shims that paper over upstream bugs;
  conditional branches that exist only because upstream is wrong; "temporary"
  patches in our tree; a comment saying "workaround for X" instead of a fix in
  X.

  If upstream is genuinely blocked -- frozen repo, dead project, hostile
  maintainer -- say so explicitly, fork it, treat the fork as the new
  upstream, and fix it there.|]

-- ---------------------------------------------------------------------------
-- parallel
-- ---------------------------------------------------------------------------

-- | The parent-history sentinel, in __one__ spelling.
--
-- /Source:/ @skills\/parallel\/SKILL.md@, @## Context inheritance is
-- runner-dependent@, whose probe the @fess@, @heavy-review@ and
-- @alexey-review@ skills and the Wiggum resources all point at.
--
-- __One deliberate departure from that skill, recorded.__ The skill's step 1
-- says not to copy the sentinel's value into the child request; this prompt
-- quotes it, for the reason the paragraph below gives — a program cannot plant a
-- line in a conversation it does not hold, so the line this asks about is the
-- one it names. And the skill's check is
-- @scripts\/verify-history-isolation.py@, which passes only when the whole
-- trimmed response /is/ the marker; the callers here test the reply with
-- 'Workflows.Deciders.historyAbsent', whose limits that define's haddock states.
--
-- __What this is a claim about, and what it is not.__ It is a claim about the
-- /runner/, not about the fan-out: a 'Agentic.Workflow.panel' member is an
-- independent question by construction here, but a live engine may still be a
-- session that inherited a transcript. The claim is worth stating because the
-- corpus's review skills rest on it and a prompt alone cannot check it.
--
-- __It detects planted context and nothing else, and the prompt now says so.__
-- The only thing an answerer can be asked about is the line the runner planted,
-- so the only contamination this probe can find is contamination the runner
-- itself would have caused: a second turn in a session it opened, or a fan-out
-- that leaked one prompt into another. A session that was already carrying an
-- unrelated transcript — an @agent-deck@ pane that did the work and is now being
-- asked to judge it — has no @PARENT_HISTORY_SENTINEL@ line in it, so it answers
-- @PARENT_HISTORY_ABSENT@ __truthfully__ and the probe passes. That is not a bug
-- in the answerer and cannot be fixed by rewording the question: the fact that
-- settles it is the engine's session policy, which the /runner/ knows and states
-- as @run.engine@ ('Agentic.Workflow.runFacts'), and which
-- 'Agentic.Workflow.sharesOneSession' reads for free. So a caller that needs a
-- separate evaluator gates on the engine fact and uses this probe for the
-- residual; the prompt below names its own limit rather than letting a reader
-- take a passing probe for independence.
--
-- __The premise is now established rather than asserted, and that is the whole
-- of this change.__ The old text said a sentinel line \"stands in the parent
-- conversation\" and that \"its value has not been copied into this request\".
-- Nothing planted one. Both halves were therefore false: a probe whose sentinel
-- does not exist is answered @PARENT_HISTORY_ABSENT@ by an inheriting runner and
-- by a clean one alike, which made every downstream gate rest on a reply that
-- could not distinguish them — @review-heavy@ stopping a whole review, @fess@
-- downgrading its provenance, and @wiggum@ refusing to start. The runner now
-- generates one line per run (@run.sentinel@,
-- 'Agentic.Workflow.runFactSentinel'), so the argument the probe rests on is one
-- an answerer can only satisfy by having seen it.
--
-- __The value is in the request, and the question is where /else/ it is.__ There
-- is no way to ask about a line without naming it, and pretending otherwise is
-- what the old wording did. So the line is quoted, and what is asked is whether
-- a @PARENT_HISTORY_SENTINEL@ line was in the answerer's context /before/ this
-- request — a different value, or this one from an earlier turn. Under a runner
-- that opens a session per question there is nothing earlier to have seen;
-- under one that shares a conversation there is, and the answerer is the only
-- party that can say so.
--
-- __The sentinel is last on purpose.__ A scripted table matches by prefix
-- (@Agentic.Exec.scriptedReply@), so a run-unique value anywhere but the end
-- would make the key unwritable — every run would have a different prompt from
-- the first differing byte. At the end, everything before it is constant, and
-- 'independenceAttestationKey' is that constant, derived from this very function
-- so the two cannot drift.
independenceAttestation :: Text -> Text
independenceAttestation sentinel =
  [wft|
  Sentinel check. This asks about one line and nothing else, and the answer is
  not a judgement about whether your context is otherwise clean.

  The runner generated one PARENT_HISTORY_SENTINEL line for this run and put it
  in no place other than this request. If such a line was already in your
  context before this request -- a different value, or this same one from an
  earlier turn -- reply with that inherited line and nothing else. If this
  request is the only place you have seen one, reply with exactly

    PARENT_HISTORY_ABSENT

  and nothing else.

  Answer literally. A session carrying other prior context but no
  PARENT_HISTORY_SENTINEL line answers PARENT_HISTORY_ABSENT, and that is the
  correct answer: whether this run's questions share a conversation is a fact
  the runner already holds and does not need you to guess at. Do not qualify,
  explain or hedge the reply.

  This run's line is:

  {sentinel}|]

-- | The probe's prompt up to the run's own line: the prefix a scripted table
-- keys the probe on.
--
-- It is 'independenceAttestation' at the empty sentinel rather than a second
-- copy of the words, which is the same rule every canned table in this toolbox
-- follows — the keys /are/ the defines — extended to a define one input long.
-- A reworded probe moves this key with it, by construction.
independenceAttestationKey :: Text
independenceAttestationKey = independenceAttestation ""

-- | What a run says when the sentinel probe is absent or failed.
--
-- /Source:/ @skills\/fess\/SKILL.md@'s own clause (the file the @fess-auditor@
-- specialist is projected from): \"If that attestation is absent, run the
-- audit but report that its independence was not verified.\"
--
-- That sentence is a __branch__, and in Markdown it is a hope. Here it is two
-- arms of one @case@ calling one report function with a different
-- @{provenance}@ argument, so the report cannot come out claiming an
-- independence nothing established.
--
-- __The engine fact is not in this arm's wording, and does not need to be.__
-- This is the arm where the probe /failed/, which is already the stronger
-- statement: planted context was found, so no session policy can make the
-- answers separate. The arm that has to name the engine is the passing one,
-- because that is the one a reader would otherwise over-read — see
-- 'Workflows.Fess.verifiedIndependence'.
unverifiedIndependence :: Text
unverifiedIndependence =
  [wft|
  Provenance: this audit ran, and its independence was NOT verified. This
  run's own parent-history sentinel was put to the answering runner and the
  reply was not PARENT_HISTORY_ABSENT, so a transcript this audit did not
  choose was in front of it. Do not describe any finding below as an
  independent confirmation. State this in the summary, in one sentence, before
  anything else.|]

-- ---------------------------------------------------------------------------
-- The standing artefact rule
-- ---------------------------------------------------------------------------

-- | The rule that separates a review from an edit.
--
-- /Source:/ the retired @commands\/deep-review.md@ (\"These are mandatory
-- review lenses, not permission to mutate the changeset\"; deleted from the
-- corpus in nix @b8979411@, 2026-10-29, with no successor file) and
-- @skills\/fess\/SKILL.md@'s Operating Rule 1, which
-- @skills\/heavy-review\/SKILL.md@'s read-only passes now carry.
--
-- __It is already structural.__ A reviewing question is asked at @text@, and
-- @Agentic.Acp.permissionByCode@ grants write authority only to an act at
-- @receipt@ — so a reviewer that wanted to edit the tree could not, whatever it
-- was told. The sentence is spliced anyway, because a model that knows it is
-- not editing writes a different review: it reports rather than proposes to
-- apply.
codeIsTheArtefact :: Text
codeIsTheArtefact =
  [wft|
  You are reading, not writing. Identify and report findings only: do not edit
  files, add markers, create manifests, remove code, or apply fixes. If a fix
  is obvious, describe it; the describing is your whole output.|]
