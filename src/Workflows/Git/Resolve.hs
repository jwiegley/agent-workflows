-- |
-- Module      : Workflows.Git.Resolve
-- Description : The standalone conflict resolution, with its three outcomes checked.
--
-- /Source:/ @skills\/resolve\/SKILL.md@, whole:
--
-- > Use this skill's arguments as guidance to analyze and resolve the merge
-- > conflicts in the current working tree in a way that preserves the
-- > semantics of the incoming changes, while maintaining the intent of the
-- > current working tree's work. Do not commit your work when you're done,
-- > just leave the resolved files in the working tree after you use
-- > @git add@ to mark them resolved.
--
-- __What this is, and what it is not.__ The resolution /doctrine/ already
-- exists: it is @'Workflows.Git.Stack.resolveFn'@, which every @stack@ rung,
-- @wiggum@ and @wiggum-duet@ call. This row __calls__ it once and does not
-- restate it. What no row had is the skill as the owner invokes it — by hand,
-- after a @git merge@, @git rebase@, @git cherry-pick@ or @git stash pop@ has
-- stopped on a conflict — which is the one case no @stack@ rung reaches,
-- because each of those starts the operation itself.
--
-- == The leveling-up
--
-- The skill states three outcomes and checks none of them: the conflicts are
-- resolved, the results are @git add@ed, and nothing is committed. Here each is
-- a command's receipt read by a free decider, never by a model:
--
--   1. __\"Nothing to resolve\" is decided before anything is asked.__
--      @'Workflows.Evidence.gitUnmerged'@ is the first question, and
--      @'Workflows.Deciders.unmergedRemain'@ over it is tier 2: an empty
--      conflict list ends the run there, at one receipt, having asked no model
--      and changed nothing.
--   2. __\"Resolved\" is two receipts.__ No conflict marker survives
--      (@'Workflows.Evidence.gitConflictMarkers'@, an exit code) and no path is
--      still unmerged (@'Workflows.Evidence.gitUnmerged'@ again, read by the
--      same decider).
--   3. __\"@git add@ the results\" is, in the main, item 2's second receipt__:
--      @git add@ is what clears a path's unmerged stages. A third receipt,
--      @'Workflows.Evidence.gitStagedNames'@, lists what is staged against
--      @HEAD@, and @'Workflows.Deciders.somethingStaged'@ reads it — but a
--      stopped merge, rebase, cherry-pick or @stash pop@ has already staged
--      every change that applied cleanly (tested in a scratch repository for
--      all four), so \"something is staged\" is nearly always true and only
--      its absence is evidence of anything.
--   4. __\"Do not commit\" is an absence.__ No argv in this module commits,
--      continues or advances the operation, and the one acting turn is told
--      not to. A turn that committed anyway, or that ran @--abort@, usually
--      leaves nothing staged, which is the fourth ending and is reported as
--      not resolved; nothing here checks that the operation is still in
--      progress, because @git stash pop@ leaves no state that says so.
--
-- Four endings after the resolution, and exactly one of them is a success.
-- Each calls the same 'resolveReportFn' one provenance line apart, so a run
-- whose checks failed cannot come out reading like one whose checks passed.
--
-- == Departures from the row's first sketch, recorded
--
-- The row was first sketched with a branch after each receipt; three things
-- differ.
--
--   * __The three closing receipts are all taken before the first branch.__
--     The sketch branched after each. Taking all three first costs at most two
--     more tool receipts on the failing arms and no model question, and it
--     means every failing report carries the whole of the evidence — a
--     marker report that could not say whether anything was staged would be
--     answering half a question.
--   * __Who advances the operation is said here, not in the doctrine.__ The
--     shared doctrine's staging rule says only what is true of every caller —
--     resolved files are marked with @git add@, the doctrine commits nothing,
--     and whether the stopped operation is continued, and by whom, is said
--     where the doctrine is applied. Here nothing in the run advances it: the
--     acting brief ('resolverBrief') quotes the skill and leaves finishing the
--     operation to the operator.
--   * __The staged check is a receipt and not @git diff --cached --quiet@.__
--     The same yes\/no, but the listing is evidence the report can quote;
--     see @'Workflows.Evidence.gitStagedNames'@.
--
-- And one honest limit the sketch named and this row keeps: \"do not commit\"
-- is checked only as \"something is staged\". A turn that committed and then
-- staged something else would pass, and a conflicted path resolved to exactly
-- @HEAD@'s content is caught only when nothing else is staged — which, during
-- an operation that staged its clean changes, it rarely is. Comparing @HEAD@ before and
-- after would need a receipt as a decider's needle, which is a receipt
-- becoming program text — the one thing this language does not allow. Both are
-- in the help.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE FlexibleContexts #-}
{-# LANGUAGE MonoLocalBinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Git.Resolve
  ( resolveProgram,
    resolveDoc,
    resolveHelp,
    resolveScript,
    resolveReportFn,
    resolveTable,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Git.Stack (StackRung (Restack), resolveFn, stackScript)
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The acting party
-- ---------------------------------------------------------------------------

-- | The one turn in this row with write authority: it edits the conflicted
-- files and stages them.
--
-- A tool and not a model, for @'Workflows.Parties.reporter'@'s reason: an act
-- at @'Agentic.Raw.CodeAck'@ is the only kind of answer the ACP transport
-- grants write authority to. @'Workflows.Git.Stack.resolveFn'@, which writes
-- the doctrine this turn follows, answers text and cannot write at all.
resolver :: Party 'IsTool
resolver = tool "resolver"

-- ---------------------------------------------------------------------------
-- The prose
-- ---------------------------------------------------------------------------

-- | What the first conflict receipt is introduced as.
--
-- /Source:/ @skills\/resolve\/SKILL.md@, \"the merge conflicts in the current
-- working tree\". A second brief, 'unmergedAfterBrief', introduces the same
-- argv after the resolution: an observation is memoized by its question, so
-- the two readings must not be one question.
unmergedBeforeBrief :: Text
unmergedBeforeBrief =
  [wft|
  The paths in conflict before anything is touched, as `git ls-files
  --unmerged` reports them: one line per index stage of each conflicted path.
  An empty list means there is nothing to resolve, and the run ends here
  having changed nothing.|]

-- | What the conflict diff is introduced as.
conflictsBrief :: Text
conflictsBrief =
  [wft|
  The conflicts as `git diff` reports them while the operation is stopped:
  the combined diff of every unmerged path, both sides and their markers.|]

-- | The acting turn's own brief.
--
-- /Source:/ @skills\/resolve\/SKILL.md@, both sentences, carried close to
-- verbatim; the list of commands not to run is that file's \"do not commit\"
-- spelled out, because @git merge --continue@ and its siblings /are/ commits.
-- 'Workflows.Git.Stack.resolveFn' supplies the doctrine — the three-way reading
-- and the orthogonal-combination rule — and is spliced below this, not copied
-- into it.
resolverBrief :: Text
resolverBrief =
  [wft|
  Using the guidance below, analyze and resolve the merge conflicts in the
  current working tree in a way that preserves the semantics of the incoming
  changes, while maintaining the intent of the current working tree's work.
  Follow the resolution doctrine below file by file; where it is silent, read
  the three-way state of the file yourself rather than the two-way block alone.

  Leave no conflict marker in any file. When a file is resolved, use `git add`
  to mark it resolved. Do not commit your work when you're done: just leave
  the resolved files in the working tree. Do not run `git commit`,
  `git merge --continue`, `git rebase --continue`, `git cherry-pick --continue`
  or anything else that records or advances the operation; the operator does
  that after reading this run's report.

  Three checks follow this turn and none of them asks you: a search for
  conflict markers, the list of paths still unmerged, and the list of what is
  staged. Reply DONE when every conflicted path is resolved and added.|]

-- | What the marker sweep is introduced as. Its answer is an exit code.
markersBrief :: Text
markersBrief =
  [wft|
  Search every tracked file for a conflict marker left at the start of a line.
  Yes means a marker is still there and the conflicts are not resolved.|]

-- | What the second conflict receipt is introduced as.
unmergedAfterBrief :: Text
unmergedAfterBrief =
  [wft|
  The paths still in conflict after the resolving turn, as `git ls-files
  --unmerged` reports them. Empty is the only resolved answer.|]

-- | What the staged receipt is introduced as.
--
-- /Source:/ @skills\/resolve\/SKILL.md@'s closing sentence.
stagedBrief :: Text
stagedBrief =
  [wft|
  What is staged against HEAD after the resolving turn, as `git diff --cached
  --name-status` reports it. It includes the changes the stopped operation
  staged itself, so it lists something whether or not a resolution was added;
  a resolution that was committed, or an operation that was aborted, usually
  leaves it empty.|]

-- | The report's own shape.
--
-- /Source:/ the skill has no report section, so this asks for what its three
-- outcomes are: which conflicts there were, how each was resolved, and what
-- the receipts say about resolved, added and not committed.
resolveReportBrief :: Text
resolveReportBrief =
  [wft|
  Write the report of this conflict resolution.

  1. Outcome -- the line you were given, verbatim, first and unedited.
  2. Every path that was in conflict, and for each, what the two sides were
     doing and how the resolution combined or chose between them.
  3. What the receipts below say, quoted where short: paths still unmerged,
     and what is staged.
  4. What is left for the operator. When the outcome is a success, that is
     reviewing the staged result and then finishing the operation with the
     command it needs; nothing has been committed. Otherwise, name exactly
     what is not yet resolved.

  Do not describe an outcome other than the one you were given. Keep raw
  command output out of the report except where a short excerpt is the
  evidence.|]

-- ---------------------------------------------------------------------------
-- The endings
-- ---------------------------------------------------------------------------

-- | Every check passed.
resolvedNote :: Text
resolvedNote =
  [wft|
  Outcome: RESOLVED AND STAGED, NOT COMMITTED. No conflict marker was found in
  any tracked file, `git ls-files --unmerged` is empty -- every conflicted path
  was marked resolved -- and `git diff --cached` lists something staged. Those
  are receipts rather than a reading. What they do not show: the staged list
  includes the changes the operation itself staged when it stopped, so it is
  not evidence that each resolution kept the incoming side; and no receipt
  shows that the operation is still in progress. Nothing in this run
  continued it; finishing it is the operator's step, after checking each
  resolved path in the staged diff.|]

-- | The marker sweep found one.
markersNote :: Text
markersNote =
  [wft|
  Outcome: NOT RESOLVED -- CONFLICT MARKERS REMAIN. `git grep` found a conflict
  marker at the start of a line in at least one tracked file after the
  resolving turn. Whatever is staged is not a resolution. Name every file that
  still carries a marker; do not describe this run as finished.|]

-- | A path is still in conflict.
unmergedNote :: Text
unmergedNote =
  [wft|
  Outcome: NOT RESOLVED -- PATHS STILL UNMERGED. No conflict marker was found,
  but `git ls-files --unmerged` still lists at least one path after the
  resolving turn: it was edited and not marked resolved with `git add`, or not
  resolved at all. Name every such path; do not describe this run as finished.|]

-- | Nothing is staged against @HEAD@.
unstagedNote :: Text
unstagedNote =
  [wft|
  Outcome: NOT RESOLVED -- NOTHING STAGED. No marker remains and no path is
  unmerged, but nothing is staged against HEAD -- not even the changes the
  operation staged when it stopped. Either the resolution was committed, which
  the skill forbids; or the operation was aborted (`git merge --abort`,
  `git rebase --abort` and their siblings put HEAD and the index back, which
  also leaves nothing staged); or every change, the conflicts included, came
  out as exactly HEAD's content, which would discard the incoming side. Check
  the history and whether the operation is still in progress, and say which;
  do not describe this run as finished.|]

-- ---------------------------------------------------------------------------
-- Tier 1: the two inputs, read before the program exists
-- ---------------------------------------------------------------------------

-- | The skill's arguments, or the sentence an absent one earns.
guidanceOf :: Text -> Text
guidanceOf g
  | T.null (T.strip g) =
      [wft|
      None was given. Resolve from the conflicts and the history alone, and do
      not invent a preference neither side expressed.|]
  | otherwise = T.strip g

-- | The one argument @'Workflows.Git.Stack.resolveFn'@ takes: who resolves
-- which conflict, and then the operator's guidance.
--
-- An empty @agents@ is not an empty table, it is \"resolve directly\" — the
-- skill names no specialist — and an empty @guidance@ is 'guidanceOf''s
-- sentence. Both are ordinary Haskell over the invocation, so neither costs a
-- question or a path, and @wf plan resolve --raw@ prints the argument.
resolveRouting :: Text -> Text -> Text
resolveRouting agents guidance =
  [wft|
  {routing}

  The operator's guidance for this resolution:

  {given}|]
  where
    routing
      | T.null (T.strip agents) =
          "No routing was given: resolve every conflict directly."
      | otherwise = T.strip agents
    given = guidanceOf guidance

-- ---------------------------------------------------------------------------
-- The report, and the table
-- ---------------------------------------------------------------------------

-- | The report every post-resolution ending calls, one argument apart.
--
-- Five parameters in the order the body reads them, and @provenance@ last for
-- @'Workflows.Git.Stack.stackReportFn'@'s reason: it is what the arms differ
-- in, so a reader of a call site meets it where the difference is.
resolveReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText, 'CodeText, 'CodeText] 'CodeAck
resolveReportFn =
  function
    "resolve.report"
    ( takes @"before" Text
        . takes @"doctrine" Text
        . takes @"after" Text
        . takes @"staged" Text
        . takes @"provenance" Text
        $ noParams
    )
    \before doctrine after staged provenance -> W.do
      act reporter [wf|
          {resolveReportBrief}

          {provenance}

          The paths in conflict before the resolving turn:

          {before}

          The resolution doctrine the turn followed:

          {doctrine}

          The paths still unmerged after it (empty is resolved):

          {after}

          What is staged against HEAD after it:

          {staged}

          Write the report, then reply DONE.|]
      done

-- | The table 'resolveProgram' hands @'Agentic.Workflow.defining'@: the shared
-- doctrine and this row's report.
resolveTable :: [SomeFn]
resolveTable = [SomeFn resolveFn, SomeFn resolveReportFn]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | Read the conflicts; resolve and stage them in one acting turn under the
-- shared doctrine; then check the three outcomes for nothing.
--
-- Two inputs: @guidance@ is the skill's arguments, and @agents@ is the routing
-- table the doctrine is called with. Neither shapes the program; both are
-- defines decided in Haskell ('resolveRouting', 'guidanceOf').
resolveProgram :: Parameterized
resolveProgram =
  taking (input "guidance" :> input "agents" :> noInputs) \guidance agents ->
    let routing = resolveRouting agents guidance
        steer = guidanceOf guidance
     in defining resolveTable W.do
          -- Is there anything to resolve? A receipt and a free test: an empty
          -- list is the successful ending that asks no model at all.
          before <- ask gitUnmerged [wf|{unmergedBeforeBrief}|]
          conflicted <- tested unmergedRemain before

          if conflicted
            then W.do
              conflicts <- ask (gitDiff []) [wf|{conflictsBrief}|]

              -- The doctrine, called and not copied: the body every `stack`
              -- rung calls, with this run's routing and guidance as its one
              -- argument.
              doctrine <- call resolveFn (arg routing :> noArgs)

              -- The one turn with write authority.
              act resolver [wf|
                  {resolverBrief}

                  The operator's guidance:

                  {steer}

                  The resolution doctrine:

                  {doctrine}

                  The paths in conflict:

                  {before}

                  The conflicts:

                  {conflicts}|]

              -- The skill's three outcomes, as receipts, all taken before the
              -- first branch so every ending's report carries all of them.
              markers <- passes gitConflictMarkers [wf|{markersBrief}|]
              after <- ask gitUnmerged [wf|{unmergedAfterBrief}|]
              stillUnmerged <- tested unmergedRemain after
              staged <- ask gitStagedNames [wf|{stagedBrief}|]
              added <- tested somethingStaged staged

              if markers
                then W.do
                  call_ resolveReportFn (arg before :> arg doctrine :> arg after :> arg staged :> arg markersNote :> noArgs)
                  stop
                else
                  if stillUnmerged
                    then W.do
                      call_ resolveReportFn (arg before :> arg doctrine :> arg after :> arg staged :> arg unmergedNote :> noArgs)
                      stop
                    else
                      if added
                        then W.do
                          call_ resolveReportFn (arg before :> arg doctrine :> arg after :> arg staged :> arg resolvedNote :> noArgs)
                          stop
                        else W.do
                          call_ resolveReportFn (arg before :> arg doctrine :> arg after :> arg staged :> arg unstagedNote :> noArgs)
                          stop
            else stop

-- ---------------------------------------------------------------------------
-- The registry's other columns
-- ---------------------------------------------------------------------------

-- | The one line @wf list@ prints.
resolveDoc :: Text
resolveDoc =
  "skills/resolve: resolve and `git add` the tree's conflicts, never commit; each outcome a receipt"

-- | The page @wf help resolve@ prints under the computed header. It states no
-- price: the header carries the numbers.
resolveHelp :: Text
resolveHelp =
  [wft|
  `skills/resolve/SKILL.md` as a program: resolve the merge conflicts in the
  working tree, preserving the semantics of the incoming changes while
  maintaining the intent of the current work; `git add` the results; commit
  nothing. The skill states those three outcomes and checks none of them. Here
  each is a command's receipt read by a free test rather than by a model, and
  the report says which one failed.

  The run first lists the paths in conflict with `git ls-files --unmerged`. An
  empty list ends it at once, having asked no model and changed nothing. With
  conflicts, it reads them with `git diff`, calls the resolution doctrine the
  `stack` rows and the wiggums share — which commits nothing and leaves the
  operation stopped — and gives one acting turn the doctrine and the conflicts
  to resolve and stage. Three receipts follow: a `git grep` for conflict
  markers, `git ls-files --unmerged` again, and `git diff --cached
  --name-status`. The report then names one of four outcomes — resolved and
  staged, markers remain, paths still unmerged, or nothing staged — and only
  the first is a success.

  **Inputs.**

  * `guidance` — the skill's arguments: what to preserve, or how to read the
    two sides. Empty means none was given, and the doctrine is told so rather
    than left to invent a preference.
  * `agents` — the routing table the shared doctrine is called with: which
    specialist takes which conflict. Empty is not an empty table; it means
    every conflict is resolved directly, and `wf plan resolve --raw` prints it.

  **Transport.** Unattended, with somewhere to write: an adapter of the run's
  own, and `--scratch "$PWD"`, because the resolving turn edits and stages
  files and the scratch directory is where an acting turn works (a working directory, not a sandbox).
  Start it from the root of the checkout whose merge, rebase, cherry-pick or
  stash has stopped on a conflict.

  ```sh
  wf run resolve --engine acp --adapter claude --require-pinned \
     --scratch "$PWD" \
     --input-arg guidance='keep the incoming validator and the rotation call' \
     --input-arg agents='haskell-pro for .hs files'
  ```

  **Rehearsal.** Both inputs named empty. The canned table reports one
  conflicted path, answers the marker sweep no, the second conflict list
  empty and the staged list with the resolved file, so the run walks the
  resolved-and-staged ending. Each other ending is one canned answer away.

  ```sh
  wf run resolve --scripted --input-arg guidance= --input-arg agents=
  ```

  **Caveats.**

  * "Do not commit" is an absence: no command in this row commits, continues
    or advances the operation, and the resolving turn is told not to. It is
    checked only as far as a receipt can check it — a turn that committed
    usually leaves nothing staged, and that ending is reported as not
    resolved. A turn that committed and then staged something else would pass.
  * The staged check is weak. A stopped merge, rebase, cherry-pick or
    `stash pop` has already staged every change that applied cleanly, so
    "something is staged" is nearly always true before the resolving turn
    starts; what shows that the conflicted paths were added is the empty
    unmerged list. A conflicted path resolved to exactly HEAD's content — the
    incoming side discarded, the failure the skill exists to prevent — is
    therefore reported as resolved whenever anything else is staged; read the
    staged diff of each conflicted path before finishing the operation.
  * Nothing checks that the operation is still in progress: `git stash pop`
    leaves no state that says so, so no one check is right for all four. A
    turn that ran `git merge --abort` (or a sibling) leaves no marker, nothing
    unmerged and nothing staged, and is reported under the nothing-staged
    ending, whose report names abort as one of its causes.
  * The marker sweep reads every tracked file, not only the paths that were in
    conflict, because a command's arguments cannot come from an earlier
    receipt. A repository that keeps conflict markers in a test fixture reports
    markers on every run. A line of equals signs alone is not counted: it is a
    Markdown and reStructuredText underline.
  * Finishing the operation — `git commit`, `git merge --continue`,
    `git rebase --continue` — is the operator's step, after reading the report.
  |]

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of its
-- rendered prompt by construction. The doctrine is answered by
-- @'Workflows.Git.Stack.stackScript'@'s own row, appended last, as
-- @wiggum@ does: one canned doctrine for the one shared function, and this
-- table's fixtures are written about the same file it names.
--
-- __Four rows steer the run, and each is one edit from another ending.__
--
--   * 'unmergedBeforeBrief' answers three stage lines for @src\/token.rs@, so
--     'Workflows.Deciders.unmergedRemain' says conflicted and the run reaches
--     the resolution. Answer it empty and the run ends at the first receipt:
--     nothing to resolve.
--   * 'markersBrief' answers @no@. Delete the row and
--     @'Agentic.Exec.scriptedDefault'@ answers a flag @yes@: markers remain.
--   * 'unmergedAfterBrief' answers empty. Give it a stage line and the run
--     reports paths still unmerged.
--   * 'stagedBrief' answers one modified path. Answer it empty and the run
--     reports nothing staged.
--
-- All five endings exit @0@: an ending is a branch the program takes, not a
-- failure of the run.
resolveScript :: [(Text, Text)]
resolveScript =
  [ (unmergedBeforeBrief, scriptedUnmerged),
    (conflictsBrief, scriptedConflicts),
    (markersBrief, "no"),
    (unmergedAfterBrief, ""),
    (stagedBrief, "M" <> tab <> "src/token.rs")
  ]
    <> stackScript Restack
  where
    tab :: Text
    tab = "\t"
    -- fixture bytes, not prose: fake `git ls-files --unmerged` stdout, the
    -- base, ours and theirs of one path. The tab before each path is a hole,
    -- because a fence carries no literal tab.
    scriptedUnmerged =
      [wft|
      100644 3b18e512dba79e4c8300dd08aeb37f8e728b8dad 1{tab}src/token.rs
      100644 9c0f2d4e5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d 2{tab}src/token.rs
      100644 5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f 3{tab}src/token.rs|]
    -- fixture bytes, not prose: fake `git diff` stdout for that path while the
    -- operation is stopped. The fence carries the exact bytes, column runs
    -- and markers included.
    scriptedConflicts =
      [wft|
      diff --cc src/token.rs
      index 9c0f2d4,5e6f7a8..0000000
      --- a/src/token.rs
      +++ b/src/token.rs
      @@@ -12,7 -12,7 +12,11 @@@ pub fn refresh(token: &Token) -> Result
            let claims = decode(token)?;
      ++<<<<<<< HEAD
       +    rotate(&claims)?;
      ++=======
      +     validate(&claims)?;
      ++>>>>>>> feat/token-validate
            Ok(claims.into())|]
