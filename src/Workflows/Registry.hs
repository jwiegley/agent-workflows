-- |
-- Module      : Workflows.Registry
-- Description : The toolbox's index — one row per name the owner types.
--
-- @wf@ is @'Agentic.Cli.cliMain' registry@ and nothing else.
--
-- == Why this is a second registry and not more rows in the first
--
-- agent-cat's @cli\/ci\/examples.sh@ pins @level@, @size@, @askNodes@, @costSummary@ and
-- both bills __by equality__ for every registered program, and its own header
-- says why: \"A new program cannot be registered without being priced.\" That is
-- exactly right for fixtures whose numbers are evidence about the
-- language, and exactly wrong for a toolbox: a lens added to a roster moves
-- @askNodes@, @costMax@ and every path count in every program that panels it,
-- and that is a Tuesday, not a regression. Fused into one registry, a red
-- @cli\/ci\/examples.sh@ would stop meaning \"the language regressed\" and start
-- meaning \"a prompt was reworded\" — and the moment that happens twice the pins
-- are loosened, which costs the /examples/ their gate and not just the
-- workflows.
--
-- So: two registries, two gates, two pin disciplines, and __one CLI__
-- ("Agentic.Cli"), because what would actually drift if duplicated is the
-- verb parsing, input flags, engine selection and exit codes that know nothing
-- about which programs are registered.
--
-- == The naming rule
--
-- A row's name is __the owner's own word__ where one exists — @commit@,
-- @fess@, @teams@, @wiggum@ — and one name per /shape/, never one per
-- /invocation/: where one program serves several of his invocations, the
-- difference survives as an input value and not as a second row.
--
-- == What this tree must never do
--
--   * Never import from agent-cat's @bisim\/corpus@ or
--     @cli\/verification\/tier1@. The toolbox is not conformance and must not be
--     able to make a corpus gate red.
--   * Never write outside the directory the run was given. Nearly every argv in
--     the tree is in "Workflows.Evidence", which is one module and reviewable as
--     a unit ("Workflows.NodeRed" and "Workflows.ExpenseReport" keep their own
--     host-specific argv beside their programs), and none of them points at
--     @~\/src\/nix\/config\/ai@ — the corpus is read-only, absolutely.
{-# LANGUAGE OverloadedStrings #-}

module Workflows.Registry (registry) where

import Agentic.Cli (Registry (..), Row (..))
import Agentic.Workflow (Example (Fixed, Needs))
import Workflows.Account
  ( AccountKind (Halt, Report, Sitrep),
    accountDoc,
    accountHelp,
    accountName,
    accountProgram,
    accountScript,
  )
import Workflows.Autoresearch (autoresearchDoc, autoresearchHelp, autoresearchProgram, autoresearchScript)
import Workflows.Fess (fessAudit, fessDoc, fessHelp, fessScript)
import Workflows.CommentAudit (commentsDoc, commentsHelp, commentsProgram, commentsScript)
import qualified Workflows.ScopedCouncil as Council
import Workflows.Confer
  ( ConferRung (Bare, Confer, Debate, Second),
    conferDoc,
    conferHelp,
    conferProgram,
    conferRungName,
    conferScript,
  )
import Workflows.EliminateDeadCode (deadCodeDoc, deadCodeHelp, deadCodeProgram, deadCodeScript)
import Workflows.DenotationalDesign (denoteDoc, denoteHelp, denoteProgram, denoteScript)
import Workflows.WiggumDuet (duetDoc, duetHelp, duetProgram, duetScript)
import Workflows.ExpenseReport (expenseDoc, expenseHelp, expenseProgram, expenseScript)
import Workflows.Fix.Green (greenDoc, greenHelp, greenName, greenProgram, greenScript)
import Workflows.Git.Commit
  ( CommitRung (Bankruptcy, Commit),
    commitDoc,
    commitHelp,
    commitProgram,
    commitRungName,
    commitScript,
  )
import Workflows.Git.Resolve (resolveDoc, resolveHelp, resolveProgram, resolveScript)
import Workflows.Git.Stack
  ( StackRung (Rebase, Restack),
    stackDoc,
    stackHelp,
    stackProgram,
    stackRungName,
    stackScript,
  )
import Workflows.Hello (helloDoc, helloHelp, helloScript, helloWorkflow)
import Workflows.HelloWorld (helloWorldDoc, helloWorldHelp, helloWorldProgram, helloWorldScript)
import Workflows.Issue (issueDoc, issueHelp, issueName, issueProgram, issueScript)
import Workflows.Nix
  ( NixRung (Alert, Integration, Rebuild),
    nixDoc,
    nixHelp,
    nixName,
    nixProgram,
    nixScript,
  )
import Workflows.NodeRed (noderedDoc, noderedHelp, noderedProgram, noderedScript)
-- Qualified, so that the role names read as the partnership's at every use
-- below: @Partner.Reviewer@ and @Partner.Cleanup@.
import qualified Workflows.Partner as Partner
import Workflows.Productize
  ( productizeDoc,
    productizeHelp,
    productizeName,
    productizeProgram,
    productizeScript,
  )
import Workflows.Prose.Polish
  ( Strength (Johnw, Proofread, Smooth, Transcript),
    proseDoc,
    proseHelp,
    proseName,
    proseProgram,
    proseScript,
  )
import Workflows.Qanda (qandaDoc, qandaHelp, qandaProgram, qandaScript)
import Workflows.Refocus (refocusDoc, refocusHelp, refocusProgram, refocusScript)
import Workflows.Review.Heavy
  ( reviewHeavy,
    reviewHeavyDoc,
    reviewHeavyHelp,
    reviewHeavyName,
    reviewHeavyScript,
  )
import Workflows.Service
  ( ServiceOp (Install, Remove),
    serviceDoc,
    serviceHelp,
    serviceName,
    serviceProgram,
    serviceScript,
  )
import Workflows.SystemBaseline (systemBaselineDoc, systemBaselineHelp, systemBaselineProgram, systemBaselineScript)
import Workflows.Taskmaster
  ( taskmasterDoc,
    taskmasterHelp,
    taskmasterProgram,
    taskmasterScript,
  )
import Workflows.Teams (teamsDoc, teamsHelp, teamsProgram, teamsScript)
import Workflows.Translate
  ( Direction (Es, Fa),
    translateDoc,
    translateHelp,
    translateName,
    translateProgram,
    translateScript,
  )
import Workflows.TranslateEn (translateEnDoc, translateEnHelp, translateEnProgram, translateEnScript)
import Workflows.Wiggum (wiggumDoc, wiggumHelp, wiggumProgram, wiggumScript)

-- | The toolbox, in the order @wf list@ prints it.
--
-- The smoke row first, then the beginner's two-question tutorial; after those
-- come the flagships, each landing as a family of rows against this table, one
-- family at a time, each row with its own numbers.
--
-- __A row is one /shape/, and a rung is a shape.__ The naming rule above says
-- one name per shape and never one per invocation. @review-heavy@ is one row
-- although its @agents@ input widens pass 1: a fan-out the input selects is the
-- same shape at a different width, and @wf cost review-heavy --input-arg
-- agents=…@ prices it. The rung families below — @commit@ beside
-- @commit-bankruptcy@, @stack@ beside @stack-rebase@ — differ in their
-- deciding command, their receipts or their price, which is what a registry row
-- should differ in.
--
-- __The reason a rung is a row and not an input.__ These numbers are the
-- owner's pre-spend contract, and @ci\/workflows.sh@ reads them out of this
-- binary: a rung behind a flag is a rung whose level and path count no gate
-- pins, and the price of a review is exactly the number that must not move
-- quietly.
registry :: Registry
registry =
  Registry
    { regBinary = "wf",
      regNoun = "workflow",
      regBanner = "list, plan, price and run the workflows",
      regRows =
        [ ("hello", row (Fixed helloWorkflow) helloDoc helloHelp helloScript),
          ("hello-world", row (Needs helloWorldProgram) helloWorldDoc helloWorldHelp helloWorldScript),
          (reviewHeavyName, row (Needs reviewHeavy) reviewHeavyDoc reviewHeavyHelp reviewHeavyScript),
          (greenName, row (Needs greenProgram) greenDoc greenHelp greenScript),
          commitRow Commit,
          commitRow Bankruptcy,
          ("fess", row (Needs fessAudit) fessDoc fessHelp fessScript),
          stackRow Restack,
          stackRow Rebase,
          conferRow Confer,
          conferRow Bare,
          conferRow Debate,
          conferRow Second,
          ("scoped-council", row (Needs Council.scopedCouncil) "one scoped council with a result for every seat" (Council.councilHelp "scoped-council") Council.councilScript),
          ("council-seat", row (Needs Council.councilSeat) "one independent structured opinion" (Council.councilHelp "council-seat") Council.seatScript),
          ("council-synthesis", row (Needs Council.councilSynthesis) "one structured decision over verified opinions" (Council.councilHelp "council-synthesis") Council.synthesisScript),
          ("teams", row (Needs teamsProgram) teamsDoc teamsHelp teamsScript),
          (issueName, row (Needs issueProgram) issueDoc issueHelp issueScript),
          accountRow Halt,
          accountRow Sitrep,
          accountRow Report,
          partnerRow Partner.Reviewer,
          partnerRow Partner.Cleanup,
          proseRow Proofread,
          proseRow Smooth,
          proseRow Transcript,
          -- The prose dial's fourth rung (`skills/johnw/SKILL.md`): new writing
          -- in the owner's own voice, with the skill's self-review put to a
          -- critic on another engine and its banned line openings read by a
          -- free decider. `doc/design.md` §7.4 row 16's split, now called.
          proseRow Johnw,
          ("dead-code", row (Needs deadCodeProgram) deadCodeDoc deadCodeHelp deadCodeScript),
          ("comments", row (Needs commentsProgram) commentsDoc commentsHelp commentsScript),
          (productizeName, row (Needs productizeProgram) productizeDoc productizeHelp productizeScript),
          nixRow Rebuild,
          nixRow Alert,
          nixRow Integration,
          serviceRow Install,
          serviceRow Remove,
          -- Wave 4's second half (`doc/design.md` §8). Two rows, two programs,
          -- and no rungs: each is one shape and the owner has one name for it,
          -- so the naming rule above gives each the bare family name. Both put
          -- the owner in binding position, so their expensive arms are
          -- unreachable without his answer.
          ("expense", row (Needs expenseProgram) expenseDoc expenseHelp expenseScript),
          ("qanda", row (Needs qandaProgram) qandaDoc qandaHelp qandaScript),
          -- Wave 5, the long ones (`doc/design.md` §8). What these have in
          -- common is that each carries a whole *procedure* rather than a
          -- rubric: a ten-phase design method, a translation team, and a
          -- host-specific automation surface. The level-up in each is the same:
          -- a procedure that is a program can be priced, and its steps cannot
          -- be reordered by a tired reader.
          ("denote", row (Needs denoteProgram) denoteDoc denoteHelp denoteScript),
          translateRow Fa,
          ("translate-en", row (Needs translateEnProgram) translateEnDoc translateEnHelp translateEnScript),
          translateRow Es,
          -- Last of the wave's specialists, and last on purpose: `doc/design.md`
          -- §7.4 row 22 says "deeply host-specific -- port last", and this is
          -- the one row in the table whose paths, database, config-node ids and
          -- entity families are one machine's.
          ("nodered", row (Needs noderedProgram) noderedDoc noderedHelp noderedScript),
          -- The standalone conflict resolution (`skills/resolve/SKILL.md`): the
          -- `resolveFn` doctrine the git family and both wiggums call, now with
          -- a row of its own for the case none of them reaches -- an operation
          -- the operator started that stopped on a conflict. Its three
          -- outcomes are receipts read by free deciders.
          ("resolve", row (Needs resolveProgram) resolveDoc resolveHelp resolveScript),
          -- Controlled experiments ("Workflows.Autoresearch"): a baseline and two
          -- keep-or-revert experiments over one operator-named evaluation
          -- command. It is the one row whose argv names an operator's program
          -- (`Workflows.Evidence.operatorCommand`), and its experiment count is
          -- its shape: a longer campaign is several runs, each priced here.
          ("autoresearch", row (Needs autoresearchProgram) autoresearchDoc autoresearchHelp autoresearchScript),
          -- A machine's read-only baseline (`skills/system-analysis/SKILL.md`,
          -- steps 1-2). It contains no `act` at all -- not even a report: the
          -- result is typed text -- so "obtain authorization
          -- before remediation" is a step this row cannot reach.
          ("system-baseline", row (Needs systemBaselineProgram) systemBaselineDoc systemBaselineHelp systemBaselineScript),
          -- A production evidence workflow rather than a language fixture. It sits
          -- in this second registry because it composes existing agent-cat seams
          -- without adding a semantic or transport primitive to agent-cat itself.
          ("taskmaster", row (Needs taskmasterProgram) taskmasterDoc taskmasterHelp taskmasterScript),
          ("refocus", row (Needs refocusProgram) refocusDoc refocusHelp refocusScript),
          -- The top of the loop, and the last row of `doc/design.md` §8's roadmap
          -- (§7.4 row 1: "`wiggum`, BUILT LAST: it calls almost everything").
          -- Five of its eight declared callees belong to other rows -- `commitFn`
          -- from the commit family, `resolveFn` from the git family,
          -- `cleanupRoundFn` from the partnership, `fessReportFn` from the audit,
          -- and `refocusFn` from the focus checkpoint -- so this row
          -- is very largely a composition of the rows above it, which is the
          -- claim wave 5 makes about it.
          --
          -- It is also the row that carries the wave's gate: `wf cost wiggum`
          -- reports a finite worst case over finitely many paths, which is the
          -- one number an autonomous loop must have before it starts.
          ("wiggum", row (Needs wiggumProgram) wiggumDoc wiggumHelp wiggumScript),
          -- The same loop across two live panes ("Workflows.WiggumDuet"), and a row
          -- rather than a flag on the one above it for the naming rule's own
          -- reason: a row is one SHAPE, and this shape has a bind `wiggum` does
          -- not have — the partner's observations feed round two inside the
          -- term. It is priced accordingly, and the two prices side by side in
          -- `wf list` are what an operator reads before choosing.
          --
          -- Last in the table because it is last to land and because it sits on
          -- top of `wiggum`, which sits on top of everything else: five of its
          -- nine declared callees belong to other rows, and the four that are
          -- its own are `wiggum`'s three bodies with one pin moved plus the
          -- five-seat review between the rounds.
          ("wiggum-duet", row (Needs duetProgram) duetDoc duetHelp duetScript)
        ]
    }
  where
    -- Every row here answers no tool in process ('rowTools' is empty): its
    -- parties are people, models and running argv lists, which the runner
    -- answers outside this process.
    row example doc help script = Row example doc help script []
    -- The row's name is the rung's own, from the module that defines the rung:
    -- a registry that spelled it a second time would be the corpus's
    -- hand-maintained copies of one paragraph, in Haskell.
    commitRow r =
      ( commitRungName r,
        row (Needs (commitProgram r)) (commitDoc r) (commitHelp r) (commitScript r)
      )
    stackRow r =
      ( stackRungName r,
        row (Needs (stackProgram r)) (stackDoc r) (stackHelp r) (stackScript r)
      )
    -- The confer family. Four rows and not five: the confer-shaped gate
    -- @confer-design.md@ §5.4 sketches is unbuilt, and when it is built it
    -- wants a verdict rather than a document, so it belongs with the gates —
    -- @doc/design.md@ §8.1. The rows sit after the git family because they were
    -- wave 2, and `wf list` is read top to bottom in roughly landing order.
    conferRow r =
      ( conferRungName r,
        row (Needs (conferProgram r)) (conferDoc r) (conferHelp r) (conferScript r)
      )
    -- Wave 3, the daily drivers (`doc/design.md` §8). They are thin over the
    -- library and over waves 1-2's functions, which is what that wave says they
    -- should be: `issue` and `account-halt` call `commitFn`, `issue` calls
    -- `botSweepFn`, `partner-cleanup` calls `commitFn`, and every one of them
    -- ends in a report function of its own family.
    accountRow k =
      ( accountName k,
        row (Needs (accountProgram k)) (accountDoc k) (accountHelp k) (accountScript k)
      )
    proseRow r =
      ( proseName r,
        row (Needs (proseProgram r)) (proseDoc r) (proseHelp r) (proseScript r)
      )
    serviceRow o =
      ( serviceName o,
        row (Needs (serviceProgram o)) (serviceDoc o) (serviceHelp o) (serviceScript o)
      )
    nixRow r =
      ( nixName r,
        row (Needs (nixProgram r)) (nixDoc r) (nixHelp r) (nixScript r)
      )
    partnerRow r =
      ( Partner.partnerRoleName r,
        row (Needs (Partner.partnerProgram r)) (Partner.partnerDoc r) (Partner.partnerHelp r) (Partner.partnerScript r)
      )
    -- Persian and Spanish retain their original family helpers. The English
    -- row is registered separately from the authoritative translate-tool procedure.
    translateRow r =
      ( translateName r,
        row (Needs (translateProgram r)) (translateDoc r) (translateHelp r) (translateScript r)
      )
