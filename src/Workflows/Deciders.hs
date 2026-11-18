-- |
-- Module      : Workflows.Deciders
-- Description : The free tests — every classification the corpus pays a model for.
--
-- __Provenance.__ @~\/src\/nix\/config\/ai\/skills\/parallel\/SKILL.md@
-- (@PARENT_HISTORY_ABSENT@); @skills\/wiggum\/SKILL.md@ (the done sentinel);
-- @skills\/fix-ci\/SKILL.md@ (the check status); @skills\/restack\/SKILL.md@
-- (the base probe); @skills\/resolve\/SKILL.md@, @skills\/halt\/SKILL.md@,
-- @skills\/fix\/SKILL.md@, @skills\/comment-audit\/SKILL.md@ and the others
-- each define names.
--
-- __Four sources were retired, and the needles read from them are now this
-- repository's own.__ @commands\/deep-review.md@ Step 2 (the extension table
-- behind 'touches') was deleted from the corpus in nix @b8979411@
-- (2026-10-29) with no successor; @agents\/elisp-reviewer.md@ (@lexical-binding@
-- on the first line), @agents\/coq-reviewer.md@ (@Admitted@) and
-- @agents\/rust-reviewer.md@ (@// SAFETY:@) were deleted with the rest of the
-- reviewer agents in @983877a2@ (2026-11-13), also with no successor. A
-- haddock below marked /Source (retired):/ names where its needle was read,
-- not a file that exists today.
--
-- Each of those is a __pure test on text already in hand__, and in the corpus
-- each costs a model call — or worse, is a thing a model is asked to report
-- about itself. @'Agentic.Workflow.matches'@ asks nothing and costs nothing in
-- any fold, so writing one where an asked flag stood is __one fewer question on
-- every path, the same number of paths, and the same rung__.
--
-- The needles are literal program text and never words: a needle a model could
-- author is a test a model chooses, which is not a decider.
--
-- == The house rule: decide as early as possible
--
-- Three tiers, and a workflow should reach for the lowest one that can answer.
--
-- +------+---------------------------------+---------------------+-------------------------------------------+
-- | tier | mechanism                       | costs               | when                                      |
-- +======+=================================+=====================+===========================================+
-- | 1    | ordinary Haskell, over a        | zero questions,     | the fact is in the invocation: which      |
-- |      | @'Agentic.Workflow.taking'@     | __zero paths__      | languages the diff touches, which rung,   |
-- |      | input, before the @Program@     |                     | which roster                              |
-- |      | exists                          |                     |                                           |
-- +------+---------------------------------+---------------------+-------------------------------------------+
-- | 2    | 'Agentic.Workflow.matches', over | zero questions,     | the fact exists only after the world ran  |
-- |      | a receipt                       | one path            | something: a sentinel, a head oid, a gate |
-- +------+---------------------------------+---------------------+-------------------------------------------+
-- | 3    | an asked flag                   | one question        | the fact is a judgment                    |
-- +------+---------------------------------+---------------------+-------------------------------------------+
--
-- Tier 1 is the one nothing in the corpus can reach: @supply@ builds the
-- 'Agentic.Builder.Program' /after/ the inputs are known, so
-- @plan --input-arg paths=…@ prints the exact roster that will run, and the
-- operator sees it before spending. 'touches' is that tier; everything else
-- here is tier 2.
{-# LANGUAGE OverloadedStrings #-}

module Workflows.Deciders
  ( -- * Tier 1 — decided in Haskell, before the program exists
    pathsOf,
    touches,
    judgeIsElsewhere,

    -- * Tier 2 — decided over a receipt, for zero questions
    saysDone,
    saysComplete,
    historyAbsent,
    isGreen,
    isRed,
    noConflictMarkers,
    hasAdmitted,
    everyUnsafeHasSafety,
    lexicalBindingFirstLine,
    headMatches,
    incompleteFanOut,
    treeDirty,
    unmergedRemain,
    somethingStaged,
    openPullRequest,
    trunkNamed,
    baseUnsafe,
    observationsPending,
    auditIncomplete,

    -- * Tier 2 — over a sentinel the asking brief spelled out
    unreconciled,
    startOverRecommended,
    noRowsReturned,
    noOpenDecisions,

    -- * Tier 2 — over a draft, for the phrases a voice bans
    johnwSlop,
  )
where

import Agentic.Runtime.Facts
  ( routeDefaultLabel,
    routedBackend,
    sharesOneSession,
  )
import Agentic.Workflow (Decider (..))
import Data.Text (Text)
import qualified Data.Text as T

-- ---------------------------------------------------------------------------
-- Tier 1
-- ---------------------------------------------------------------------------

-- | The paths in a @--input-arg paths=…@ value: one per line, blanks dropped.
--
-- Ordinary Haskell over ordinary 'Text'. What comes out of it selects a roster
-- or a set of receipts (@dead-code@'s analyzers, @productize@'s tool seats)
-- __before__ the program is built, which is why the dispatch adds no node, no
-- question and no path.
pathsOf :: Text -> [Text]
pathsOf = filter (not . T.null) . map T.strip . T.lines

-- | Does any of these paths end in this suffix?
--
-- /Source (retired):/ @commands\/deep-review.md@ Step 2's extension table,
-- which in the corpus was a thing a coordinator model was told to compute and
-- here is a three-line function. Its callers hand it a glob column —
-- 'Workflows.EliminateDeadCode.analyzerTable''s, @productize@'s preferences
-- table — and it says whether the file list reaches that row.
touches :: [Text] -> Text -> Bool
touches ps suffix = any (suffix `T.isSuffixOf`) ps

-- | __Is the judge reachable in a conversation no work-side question touches?__
--
-- The arguments are @run.routes@, @run.engine@, the judge's pin and __every pin
-- the work reaches__. Tier 1 throughout: ordinary Haskell over two run facts and
-- a list of names fixed at compile time, taken before the
-- 'Agentic.Builder.Program' exists, so it costs zero questions and zero paths
-- and selects between two /programs/ rather than two paths.
--
-- Two clauses, and the first is the one that has always been there.
--
--   (a) No answerer this run reaches shares one conversation with the rest of
--       it. Under @--engine acp@ every question opens a session of its own, so
--       the judge has read nothing whatever the routes say — and an /unbound/
--       fact reads as 'False' here, which is what lets @plan@, @cost@ and
--       @--scripted@ price and rehearse the loop rather than the refusal.
--
--   (b) The judge's backend is the backend of __no__ work-side pin, and is not
--       the default. Both halves are load-bearing and neither implies the other.
--       The default carries every question the row does not pin itself — every
--       borrowed callee's unpinned ask, every tool, every person, every unrouted
--       receipt — so a judge on the default is a judge that read the commit
--       decomposition, the conflict resolution and the cleanup review. And a pin
--       the row /does/ reach can be moved onto the judge's backend one
--       @--route@ at a time: @--route opus=deck:\<judge\>@ carries
--       @model \"decompose\"@, @model \"resolve\"@, @model \"cleanup-review\"@
--       and the audit's @reasoning@ stances into the judge's pane while leaving
--       the judge off the default and off the worker's pin — which a comparison
--       against two names accepts, and which this one refuses. That is why the
--       fourth argument is a list.
--
--       An /empty/ list reduces the clause to @judge \/= dflt@, and that is the
--       right reading rather than a degenerate one: a row with no work-side pin
--       has all of its work on the default.
--
-- __Where the list comes from, and why it is a list of names rather than the
-- program's own answer.__ Every literal any @'Agentic.Workflow.servedBy'@ in
-- the rows this gate serves — the two @wiggum@ rows and every callee they
-- borrow — is given is one of six names, and all six are spelled in
-- "Workflows.Parties" — @'Workflows.Parties.ladderPins'@ and the two pins beside
-- them, together @'Workflows.Parties.routablePins'@ — so a list assembled there
-- is complete by construction: a pin cannot enter those rows without a name
-- entering that module. (Rows outside that family pin some questions to names
-- of their own — @hello-world@'s profile, @translate-en@'s stages,
-- @review-heavy@'s named agents — and none of those questions is reachable from
-- either @wiggum@ row.) The other candidate is the /program's/ own answer,
-- @Agentic.Chains.servedChains@, published as @wf list --json@'s @pins@ array,
-- and it is rejected twice over: it needs a built 'Agentic.Builder.Program',
-- which is exactly what this gate runs before — reading it here would cost the
-- tier and with it the property that the refusing arm is a smaller /program/ —
-- and it knows pins and not roles, so it cannot say which of them carries work.
-- It is used as the __check__ instead: @ci\/workflows.sh@ holds each caller's
-- list against that array, so a name in one and not the other fails a gate
-- rather than opening a hole.
--
-- __The judge's own pin belongs in the list whenever the row's work is on it__,
-- and that is why the caller states the list rather than this function deriving
-- it by deleting the judge's name. @wiggum@'s judge is @model \"done-criteria\"@
-- and its round account is @model \"round-account\"@, both on
-- @'Workflows.Parties.reasoning'@, both therefore served by @opus@ — so @opus@ is
-- a work-side pin /and/ the judge's pin, @judge@ is in @works@ under every table
-- there is, and the predicate reduces to
-- @not ('Agentic.Workflow.sharesOneSession' engine)@: the blanket refusal that
-- row had before, word for word. A gate that deleted the judge's pin from the
-- list would instead have accepted
-- @wf run wiggum --session \<W\> --route opus=deck:\<J\>@, which puts the judge
-- and the round account in one pane and is the very thing being refused.
--
-- __Why the two facts are both needed and neither derives the other.__
-- @run.routes@ says where a question goes; @run.engine@ says whether going
-- there means /sharing/. Two pins routed to one @acp:@ adapter share a process
-- and not a conversation, so the route table alone cannot answer this, and the
-- engine fact alone carries no names.
--
-- __The comparison is over backend /spellings/, and cannot be otherwise.__
-- @run.routes@ carries each backend as the runner resolved it — @deck:@ followed
-- by whatever the operator typed — and @agent-deck@ takes @\<id|title\>@ for
-- every one of the three verbs this tree uses (@session send@, @session show@,
-- @session output@). So one pane named by its id in one @--route@ and by its
-- title in another is /two texts/ here, and this predicate reads them as two
-- panes and accepts. There is no resolution machinery on this side and there
-- should not be: resolving a selector means calling @agent-deck@, which would
-- cost the purity and the tier that make the refusing arm a different program.
-- __Give the gate one selector vocabulary — ids everywhere or titles
-- everywhere__; a textual check cannot know that two names for one pane are one
-- pane, and an operator who mixes them has defeated it without being told.
--
-- __Two constraints it inherits__, stated so nobody has to rediscover them.
-- Clause (a) rests on an ACP adapter opening a fresh session per question; if a
-- flag ever exposed the contrary, @run.engine@ would say so, @S@ would flip and
-- clause (b) would carry the whole gate — which it can, because two @acp:@
-- routes are two distinct backends. Clause (b) rests on there being no
-- backend-level fail-over: a route is a total function of the pin, fixed for the
-- run, and a route whose backend is dead is a dead question rather than a
-- question that silently tries elsewhere.
judgeIsElsewhere :: Text -> Text -> Text -> [Text] -> Bool
judgeIsElsewhere routes engine judgePin workPins =
  not (sharesOneSession engine)
    || (judge `notElem` works && judge /= dflt)
  where
    judge = routedBackend routes judgePin
    works = map (routedBackend routes) workPins
    dflt = routedBackend routes routeDefaultLabel

-- ---------------------------------------------------------------------------
-- Tier 2
-- ---------------------------------------------------------------------------

-- $tier2
--
-- Each is a @(Decider, [needle])@ pair, spelled once. A workflow writes
--
-- > ok <- uncurry matches saysDone status
--
-- and nothing spells a needle twice. The pair is the unit because a decider
-- without its needles is half a test, and the corpus's own drift was exactly
-- there: three files carried the history sentinel and two of them spelled it
-- differently.

-- | @DONE@ as the last non-empty line — the receipt shape every act in this
-- tree asks for.
saysDone :: (Decider, [Text])
saysDone = (LastNonEmptyLineIs, ["DONE"])

-- | @WORK COMPLETE@ against @WORK REMAINS@.
--
-- /Source:/ @skills\/wiggum\/SKILL.md@'s continuation loop, which states the
-- two outcomes as its Definition of Done holding or the loop going round again
-- — the words themselves are this repository's ("Workflows.Escalation"'s
-- vocabulary) — and @incite@'s @tripEnding@, which is the same sentinel one
-- repository over. The @BLOCKED@
-- ending is not tested here: it is a __third__ answer and belongs to
-- 'Workflows.Escalation', not to a two-way flag.
saysComplete :: (Decider, [Text])
saysComplete = (LastNonEmptyLineIs, ["WORK COMPLETE"])

-- | @PARENT_HISTORY_ABSENT@ as the reply's last non-empty line.
--
-- /Source:/ @skills\/parallel\/SKILL.md@, @## Context inheritance is
-- runner-dependent@, steps 2 and 3. In the corpus the reply is checked by that
-- skill's @scripts\/verify-history-isolation.py@, which \"exits 0 … only when
-- the response — plain text or one PAL ToolOutput — is exactly that marker\":
-- it trims surrounding whitespace and then requires the __whole__ response to
-- equal @PARENT_HISTORY_ABSENT@, byte for byte.
--
-- __This test is laxer than that script, and it cannot be made exact here.__
-- @'Agentic.Workflow.Decider'@ has four algorithms and none of them is
-- whole-answer equality: 'LastNonEmptyLineIs' (this one) reads only the last
-- non-empty line, so a reply with any preamble above a final marker line
-- passes; and every decider compares lines that agent-cat has ASCII-lowercased
-- and stripped of surrounding backticks, asterisks, underscores, spaces and
-- dots (@Agentic.Text.dlines@), so @`parent_history_absent`.@ passes too. The
-- other three algorithms are /any-line/ tests and laxer still, and two
-- deciders in sequence would add a path to every caller without reaching
-- equality either (no decider can say \"no other line\"). The faithful fix is a
-- fifth algorithm in agent-cat — whole-answer equality after trimming — after
-- which this pair changes and no caller's path count moves. Until then the
-- callers ('Workflows.Wiggum', 'Workflows.WiggumDuet', 'Workflows.Fess',
-- 'Workflows.Review.Heavy') state the probe they run, not the script's.
historyAbsent :: (Decider, [Text])
historyAbsent = (LastNonEmptyLineIs, ["PARENT_HISTORY_ABSENT"])
-- | A check run that finished clean.
--
-- /Source:/ @skills\/fix-ci\/SKILL.md@, which monitors the checks with @gh@
-- \"until everything passes\" and reasons about what it saw. Note that a real gate does not need this at all: an exit
-- code is a @flag@ or a @verdict@ directly (see 'Workflows.Gates'). It is here
-- for the case where the status arrived as /text/ inside something larger.
isGreen :: (Decider, [Text])
isGreen = (AnyLineStartsWith, ["All checks were successful", "✓ "])

-- | A check run with something red in it.
--
-- /Source:/ @incite@'s @isRed@, whose needle keeps its trailing space
-- deliberately: a needle is not trimmed, so @anyLineStartsWith [\"✗ \"]@ pins
-- @isRed \"✗\" == False@ exactly as the original does.
isRed :: (Decider, [Text])
isRed = (AnyLineStartsWith, ["✗ ", "fail", "FAIL"])
-- | No conflict marker survived a resolution.
--
-- /Source:/ @skills\/resolve\/SKILL.md@ and @skills\/restack\/SKILL.md@ step 6
-- (\"zero conflict markers remain\"), whose postcondition is exactly this and
-- is checked by reading. Used __negated__:
-- the resolution is done when this is false.
noConflictMarkers :: (Decider, [Text])
noConflictMarkers = (AnyLineStartsWith, ["<<<<<<<", "=======", ">>>>>>>"])

-- | An @Admitted@ survived.
--
-- /Source (retired):/ @agents\/coq-reviewer.md@ priority 1: \"an @Admitted@ in non-draft
-- code is a critical finding.\" A critical finding that a grep decides is a
-- critical finding nobody has to be trusted about.
hasAdmitted :: (Decider, [Text])
hasAdmitted = (AnyLineStartsWith, ["Admitted."])

-- | Every @unsafe@ block carries its @// SAFETY:@ comment.
--
-- /Source (retired):/ @agents\/rust-reviewer.md@ priority 1. This one is a __partial__
-- test and the haddock says so: it detects the presence of the comment
-- convention, not its correctness, and the file's own demand was that the
-- invariant actually holds — which is a judgment and therefore tier 3. The
-- decider is worth having anyway, because the cheap half of the question should
-- not cost a model call before the expensive half is asked.
everyUnsafeHasSafety :: (Decider, [Text])
everyUnsafeHasSafety = (AnyLineStartsWith, ["// SAFETY:"])

-- | The Emacs Lisp cookie.
--
-- /Source (retired):/ @agents\/elisp-reviewer.md@ priority 1, which was stated as a test on
-- the __first line__ of the file. 'ContainsLine' is exact line equality, so a
-- file whose cookie is on line three fails it — which is the rule as written.
lexicalBindingFirstLine :: (Decider, [Text])
lexicalBindingFirstLine = (ContainsLine, [";;; -*- lexical-binding: t; -*-"])

-- | The head is still where the review started.
--
-- /Source:/ the retired @review-github-pr@ command (deleted in nix @b8979411@)
-- and @skills\/bugbot\/SKILL.md@'s
-- \"pushed head\", which pin a head and then hope. The needle is the oid the caller bound
-- earlier in the run, so this is the one decider whose needles are computed —
-- from a __receipt__, never from an answer.
headMatches :: Text -> (Decider, [Text])
headMatches oid = (LastNonEmptyLineIs, [oid])

-- | A synthesis that refused because a block was missing.
--
-- /Source:/ 'Workflows.Panels.refusingSynthesis', whose contract this is the
-- other half of: the brief tells the model to answer @INCOMPLETE: …@ and this
-- is what reads it, for free, so the refusal is a branch the program takes and
-- not a string a reader notices.
incompleteFanOut :: (Decider, [Text])
incompleteFanOut = (AnyLineStartsWith, ["INCOMPLETE:"])
-- | Anything at all in @git status --porcelain@.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 6 — \"When a half-done unit stays
-- uncommitted, the report itself names its paths and warns that they are lost
-- if this machine goes away before a session resumes them\" — whose condition
-- is a fact about the tree the skill states and never tests.
--
-- __The needle list is the porcelain format's own alphabet, and it is
-- exhaustive.__ @git status --porcelain@ prints nothing for a clean tree and
-- otherwise one @XY path@ line per entry, where @X@ is one of these nine
-- characters. A needle is not trimmed, so the single space matches an unstaged
-- modification (@\" M\"@) exactly as @\"?\"@ matches an untracked file: between
-- them the nine cover every line the command can write, which is what makes
-- \"any output at all\" decidable with a prefix test.
treeDirty :: (Decider, [Text])
treeDirty = (AnyLineStartsWith, [" ", "M", "A", "D", "R", "C", "U", "?", "!"])

-- | Anything at all in @git ls-files --unmerged@: a path is still in conflict.
--
-- /Source:/ @skills\/resolve\/SKILL.md@, whose subject is the conflicts in the
-- tree and whose closing clause is \"use @git add@ to mark them resolved\" — a
-- postcondition the skill states and never tests.
--
-- __The needle list is the index's mode alphabet, and it is exhaustive__, for
-- 'treeDirty''s reason: @git ls-files --unmerged@ prints nothing when no path is
-- in conflict and otherwise one @MODE OID STAGE\\tPATH@ line per entry, and the
-- index records exactly these four modes — a regular file, an executable, a
-- symbolic link and a submodule. See 'Workflows.Evidence.gitUnmerged'.
unmergedRemain :: (Decider, [Text])
unmergedRemain = (AnyLineStartsWith, ["100644", "100755", "120000", "160000"])

-- | Anything at all in @git diff --cached --name-status@: something is staged
-- against @HEAD@.
--
-- /Source:/ @skills\/resolve\/SKILL.md@'s \"leave the resolved files in the
-- working tree after you use @git add@\". Over a tree whose conflicts are gone,
-- a resolution that was added and __not committed__ is a difference between
-- the index and @HEAD@; a turn that committed against the rule leaves none.
--
-- __The needles are @--name-status@'s status alphabet, and it is exhaustive__:
-- every line the command writes begins with one of these nine letters (added,
-- copied, deleted, modified, renamed, type-changed, unmerged, unknown, broken),
-- so \"any output at all\" is a prefix test. See
-- 'Workflows.Evidence.gitStagedNames'.
somethingStaged :: (Decider, [Text])
somethingStaged = (AnyLineStartsWith, ["A", "C", "D", "M", "R", "T", "U", "X", "B"])
-- | An open pull request already mentions the issue.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s @NOTE@, and
-- @'Workflows.Evidence.ghPrSearch'@'s @--jq@, which is what gives the receipt a
-- shape this needle can test: one URL per hit, nothing at all for none.
openPullRequest :: (Decider, [Text])
openPullRequest = (AnyLineStartsWith, ["https:"])

-- | Graphite names this branch as the stack's trunk.
--
-- /Source:/ @skills\/restack\/SKILL.md@'s Graphite path: \"The base is the
-- stack's trunk (@GIT_EDITOR=true gt trunk@). A target naming any other branch
-- re-parents the stack: stop and confirm that with me first\". The needle is
-- the base the run will prove against, which is a program input
-- ('observationsPending''s rule: a needle may be computed from the invocation,
-- never from an answer), so the @gt trunk@ receipt either names it — and the
-- base is the trunk — or it does not, and the run stops before anything moves.
-- See 'Workflows.Evidence.gtTrunk'.
trunkNamed :: Text -> (Decider, [Text])
trunkNamed base = (ContainsLine, [base])

-- | The plain-git restack's base is not safe to take without asking.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 1. The two needles are the two
-- receipts' own sentinels, each written by a @--format@ this tree chose:
-- @ahead:@ is 'Workflows.Evidence.gitLocalAhead' finding a local target that
-- holds commits its remote-tracking ref lacks (the skill's \"ahead\" and
-- \"diverged\" cases), and @other:@ is 'Workflows.Evidence.gitRemoteDefault'
-- finding a remote default branch other than the one the run will rebase onto.
-- Either one stops the run before anything moves.
baseUnsafe :: (Decider, [Text])
baseUnsafe = (AnyLineStartsWith, ["ahead:", "other:"])

-- | An observation file is still waiting in the directory the run was given.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@, the consumer
-- role's @**Cleanup loop.**@ (successor of @commands\/partner-cleanup.md@'s) —
-- \"Repeat until the observations directory has no regular, non-hidden @*.md@
-- files\".
--
-- The needle is the directory, which is a program /input/: this is
-- 'headMatches'\' company and 'Workflows.Git.Commit.treeNeedle'\'s rule — a
-- needle may be computed from the invocation, never from an answer. See
-- @'Workflows.Evidence.mdFilesIn'@ for why the receipt is a @find@ and not an
-- @ls@.
observationsPending :: Text -> (Decider, [Text])
observationsPending dir = (AnyLineStartsWith, [dir <> "/"])

-- | The comment-audit manifest still has entries nobody has judged.
--
-- /Source:/ @skills\/comment-audit\/SKILL.md@ step 6 — \"the audit is complete
-- only when the manifest reports zero pending __and__ the file\/comment
-- denominator reconciliation has no unclassified supplemental entry\" — read
-- against the extractor's own closing line, which is either
-- @AUDIT INCOMPLETE: \<n\> comment(s) still pending.@ or
-- @EXTRACTED INVENTORY COMPLETE: …@.
--
-- __The gate has two conjuncts and exactly one of them is decidable.__ This is
-- the first: a count the tool prints, tested for nothing. The second — whether
-- the extractor /missed/ anything — is a judgment about a heuristic tokenizer's
-- blind spots, and the script says so itself on its next line: \"file\/comment
-- denominator reconciliation is still required". "Workflows.CommentAudit" asks that
-- one, of somebody else, and 'unreconciled' reads the answer.
auditIncomplete :: (Decider, [Text])
auditIncomplete = (AnyLineStartsWith, ["AUDIT INCOMPLETE:"])

-- ---------------------------------------------------------------------------
-- Tier 2, over a sentinel the asking brief spelled out
-- ---------------------------------------------------------------------------

-- $sentinels
--
-- Each of these reads a word the /asking brief/ told the answerer to use, which
-- is 'Workflows.Panels.refusingSynthesis' and 'incompleteFanOut''s arrangement
-- generalised: the needle is still literal program text, and the program is
-- still the only party that could have chosen it. What distinguishes them from
-- the receipts above is worth stating plainly — the answer is a model's, so the
-- test proves the model said the word and not that the word is true. Every one
-- of them is used where the /cheap/ ending is the one being detected: an audit
-- reported as bounded rather than exhaustive, a retrofit that ends at its first
-- phase. A sentinel that decided something expensive would be a model choosing
-- its own budget.

-- | The extractor's denominator was not accounted for.
--
-- /Source:/ @skills\/comment-audit\/SKILL.md@'s second completion conjunct and
-- its @## Notes@ closing paragraph, which lists the extractor's blind spots by
-- name — raw strings, heredocs, embedded-language strings, regex literals — and
-- concludes that it \"can therefore produce false positives __or silent
-- omissions__\".
--
-- The needle is the reconciliation question's own word, and the cheap ending is
-- the one it decides: an audit whose surface was not accounted for is reported as
-- bounded rather than as exhaustive, which costs one report and no more
-- questions. See 'auditIncomplete' for the conjunct a receipt settles.
unreconciled :: (Decider, [Text])
unreconciled = (AnyLineStartsWith, ["UNRECONCILED:"])

-- | A retrofit's defect inventory licensed the second of its two verdicts.
--
-- /Source:/ @skills\/denotational-design\/references\/dialog-protocol.md@'s
-- framing points, verbatim: \"The defect inventory licenses __two__ verdicts, not
-- one: fix these defects, or /start over/ — \'this is basically unfixable, thank
-- you very much for showing me so clearly the mistakes that were made in the
-- past.\' A retrofit that ends in a documented start-over recommendation
-- succeeded; say so rather than forcing a repair.\"
--
-- __The cheap ending is the one it decides__, which is the rule the sentinel
-- block above stands under: a start-over verdict ends the run at one phase and
-- asks nothing about representations, meaning functions, proofs or realizations.
-- The needle is 'Workflows.DenotationalDesign.objectBrief''s own word, which that brief
-- demands on the first line and for exactly this reason.
startOverRecommended :: (Decider, [Text])
startOverRecommended = (AnyLineStartsWith, ["START OVER"])

-- | The query matched nothing.
--
-- /Source:/ @skills\/node-red\/SKILL.md@'s @## Debugging workflow@, whose whole
-- method rests on this one test: query @msg_events@ for the trigger's @onSend@ in
-- the last twenty-four hours, and \"zero rows -> upstream issue. Rows present ->
-- drill in via msgid.\"
--
-- __The needle is @psql@'s own footer__, which is as literal as program text
-- gets: it is printed by the client and no model authored it. Two conclusions the
-- skill draws by reading are two arms here, at zero questions -- and the arm this
-- picks is the one that matters most, because a node that never fired is a node
-- whose configuration was never the problem.
noRowsReturned :: (Decider, [Text])
noRowsReturned = (AnyLineStartsWith, ["(0 rows)"])

-- | The decision walkthrough found nothing to decide.
--
-- /Source:/ @skills\/decide\/SKILL.md@'s first two sentences: \"Do you have
-- decisions that you need from me? If so, walk me through these questions…\"
-- — so a briefing that finds no open decision ends the run without putting a
-- question to the owner. The needle is 'Workflows.Qanda.briefingBrief''s own
-- word, and the cheap ending is the one it decides, which is this block's rule.
noOpenDecisions :: (Decider, [Text])
noOpenDecisions = (AnyLineStartsWith, ["NO OPEN DECISIONS"])

-- ---------------------------------------------------------------------------
-- Tier 2, over a draft
-- ---------------------------------------------------------------------------

-- | A line of the draft opens with a phrase the johnw skill bans.
--
-- /Source:/ @skills\/johnw\/SKILL.md@'s @### Patterns to NEVER use@ (openings)
-- and @### What to NEVER do@ (endings), and
-- @skills\/johnw\/references\/vocabulary.md@'s @## Sentence starters to NEVER
-- use@ — each phrase as the skill spells it, cut at the point where it stops
-- being the same phrase (\"Let's dive into...\" is @let's dive@). Three come
-- from the word list rather than the starter list and are caught here only at a
-- line's head: \"importantly\", which it bans as a sentence opener, \"it's
-- worth noting that\", which it bans anywhere, and \"key takeaways\", which the
-- endings also ban as a summary list and which arrives as a heading.
--
-- __Only the bans a line-prefix test can really decide are here.__ An opening
-- that is a definition or a statistic, \"X is a powerful tool for…\", a banned
-- word in mid-sentence, an em dash: none of those is a prefix of a line, and
-- they are the critic's ('Workflows.Rubrics.Voice.johnwCritique'). What this
-- adds is the check the critic cannot argue with: a banned phrase at the head of
-- a line is there or it is not.
--
-- __Two readings this decider depends on.__ 'Agentic.Workflow.matches' trims a
-- line, drops leading decoration (@*@, @_@, a backquote, a space, a full stop)
-- and folds case on both sides, so an Org heading @* In conclusion@ is caught.
-- And @prose-johnw@ asks for one paragraph per line, so a line's start is a
-- paragraph's — a banned starter that only a hard wrap moved to the head of a
-- line cannot occur. Each needle with an apostrophe is written twice, straight
-- and curly, because a draft may use either.
johnwSlop :: (Decider, [Text])
johnwSlop = (AnyLineStartsWith, needles <> map curly (filter (T.isInfixOf "'") needles))
  where
    curly = T.replace "'" "\x2019"
    needles = openers <> closers <> starters
    openers =
      [ "In this article",
        "Let's dive",
        "In today's",
        "Whether you're a beginner",
        "Have you ever wondered"
      ]
    closers =
      [ "In conclusion",
        "To summarize",
        "I hope this article",
        "Happy coding",
        "Now go forth",
        "The future is bright",
        "Key takeaways"
      ]
    starters =
      [ "Additionally,",
        "Furthermore,",
        "Moreover,",
        "It's important to note",
        "It's worth mentioning",
        "It's worth noting",
        "When it comes to",
        "In terms of",
        "That said,",
        "That being said,",
        "With that in mind,",
        "To that end,",
        "Moving on,",
        "Let's explore",
        "Let's take a closer look",
        "Importantly,"
      ]
