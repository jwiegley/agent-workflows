-- |
-- Module      : Workflows.Teams
-- Description : The angles a problem needs, chosen from a menu of ten, a
--               devil's advocate over the fold, and a review of all the work.
--
-- == The map: the owner's skill -> new program
--
-- +-------------------------------------+----------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@           | here                                                           |
-- +=====================================+================================================================+
-- | @skills\/teams\/SKILL.md@, bullets  | 'teamsRoster' — ten 'Workflows.Panels.Lens'es, one             |
-- | 1–10 (\"the menu of angles\")       | 'Agentic.Workflow.panelText' fold over the ones the run chose  |
-- +-------------------------------------+----------------------------------------------------------------+
-- | its opening (\"choose the ones this | 'selectAngles' — the @angles@ input, read in Haskell before    |
-- | problem needs … say which angles    | the program exists, and the @why@ input; the artefact names    |
-- | you left out and why\")             | every angle left out and the reason given                      |
-- +-------------------------------------+----------------------------------------------------------------+
-- | bullet 11 (\"one playing devil's    | 'advocateBrief' — a __second tier__ over the fold, and not an  |
-- | advocate\")                         | eleventh peer: it argues with what the others said, which is   |
-- |                                     | a thing a bullet list cannot say                               |
-- +-------------------------------------+----------------------------------------------------------------+
-- | bullet 12 (\"one reviewing all work | 'teamsSynthesis' — the synthesis, whose roster table and whose |
-- | performed by other teams\")         | refusal are derived from the very list the panel was built     |
-- |                                     | from                                                           |
-- +-------------------------------------+----------------------------------------------------------------+
-- | its closing (\"brief each teammate  | 'teamsSubject' — the problem, what is already known or ruled   |
-- | with the problem, what is already   | out, the files or sources to read and the context, as one      |
-- | known or ruled out, the files or    | define every member reads; each lens's own brief is its angle  |
-- | sources to read, its angle and the  | and the limits of its scope, and 'teamClosing' the form its    |
-- | limits of its scope, and the form   | findings take                                                  |
-- | its findings should take\")         |                                                                |
-- +-------------------------------------+----------------------------------------------------------------+
--
-- The anti-sycophancy rubric the advocate stands under is
-- 'Workflows.Rubrics.Stances.challengeRubric', which is this repository's own
-- text. It was harvested from @commands\/gravity.md@, which the corpus deleted
-- in b8979411 (2026-10-29) with no successor; nothing in the corpus carries it
-- now.
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __The team is chosen, and the choice is priced.__ The skill makes the ten
--      angles a menu — \"choose the ones this problem needs and size the team to
--      it, since every teammate starts with no context and adds to the session's
--      cost\" — and leaves the choice, and so the cost, to whichever agent reads
--      it. Here the choice is the @angles@ input, read by 'selectAngles' in
--      ordinary Haskell __before the program exists__ (tier 1), so
--      @wf cost teams --input-arg angles='architecture testing'@ prints the price
--      of exactly that team before anything is spent. Empty is the whole menu
--      (house rule WR-1): an unchosen team is the default team, never no team.
--
--   2. __\"Say which angles you left out and why\" is in the artefact.__ The
--      omitted angles are computed from the menu and the choice, not recalled by
--      a model, and the reason is the operator's own @why@ — so the document
--      opens by naming what the exploration did not look at, and on whose
--      judgment.
--
--   3. __\"Different angles\" becomes a table each angle can see.__ Ten bullets
--      cannot tell teammate six what teammate two owns.
--      'Workflows.Panels.memberNote' derives every member's sibling table from
--      'Workflows.Panels.lensOwns' over the roster __actually chosen__, so
--      \"do not repeat their work\" has a referent, and an angle left out is not
--      named to the others as a sibling they can lean on.
--
--   4. __The devil's advocate is a tier and not a peer.__ In the list it is one
--      bullet among twelve, which puts it in parallel with the work it exists to
--      attack — so in the corpus it argues with the problem rather than with the
--      team, or it argues with blocks it never saw. Here it is one question
--      after the fold, holding the whole document, and it stands under the
--      anti-sycophancy rubric every contrary party in this tree stands under.
--
--   5. __A missing block is an ending.__ \"One reviewing all work performed by
--      other teams\" is a review that cannot tell whether all the work arrived.
--      'Workflows.Panels.refusingSynthesis''s construction is used instead: the
--      synthesis is /asked/ to account for the blocks and to answer
--      @INCOMPLETE: …@, and 'Workflows.Deciders.incompleteFanOut' reads that
--      answer __for nothing__ — so a short exploration cannot come out looking
--      like a whole one.
--
--   6. __The artefact survives the run.__ A run announces each answer as one
--      console line, so the blocks would arrive collapsed. One act writes the
--      whole thing down, and it is the same act on both endings with a different
--      provenance line — which is "Workflows.Report"'s contract.
--
-- == Three honest notes
--
-- __The advocate and the review are not on the menu here.__ The skill lists
-- them as bullets 11 and 12 of the same roster, so a reading agent could leave
-- either out. This program keeps both on every run: the advocate is what keeps
-- the fold from reading like agreement, and the review is what notices a
-- missing block. So @angles@ chooses among the first ten, and the price is
-- the chosen angles plus three — the advocate, the review and the artefact.
--
-- __An unknown angle name is refused, not dropped.__ A name in @angles@ that is
-- not on the menu (a typo, or @advocate@) builds a different and much smaller
-- program: one @cat@ that echoes the refusal and the menu, and no model — so
-- @wf plan@ shows the refusal and a run spends nothing on a team nobody asked
-- for. Dropping the name silently would run a team one angle short, and
-- paying for that is the mistake the menu exists to prevent.
--
-- __Each member's rubric is its bullet, made into a question.__ The skill gives
-- one clause per teammate and nothing else, so there is no rubric to transplant
-- — only a role. Every 'Workflows.Panels.lensOwns' below is that clause; every
-- 'Workflows.Panels.lensBrief' says what answering it consists of and refuses to
-- range past what the clause names. Nothing here is a rubric the corpus has and
-- this module paraphrased: where the corpus is silent, this module is short.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Teams
  ( -- * The program
    teamsProgram,
    teamsDoc,
    teamsHelp,
    teamsScript,

    -- * The roster, and the two questions above it
    teamsRoster,
    teammates,
    selectAngles,
    advocateBrief,
    teamsSynthesis,

    -- * The artefact both endings write through
    teamsReportFn,
    teamsTable,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.List (nub)
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The roster
-- ---------------------------------------------------------------------------

-- | @skills\/teams\/SKILL.md@'s first ten bullets — the menu of angles: the
-- name this program calls each angle, the bullet itself, and what answering it
-- consists of.
--
-- /Source:/ the skill, in its own order. The middle column is the corpus's words;
-- the third is this module's, and it says only what the bullet names.
teammates :: [(Text, Text, Text)]
teammates =
  [ ( "domain",
      "deep research on the problem domain",
      [wft|
      Establish what the problem actually is, in the terms of the field it
      belongs to. Name the entities, the invariants, the vocabulary and the
      constraints that come from the domain itself rather than from any proposed
      solution. Say which parts of the stated problem are the real difficulty
      and which are incidental.|]
    ),
    ( "practice",
      "deep research on community best practices",
      [wft|
      Report what practitioners in this area have settled on, and how settled it
      is. Separate a convention that exists for a reason from one that exists
      because a popular tool chose it. Where a practice is contested, name both
      camps and what the disagreement turns on.|]
    ),
    ( "prior-art",
      "deep research on prior art and existing solutions",
      [wft|
      Find what already solves this or nearly solves it -- libraries, systems,
      papers, previous attempts inside this codebase. For each, say what it
      does, where it stops, and what adopting it would cost. A candidate you
      reject is worth naming with its reason: the next reader will think of it
      too.|]
    ),
    ( "ux",
      "UX",
      [wft|
      Answer for whoever has to use the result. Walk the path they take, name
      the point at which they must understand something to proceed, and say what
      they will get wrong. Where the problem statement assumes a user who
      already knows something, say so.|]
    ),
    ( "architecture",
      "technical architecture",
      [wft|
      Propose the shape: the components, what each owns, and where the seams
      are. Say which decisions are load-bearing and hard to reverse, and which
      can be deferred. Name the alternative you rejected and the property that
      decided it.|]
    ),
    ( "planning",
      "planning and strategy",
      [wft|
      Turn this into an order of work. Say what must come first because
      something else needs it, what can proceed in parallel, and what the first
      slice is that is worth having on its own. Name the decision that has to be
      made before the work can start.|]
    ),
    ( "testing",
      "testing and code coverage",
      [wft|
      Say how this would be known to work. Name the properties worth asserting,
      the cases that are easy to get wrong, and the kind of test that would
      catch each. Say where coverage would be misleading -- a path exercised by
      a test that would pass whatever the code did.|]
    ),
    ( "security",
      "security and code safety",
      [wft|
      Answer for what an adversary or an accident could do. Name the trust
      boundaries, the inputs that cross them, and what happens when each is
      hostile or malformed. Say which failure modes are silent, because those
      are the expensive ones.|]
    ),
    ( "performance",
      "performance and efficiency",
      [wft|
      Say what this costs when it runs: the critical path, the allocations, the
      work that scales with input and the work that scales with the collection.
      Name the measurement that would settle each claim, and separate what you
      computed from what you expect.|]
    ),
    ( "documentation",
      "documentation and good code comments",
      [wft|
      Say what a reader would need written down, and where. Name the decisions
      whose reasons will be invisible in the result, the invariants a comment
      has to carry because the types cannot, and the places where a comment
      would only narrate the code.|]
    )
  ]

-- | The line every teammate's brief closes with, above its own clause.
--
-- It is second rather than first, deliberately: a scripted table matches the
-- first entry whose key is a prefix of the prompt, so a roster whose members
-- shared an opening chunk would have one canned answer serving all ten and the
-- fan-out would be untested by the gate that exists to test it. This is
-- @confer@'s rule, and 'teamsScript' is where it is checked.
teamStance :: Text
teamStance =
  [wft|
  You are exploring, not deciding. Report what you found and what you judge,
  keep the two apart, and say which of your claims you verified and which you
  are asserting from experience. Where the problem as stated does not give you
  enough to answer, say what is missing rather than assuming it.|]

-- | The menu: ten angles, three serving rungs.
--
-- The rung is chosen by what the angle is: the two that /design/ something and
-- the one that reasons about an adversary go to 'reasoning'; the two whose value
-- is in not thinking like the others go to 'lateral'; the rest, which are wide
-- reading, go to 'broad'. Three distinct primaries, which is what makes a
-- @--route@ able to put the panel on three backends.
teamsRoster :: Roster
teamsRoster =
  [ Lens
      { lensName = n,
        lensOwns = owns,
        lensBrief = brief <> "\n\n" <> teamStance,
        lensParty = rungFor n (model ("team-" <> n))
      }
  | (n, owns, brief) <- teammates
  ]
  where
    rungFor n
      | n `elem` ["architecture", "planning", "security"] = reasoning
      | n `elem` ["ux", "prior-art"] = lateral
      | otherwise = broad

-- | The angles an @angles@ input chooses, and the ones it leaves out — or the
-- names it gave that are not on the menu.
--
-- /Source:/ the skill's opening: \"The roster below is the menu of angles;
-- choose the ones this problem needs and size the team to it … When you form
-- the team, say which angles you left out and why.\"
--
-- __Tier 1__ ("Workflows.Deciders"): the choice is in the invocation, so this is
-- ordinary Haskell over ordinary 'Text', it happens before the program is built,
-- and @plan@ and @cost@ print the team that will run.
--
-- * Names are separated by spaces or commas; case is ignored; a name given
--   twice is one member. The chosen angles keep the menu's own order, so the
--   fold reads the same whichever order they were typed in.
-- * __House rule WR-1__: @\"\"@ — or an input that names nobody — is the whole
--   menu, and never a team of none.
-- * A name not on the menu makes the answer 'Left', listing every such name;
--   'teamsProgram' then builds the refusal and not the team. See the header's
--   second honest note.
selectAngles :: Text -> Either [Text] (Roster, [Text])
selectAngles given
  | not (null unknown) = Left unknown
  | null wanted = Right (teamsRoster, [])
  | otherwise =
      Right
        ( [l | l <- teamsRoster, lensName l `elem` wanted],
          [lensName l | l <- teamsRoster, lensName l `notElem` wanted]
        )
  where
    wanted = nub (T.words (T.toLower (T.replace "," " " given)))
    unknown = [w | w <- wanted, w `notElem` lensNames teamsRoster]

-- ---------------------------------------------------------------------------
-- The prompts
-- ---------------------------------------------------------------------------

-- | The briefing, as one define the whole roster reads.
--
-- /Source:/ the skill's closing — \"Brief each teammate with the problem, what
-- is already known or ruled out, the files or sources to read, its angle and
-- the limits of its scope, and the form its findings should take\" — whose
-- first three items are inputs and are here, in that order, with the context
-- the row has always taken after them. The angle and its limits are each
-- lens's own brief, and the form of the findings is 'teamClosing'.
--
-- Four inputs and one subject, for @confer@'s reason: a fan-out member takes one
-- artefact, and any of the last three may be empty without that meaning a
-- document failed to arrive.
teamsSubject :: Text -> Text -> Text -> Text -> Text
teamsSubject problem known sources context =
  [wft|
  The problem this team is exploring:

  {problem}

  What is already known or ruled out. Do not spend your angle re-establishing
  it; if you find it wrong, say so and say why:

  {known}

  The files or sources to read for this problem. Read the ones your angle
  needs; say which you read:

  {sources}

  The context. Any of the three sections above and this one may be empty, and
  empty means the problem stands on its own words -- it does not mean a
  document failed to arrive:

  {context}|]

-- | What each member is told about the shape of its answer.
teamClosing :: Text
teamClosing =
  [wft|
  Report your angle and nothing else. Your answer is one block of a document
  whose other blocks are your teammates', each fenced under its own name: do
  not summarise the whole, do not write theirs, and do not recommend a course
  of action for the team -- that is a later question, put to somebody who has
  read all of you.|]

-- | The devil's advocate, over the fold.
--
-- /Source:/ @skills\/teams\/SKILL.md@ bullet 11, and
-- 'Workflows.Rubrics.Stances.challengeRubric' — this repository's own
-- anti-sycophancy rubric, once harvested from the now-deleted
-- @commands\/gravity.md@ — which every contrary party in this tree stands
-- under.
advocateBrief :: Text
advocateBrief = underChallenge devilStance

-- | The stance the advocate composes with the challenge rubric.
--
-- The stance comes first and the shared rubric second, for 'teamStance''s
-- reason: it is what keeps this question's canned reply distinct from the ten
-- above it.
devilStance :: Text
devilStance =
  [wft|
  You are the devil's advocate, and you are reading a document the team has
  already written. Argue against it -- not against the problem.

  Take the strongest position each block reached and say why it might be
  wrong: the assumption it rests on that nobody stated, the case it does not
  cover, the two blocks that have quietly agreed on something neither
  checked. Where the whole team converged, that is where to look hardest;
  agreement between parties who read the same brief is not evidence.

  Name what the team did not consider at all. If the strongest objection you
  can find is weak, say that plainly and say why -- an advocate who
  manufactures an objection has cost the reader more than one who reports the
  case is sound.|]

-- | The synthesis brief, with the roster it accounts for derived from the same
-- table.
--
-- /Source:/ @skills\/teams\/SKILL.md@ bullet 12 (\"one reviewing all work
-- performed by other teams\") and 'Workflows.Panels.refusingSynthesis''s construction —
-- the accounting paragraph and the @INCOMPLETE:@ contract, which
-- 'Workflows.Deciders.incompleteFanOut' reads for nothing. The consolidation
-- instructions are this program's own: 'Workflows.Panels.refusingSynthesis''s
-- are a code review's (deduplicate by file and line, sort by severity), and an
-- exploration has neither.
teamsSynthesis :: Roster -> Text
teamsSynthesis r =
  [wft|
  Below is the problem, a document of {count} blocks -- one per teammate, each
  fenced under its own name -- and a devil's advocate's reading of that
  document. The teammates and what each owns:

  {table}

  First, account for the blocks. If any named teammate's block is missing or
  empty, reply with exactly

    INCOMPLETE: <the names of the missing blocks>

  and nothing else. Do not review what did arrive: a partial team folded into
  a recommendation is indistinguishable from a whole one, and that is the one
  mistake this step exists to prevent.

  Otherwise, review all the work. In this order:

  1. Where the blocks agree, say so once and say whether the agreement is
     independent or is two teammates reading the same source.
  2. Where they conflict, name the conflict, say what turns on it, and say
     what would settle it. Do not average them.
  3. Say which of the advocate's objections survives -- naming, for each, the
     block it lands on -- and which the document already answers.
  4. Close with what the team is recommending, what it is not yet in a
     position to recommend, and the one decision that has to be made next.

  Judge the work, do not redo it. A teammate's finding you disagree with is
  reported with your disagreement beside it, not replaced.|]
  where
    count = tshow (length r)
    table = rosterTable r

-- ---------------------------------------------------------------------------
-- The two provenance lines
-- ---------------------------------------------------------------------------

-- | Which angles the team left out, and why — the sentence the skill asks for
-- when the team is formed.
--
-- /Source:/ the skill's \"say which angles you left out and why\". The names
-- are computed by 'selectAngles' from the menu and the choice; the reason is
-- the operator's @why@, quoted, and an absent reason is said to be absent
-- rather than supplied.
selectionNote :: [Text] -> Text -> Text
selectionNote [] _ =
  [wft|
  Every angle on the menu was on this team; none was left out.|]
selectionNote omitted why
  | T.null (T.strip why) =
      [wft|
      Angles left out of this team: {names}. No reason was given with the
      choice; say so rather than supplying one.|]
  | otherwise =
      [wft|
      Angles left out of this team: {names}. The reason given with the choice,
      verbatim: {why}|]
  where
    names = T.intercalate ", " omitted

-- | What the artefact says when every block arrived.
wholeTeamNote :: Roster -> Text -> Text
wholeTeamNote r selection =
  [wft|
  Provenance: a team of {angles} angles over one problem, a devil's advocate
  over their folded document, and a review of all the work. Every angle
  answered, and the review accounted for every block before it judged anything.
  The team, and what each angle owned:
  {table}
  {selection}
  Each angle was a separate question and no angle saw another's answer; the
  advocate and the review saw all of them.|]
  where
    angles = tshow (length r)
    table = rosterTable r

-- | What the artefact says when the review refused.
--
-- /Source:/ the ending the skill has no way to have. Its bullet 12 reviews
-- \"all work performed by other teams\" and has no means of noticing that some
-- of it never arrived.
shortTeamNote :: Text -> Text
shortTeamNote selection =
  [wft|
  Provenance: INCOMPLETE TEAM. The review refused, because at least one angle's
  block was missing or empty; its first line names which. Do not present this as
  a whole-team exploration: name the missing angles at the top of the document,
  and say that the recommendation below, if there is one, was reached without
  them. Keep them apart from the angles the team was never given:
  {selection}|]

-- | What the refusing program echoes: the names that are not on the menu, and
-- the menu.
refusalNote :: [Text] -> Text
refusalNote unknown =
  [wft|
  REFUSED: no team was formed and no model was asked. These names in
  `angles` are not on the menu: {bad}. The menu is: {menu}. The devil's advocate and
  the review of all the work are on every team and are not chosen. Run again
  with names from the menu, or with `angles` empty for all ten.|]
  where
    bad = T.intercalate ", " unknown
    menu = T.intercalate ", " (lensNames teamsRoster)

-- | The brief the artefact is written through.
--
-- /Source:/ @skills\/teams\/SKILL.md@ has no output section — it ends at its
-- briefing sentence. The shape is @confer@'s: the provenance first (which names
-- the angles left out), then the subject, then every block verbatim under its
-- own name, then the two questions that stand above them.
teamsWriteBrief :: Text
teamsWriteBrief =
  [wft|
  Write the team's exploration to `teams-<date>.md` in the current directory.

  In this order, and change nothing on the way: the provenance you were given,
  verbatim, first -- including which angles were left out and why; then the
  problem this team was exploring; then every
  angle's block, verbatim, under its own name as a heading; then the devil's
  advocate's reading under its own heading; then the review of all the work.

  You are transcribing, not editing. Do not summarise a block, do not merge
  two, do not reorder them, and do not resolve a disagreement the review left
  open -- a reader who wanted one voice would not have asked for a team. Then
  reply DONE.|]

-- ---------------------------------------------------------------------------
-- The artefact both endings write through
-- ---------------------------------------------------------------------------

-- | One act, two provenance lines.
--
-- Three parameters, provenance last for 'Workflows.Fess.fessReportFn''s
-- reason — it is the argument the two arms differ in and the reader of the call
-- site should meet it where the difference is — and first in the prompt, because
-- it is the thing an artefact must not omit.
teamsReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText] 'CodeAck
teamsReportFn =
  function
    "teams.write"
    ( takes @"document" Text
        . takes @"review" Text
        . takes @"provenance" Text
        $ noParams
    )
    \document review provenance -> W.do
      act reporter [wf|
          {teamsWriteBrief}

          {provenance}

          {document}

          The review of all the work:

          {review}|]
      done

-- | The table 'teamsProgram' hands @'Agentic.Workflow.defining'@.
teamsTable :: [SomeFn]
teamsTable = [SomeFn teamsReportFn]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | The chosen angles, an advocate, a review, an artefact.
--
-- The briefing is one define every member reads ('teamsSubject'); the roster is
-- the one 'selectAngles' chose, and the selection note says what it left out.
--
-- __Where the price comes from.__ One question per chosen angle, one advocate,
-- one review, one act — the angles plus three, so thirteen for the whole menu —
-- and the branch adds a path without adding a question because
-- 'Agentic.Workflow.matches' asks nobody. @wf cost teams@ prints that before the
-- first token, at whatever @angles@ it is given.
teamsOver :: Text -> Roster -> Text -> Program
teamsOver subject roster selection = defining teamsTable W.do
  -- One question per chosen angle, each carrying the sibling table derived from
  -- the very list this fan-out is built from.
  angles <- panelText (zip (lensNames roster) (asksOver roster teamClosing subject))

  -- The second tier. It reads the whole document, which is what makes it an
  -- advocate against the team rather than one more member of it.
  contrary <- ask (lateral (model "devils-advocate")) [wf|
      {advocateBrief}

      {subject}

      What the team wrote:

      {angles}|]

  -- Bullet 12, which must account for the blocks before it is allowed to judge
  -- them.
  review <- ask (reasoning (model "review-of-work")) [wf|
      {synthesis}

      {subject}

      {angles}

      The devil's advocate's reading:

      {contrary}|]

  -- The refusal, decided for zero questions.
  short <- tested incompleteFanOut review

  if short
    then W.do
      call_ teamsReportFn (arg angles :> arg review :> arg (shortTeamNote selection) :> noArgs)
      stop
    else W.do
      call_ teamsReportFn (arg angles :> arg review :> arg (wholeTeamNote roster selection) :> noArgs)
      stop
  where
    synthesis = teamsSynthesis roster

-- | The program a name off the menu builds instead of a team.
--
-- One @cat@ that echoes 'refusalNote' — 'Workflows.Evidence.collate' — and
-- nothing else: no model is asked and no file is written, so a typo in
-- @angles@ costs one local command, and @wf plan@ prints the refusal before a
-- run is started at all.
teamsRefused :: [Text] -> Program
teamsRefused unknown = defining [] W.do
  _ <- ask collate [wf|{refusal}|]
  stop
  where
    refusal = refusalNote unknown

-- | The row.
--
-- Six inputs: @problem@ is what the skill calls \"this\"; @known@, @sources@
-- and @context@ are the rest of the skill's briefing; @angles@ chooses from the
-- menu and @why@ is the reason the left-out angles were left out. Only @angles@
-- shapes anything, and it does so in Haskell before the program exists.
teamsProgram :: Parameterized
teamsProgram =
  taking
    ( input "problem"
        :> input "context"
        :> input "known"
        :> input "sources"
        :> input "angles"
        :> input "why"
        :> noInputs
    )
    \problem context known sources angles why ->
      case selectAngles angles of
        Left unknown -> teamsRefused unknown
        Right (roster, omitted) ->
          teamsOver (teamsSubject problem known sources context) roster (selectionNote omitted why)

-- ---------------------------------------------------------------------------
-- The registry's two other columns
-- ---------------------------------------------------------------------------

-- | The one line @wf list@ prints beside this row.
teamsDoc :: Text
teamsDoc =
  "teams skill: the angles a problem needs from a menu of ten, a devil's advocate over the fold, and a review of all of it"

-- | The page @wf help teams@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- __A row whose team is chosen is a row whose page must say how the choice
-- prices__, and that is what this one does: the chosen angles plus three. There
-- is no loop and no branch that changes what is asked, so the caveats are about
-- the choice and about what the row /will not/ do.
--
-- __It states no price.__ The header above it carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes, at the whole menu.
teamsHelp :: Text
teamsHelp =
  [wft|
  `skills/teams/SKILL.md` as a program: the angles a problem needs, chosen from
  the skill's menu of ten — domain research, practice, prior art, UX,
  architecture, planning, testing, security, performance, documentation — then
  a devil's advocate over the fold of them, and a review of all of it. What it
  costs is exactly the angles you chose plus the three questions that close it,
  and the artefact says which angles were left out and why.

  **Inputs.**

  * `problem` — the thing being explored, in your own words
    (`how should the registry be split?`). Every angle reads this one sentence,
    so it is worth writing carefully: several seats each answering a slightly
    different question is what a vague problem buys.
  * `known` — what is already known or ruled out, so no angle spends its turn
    re-establishing it.
  * `sources` — the files or sources to read, one per line or as prose.
  * `context` — the background it is explored against, and `--input-file
    context=doc/design.md` is the natural spelling. It reaches every member as
    data, which is why the row does not open by asking a tool to go and read
    your design.
  * `angles` — which angles from the menu this problem needs, by name:
    `domain`, `practice`, `prior-art`, `ux`, `architecture`, `planning`,
    `testing`, `security`, `performance`, `documentation`, separated by spaces
    or commas. Empty is all ten. It is read before the program exists, so
    `plan` and `cost` must be given the same `angles=` the run will use. A name
    that is not on the menu is refused: the run then echoes the menu and asks
    nothing.
  * `why` — why the angles you left out were left out. It is quoted in the
    artefact beside their names, and an empty one is reported as no reason
    given.

  **Transport.** Fine anywhere: the chosen readings, a fold, and one artefact.
  An adapter of the run's own is the usual shape, and its fresh session per
  question is worth something here — angles taken in one pane are turns of one
  conversation, each having read the last.

  ```sh
  wf run teams --engine acp --adapter claude --require-pinned \
     --input-arg problem='how should the registry be split?' \
     --input-arg known='a split by owner was tried and reverted' \
     --input-arg sources='src/Workflows/Registry.hs' \
     --input-file context=doc/design.md \
     --input-arg angles='architecture planning testing' \
     --input-arg why='no user-facing surface, no new attack surface'
  ```

  **Rehearsal.** Every input named empty — the whole menu — every question
  answered from the row's own canned table, consulting nobody:

  ```sh
  wf run teams --scripted --input-arg problem= --input-arg context= --input-arg known= \
     --input-arg sources= --input-arg angles= --input-arg why=
  ```

  **Caveats.**

  * **It explores; it decides nothing.** The artefact is a document, and the
    devil's advocate is there to keep the fold from reading like agreement. If
    what you want is a decision argued to a verdict, the confer family is
    cheaper and shaped for it.
  * The advocate and the review are on every team. The skill lists them on the
    same menu; here they are what keeps the fold honest and notices a missing
    block, so `angles` chooses among the first ten only.
  * Each angle you leave out lowers the price by one question, and the
    artefact says it was not looked at. Choose the angles the problem needs:
    every teammate starts with no context and adds to the cost.
  |]

-- | The canned replies a @--scripted@ run answers from, keyed by prefix.
--
-- __The keys are the defines themselves.__ Each angle's prompt opens with its
-- own 'Workflows.Panels.lensBrief', the advocate's with 'advocateBrief' and the
-- review's with 'teamsSynthesis' at the very roster the panel was built from —
-- so every key is a prefix of the rendered prompt __by construction__ rather
-- than by proofreading, and an eleventh angle arrives here by being added.
--
-- __The ten answers are derived from the same table__, so they are distinct
-- without ten hand-written paragraphs, and distinctness is the assertion: ten
-- identical blocks would mean the scripted run had matched one key ten times,
-- which is exactly the failure the clause-before-stance order exists to prevent.
--
-- The review's row is keyed at the whole menu, which is the invocation the gate
-- rehearses; a chosen subset renders a different synthesis brief, and its
-- review falls through to @'Agentic.Exec.scriptedDefault'@.
--
-- The review's answer deliberately does __not__ open a line with @INCOMPLETE:@,
-- so the scripted run walks the arm where every block arrived. The other arm is
-- reached by making it do so.
teamsScript :: [(Text, Text)]
teamsScript =
  [(lensBrief l, blockFrom l) | l <- teamsRoster]
    <> [ (advocateBrief, contraryAnswer),
         (teamsSynthesis teamsRoster, reviewAnswer)
       ]
  where
    blockFrom l =
      [wft|
      On {owns}: one finding worth acting on, and one thing this angle could not
      settle from what it was given. Reported by the {name} angle.|]
      where
        owns = lensOwns l
        name = lensName l

    contraryAnswer =
      [wft|
      The team has converged on treating the input format as fixed, and no block
      says why it is fixed -- prior-art and architecture both assume it and
      neither checked. That agreement is the weakest load-bearing point here.
      Everything else survives: the objections I can raise against the testing
      and performance blocks are smaller than the cost of raising them.|]

    reviewAnswer =
      [wft|
      All ten blocks accounted for.

      Agreed, independently: the first slice is worth having on its own
      (planning, architecture).
      Conflict: ux wants the format negotiable, prior-art assumes it fixed. What
      turns on it: whether the first slice ships behind a flag. What would
      settle it: one question to whoever owns the format.
      Advocate: the fixed-format objection survives and lands on prior-art. The
      rest the document already answers.
      Recommending: the first slice, format left negotiable. Not yet in a
      position to recommend: the migration. Next decision: who owns the format.|]
