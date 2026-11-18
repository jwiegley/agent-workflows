-- |
-- Module      : Workflows.Git.Stack
-- Description : The restack skill's two paths — Graphite and plain git — and the
--               conflict-resolution doctrine every git row shares.
--
-- __What this replaces.__ One skill with a path choice, and the skill its
-- conflict step points at:
--
-- +---------------------------------------+-----------------------------------------------+
-- | @~\/src\/nix\/config\/ai@               | here                                          |
-- +=======================================+===============================================+
-- | @skills\/restack\/SKILL.md@, Graphite  | rung 'Restack' (@stack@) — its eleven steps,  |
-- | path                                  | of which the argv are the program's and the   |
-- |                                       | judgments are the model's                     |
-- +---------------------------------------+-----------------------------------------------+
-- | @skills\/restack\/SKILL.md@, plain-git | rung 'Rebase' (@stack-rebase@) — the same     |
-- | path                                  | body with @git@ starting and publishing       |
-- +---------------------------------------+-----------------------------------------------+
-- | @skills\/resolve\/SKILL.md@            | 'resolveFn' — the doctrine every rung, the    |
-- |                                       | @resolve@ row and both wiggums call           |
-- +---------------------------------------+-----------------------------------------------+
--
-- == The leveling-up, item by item
--
--   1. __The path choice is a receipt, decided for nothing.__ The skill chooses
--      its path by whether Graphite tracks the current branch
--      (@GIT_EDITOR=true gt parent@ names its parent). Here that is
--      @'Workflows.Evidence.gtParent'@'s exit code, asked first, and the rung
--      that is not this branch's path stops before anything is touched — so
--      @stack-rebase@ cannot rebase a tracked branch with plain git, which the
--      skill says \"leaves Graphite's branch metadata stale\".
--
--   2. __Step 1's base is checked before it is used.__ The base is program
--      text (an argv cannot come from a receipt), so the skill's own way of
--      choosing it becomes a test over a receipt: on the Graphite path @gt trunk@
--      must name it ('Workflows.Deciders.trunkNamed'), which is also how a
--      target that would re-parent the stack stops for the confirmation the
--      skill asks for; on the plain-git path the local target must hold nothing
--      its remote-tracking ref lacks, and, with no target named, the remote's
--      default branch must be the one the run rebases onto
--      ('Workflows.Deciders.baseUnsafe'). Each refusal is a path with no
--      question after it.
--
--   3. __The program starts the rewrite; the loop reads whether it finished.__
--      Step 4's command — @gt restack --no-interactive@ with the rerere prefix,
--      or @git -c rerere.enabled=true rebase --update-refs --no-autostash@ —
--      is the program's argv, so rerere is on because an argv says so. Steps 5
--      to 7 are 'Workflows.Gates.gate' over @git symbolic-ref HEAD@: a rewrite
--      stopped on a conflict leaves @HEAD@ detached, so the check objects with
--      git's own line, the fixer resolves, verifies, @git add@s and runs the
--      skill's continue command, and the check is asked again. The bound is
--      'rungTrips', printed by @wf cost@ before the run.
--
--   4. __@GIT_EDITOR=true@ and the rerere prefix stop being sentences a model
--      must remember.__ "Agentic.Shell" runs an argv with @proc@ and never
--      @sh -c@, so every variable is an @env@ argument, printed in the plan.
--
--   5. __The proof precedes the publish, and is read by deciders.__ Step 9 asks
--      that each moved branch descend from the base and that a range-diff show
--      only the expected adjustments, \"If anything else changed, stop and
--      report it instead of publishing.\" Here @git merge-base --is-ancestor@
--      is a flag, the range-diff is the receipt the report quotes, and
--      @git cherry HEAD \<tip\>@ is read by 'commitUnmatched' for nothing.
--      No @+@ line proves every pre-run commit has a patch-equivalent in the
--      new head. A @+@ line proves less: git found no patch-equivalent, which
--      a dropped commit and a commit the rebase adjusted (patch ids include
--      context lines) both produce. So a @+@ stops the run unpublished and
--      hands the range-diff to the owner for the judgement step 9 asks for.
--
--   6. __The run refuses to begin a rewrite it could not later prove.__ The
--      pre-run tip is a program __input__ (tier 1: a decider's needles and a
--      party's argv are literal program text). It is resolved by
--      @git rev-parse@ in step 2's record, before the first rewrite — so an
--      absent or bogus tip abandons the run with nothing rewritten.
--
--   7. __Publishing is the skill's own, in the skill's own form.__ Step 10 on
--      the Graphite path is @gt submit --stack --no-edit --no-interactive@; on
--      the plain-git path it is the current branch only, only when it has a
--      remote counterpart — its upstream is @origin\/\<its own name\>@ and that
--      ref exists ('Workflows.Evidence.gitCounterpart', read by
--      'hasCounterpart' for nothing) — with
--      @git push --force-with-lease --force-if-includes origin HEAD@. Every
--      other branch @--update-refs@ moved is listed for the human with its
--      command, and never pushed by the program.
--
-- == What a program cannot do here, said rather than hidden
--
--   * Step 1 picks the plain-git base among three cases and asks the human on
--     the third. A base must be argv, so this program always rebases onto
--     @origin\/\<target\>@ (the skill's choice when the local target is absent,
--     behind or equal) and __stops__ in the other two — including the one where
--     the skill would rebase onto the local target because it is ahead. The
--     remote is @origin@, the skill's fallback; a target whose upstream is
--     another remote is not followed.
--   * Step 2 records each moving branch's base, and step 9 range-diffs every
--     moved branch. Both are loops over names that exist only in receipts;
--     here the record is @gt ls@ or the decorated log plus every branch's tip,
--     and the proof is of the branch the run is on.
--   * Step 8 returns to step 3 (or step 1) when the trunk moved during the run.
--     No branch here does; @gt submit@ refuses a stack that is not restacked,
--     which ends the run loudly before anything is published.
--   * A conflict during @gt get@ (step 3) abandons the run at that act, before
--     step 4: resolve it as the @resolve@ skill directs, run the skill's
--     @gt continue@, and run the row again.
--
-- __Provenance.__ Every define below names the skill and step it came from.
-- @~\/src\/nix\/config\/ai@ is read-only and was read as data; nothing in this
-- module writes to it, and no party in it points at it.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Git.Stack
  ( -- * The rungs
    StackRung (..),
    stackRungName,
    rungTrips,
    rungSpecialists,

    -- * The step every rung calls and other files point at
    resolveFn,
    stackReportFn,
    stackTable,
    noProof,

    -- * The free proof, and the free counterpart test
    commitUnmatched,
    hasCounterpart,

    -- * The programs
    stackProgram,
    stackDoc,
    stackHelp,
    stackScript,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The free proof
-- ---------------------------------------------------------------------------

-- | A commit that was in the pre-run tip and for which git found no
-- patch-equivalent commit in the new head.
--
-- __Why @git cherry@ and not a needle over the range-diff.__
-- @'Agentic.Text.ContainsLine'@ is exact line equality over a trimmed, @bare@d,
-- lowercased line, so no needle can match a @git range-diff@ row reliably —
-- and a test that is constantly false is a proof that always passes, which is
-- the one failure mode a proof-of-no-loss must not have. @git cherry@'s output
-- is one marker per line in the first column, which is precisely the shape
-- @'Agentic.Text.AnyLineStartsWith'@ reads; @+@ and @-@ are both in the set
-- @'Agentic.Text.bare'@ is pinned never to drop.
--
-- Used __negated__: when this is false, every pre-run commit has a
-- patch-equivalent in the new head, and that is the proof. When it is true it
-- is __not__ a proof of loss. A patch id hashes the diff's context lines too,
-- so a commit the rebase applied cleanly beside a change in the base is a @+@
-- exactly as a dropped commit is. The arm it chooses therefore stops
-- unpublished and asks for the range-diff judgement of step 9; it does not say
-- that anything was lost.
commitUnmatched :: (Decider, [Text])
commitUnmatched = (AnyLineStartsWith, ["+"])

-- | The current branch's upstream is @origin\/\<its own name\>@, that ref
-- exists, and the push remote is @origin@: the one line
-- 'Workflows.Evidence.gitCounterpart' prints exactly then.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 10, \"only if it already has a
-- remote counterpart\". The needle is the program's own sentinel, so exact
-- line equality is the test, and a @none@, @gone …@, @elsewhere …@ or empty
-- receipt is \"no\". It belongs here for 'commitUnmatched''s reason: one
-- caller, one owner.
hasCounterpart :: (Decider, [Text])
hasCounterpart = (ContainsLine, ["counterpart"])

-- ---------------------------------------------------------------------------
-- The rungs
-- ---------------------------------------------------------------------------

-- | The restack skill's two paths, over one body.
data StackRung
  = -- | @skills\/restack\/SKILL.md@, Graphite path.
    Restack
  | -- | @skills\/restack\/SKILL.md@, plain-git path.
    Rebase

-- | The name the operator types, and the name "Workflows.Registry" registers.
stackRungName :: StackRung -> Text
stackRungName Restack = "stack"
stackRungName Rebase = "stack-rebase"

-- | How many trips the conflict loop is given.
--
-- __Tier 1__: the rung is in the invocation, so this is ordinary Haskell and
-- costs zero questions and zero paths. It is the number the skill's step 7
-- (\"repeat steps 5-7 for every further conflict, through every branch\")
-- declines to state.
rungTrips :: StackRung -> Bound
rungTrips Restack = atMost 3
rungTrips Rebase = atMost 3

-- | Who resolves what, when the invocation did not say.
--
-- __House rule WR-1__: an input nobody gave is @\"\"@, and @\"\"@ means /the
-- default/ and never /nobody/. The default is @skills\/restack\/SKILL.md@
-- step 5's routing, verbatim, and it is the same on both paths because the skill
-- has one step 5. The rung stays in the signature because both wiggums call
-- this with 'Restack'.
rungSpecialists :: StackRung -> Text -> Text
rungSpecialists _ given
  | not (T.null (T.strip given)) = T.strip given
  | otherwise =
      [wft|
      Resolve a conflict directly when both sides' intent is clear from the
      diff3 hunks. Hand it to the language's -pro agent (haskell-pro for
      Haskell, cpp-pro for C++, and so on) when the resolution turns on
      language semantics or on code well beyond the hunks, enough to repay
      briefing an agent that starts without context: give it the commit being
      applied, the three diff3 sides, each side's intent, and the files
      involved, and ask for the resolved hunks.|]

-- | The remote both paths' plain-git argv name.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 1: \"@\<remote\>@ is the
-- target's upstream remote, else @origin@\". The upstream remote is a receipt;
-- @origin@ is the skill's own fallback.
remote :: Text
remote = "origin"

-- | The target the run was given, or the skill's fallback when it was given
-- none.
--
-- /Source:/ @skills\/restack\/SKILL.md@: \"The target at the end names the
-- base; empty means the trunk\", and step 1's \"else @main@\". The default
-- branch the skill would ask @refs\/remotes\/\<remote\>\/HEAD@ for is checked
-- rather than read: see 'Workflows.Evidence.gitRemoteDefault' and
-- 'Workflows.Deciders.trunkNamed'.
targetOf :: Text -> Text
targetOf t
  | T.null (T.strip t) = "main"
  | otherwise = T.strip t

-- | The base the rewrite is brought up to date with, as argv.
--
-- On the Graphite path it is the trunk, which @gt trunk@ must name. On the
-- plain-git path it is the remote-tracking ref, the skill's step 1 choice
-- whenever the local target is absent, behind or equal — the cases the probe
-- lets through.
rungBase :: StackRung -> Text -> Text
rungBase Restack target = target
rungBase Rebase target = remote <> "/" <> target

-- | Choose an arm by rung. The flags this program branches on mean the same
-- thing on both paths — Graphite tracks the branch; the base probe fired —
-- and the rung decides which arm is the one that proceeds. Ordinary Haskell
-- over two arms already written, so the swap adds nothing to the program.
pick :: StackRung -> a -> a -> a
pick Restack onGraphite _ = onGraphite
pick Rebase _ onPlain = onPlain

-- | Who repairs, when the conflict loop objects.
stackFixer :: Party 'IsModel
stackFixer = reasoning (model "restack")

-- | Step 4, the command that starts the rewrite.
rungStart :: StackRung -> Text -> Party 'IsTool
rungStart Restack _ = gtRestack
rungStart Rebase base = gitRebaseOnto base

-- | Step 1's probe: the receipts the base is checked against.
--
-- On the Graphite path, @gt trunk@. On the plain-git path, the local target
-- against its remote-tracking ref, and — only when no target was named — the
-- remote's default branch. Which receipts are taken is decided here, in
-- Haskell, from the invocation.
rungProbe :: StackRung -> Text -> Text -> [(Text, Ask s)]
rungProbe Restack _ _ = [("trunk", ask gtTrunk [wf|{trunkBrief}|])]
rungProbe Rebase given target =
  ("local", ask (gitLocalAhead remote target) [wf|{localBrief}|])
    : [ ("default", ask (gitRemoteDefault remote target) [wf|{defaultBrief}|])
      | T.null (T.strip given)
      ]

-- | Step 1's test over the probe. On the Graphite path it is true when the
-- base is the trunk; on the plain-git path it is true when the base is unsafe.
-- 'pick' is what reads the two the right way round.
rungProbeTest :: StackRung -> Text -> (Decider, [Text])
rungProbeTest Restack base = trunkNamed base
rungProbeTest Rebase _ = baseUnsafe

-- ---------------------------------------------------------------------------
-- The prose, transplanted
-- ---------------------------------------------------------------------------

-- | The resolution doctrine: @skills\/resolve\/SKILL.md@, whole, plus
-- @skills\/restack\/SKILL.md@ step 5's three-way reading and its
-- orthogonal-combination rule.
--
-- The one sentence deliberately not carried is the skill's \"do not commit your
-- work\": this function answers @text@ and has no write authority, so saying it
-- here would be describing the type. 'stagingRule' says what reaches the tree,
-- in words true for every caller.
resolveRule :: Text
resolveRule =
  [wft|
  Resolve the merge conflicts described below in a way that preserves the
  semantics of the incoming changes, while maintaining the intent of the work
  they are being applied onto.

  For each conflict: identify which commit is being applied onto which branch,
  and read the three-way diff3 -- HEAD, the parent of the commit being applied,
  and the incoming commit -- rather than the two-way conflict block alone. The
  two-way block cannot distinguish "they changed it" from "we changed it back".

  When each side added something orthogonal -- a parameter, a field, a clause,
  an import, a case arm -- combine both sides rather than picking one. Picking
  one is the failure mode that survives every test and loses a feature.

  Answer with the resolution doctrine for this run and nothing else: for each
  conflict you are shown, the file, what each side was doing, and the resolved
  text. Where you are shown no conflict yet, answer with how you will resolve
  the ones this operation is likely to produce, given the work on each side.|]

-- | What reaches the tree, in words true for every caller.
--
-- /Source:/ @skills\/resolve\/SKILL.md@'s closing clause, \"leave the resolved
-- files in the working tree after you use @git add@ to mark them resolved\".
-- Whether the operation is then continued, and by whom, differs by caller — the
-- @stack@ rungs' fixer runs the restack skill's continue command, the @resolve@
-- row leaves it to the operator, and the wiggums' restacker owns its own — so
-- this rule says only what all of them share.
stagingRule :: Text
stagingRule =
  [wft|
  The resolved files are marked resolved with `git add`. Nothing is committed
  by this doctrine. Whether the stopped operation is then continued, and by
  whom, is said where the doctrine is applied, not here.|]

-- | What the conflict loop's fixer is told, beside git's own line.
--
-- /Source:/ @skills\/restack\/SKILL.md@ steps 5 to 7, for this rung, with the
-- continue and abort commands the skill spells for its path.
rungRepair :: StackRung -> Text
rungRepair rung =
  [wft|
  The rewrite this run started is stopped: HEAD is not on a branch, and the
  check's own line is below. A rebase or restack stops like this on a
  conflict.

  Resolve every conflict in this stop the way the doctrine below directs.
  Verify each resolution before moving on, including any that rerere replayed
  and staged on its own: zero conflict markers remain, the affected code
  builds, and the relevant unit tests pass. Then `git add` the resolved files
  -- never commit manually{noRebaseContinue}.

  Then continue the operation with exactly this command, and nothing else:

    {continueCmd}

  If a resolution would need a guess about intent, do not guess: abort with

    {abortCmd}

  and say so first in your answer. The run then reports the rewrite as not
  done, which is the right report.

  Answer with the doctrine updated to record what you just did: the branch,
  the commit being applied, the files, how each conflict was resolved, and how
  you verified it. That running record is what the final report is written
  from, so a conflict resolved and not written down is a conflict the report
  cannot account for.

  Do not weaken the change to make it apply. A conflict resolved by deleting
  the incoming side is the loss this run exists to prevent.

  {rerere}|]
  where
    rerere = rerereNote
    noRebaseContinue = case rung of
      Restack -> ", and never run `git rebase --continue` directly" :: Text
      Rebase -> ""
    continueCmd = case rung of
      Restack ->
        "GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=rerere.enabled GIT_CONFIG_VALUE_0=true GIT_EDITOR=true gt continue" :: Text
      Rebase -> "GIT_EDITOR=true git -c rerere.enabled=true rebase --continue"
    abortCmd = case rung of
      Restack -> "GIT_EDITOR=true gt abort" :: Text
      Rebase -> "git rebase --abort"

-- | /Source:/ @skills\/restack\/SKILL.md@'s rerere paragraph and step 8's
-- \"rerere replays the earlier resolutions automatically\".
rerereNote :: Text
rerereNote =
  [wft|
  rerere is on for this operation: the program started it with rerere
  enabled, and the continue command above keeps it on. A conflict met again
  replays its recorded resolution, which you still verify before continuing.|]

-- | What the path-choice flag asks. Its answer is an exit code.
--
-- /Source:/ @skills\/restack\/SKILL.md@: \"Choose the path before touching
-- anything\".
pathBrief :: Text
pathBrief =
  [wft|
  Does Graphite track the current branch? `gt parent` exits 0 when it names
  the branch's parent. Nothing is touched before this is answered.|]

-- | What the @gt trunk@ receipt is introduced as.
trunkBrief :: Text
trunkBrief =
  [wft|
  The stack's trunk, as Graphite names it. The base this run proves against
  must be it.|]

-- | What the local-target receipt is introduced as.
localBrief :: Text
localBrief =
  [wft|
  The local target, listed only if it holds commits its remote-tracking ref
  lacks. Nothing here means it is absent, behind or equal.|]

-- | What the remote-default receipt is introduced as.
defaultBrief :: Text
defaultBrief =
  [wft|
  The remote's default branch, named only if it is not the target this run
  will rebase onto.|]

-- | What the sync act is told.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 1 (plain git) and step 3 (Graphite).
fetchBrief :: Text
fetchBrief =
  [wft|
  Fetch the remote before the base is checked or anything is recorded, then
  reply DONE.|]

-- | What @gt get@ is told.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 3.
syncBrief :: Text
syncBrief =
  [wft|
  Sync the trunk and the stack from the remote, never with --force, then reply
  DONE.|]

-- | What the Graphite record is introduced as.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 2, Graphite path.
stackBrief :: Text
stackBrief =
  [wft|
  The stack as Graphite reports it, before anything is touched: every branch,
  its parent, and whether it needs restacking.|]

-- | What the plain-git record is introduced as.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 2, plain-git path.
seriesBrief :: Text
seriesBrief =
  [wft|
  The commits between the base and HEAD, decorated, before anything is
  touched: every branch named here is one --update-refs will move.|]

-- | What the branch-tips receipt is introduced as.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 2, \"record its tip\".
tipsBrief :: Text
tipsBrief =
  [wft|
  Every local branch and the object id of its tip, before anything is touched.
  This is the record the closing proof is measured against.|]

-- | What the pre-run tip receipt is introduced as.
tipBrief :: Text
tipBrief =
  [wft|
  The pre-run tip of this branch, resolved. If this question failed, the run
  stops here -- which is the point: a rewrite whose starting point cannot be
  named is a rewrite nothing can prove afterwards.|]

-- | What the starting command is told. Its answer is an exit code, and the
-- loop after it reads the state instead.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 4.
startBrief :: Text
startBrief =
  [wft|
  Start the rewrite. A clean finish exits 0; a stop on a conflict exits
  nonzero and leaves HEAD detached, which the loop that follows reads for
  itself.|]

-- | What the up-to-date flag asks.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9's first test.
currentBrief :: Text
currentBrief =
  [wft|
  Is the base an ancestor of HEAD now that the rewrite has settled? No means
  the branch was not brought up to date, and nothing is published.|]

-- | What the range-diff receipt is introduced as.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9, which names this command.
proofBrief :: Text
proofBrief =
  [wft|
  `git range-diff` between this branch's recorded pre-run tip and its new tip:
  commit by commit, what the rewrite did. A row marked `=` is unchanged, `!` is
  changed, and a row with a `-:` on either side is a commit that exists on only
  one side.

  The baseline this is measured against, captured before anything was touched:|]

-- | What the @git cherry@ receipt is introduced as.
cherryBrief :: Text
cherryBrief =
  [wft|
  `git cherry` over the pre-run tip against the new head: one line per commit
  that was in this branch before the rewrite. A line beginning `-` is a commit
  whose patch survives unchanged in the new head; a line beginning `+` is a
  commit for which no patch-equivalent was found -- either the rebase adjusted
  it (its context changed) or it was lost. The range-diff tells which.|]

-- | What the remote-counterpart receipt is introduced as.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 10, \"only if it already has a
-- remote counterpart\".
counterpartBrief :: Text
counterpartBrief =
  [wft|
  Does this branch already have a remote counterpart: is its upstream
  origin/<its own name>, and does that ref exist? The line `counterpart` means
  yes; anything else means it is not pushed, since the skill pushes only a
  branch that has one.|]

-- | What the closing publish act is told, by rung.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 10.
publishBrief :: StackRung -> Text
publishBrief Restack =
  [wft|
  The stack is restacked, green, and proved intact. Submit the whole stack,
  then reply DONE. The proof:|]
publishBrief Rebase =
  [wft|
  The branch is rebased, green, and proved intact. Push the current branch
  only, with a lease that also refuses a remote this run never saw, then reply
  DONE. No other branch is pushed by this run. The proof:|]

-- | The report's own shape.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 11, item for item.
stackReportBrief :: Text
stackReportBrief =
  [wft|
  Write the complete summary of this run, for a reader who did not watch it.

  1. Provenance -- the line you were given, verbatim, first and unedited.
  2. The base used, and on the plain-git path whether it was the local branch
     or its remote-tracking ref (this run only ever uses the remote-tracking
     ref, origin/<target>).
  3. Every conflict encountered: branch, commit, files.
  4. How each was resolved, and how the resolution was verified.
  5. Any branch `git rebase --update-refs` skipped because another worktree
     has it checked out, where the record shows one; say so when it shows
     none.
  6. What was pushed or submitted, and which moved branches await
     confirmation. On the plain-git path that is every branch other than the
     current one that the baseline's decorated log names, each with the exact
     command the human runs after confirming it -- `git push
     --force-with-lease --force-if-includes origin <branch>` -- and never the
     base, a branch without a remote counterpart, or a branch the rebase
     skipped. This run pushed none of them.
  7. The evidence that no meaningful change was lost or broken: quote the rows
     of the range-diff that are not `=`, and say for each why the adjustment
     was expected. Do not summarise the range-diff as "as expected".
  8. What is left: anything a person still has to do.

  Keep raw command output out of the report except where a short excerpt is the
  evidence. If nothing went wrong, keep the report short rather than inflating
  it.|]

-- ---------------------------------------------------------------------------
-- The provenance lines the arms differ in
-- ---------------------------------------------------------------------------

-- | The rewrite finished, was green, every pre-run commit was found, and it
-- was published.
intactNote :: StackRung -> Text
intactNote rung =
  "Outcome: CLEAN. The rung `"
    <> stackRungName rung
    <> [wft|
       ` brought the branch up to date with its base, the repository's own
       green gate approved the result, `git merge-base --is-ancestor` found the
       base in its history, and `git cherry` found a patch-equivalent of every
       pre-run commit in the new head. The result was then published as the
       skill's step 10 directs. Nothing was lost, and that is a receipt rather
       than a reading.|]

-- | The rewrite finished and was green, and @git cherry@ could not match
-- every pre-run commit.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9: the range-diff \"must show
-- only the expected adjustments. If anything else changed, stop and report it
-- instead of publishing.\" Whether a @+@ is an expected adjustment is that
-- judgement, and it is the owner's here, not the program's.
unprovenNote :: StackRung -> Text
unprovenNote rung =
  "Outcome: NOT PROVEN INTACT. The rung `"
    <> stackRungName rung
    <> [wft|
       ` settled and the green gate approved the result, but `git cherry`
       found no patch-equivalent in the new head for at least one commit from
       the pre-run tip. That is not proof of loss: a patch id includes the
       diff's context lines, so a commit the rebase applied cleanly beside a
       change in the base is reported exactly as a dropped commit is. Nothing
       has been published. For every `+` line, find the commit in the
       range-diff below and say whether it is present with only adjustments
       the base explains, or missing; the owner judges that, as the skill's
       step 9 asks, and publishing (step 10) is his step afterwards. The
       reflog and the recorded tip below are both still valid. Do not describe
       this run as finished.|]

-- | The rewrite settled without the base in the branch's history.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9's first test, failed.
notCurrentNote :: StackRung -> Text
notCurrentNote rung =
  "Outcome: NOT UP TO DATE. The rung `"
    <> stackRungName rung
    <> [wft|
       ` settled, but `git merge-base --is-ancestor` does not find the base in
       this branch's history. The rewrite was aborted rather than guessed, or
       never started -- a dirty working tree refuses `--no-autostash`, and an
       untracked branch refuses `gt restack`. Nothing has been published. Say
       which, from the record and the receipts below.|]

-- | The plain-git rewrite is proved and has nowhere to be pushed.
notPushedNote :: Text
notPushedNote =
  [wft|
  Outcome: REWRITTEN, NOT PUSHED. The branch was rebased, the green gate
  approved it, the base is in its history and `git cherry` found every pre-run
  commit, but the branch has no remote counterpart -- its upstream is not
  origin/<its own name>, or that ref does not exist -- and the skill pushes
  the current branch only when it already has one. Nothing was pushed. Quote
  the counterpart receipt, and name the push as the human's step.|]

-- | The conflict loop ran out.
fixpointNote :: StackRung -> Text
fixpointNote rung =
  "Outcome: STILL STOPPED ON A CONFLICT. The trip budget for rung `"
    <> stackRungName rung
    <> [wft|
       ` ran out with HEAD still detached. Every resolution made is still in
       the tree and the operation is still in progress; the running record
       below is what the last trip produced. Say which branch and which commit
       it stopped on, and name the skill's continue and abort commands as the
       human's next step. Nothing has been published.|]

-- | The build gate ran out.
stillRedNote :: StackRung -> Text
stillRedNote rung =
  "Outcome: REWRITTEN, STILL RED. The rung `"
    <> stackRungName rung
    <> [wft|
       ` settled, and the repository's own green gate still objects after every
       repair trip this run was given. Nothing has been published. The rewrite
       is real and is in the tree; report it as unfinished, and name the check
       that is red and the line it failed on.|]

-- | This rung is not this branch's path.
--
-- /Source:/ @skills\/restack\/SKILL.md@'s path choice.
wrongPathNote :: StackRung -> Text
wrongPathNote Restack =
  [wft|
  Outcome: NOT A GRAPHITE BRANCH. `gt parent` named no parent, so Graphite
  does not track the current branch (or `gt` is not installed here). The
  skill's plain-git path is the `stack-rebase` row. Nothing was touched.|]
wrongPathNote Rebase =
  [wft|
  Outcome: GRAPHITE TRACKS THIS BRANCH. `gt parent` names its parent, and the
  skill says never to rebase a tracked branch with plain git: that leaves
  Graphite's branch metadata stale. The skill's Graphite path is the `stack`
  row. Nothing was touched.|]

-- | The base did not pass step 1's probe.
baseNote :: StackRung -> Text -> Text
baseNote Restack target =
  [wft|
  Outcome: STOPPED BEFORE ANYTHING MOVED -- THE BASE IS NOT THE TRUNK. `gt
  trunk`, quoted below, does not name `{target}`. If `{target}` is meant as
  the stack's new parent, that re-parents the stack, and the skill stops to
  confirm it first: once the human confirms, the step is

    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=rerere.enabled GIT_CONFIG_VALUE_0=true GIT_EDITOR=true gt move --source <bottom branch> --onto {target} --no-interactive

  which is the human's to run, naming the stack's bottom branch. If the trunk
  is simply not `{target}`, run this row again with the trunk's name.|]
baseNote Rebase target =
  [wft|
  Outcome: STOPPED BEFORE ANYTHING MOVED -- THE BASE NEEDS A DECISION. The
  probe below fired. A line beginning `ahead:` means the local `{target}`
  holds commits `origin/{target}` lacks: the skill rebases onto the local
  branch when it is only ahead and asks when the two have diverged, and this
  run does neither. A line beginning `other:` means the remote's default
  branch is not `{target}`: run this row again naming the branch to rebase
  onto. Say which, and what the human should decide.|]

-- | What a report receives in place of a record that was never taken.
nothingRecorded :: Text
nothingRecorded =
  [wft|
  None. The run stopped before step 2, so nothing was recorded and nothing was
  touched.|]

-- ---------------------------------------------------------------------------
-- The step every rung calls, and the report every arm calls
-- ---------------------------------------------------------------------------

-- | The resolution doctrine, as the one thing every caller calls.
--
-- /Source:/ @skills\/resolve\/SKILL.md@, with @skills\/restack\/SKILL.md@
-- step 5's reading. Its callers are both @stack@ rungs, the @resolve@ row and
-- both wiggums, so its words are written to be true of all of them: it is a
-- doctrine, answered as text, and says nothing about who advances the stopped
-- operation (see 'stagingRule').
--
-- One parameter, and it is the routing table: which specialist takes which
-- conflict, or for the @resolve@ row the operator's guidance with it. That is
-- the only thing its callers differ about, so it is the only thing a caller
-- gets to say.
--
-- __The result kind is the postcondition.__ @'Agentic.Raw.CodeText'@, so the
-- doctrine is read and judged and cannot be written: \"do not commit\" is the
-- type of this function rather than a line in its prompt.
resolveFn :: Fn '[ 'CodeText] 'CodeText
resolveFn =
  function
    "git.resolve"
    (takes @"agents" Text $ noParams)
    \agents -> W.do
      merged <- ask (reasoning (model "resolve")) [wf|
          {resolveRule}

          {stagingRule}

          Who takes which conflict:

          {agents}|]
      answer merged

-- | The report every ending calls, one argument apart.
--
-- Four parameters in the order the body reads them. @provenance@ is last
-- because it is what the arms differ in; it is __first__ in the prompt,
-- because a report that did not establish something does not get to imply it.
stackReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText, 'CodeText] 'CodeAck
stackReportFn =
  function
    "stack.report"
    ( takes @"baseline" Text
        . takes @"state" Text
        . takes @"proof" Text
        . takes @"provenance" Text
        $ noParams
    )
    \baseline state proof provenance -> W.do
      act reporter [wf|
          {stackReportBrief}

          {provenance}

          The baseline, captured before anything was touched:

          {baseline}

          The record of what this run resolved and verified:

          {state}

          The range-diff of the rewrite (see the outcome above for whether
          `git cherry` proved it intact):

          {proof}

          Write the report, then reply DONE.|]
      done

-- | What the endings that never reached the proof pass in its place.
--
-- __A report that did not establish something does not get to imply it__, and
-- an absent proof said out loud is what stops item 7 of 'stackReportBrief' from
-- being answered from the record instead of from the receipt.
noProof :: Text
noProof =
  [wft|
  None. This run did not reach the point where the rewrite could be measured,
  so no `git range-diff` and no `git cherry` were produced. Item 7 of the
  report says exactly that. Do not infer from the record above that nothing was
  lost: nothing checked.|]

-- | The table 'stackProgram' hands @'Agentic.Workflow.defining'@.
stackTable :: [SomeFn]
stackTable = [SomeFn resolveFn, SomeFn stackReportFn]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The rev the proof is measured from, and what an absent one means.
--
-- __Why the pre-run tip is an input and not a receipt.__ It is argv, and argv is
-- literal program text: no Haskell function may look at an answer, so a receipt
-- cannot become the argument of a later command. The fact is in the invocation —
-- @--input-arg tip=\"$(git rev-parse HEAD)\"@, run before the rewrite.
--
-- An absent input becomes a rev no command can resolve, which is deliberate and
-- is why the resolution is part of step 2's record: @git rev-parse@ exits
-- nonzero, "Agentic.Shell" abandons the @text@ ask, and the run stops before
-- the rewrite starts.
tipRef :: Text -> Text
tipRef t
  | T.null (T.strip t) = "<no tip given>"
  | otherwise = T.strip t

-- | How many trips the post-rewrite green gate is given.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 6, which asks that every
-- resolution be verified by a real build and the relevant tests. The fixer is
-- told so for each stop (see 'rungRepair'); the repository's own gate stands
-- outside the loop, once, over the settled result.
buildTrips :: Bound
buildTrips = atMost 2

-- | The whole skill: path, base, record, sync, rewrite, conflicts, build,
-- proof, publish, report.
--
-- Three inputs. @trunk@ is the skill's target (@main@ when absent); @tip@ is
-- this branch's tip __before__ the run — see 'tipRef'; @agents@ is the routing
-- table 'resolveFn' is called with — see 'rungSpecialists'.
--
-- __One body, two rungs.__ Everything that separates the paths is a tier-1
-- Haskell function of the rung — the base, the probe, the record, the start,
-- the continue and abort commands, the publish — and the two places a flag
-- means \"proceed\" on one path and \"stop\" on the other are written once and
-- read the right way round by 'pick'. The two arms 'pick' chooses between are
-- bound with @let@ at the scope of the flag, so neither is written twice.
stackProgram :: StackRung -> Parameterized
stackProgram rung =
  taking (input "trunk" :> input "tip" :> input "agents" :> noInputs)
    \trunk tip agents ->
      let target = targetOf trunk
          base = rungBase rung target
          tipV = tipRef tip
       in defining stackTable W.do
            -- The path choice, before anything is touched.
            tracked <- passes gtParent [wf|{pathBrief}|]

            let offPath = W.do
                  call_ stackReportFn (arg nothingRecorded :> arg nothingRecorded :> arg noProof :> arg (wrongPathNote rung) :> noArgs)
                  stop

                onPath = W.do
                  -- STEP 1. Pick the base: the probe, read by a free test.
                  let probing = W.do
                        probe <- panelText (rungProbe rung trunk target)
                        flagged <- tested (rungProbeTest rung base) probe

                        let refused = W.do
                              call_ stackReportFn (arg probe :> arg nothingRecorded :> arg noProof :> arg (baseNote rung target) :> noArgs)
                              stop

                            rewrite = W.do
                              -- STEP 2. The record, bound once and read by every
                              -- ending. The pre-run tip is resolved here, before
                              -- the rewrite starts.
                              baseline <- stackBaseline rung base tipV

                              let rewriting = W.do
                                    -- STEP 5's doctrine, called and not copied.
                                    doctrine <- call resolveFn (arg (rungSpecialists rung agents) :> noArgs)

                                    -- STEP 4, started by the program. Its exit
                                    -- code is not read: the loop reads the state.
                                    _ <- passes (rungStart rung base) [wf|{startBrief}|]

                                    -- STEPS 5 to 7: while HEAD is detached, the
                                    -- fixer resolves, verifies, adds and continues.
                                    settled <- gate gitOnBranch (rungRepair rung) stackFixer doctrine (rungTrips rung)

                                    case settled of
                                      Settled state -> W.do
                                        -- STEP 6, over the settled result: the
                                        -- repository's own green gate.
                                        built <- gate nixFlakeCheck repairBrief (reasoning (model "repair")) state buildTrips

                                        case built of
                                          Settled tree -> W.do
                                            -- STEP 9, all three receipts before
                                            -- the first branch.
                                            current <- passes (gitIsAncestor base) [wf|{currentBrief}|]
                                            proof <- ask (gitRangeDiff base tipV "HEAD") [wf|
                                                {proofBrief}

                                                {baseline}|]
                                            equiv <- ask (gitCherry tipV) [wf|{cherryBrief}|]
                                            unmatched <- tested commitUnmatched equiv

                                            if current
                                              then
                                                if unmatched
                                                  then W.do
                                                    call_ stackReportFn (arg baseline :> arg tree :> arg proof :> arg (unprovenNote rung) :> noArgs)
                                                    stop
                                                  else case rung of
                                                    -- STEP 10, Graphite path.
                                                    Restack -> W.do
                                                      act gtSubmitStack [wf|
                                                          {publishGraphite}

                                                          {proof}|]
                                                      call_ stackReportFn (arg baseline :> arg tree :> arg proof :> arg (intactNote rung) :> noArgs)
                                                      stop
                                                    -- STEP 10, plain-git path.
                                                    Rebase -> W.do
                                                      tracking <- ask (gitCounterpart remote) [wf|{counterpartBrief}|]
                                                      counterpart <- tested hasCounterpart tracking
                                                      if counterpart
                                                        then W.do
                                                          act (gitPushRestacked remote) [wf|
                                                              {publishPlain}

                                                              {proof}|]
                                                          call_ stackReportFn (arg baseline :> arg tree :> arg proof :> arg (intactNote rung) :> noArgs)
                                                          stop
                                                        else W.do
                                                          call_ stackReportFn (arg baseline :> arg tree :> arg proof :> arg [wf|
                                                              {notPushedNote}

                                                              The counterpart receipt:

                                                              {tracking}|] :> noArgs)
                                                          stop
                                              else W.do
                                                call_ stackReportFn (arg baseline :> arg tree :> arg proof :> arg (notCurrentNote rung) :> noArgs)
                                                stop
                                          Unsettled tree -> W.do
                                            call_ stackReportFn (arg baseline :> arg tree :> arg noProof :> arg (stillRedNote rung) :> noArgs)
                                            stop
                                      Unsettled state -> W.do
                                        call_ stackReportFn (arg baseline :> arg state :> arg noProof :> arg (fixpointNote rung) :> noArgs)
                                        stop

                              -- STEP 3: the Graphite sync. On the plain-git
                              -- path step 1's fetch already did this.
                              case rung of
                                Restack -> W.do
                                  act gtGet [wf|{syncBrief}|]
                                  rewriting
                                Rebase -> rewriting

                        if flagged then pick rung rewrite refused else pick rung refused rewrite

                  -- STEP 1's fetch, on the plain-git path only.
                  case rung of
                    Restack -> probing
                    Rebase -> W.do
                      act (gitFetch remote) [wf|{fetchBrief}|]
                      probing

            if tracked then pick rung onPath offPath else pick rung offPath onPath
  where
    publishGraphite = publishBrief Restack
    publishPlain = publishBrief Rebase

-- | STEP 2, as one handle folding the three receipts it takes.
--
-- The path's own record (@gt ls@, or the decorated log since the base), every
-- branch's tip, and the pre-run tip resolved — the third of which is the one
-- that can fail, and it is asked here so that it fails __before__ the rewrite
-- starts. See 'tipRef'.
stackBaseline :: StackRung -> Text -> Text -> Rhs s 'CodeText
stackBaseline rung base tip =
  panelText
    [ record rung,
      ("tips", ask gitBranchTips [wf|{tipsBrief}|]),
      ("tip", ask (gitRevParse tip) [wf|{tipBrief}|])
    ]
  where
    record Restack = ("stack", ask gtLs [wf|{stackBrief}|])
    record Rebase = ("series", ask (gitLogDecorated base) [wf|{seriesBrief}|])

-- ---------------------------------------------------------------------------
-- The registry's two other columns
-- ---------------------------------------------------------------------------

-- | The one line @wf list@ prints beside each rung.
stackDoc :: StackRung -> Text
stackDoc Restack =
  "skills/restack, Graphite path: gt restack, resolve each stop, prove every commit carried, gt submit --stack"
stackDoc Rebase =
  "skills/restack, plain-git path: rebase --update-refs onto origin/<target>, prove, push this branch with lease"

-- | The page @wf help \<rung\>@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- One text at two settings, for 'stackProgram''s own reason. __It states no
-- price.__ The header above carries the numbers.
stackHelp :: StackRung -> Text
stackHelp r =
  [wft|
  {opening}

  **Inputs.**

  * `trunk` — the skill's target: what the branch is brought up to date with.
    Empty means the trunk, and the program reads that as `main`, the skill's
    own fallback.
    {trunkMeaning}
  * `tip` — this branch's tip *before* the run, and the input the proof is made
    of. It is resolved in the record, before the rewrite starts, so a run that
    cannot name where it started never starts; it is then the argv of the `git
    cherry` the loss decider reads. An empty one is `<no tip given>`, which is
    a revision nothing resolves — so take it first:
    `--input-arg tip="$(git rev-parse HEAD)"`.
  * `agents` — the routing table the shared resolution doctrine is called
    with: which specialist resolves what. Empty is not an empty table, it is
    the skill's step 5 routing, and `wf plan {row} --raw` prints it.

  **Transport.** Unattended, with somewhere to write: an adapter of the run's
  own, and `--scratch "$PWD"`, because the rewrite and the publish act on your
  history and the scratch directory is where an acting turn works -- its
  working directory, not a sandbox: the transport grants an acting turn's
  tool calls wherever they point. A watched pane also works and is the choice to make when you want to
  see a rewrite as it happens.

  ```sh
  wf run {row} --engine acp --adapter claude --require-pinned \
     --scratch "$PWD" \
     --input-arg trunk={trunkEg} --input-arg tip="$(git rev-parse HEAD)" \
     --input-arg agents={agentsEg}
  ```

  **Rehearsal.** All three inputs named empty; the canned table puts the run
  on this rung's path, passes the base, settles both loops on the first trip
  and has `git cherry` find every pre-run commit (and, on the plain-git rung,
  the counterpart receipt say `counterpart`), so the run walks the publishing
  arm end to end:

  ```sh
  wf run {row} --scripted --input-arg trunk= --input-arg tip= \
     --input-arg agents=
  ```

  **Caveats.**

  {rungCaveat}
  * The path is checked, not assumed: `gt parent` is asked first, and a branch
    that is not this row's path stops with nothing touched.
  * The rewrite is started by the program's argv and continued by the fixer
    with the skill's own continue command after each resolution; the loop
    reads `git symbolic-ref HEAD`, which fails exactly while the rewrite is
    stopped. A resolution that would need a guess is aborted with the skill's
    abort command, and the run then reports the branch as not up to date.
  * The proof is read by deciders, not by a reader: the base must be an
    ancestor of HEAD and `git cherry` must find every pre-run commit, or
    nothing is published. A `+` from `git cherry` is not proof of loss — a
    commit the rebase adjusted (its context lines changed) is reported the
    same way — so that run ends NOT PROVEN INTACT and hands you the
    range-diff to judge, as the skill's step 9 asks, before you publish. The proof covers the branch the run is on; the
    skill's per-branch range-diffs of every other moved branch are not taken.
  * There are two bounded loops: the conflicts, then `nix flake check` over the
    settled result. Either can run out, and each has its own ending that keeps
    the work, publishes nothing, and says which one it was.
  * The skill's step 8 — return to the sync, or to step 1, when the base moved
    during the run — is not taken.
  |]
  where
    row = stackRungName r

    opening = case r of
      Restack ->
        [wft|
        `skills/restack/SKILL.md`, Graphite path, as a program: check that
        Graphite tracks the branch and that `gt trunk` is the base, record the
        stack and every tip, `gt get`, `gt restack` with rerere on, resolve
        every stop through the shared doctrine, prove every pre-run commit was
        carried, then
        `gt submit --stack --no-edit --no-interactive`.|]
      Rebase ->
        [wft|
        `skills/restack/SKILL.md`, plain-git path, as a program: check that
        Graphite does not track the branch, fetch, check the base, record the
        series and every tip, rebase the current branch with `--update-refs`,
        `--no-autostash` and rerere on, resolve every stop through the shared
        doctrine, prove every pre-run commit was carried, then push the current
        branch only — and only if it already has a remote counterpart, meaning
        its upstream is `origin/<its own name>` and that ref exists — with
        `git push --force-with-lease --force-if-includes origin HEAD`.|]

    trunkMeaning = case r of
      Restack ->
        [wft|
        `gt trunk` must name it, or the run stops before anything moves: a
          target that is not the trunk re-parents the stack, which the skill
          stops to confirm, and the report names the `gt move` the human runs.|]
      Rebase ->
        [wft|
        The rebase goes onto `origin/<target>`. It stops before anything moves
          when the local target holds commits `origin/<target>` lacks, and —
          with the target left empty — when the remote's default branch is not
          `main`; name the target then.|]

    trunkEg :: Text
    trunkEg = case r of
      Restack -> "main"
      Rebase -> "main"

    agentsEg :: Text
    agentsEg = case r of
      Rebase -> "'haskell-pro for .hs, nix-pro for .nix'"
      Restack -> ""

    rungCaveat = case r of
      Restack ->
        [wft|
        * `gt submit` force-pushes, with lease, every changed branch of the
          stack, which is the skill's own step 10. It refuses a stack that is
          not restacked, and that refusal ends the run.
        * A conflict during `gt get` (step 3) abandons the run before the
          restack starts: resolve it as the `resolve` skill directs, run the
          skill's `gt continue`, and run this row again.|]
      Rebase ->
        [wft|
        * Only the current branch is pushed. Every other branch `--update-refs`
          moved is listed in the report with the command to push it after you
          confirm, and never pushed by this run. The skill's choice of the
          local target when it is ahead, and its question when the two have
          diverged, are both a stop here.
        * The current branch is pushed only when its upstream is
          `origin/<its own name>` and that ref exists, read from a
          `git for-each-ref` receipt with `push.default` and
          `remote.pushDefault` fixed on its command line, so your own push
          settings cannot widen it. A branch made from `origin/main`, one whose
          upstream is on another remote, and one with `origin/<its name>` but
          no upstream set are all left for you to push. A `remote.origin.push`
          refspec of your own is not accounted for.|]

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction.
--
-- @'Agentic.Exec.scriptedDefault'@ answers a flag @yes@, a verdict @APPROVE@
-- and a receipt @DONE@. Three rows steer the run onto its publishing arm:
--
--   * 'pathBrief' answers @no@ on the plain-git rung, so @stack-rebase@ is on
--     its path; the Graphite rung takes the default @yes@.
--   * 'trunkBrief' answers @main@, which is the base an empty @trunk@ means,
--     so the Graphite probe passes; the plain-git probe's two receipts answer
--     empty, which is \"safe\".
--   * 'cherryBrief''s every line begins @-@, so 'commitUnmatched' is false.
--     Change one to @+@ and the not-proven-intact arm runs.
--   * 'counterpartBrief' answers @counterpart@, so on the plain-git rung
--     'hasCounterpart' holds and the push is reached. Answer @none@ and the
--     not-pushed arm runs.
--
-- The repair rows are written anyway: they are the prompts a second trip would
-- send.
stackScript :: StackRung -> [(Text, Text)]
stackScript rung =
  pathRow
    <> [ (trunkBrief, "main"),
         (localBrief, ""),
         (defaultBrief, ""),
         (stackBrief, scriptedStack),
         (seriesBrief, scriptedSeries),
         (tipsBrief, scriptedTips),
         (tipBrief, scriptedTip),
         (resolveRule, scriptedDoctrine),
         (rungRepair rung, scriptedRepair),
         (repairBrief, scriptedRepair),
         (proofBrief, scriptedProof),
         (cherryBrief, scriptedCherry),
         (counterpartBrief, "counterpart")
       ]
  where
    pathRow = case rung of
      Restack -> []
      Rebase -> [(pathBrief, "no")]
    -- fixture bytes, not prose: fake `gt ls` stdout. The fence carries the
    -- exact bytes, glyphs and all.
    scriptedStack =
      [wft|
      ◉ feat/token-refresh (needs restack)
      ◯ feat/token-validate
      ◯ main|]
    -- fixture bytes, not prose: fake `git log --oneline --decorate` stdout.
    scriptedSeries =
      [wft|
      a1b2c3d (HEAD -> feat/token-refresh) Implement refresh token rotation
      b2c3d4e (feat/token-validate) Extract token validation into a module|]
    -- fixture bytes, not prose: fake `git for-each-ref` stdout. The fence
    -- carries the exact bytes, one ref a line.
    scriptedTips =
      [wft|
      a1b2c3d4e5f60718293a4b5c6d7e8f9012345678 feat/token-refresh
      b2c3d4e5f60718293a4b5c6d7e8f90123456789a feat/token-validate
      c3d4e5f60718293a4b5c6d7e8f90123456789ab2 main|]
    scriptedTip = "a1b2c3d4e5f60718293a4b5c6d7e8f9012345678"
    scriptedDoctrine =
      [wft|
      Doctrine for this operation. src/token.rs is touched by both branches:
      feat/token-validate adds the validator, feat/token-refresh adds the
      rotation call. Both additions are orthogonal (a new function and a new
      call site), so a conflict there is combined, never chosen between. Both
      sides' intent is clear from the hunks, so it is resolved directly.|]
    scriptedRepair =
      [wft|
      Resolved src/token.rs on feat/token-refresh: kept the incoming validator
      and the current rotation call, both. Verified: no markers, `make test`
      passes. Marked resolved with `git add`, then continued. Nothing
      committed by hand.|]
    -- fixture bytes, not prose: fake `git range-diff` stdout. The fence carries
    -- the exact bytes, column runs included.
    scriptedProof =
      [wft|
      1:  a1b2c3d =  1:  9f8e7d6 Extract token validation into a module
      2:  b2c3d4e !  2:  8e7d6c5 Implement refresh token rotation|]
    -- Every line begins `-`: every pre-run commit has an equivalent in the new
    -- head, so the proof holds and the intact arm is the one that runs.
    -- fixture bytes, not prose: fake `git cherry` stdout. The fence carries the
    -- exact bytes, one commit a line.
    scriptedCherry =
      [wft|
      - a1b2c3d4e5f60718293a4b5c6d7e8f9012345678
      - b2c3d4e5f60718293a4b5c6d7e8f90123456789a|]
