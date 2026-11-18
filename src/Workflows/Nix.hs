-- |
-- Module      : Workflows.Nix
-- Description : The NixOS and nix-darwin hosts — three symptoms, one
--               diagnose-repair-build spine, a safety policy that is absent
--               from the program's argv and stated to its one editing act, and
--               a refusal for the one host a local build is forbidden on.
--
-- == The map: the skill -> this program
--
-- +-------------------------------------+--------------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@           | here                                                               |
-- +=====================================+====================================================================+
-- | @skills\/nixos\/SKILL.md@, its      | @nix-rebuild@ — the host's own non-activating build as the receipt  |
-- | @.\/build system@ bullet and its    | whose first failing line, beside the log the operator gives, is     |
-- | description's \"failed builds\"     | the subject of the diagnosis                                        |
-- +-------------------------------------+--------------------------------------------------------------------+
-- | its Alertmanager bullet             | @nix-alert@ — the alert's own labels route the run in ordinary      |
-- |                                     | Haskell; the rule, the logs and \"fix the cause\" are the brief      |
-- +-------------------------------------+--------------------------------------------------------------------+
-- | its Home Assistant bullet           | @nix-integration@ — the skill's example error is the default of an  |
-- |                                     | input ('failureText'); the build check is the brief                 |
-- +-------------------------------------+--------------------------------------------------------------------+
-- | its driver, VPS and activation      | 'hostKind' and 'hostDriver' over @'Workflows.Evidence.nixosBuild'@ |
-- | bullets                             | and @'Workflows.Evidence.darwinBuild'@; the prohibitions as         |
-- |                                     | absent argv and the repair act's brief; VPS as a refusal before     |
-- |                                     | the program exists                                                  |
-- +-------------------------------------+--------------------------------------------------------------------+
-- | @agents\/nix-pro.md@ @## Search     | 'searchStrategy', and its closing rule as the gate                  |
-- | Strategy@                           | ('Workflows.Parties.nixPro' is the addressee)                       |
-- +-------------------------------------+--------------------------------------------------------------------+
--
-- The three rows were three commands (@nix-rebuild@, @fix-alert@,
-- @fix-integration@) until the corpus folded them into the nixos skill as three
-- of its triggers; each row is now sourced to that skill's bullet for it.
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __The failing build is a receipt.__ The skill's rebuild bullet is
--      \"diagnose from the first real error in the build log\", and a program
--      cannot diagnose a build it has not seen. Here the driver is run and its
--      own first failing line is what the diagnosis is handed, beside whatever
--      log the operator gave as @output@ — because the first nonblank line of
--      stderr is not always the first /real/ error, and the brief says so
--      rather than letting the diagnosis assume it.
--
--   2. __One build, three arms.__ The driver is run __once__ before anything is
--      changed, and its verdict's own three tags are what separate the endings:
--      @'Agentic.Workflow.caseVerdict'@'s approving arm, its objecting arm
--      carrying the failing line, and its declining arm 'driverSilentNote'. A
--      second build is minutes to hours, so a design that asked the same command
--      once for its exit code and once for its words would have cost the
--      operator a second build to buy a branch the language already gives away.
--
--   3. __A failing command is asked at @verdict@, deliberately.__ "Agentic.Shell"
--      abandons a @text@ ask on a nonzero exit — which would make \"read the
--      failing build's output\" unwritable — but a @verdict@ question on the same
--      party __objects with the command's own first failing line__, and a verdict
--      interpolates into a prompt.
--
--   4. __Which driver, decided before the program exists.__ The skill names two
--      drivers: a managed NixOS host's @.\/build@ in @\/etc\/nixos@, and a
--      nix-darwin checkout's @.\/build system@ on Hera or Clio. They share a
--      file name and disagree on every mode, so 'hostKind' reads the @host@
--      input in ordinary Haskell — __tier 1__, zero questions and zero paths —
--      and 'hostDriver' picks the argv, which @wf plan --raw@ prints.
--
--   5. __VPS is a refusal, and it is decided before there is a program.__ The
--      skill: \"never evaluate or compile the configuration locally on VPS …
--      use only [the runbook's] @build --prebuilt -- COMMAND ...@ route\", with
--      VPS deployed from Hera by @prep vps@. Every rung here begins with a local
--      build, and the route the skill prescribes instead starts with reading a
--      runbook on that host and runs on another machine — nothing a program can
--      author as an argv without guessing. So 'hostDriver' answers 'Nothing'
--      for VPS and the row is a one-node program that reports the rule and the
--      route ('vpsRefusalNote'): @wf plan nix-rebuild --input-arg host=vps@
--      prints that program, and its cost is one consultation.
--
--   6. __The prohibitions are absent from the program's own argv, and stated
--      to its one acting turn.__ Never decrypt the SOPS secrets file; never
--      create, remove or seize the @.nixos-build@ lock; build through the
--      host's own driver; never fall back to a local @nixos-rebuild@; and never
--      activate without the owner's approval. There is no @sops@ argv in
--      "Workflows.Evidence", no @rm@, no @touch@, no @nixos-rebuild@, and the
--      only build commands are the two drivers at their non-activating modes;
--      and every question here at @text@, @flag@ or @verdict@ is a
--      consultation, whose tool calls the ACP transport refuses
--      (@Agentic.Acp.permissionByIntent@ grants only an effect). That much is
--      structural. The repair act ('configurer') is an effect, and the
--      transport grants every tool call its turn asks for: nothing but
--      'repairPlanBrief' (\"Do not build, switch or activate anything\") keeps
--      that turn from running @sops@, @nixos-rebuild@ or @.\/build switch@,
--      and @--scratch@ sets its working directory without sandboxing it. So
--      for the program these are commands that do not exist; for the acting
--      turn they are instructions. @doc\/design.md@ §7.4 row 26 asks that this
--      policy \"ride on the argv and on the question's addressee, never in
--      prompt text\", and the acting turn is where it cannot yet.
--
--   7. __\"Confirm the outcome only after the approved activation\" is an ending,
--      not a claim.__ This program never activates, so it cannot confirm that an
--      alert clears or that a config flow loads, and it does not say it has: the
--      alert and integration rungs end __built, awaiting the owner's
--      activation__, with the confirmation the skill names stated as the step
--      after it ('repairedNote').
--
--   8. __\"Never assume an option exists without verification\" is the gate.__
--      @agents\/nix-pro.md@'s Search Strategy ends on that sentence. A NixOS
--      option that does not exist is a build error, so the verification is the
--      host's own driver run again after the repair — @'Workflows.Gates.gate'@,
--      whose objection is the driver's own failing line and whose exhaustion is
--      an ending the run reports rather than a loop that keeps going.
--
-- == Two honest notes
--
-- __The @cd@ is gone, because a @cd@ is shell.__ The skill's own example is
-- @cd \/etc\/nixos && .\/build switch@, and "Agentic.Shell" runs an argv with
-- @proc@ in the run's own working directory. So the requirement moves out of the
-- command and into where the run is started, and
-- @'Workflows.Evidence.nixosBuild'@'s haddock says so. A run started elsewhere
-- gets a @GapTransportRefusal@ on the first receipt — the driver is not there —
-- which is the loud failure and not a quiet one.
--
-- __The gate's repair trips propose; they do not edit.__ @'Workflows.Gates.gate'@
-- asks its fixer at @text@, and the ACP transport grants write authority only to
-- an @act@ — so the one edit in the tree is the repair act's, and a trip after it
-- re-runs the driver against that same tree with a proposed correction in hand.
-- The endings say so rather than describing the trips as edits.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Nix
  ( -- * The three rungs
    NixRung (..),
    nixName,
    nixDoc,
    nixHelp,

    -- * The programs
    nixProgram,
    nixScript,

    -- * The rubrics, transplanted
    searchStrategy,
    vpsRule,

    -- * The tier-1 readings of an invocation
    HostKind (..),
    hostKind,
    hostDriver,
    hostNote,
    deployStep,
    activateStep,
    severityOf,
    alertRouting,
    failureText,
    symptomOf,

    -- * The report both endings call
    nixReportFn,
    nixTable,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The three rungs
-- ---------------------------------------------------------------------------

-- | Three of the nixos skill's triggers over one diagnose-repair-build spine.
--
-- What differs between them is __what the symptom is__: a receipt the program
-- ran, a payload somebody was paged by, or an integration an operator named.
-- What does not differ is everything after it, which is why this is one module
-- and three rows rather than three programs.
data NixRung
  = -- | @skills\/nixos\/SKILL.md@: a build fails — \"@.\/build system@ fails on
    -- Hera or Clio\", or a failed build on a NixOS host.
    Rebuild
  | -- | @skills\/nixos\/SKILL.md@: an Alertmanager alert from one of the
    -- owner's NixOS hosts.
    Alert
  | -- | @skills\/nixos\/SKILL.md@: a Home Assistant integration whose config
    -- flow fails to load.
    Integration

-- | The name the operator types, and the name "Workflows.Registry" registers.
--
-- Family first, the owner's own word as the suffix. There is no bare @nix@ row:
-- this family has no default rung, because the three differ in /what went wrong/
-- and not in how much is spent finding out — and a bare name would have to pick
-- one symptom to be the ordinary case.
nixName :: NixRung -> Text
nixName Rebuild = "nix-rebuild"
nixName Alert = "nix-alert"
nixName Integration = "nix-integration"

-- | The one line @wf list@ prints beside each rung.
nixDoc :: NixRung -> Text
nixDoc Rebuild =
  "skills/nixos: the host's own non-activating build as the receipt, then diagnose, repair and rebuild"
nixDoc Alert =
  "skills/nixos: an alert routed by its own labels, diagnosed from rule and logs, repaired, built, not activated"
nixDoc Integration =
  "skills/nixos: a failing Home Assistant config flow checked against the build, repaired, built, not activated"

-- | The page @wf help \<rung\>@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- One text at three settings, and the three /price identically/ — which is the
-- fact that makes them one family: what differs is which failure the run is
-- about, not how much finding out costs. So the inputs, the transport and the
-- invocation are written once, and only the opening, the example and the last
-- caveat are per-rung.
--
-- __It states no price.__ The header above it carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
nixHelp :: NixRung -> Text
nixHelp r =
  [wft|
  {opening}

  **Inputs.**

  * `subject` — {subjectLine}
  * `output` — {outputLine}
  * `host` — the machine, which decides the build driver before the program
    exists. `hera` or `clio` is a nix-darwin checkout, built with
    `./build system`; any name containing `vps` is the parked VPS, and the run
    refuses there (below); anything else, empty included, is a managed NixOS
    host, built with `./build build`. Both modes build without activating.
    The driver argv is chosen from `host` alone and run in the run's working
    directory, so `host` must name the machine whose checkout the run is
    started in: nothing checks that the two agree.

  **Transport.** Unattended, with somewhere to write: an adapter of the run's
  own and `--scratch "$PWD"`, started in the directory the driver lives in,
  because the repair edits the host's declarations in your configuration tree
  and the scratch directory is where an acting turn works -- its working
  directory, not a sandbox: the transport grants an acting turn's tool calls
  wherever they point.

  ```sh
  wf run {row} --engine acp --adapter claude --require-pinned --scratch "$PWD" \
     {subjectFlag} \
     {outputFlag} --input-arg host={hostEg}
  ```

  **Rehearsal.** All three inputs named empty, every question answered from the
  row's own canned table, consulting nobody:

  ```sh
  wf run {row} --scripted --input-arg subject= --input-arg output= --input-arg host=
  ```

  **Caveats.**

  {caveat}
  * **Nothing is activated by the program.** Every build here is the driver's
    non-activating mode, and the skill reserves a switch or any other
    activation for your explicit approval. So the run ends at a build that
    passes or does not, and what you activate, and when, stays yours. The one
    repair turn is an acting turn, and the transport grants its tool calls:
    that it does not switch, build, or touch secrets or the lock is its
    brief's instruction, not something the program prevents.
  * **The driver runs as it is, under a two-minute clock.** `./build build`
    (or `./build system`) is run with the driver's own default lock behaviour
    -- the skill names no lock flag, so none is passed -- and under the
    runner's fixed 120-second command clock. A build, or a wait for the
    `.nixos-build` lock, that outlasts the clock ends the run as a gap with
    nothing diagnosed. A driver that refuses at once because it cannot get its
    lock exits nonzero like a failed build, so the run diagnoses that error
    rather than stopping as the skill's "report its error and stop" asks:
    read the first failing line before trusting the diagnosis.
  * **On VPS the run refuses before anything runs.** The skill forbids
    evaluating or compiling the configuration locally there and prescribes a
    route this program cannot author — `prep vps` from Hera, or on VPS only
    the prebuilt route its runbook documents — so `host=vps` builds a
    one-step program that reports exactly that. `wf plan {row} --input-arg
    host=vps` shows it.
  * The gate's repair trips are text: they propose a correction and re-run the
    driver against the tree the one repair turn edited. A trip that needs a
    second edit ends the run still failing, with the proposal in the report.
  * All three rungs price the same. Choosing between them is choosing which
    failure you are describing, and the price is not part of that choice —
    which is also why there is no bare `nix` row: a family with no cheap rung
    has no default.
  |]
  where
    row = nixName r

    opening = case r of
      Rebuild ->
        [wft|
        `skills/nixos/SKILL.md`'s failed-build case as a program — above all
        "`./build system` fails on Hera or Clio": the host's own driver run as
        the receipt, without activating anything, then diagnose from its first
        failing line and your log, repair, and rebuild with the same command.
        Here **the failure is the subject**, so an approving baseline means
        there is nothing to diagnose and the run says so.|]
      Alert ->
        [wft|
        `skills/nixos/SKILL.md`'s Alertmanager case as a program: the alert
        routed by its own labels for *free* — ordinary Haskell over the label
        set, before the program exists — then diagnosed from the alert rule and
        the service's logs, the cause repaired rather than the alert silenced,
        and the repair built. The skill's last step, confirming the alert
        clears, comes after an activation only you approve, and the run ends
        saying so.|]
      Integration ->
        [wft|
        `skills/nixos/SKILL.md`'s Home Assistant case as a program: you name the
        integration whose config flow fails to load, the diagnosis checks that
        the host's Home Assistant build includes it and its Python
        requirements, and the NixOS configuration is repaired and built. The
        skill's last step, confirming the config flow loads, comes after an
        activation only you approve, and the run ends saying so.|]

    subjectLine = case r of
      Rebuild ->
        [wft|
        what you were doing when the build failed, in your own
          words. It rides into the diagnosis, and empty is legal — the run is
          then about whatever the driver's own output says.|]
      Alert ->
        [wft|
        the alert, as Alertmanager sent it. Its `severity` label
          routes the run before anything is asked, and its other labels are
          where the diagnosis starts looking for the host and the service.|]
      Integration ->
        [wft|
        the integration's name, as the skill has you give it. It is
          the subject of the build check and of the research.|]

    outputLine = case r of
      Rebuild ->
        [wft|
        the build log, where you have one. `--input-file
          output=build.log` is the natural spelling, and it is worth giving:
          the driver's verdict carries only its first nonblank line of error
          output, and the skill says to diagnose from the first *real* error
          in the log. Empty is legal, and the diagnosis then says it rests on
          one line.|]
      Alert ->
        [wft|
        anything you want to add to the alert: what you have already
          seen, what changed recently. Empty is legal.|]
      Integration ->
        [wft|
        what the integration shows when its config flow fails. An
          empty one falls back to the error the skill gives as its example,
          which is a default worth knowing about: a run given no output is
          still diagnosing *something*.|]

    subjectFlag :: Text
    subjectFlag = case r of
      Rebuild -> "--input-arg subject='./build system fails after the flake update'"
      Alert -> "--input-file subject=alert.txt"
      Integration -> "--input-arg subject=roborock"

    outputFlag :: Text
    outputFlag = case r of
      Rebuild -> "--input-file output=build.log"
      Alert -> "--input-arg output="
      Integration -> "--input-file output=flow-error.txt"

    hostEg :: Text
    hostEg = case r of
      Rebuild -> "hera"
      _ -> "vulcan"

    caveat = case r of
      Rebuild ->
        [wft|
        * The cheapest ending diagnoses nothing, and it is the correct one: the
          build driver approves, so the failure this run was about is not
          reproducible from here, and the report says that instead of
          manufacturing a cause.|]
      Alert ->
        [wft|
        * The routing costs nothing and happens before anything is asked, so an
          alert whose labels name the wrong subsystem is routed wrongly for
          free — which is cheaper to notice than to argue with, and
          `wf plan nix-alert` prints where it went.
        * The alert rule and the service's logs are read by the diagnosis, not
          collected by the run: which service an alert names is a reading of
          its labels, and an argv may never be built from an answer. The
          report says which of the two the diagnosis actually saw.|]
      Integration ->
        [wft|
        * An empty `output=` is not an empty diagnosis: the skill's example
          error stands in, and the run diagnoses *that*. Give the flag, or
          read the plan to see what you would otherwise be asking about.|]

-- ---------------------------------------------------------------------------
-- The one party that is this program's own
-- ---------------------------------------------------------------------------

-- | The party that edits the configuration.
--
-- A @tool@ with __no__ argv, deliberately: which Nix files a repair touches is
-- whatever the diagnosis says, and an @'Agentic.Workflow.act'@ at
-- @'Agentic.Raw.CodeAck'@ is the only kind of answer the ACP transport grants
-- write authority to (@Agentic.Acp.permissionByIntent@ grants every tool call
-- of an effect's turn). Everything this module /can/ name as an argv is in
-- "Workflows.Evidence"; the things it deliberately cannot are in the module
-- header, and for this act they are its brief's instructions, not absences.
configurer :: Party 'IsTool
configurer = tool "nix-edit"

-- ---------------------------------------------------------------------------
-- The tier-1 readings of an invocation
-- ---------------------------------------------------------------------------

-- | The three kinds of machine the nixos skill tells apart.
data HostKind
  = -- | A managed NixOS host, built through @\/etc\/nixos@'s own driver.
    NixosHost
  | -- | Hera or Clio: a nix-darwin checkout, built with @.\/build system@.
    DarwinHost
  | -- | The parked VPS, which is never built locally.
    ParkedVps
  deriving (Eq, Show)

-- | Which kind of machine the @host@ input names.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s driver bullet (\"on a managed NixOS
-- host, run builds and switches through the host's build driver from
-- @\/etc\/nixos@\"), its VPS bullet (\"VPS is parked and must be selected
-- explicitly for maintenance\") and its rebuild bullet (\"@.\/build system@ fails
-- on Hera or Clio … the nix-darwin system from the checkout the user is working
-- in\").
--
-- __Tier 1__ ("Workflows.Deciders"): which host a run is against is in the
-- invocation, so this is ordinary Haskell over ordinary 'Data.Text.Text' and
-- costs zero questions and zero paths.
--
-- __The two matches are deliberately unequal, and each leans the safe way.__ VPS
-- matches loosely — @vps@, @VPS@ and any name containing it — because a VPS
-- missed is a local build the skill forbids, and a host wrongly taken for VPS
-- only refuses. Hera and Clio match exactly, on the first DNS label, because a
-- NixOS host wrongly taken for nix-darwin would be handed @.\/build system@,
-- which its driver does not know and would read as an extra argument to its
-- default mode, @switch@. Everything else, the empty input included, is a NixOS
-- host and gets @.\/build build@, which the nix-darwin driver refuses with a
-- usage error and builds nothing: the default is the one mode that is harmless
-- under both drivers.
hostKind :: Text -> HostKind
hostKind h
  | "vps" `T.isInfixOf` name = ParkedVps
  | T.takeWhile (/= '.') name `elem` ["hera", "clio"] = DarwinHost
  | otherwise = NixosHost
  where
    name = T.toLower (T.strip h)

-- | The build this host's own driver runs, or 'Nothing' where a local build is
-- forbidden.
--
-- 'Nothing' is VPS, and it is a 'Maybe' rather than a third argv so that a row
-- cannot build there by forgetting a case: every caller has to say what it
-- does instead, and the callers here refuse.
hostDriver :: HostKind -> Maybe (Party 'IsTool)
hostDriver NixosHost = Just nixosBuild
hostDriver DarwinHost = Just darwinBuild
hostDriver ParkedVps = Nothing

-- | What the diagnosis is told about where it is working.
--
-- __Tier 1__, and the sentence differs because the driver does. On a
-- nix-darwin checkout it carries the skill's own constraint — fix the cause in
-- that checkout only.
hostNote :: Text -> Text
hostNote h = case hostKind h of
  DarwinHost ->
    [wft|
    Host: {shown}, a nix-darwin machine. The build this run uses is
    `./build system` in the checkout the operator is working in, which builds the
    nix-darwin system without activating it. Fix the cause in this checkout only.|]
  _ ->
    [wft|
    Host: {shown}, taken as a managed NixOS host. The build this run uses is the
    host's own driver, `./build build`, which builds without activating.|]
  where
    shown
      | T.null (T.strip h) = "not named"
      | otherwise = T.strip h

-- | What the owner does next with a configuration this tree edited and did not
-- build: build it, and activate it on his own approval.
--
-- /Source:/ @skills\/nixos\/SKILL.md@: \"a switch or any other activation, local
-- or remote, runs only with the user's explicit approval. Fix and build first,
-- ask before activating\", its driver bullet's @.\/build switch@ example, and
-- its VPS bullet's route. __Tier 1__, and with 'activateStep' it is the only
-- place an activating command appears in this tree: in a sentence addressed to
-- the owner, never in an argv. @service-install@ is its caller, because that row
-- edits and never builds.
deployStep :: HostKind -> Text
deployStep NixosHost =
  [wft|
  build it through this host's own driver from `/etc/nixos` (`./build build`),
  and activate it -- for example `./build switch` -- only if you approve|]
deployStep DarwinHost =
  [wft|
  build it from this checkout with `./build system`, and activate it only if you
  approve|]
deployStep ParkedVps =
  [wft|
  deploy it from Hera with `prep vps`, never by evaluating or compiling on VPS
  itself -- on VPS, read `/etc/nixos/docs/VPS-ATHENA-PREBUILT-DEPLOYMENT.md`
  first and use only its `build --prebuilt -- COMMAND ...` route -- and let it
  activate only if you approve|]

-- | What the owner does next with a configuration this run has already built:
-- activate it, on his own approval.
--
-- /Source:/ as 'deployStep'. The @nix-*@ rows' caller: their last step is a
-- build that passed, so what remains is the activation the skill reserves for
-- the owner. On VPS those rows never get this far, and the sentence is
-- 'deployStep''s, because nothing there was built.
activateStep :: HostKind -> Text
activateStep NixosHost =
  [wft|
  activate it only if you approve -- on this host, `./build switch` from
  `/etc/nixos`, which rebuilds what this run built and switches to it|]
activateStep DarwinHost =
  [wft|
  activate the system this run built from the checkout only if you approve --
  the build did not activate it|]
activateStep ParkedVps = deployStep ParkedVps

-- | The alert's own severity, read off its label set.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s Alertmanager bullet (\"find the host and
-- service it names\"), read against Alertmanager's own payload shape, where the
-- labels are @name=value@ lines and @severity@ is the one that decides how a page
-- is handled.
--
-- __Tier 1, where @doc\/design.md@ §7.1 row 15 says tier 2__, and this is the one
-- deviation this module makes from the design. That row reads \"the labels route
-- by @anyLineStartsWith@ at zero cost\", which is a
-- @'Agentic.Workflow.matches'@ — zero questions and __one path__. But a decider
-- reads a /handle/, and the alert here is an /input/: a define, available to
-- ordinary Haskell before the @Program@ is built. So the same routing is free of
-- paths as well as of questions, and "Workflows.Deciders"' own house rule —
-- decide as early as possible, and tier 1 is the earliest — is what settles it.
severityOf :: Text -> Text
severityOf alert = case [v | l <- T.lines alert, Just v <- [labelled l]] of
  (v : _) -> v
  [] -> "unlabelled"
  where
    labelled l =
      let t = T.strip l
       in case T.stripPrefix "severity=" (T.toLower t) of
            Just v -> Just (clean v)
            Nothing -> case T.stripPrefix "severity:" (T.toLower t) of
              Just v -> Just (clean v)
              Nothing -> Nothing

    clean = T.takeWhile (\c -> c /= ',' && c /= ' ' && c /= '"') . T.dropWhile (== '"') . T.strip

-- | What the diagnosis is told about how urgently this alert is being handled.
--
-- __Tier 1__, derived from 'severityOf'. Every arm is held to the skill's \"fix
-- the cause rather than silencing the alert\": the critical arm's containment
-- restores the service rather than quieting the page, and the warning arm's
-- threshold change is a repair only once the rule and the logs show the
-- threshold itself is what is wrong.
alertRouting :: Text -> Text
alertRouting alert = case severityOf alert of
  "critical" ->
    [wft|
    This alert is labelled severity=critical. Something is down or is about to
    be, so the first question is containment and not elegance: name the smallest
    change that restores the service, say what it costs, and only then the
    correct fix. If the two are different, say both and say which you recommend
    now. A change that only stops the page is not containment.|]
  "warning" ->
    [wft|
    This alert is labelled severity=warning. Nothing is down. Diagnose the cause
    properly rather than silencing the symptom. A threshold change is a repair
    only when the rule and the logs show the threshold itself is what is wrong --
    establish the cause first and show it; moving a threshold so that a page
    stops is silencing it.|]
  "info" ->
    [wft|
    This alert is labelled severity=info. Treat it as a report and not as a
    page: say what it indicates, whether it needs any action at all, and what
    would have to change for it to become a warning.|]
  s ->
    [wft|
    This alert carries no severity label this run could read (it read `{s}`).
    Do not assume it is urgent and do not assume it is not: say which it is from
    the payload's own contents, and say that the label was missing -- an
    unlabelled alert is itself a defect in whoever emits it.|]

-- | The failing output, with the skill's own example as the default.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s Home Assistant bullet, which gives one
-- error as its example of the case:
--
-- > Config flow could not be loaded: {"message":"Invalid handler specified"}
--
-- __Tier 1__, and it is @doc\/design.md@ §7.1 row 18's ruling made literal: \"the
-- hardcoded error string becomes a second input whose sample carries today's
-- text, so it generalises without losing its default.\" An operator with a
-- different failure passes it; an operator with /this/ failure passes nothing.
failureText :: Text -> Text
failureText t
  | T.null (T.strip t) =
      [wft|
      Config flow could not be loaded: {{"message":"Invalid handler specified"}

      (No output was given to this run, so this is the error the nixos skill
      gives as its example of this failure. If the failure on the host is a
      different one, the diagnosis below is about the wrong thing: say so.)|]
  | otherwise = T.strip t

-- | The symptom each rung diagnoses, assembled in Haskell.
--
-- __Tier 1__, and it is the whole of what separates the three rows: the rebuild
-- rung's symptom is what the operator was doing and his log, the alert rung's is
-- a payload, its routing and the skill's three duties for an alert, and the
-- integration rung's is a component name, a failing output and the skill's
-- build check. None costs a question, and the three rows therefore price
-- identically.
symptomOf :: NixRung -> Text -> Text -> Text
symptomOf Alert subject output =
  [wft|
  An Alertmanager alert is firing on this host.

  {routing}

  {alertDuties}

  The alert, exactly as it was received:

  {alert}

  Anything further the operator added:

  {extra}|]
  where
    routing = alertRouting subject
    alert = spelled subject
    extra = spelled output
symptomOf Integration subject output =
  [wft|
  A Home Assistant integration's config flow will not load on this host.

  The integration: {integration}

  What it is showing:

  {failure}

  {integrationDuties}|]
  where
    integration = spelled subject
    failure = failureText output
symptomOf Rebuild subject output =
  [wft|
  The system will not build on this host. What the operator was doing:

  {doing}

  The build log the operator gave, if any:

  {logged}

  Diagnose from the first real error in the build log. The driver's verdict
  below carries only its first nonblank line of error output, which may be a
  warning printed ahead of the error that failed the build; where the log above
  shows an earlier real error, that is the one to diagnose, and where no log
  was given, say that the diagnosis rests on one line.|]
  where
    doing = spelled subject
    logged = spelled output

-- | The skill's three duties for an alert, as the diagnosis is told them.
--
-- /Source:/ @skills\/nixos\/SKILL.md@: \"find the host and service it names,
-- read the alert rule and that service's recent logs, and fix the cause rather
-- than silencing the alert.\"
--
-- __A brief and not a receipt, and the reason is the answer table.__ Which
-- service an alert names is a reading of its labels — a model's answer — and an
-- answer never becomes an argv. The rule could be found by a search for the
-- alert's name, but every search tool exits nonzero on \"no match\", and
-- "Agentic.Shell" abandons a @text@ ask on a nonzero exit, so a rule declared
-- under another name would end the run with no report. So the three reads are
-- asked of the diagnosis, and it is told to say which it could not do.
alertDuties :: Text
alertDuties =
  [wft|
  Before you diagnose, do the three things this host's practice asks of an
  alert, and quote what you read:

  1. Name the host and the service the alert names, from its labels; where the
     labels do not say, say so.
  2. Read the alert rule where this configuration declares it: its expression,
     its threshold and its `for` duration.
  3. Read that service's recent logs, and quote the lines that bear on the
     alert.

  This run collected neither the rule nor the logs. If you could not read one,
  say so beside your diagnosis: a diagnosis made from the payload alone is a
  weaker one, and the reader must know which this is.

  Then fix the cause rather than silencing the alert. A silence, an
  inhibition, a raised threshold or a longer `for` that makes the page stop
  without changing what it measures is not a repair.|]

-- | The skill's check for a Home Assistant integration, as the diagnosis is
-- told it.
--
-- /Source:/ @skills\/nixos\/SKILL.md@: \"the user names the integration. Check
-- that the host's Home Assistant build includes that integration and its Python
-- requirements, research it with live web search, and fix the NixOS
-- configuration.\" A brief and not a receipt: the attribute that answers it is
-- one host's configuration, and an argv evaluating it would be a guess at that
-- host's layout.
integrationDuties :: Text
integrationDuties =
  [wft|
  Check first that this host's Home Assistant build includes that integration
  and its Python requirements: whether the component is part of the Home
  Assistant this configuration builds, and whether each Python package it
  requires is in the environment that build uses. Say what you checked and how.
  Research the integration with live web search where you have it, and fix the
  NixOS configuration.|]

-- | An input, or a sentence saying it was not given.
--
-- Every input in this module may be empty, and an empty splice reads as an
-- omission the answering party cannot tell from a blank. This is one line and it
-- is the difference.
spelled :: Text -> Text
spelled t
  | T.null (T.strip t) = "(not given)"
  | otherwise = T.strip t

-- ---------------------------------------------------------------------------
-- The rubrics, transplanted
-- ---------------------------------------------------------------------------

-- | @agents\/nix-pro.md@'s @## Search Strategy@, in order, with its closing two
-- sentences.
--
-- /Source:/ its five numbered steps verbatim, plus \"always validate option
-- existence before use. Never assume option exists without verification.\" and
-- \"test all configurations thoroughly before deployment.\"
--
-- The closing rules are carried as /rules about what to say/ and not as promises,
-- because what actually verifies them here is the gate: an option that does not
-- exist is a build error, and the host's driver is run again after the repair.
-- @doc\/design.md@ §7.3 calls this \"a @revisingOn@ over a verification verdict —
-- a small @Fn@ inside @nix@\"; it is a @'Workflows.Gates.gate'@ rather than a
-- @revisingOn@, for the reason "Workflows.Escalation" states in its own header —
-- with an exec review @AbandonedOn@ is unreachable, so the two-way loop is the
-- honest one and the three-way loop would buy an arm nothing can take.
searchStrategy :: Text
searchStrategy =
  [wft|
  Resolve this the way the operator's own NixOS practice does, in this order:

  1. First, `nix search nixpkgs` -- or search.nixos.org -- for an existing
     package or option.
  2. Second, the Home Manager manual's options, for anything user-scoped.
  3. Third, flakes, via search.nixos.org/flakes or FlakeHub.
  4. Fourth, community solutions and examples, by live search where you have
     one.
  5. Fifth, the nixpkgs repository itself, for a similar implementation.

  Validate that every option you name actually exists before you propose it,
  and say how you validated it. Never assume an option exists: a plausible
  option name is the most expensive mistake in this domain, because it looks
  exactly like a correct one until a build fails minutes later. Where you could
  not verify one, say so beside it rather than presenting the whole proposal at
  one confidence.

  Say which of the five steps produced each part of your answer. A step you
  could not take -- because this run has no live search, for instance -- is
  worth naming: it tells the reader what the diagnosis did not see.|]

-- | The skill's VPS bullet, as the refusal quotes it.
--
-- /Source:/ @skills\/nixos\/SKILL.md@, verbatim from \"VPS is parked\" to \"never
-- remove or seize its lock\". Quoted rather than paraphrased because a refusal
-- is read by the owner, who wrote the rule, and the rule is what refused.
vpsRule :: Text
vpsRule =
  [wft|
  VPS is parked and must be selected explicitly for maintenance. It is deployed
  from Hera with `prep vps`: Hera evaluates VPS's signed committed source
  against nyx's store, nyx compiles it without being activated, and VPS only
  receives, verifies, and activates the exact prebuilt closure. On VPS, read
  `/etc/nixos/docs/VPS-ATHENA-PREBUILT-DEPLOYMENT.md` first and use only its
  `build --prebuilt -- COMMAND ...` route. Never evaluate or compile the
  configuration locally on VPS, never fall back to a local `nixos-rebuild`,
  and never remove or seize its lock.|]

-- ---------------------------------------------------------------------------
-- The prompts
-- ---------------------------------------------------------------------------

-- | What the one build every rung runs is asked.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s \"run builds and switches through the
-- host's build driver\" and its rebuild bullet. Asked at @verdict@, which is the
-- module header's item 3: exit @0@ approves and a nonzero exit objects with the
-- driver's own first failing line.
--
-- __One receipt, three rungs, two meanings.__ At @Rebuild@ a pass means there is
-- nothing to diagnose; at the other two a pass is the expected baseline and a
-- /failure/ means the configuration was already broken before this run touched
-- anything — which is the distinction @'Workflows.EliminateDeadCode.deadCodeProgram'@'s
-- red-baseline gate makes for the same reason, and which decides whether a later
-- failure is attributable to this run's own edit.
buildBrief :: Text
buildBrief =
  [wft|
  The host's own build driver, at the mode that builds without activating, run
  before anything is diagnosed or changed. This is the baseline: the same
  command is run again after the repair, so its verdict here is what makes the
  later one attributable.|]

-- | What the diagnosis is asked.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s opening — \"use the available NixOS
-- tooling to resolve issues with the current NixOS or nix-darwin installation\" —
-- and its triggers' shared \"diagnose … fix the cause\". It is put to
-- @'Workflows.Parties.nixPro'@, which is the skill's \"hand a part to the
-- @nix-pro@ agent when it is large and independent enough to repay a fresh
-- agent's start-up\": a diagnosis here is exactly such a part, a fresh question
-- with its whole evidence in the prompt.
diagnoseBrief :: Text
diagnoseBrief =
  [wft|
  Diagnose this and propose the repair. Answer with the diagnosis and the
  repair plan, and nothing else: a later step applies it and a later step still
  builds it, so what you write is read as instructions and not as a
  discussion.

  Work in this order:

  1. What the evidence actually says. Quote the line that matters. Distinguish
     what the evidence shows from what you infer from it.
  2. The cause, named as a specific thing in a specific file, or named as
     unknown. "Probably a version mismatch" is not a cause; a module option
     that changed name between releases is.
  3. The repair, as an edit: which file, which attribute, what it becomes.
     Where a repair has a cheap containment and a correct fix, give both and
     say which is which.
  4. What would show the repair worked, beyond the build passing. The build is
     run again after the repair whatever you say here, so this is about
     behaviour after the owner activates it: a service that answers, a unit
     that stays up, an alert that clears, a config flow that loads.
  5. What you did NOT establish. This is the part a report is written from and
     the part a tired diagnosis leaves out.|]

-- | What the repair act is told.
repairPlanBrief :: Text
repairPlanBrief =
  [wft|
  Apply the repair the diagnosis below describes, and only that.

  Edit the configuration the plan names. Do not reformat the files you are in,
  do not fix an unrelated thing you notice, and do not widen the change to
  cover a case the diagnosis did not establish -- the build after this turn is
  the evidence that the change worked, and a change that did three things
  cannot be attributed by it.

  Where the plan gave both a containment and a correct fix, apply the correct
  fix unless the plan said the containment must come first.

  Do not build, switch or activate anything. The next step builds; activation
  is the owner's, with his explicit approval.

  When you are done, reply DONE with one line per file changed.|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | The arm where the build was green before anything was diagnosed.
--
-- Only the @Rebuild@ rung can reach it, and it is worth having: a run started
-- against a host that has since been fixed should cost one receipt and say so,
-- not diagnose a failure that is no longer there.
nothingWrongNote :: Text
nothingWrongNote =
  [wft|
  Outcome: NOTHING TO DIAGNOSE. The host's own build driver was run first and it
  passed, so the system builds and nothing was diagnosed, repaired or rebuilt
  -- the run cost one receipt. Report that, name the command that was run and
  the host it was run for, and say that if a failure was seen earlier then
  something changed in between: the tree, the inputs, or the machine.|]

-- | The arm where the configuration was already broken before this run started.
--
-- Reachable at @Alert@ and @Integration@ only, and it is the arm that keeps the
-- verification honest: a repair applied on top of an already-failing
-- configuration cannot be verified by a build, because the build was going to fail
-- either way. @'Workflows.EliminateDeadCode.deadCodeProgram'@ refuses to start for the same
-- reason and in the same words.
redBaselineNote :: Text
redBaselineNote =
  [wft|
  Outcome: NOT DIAGNOSED -- THE CONFIGURATION WAS ALREADY BROKEN. The host's own
  build driver was run before anything was changed and it failed, so this run
  diagnosed nothing and changed nothing. That is deliberate: a repair applied on
  top of a configuration that already does not build cannot be verified by a
  build, because the build fails either way, and a run that proceeded would end
  unable to say which failure was whose. Report the driver's own failing line,
  name it as pre-existing, and say that the build has to be green before the
  symptom below is worth diagnosing.|]

-- | The arm where the driver did not answer at all.
--
-- __Unreachable while the addressee is a @'Agentic.Workflow.running'@ party__, and
-- written because the compiler makes it be written and because that is not the
-- only thing the addressee can be. "Agentic.Shell" answers a verdict with approve
-- on exit @0@ and object on nonzero and never with a refusal — a missing or wedged
-- command is a @GapTransportRefusal@, which ends the run rather than taking an arm
-- — so the third arm of the @caseVerdict@ below is the one a @--route@ pointing
-- this addressee at a model would make reachable. It is also the honest report
-- for the case @skills\/nixos\/SKILL.md@ names: \"if the driver cannot acquire
-- its lock, report its error and stop.\"
driverSilentNote :: Text
driverSilentNote =
  [wft|
  Outcome: THE DRIVER DID NOT ANSWER. The host's build driver was asked and gave
  back nothing at all -- neither a pass nor a failure -- so this run has no
  evidence about the machine and diagnosed nothing. Do not characterise the
  host's state. Report that the driver was reached and did not answer, and say
  what to check by hand: whether its lock is held, and whether the run was
  started from the directory the driver lives in.|]

-- | The arm where the repair built.
--
-- __What it may claim differs by rung, and the difference is the skill's.__ At
-- @Rebuild@ the skill's own last word is \"and rebuild\", so a passing build is
-- that case's outcome. At @Alert@ and @Integration@ the skill's last word is a
-- confirmation /after the approved activation/ — the alert clears, the config
-- flow loads — and this program activates nothing, so those rungs end built and
-- unconfirmed, with the confirmation named as the step after the owner's.
repairedNote :: NixRung -> HostKind -> Text
repairedNote Rebuild kind =
  [wft|
  Outcome: REPAIRED -- THE BUILD NOW PASSES. The failing build was diagnosed
  from its own output and repaired, and the host's own build driver was run
  again after the edit and passed -- which is also the verification `nix-pro`'s
  search strategy asks for: an option that does not exist is a build error, so
  a green build is evidence that every option the repair named is real.
  Nothing was activated. Report the diagnosis and the edit, and say what is
  left to the owner: {nextStep}.|]
  where
    nextStep = activateStep kind
repairedNote rung kind =
  [wft|
  Outcome: REPAIRED AND BUILT -- NOT YET CONFIRMED. {what} The host's own build
  driver was run again after the edit and passed, so every option the repair
  named is real. Nothing was activated, and the skill's test of this repair --
  {confirmation} -- can only be made after an activation the owner approves.
  Do not report the {thing} as fixed. Report the diagnosis and the edit, and
  the two steps that remain, in order: {nextStep}; and then confirm that
  {confirmation}.|]
  where
    nextStep = activateStep kind
    what :: Text
    what = case rung of
      Alert -> "The alert was diagnosed from its own payload and repaired at its cause."
      _ -> "The integration failure was diagnosed and repaired."
    confirmation :: Text
    confirmation = case rung of
      Alert -> "the alert clears"
      _ -> "the integration's config flow loads"
    thing :: Text
    thing = case rung of
      Alert -> "alert"
      _ -> "integration"

-- | The arm where the build never came back.
stillBrokenNote :: NixRung -> Text
stillBrokenNote t =
  [wft|
  Outcome: STILL FAILING. {what}, and the host's own build driver still objects
  after every check this run was given. Do not report this as resolved and do
  not suggest activating anything. Quote the driver's own failing line, say
  whether it is the same failure as the one this run started from or a new one
  -- those are very different facts -- and name what the next attempt should
  try. The repair turn's edit is still in the tree: nothing was reverted. The
  later trips proposed corrections in text and applied none of them, so the
  last proposal is below as a plan, not as a change.|]
  where
    what :: Text
    what = case t of
      Rebuild -> "The failing build was diagnosed and a repair was applied"
      Alert -> "The alert was diagnosed and a repair was applied"
      Integration -> "The integration failure was diagnosed and a repair was applied"

-- | The ending of the program a VPS host gets instead of this one.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s VPS bullet, quoted whole as 'vpsRule'.
-- __Tier 1__, and the program it ends is one node: nothing was built, so there
-- is no verdict to splice, and 'nixReportFn' — whose third parameter is the
-- baseline verdict — has nothing to be called with. The report act is asked
-- directly instead.
vpsRefusalNote :: NixRung -> Text -> Text
vpsRefusalNote rung host =
  [wft|
  Write the report for a NixOS run that was refused before it started. It is
  read by the operator of the machine. Keep it terse.

  Open with this line, verbatim, on its own line:

  Outcome: REFUSED -- THE HOST IS VPS. Nothing was built, diagnosed or changed, and no command ran.

  Then say, in a few lines and nothing more: that the host this run was given
  (`{hostName}`) names the parked VPS; that this row ({row}) begins with a
  local build through the host's own driver, which the nixos skill forbids
  there -- quote its rule, below; that this program cannot author the route
  the skill prescribes instead, because that route starts with reading a
  runbook on VPS and builds on other machines; and what the operator runs
  instead: deploy VPS from Hera with `prep vps`, or on VPS itself follow the
  runbook's `build --prebuilt -- COMMAND ...` route by hand. Do not propose a
  local build or switch on VPS in any form.

  The nixos skill's rule:

  {rule}

  When the report is written, reply DONE.|]
  where
    hostName = T.strip host
    row = nixName rung
    rule = vpsRule

-- ---------------------------------------------------------------------------
-- The report both endings call
-- ---------------------------------------------------------------------------

-- | The brief the report is written through.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s Alertmanager bullet's \"keep the report
-- terse\", applied to all three rungs because it costs the other two nothing,
-- and its activation bullet's \"confirm the outcome only after the approved
-- activation\", which is why the report may not read as a switched machine.
-- The shape is "Workflows.Report"'s: one act, a @{provenance}@ the arms differ
-- in, and a document that is the diagnosis and the driver's own words.
nixReportBrief :: Text
nixReportBrief =
  [wft|
  Write the report for a NixOS repair run. It is read by the operator of the
  machine, who will decide from it whether to activate the configuration. Keep
  it terse: a line or two per item.

  Open with the provenance line you were given, verbatim, on its own line. It
  is the run's own account of how it ended and it is not yours to soften.

  Then, from the diagnosis and the build verdicts below and nothing else:

  - what the evidence said, quoting the line that mattered;
  - the cause, or that it was not established;
  - the edit that was applied, file by file;
  - what the build driver said afterwards, verbatim;
  - what the diagnosis explicitly did NOT establish;
  - what the operator does next, as the provenance line names it, and what
    would show after activation that the repair was wrong.

  Do not report an option as verified because the diagnosis named it
  confidently. A green build is what verifies an option exists; say which
  claims rest on the build and which rest on a reading.

  Nothing in this run activated a configuration. Do not write a sentence that
  reads as though the machine has been switched, an alert has cleared, or an
  integration has loaded.|]

-- | One act, five provenance lines.
--
-- Three parameters: the provenance first, for "Workflows.Report"'s reason; then
-- the diagnosis, or — on an arm that never reached one — what the run knew about
-- the host; then the baseline __verdict__.
--
-- __The third parameter is a @verdict@ and not a @text@__, which is what lets
-- every arm splice the driver's own first failing line rather than a paraphrase
-- of it. A verdict interpolates into a prompt, and that is the reason all five
-- endings can share one report function. (The VPS refusal is a sixth ending, in
-- a different program, and it has no verdict to give; see 'vpsRefusalNote'.)
nixReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeVerdict] 'CodeAck
nixReportFn =
  function
    "nix.report"
    ( takes @"provenance" Text
        . takes @"diagnosis" Text
        . takes @"verdict" Verdict
        $ noParams
    )
    \provenance diagnosis verdict -> W.do
      act reporter [wf|
          {nixReportBrief}

          Provenance:

          {provenance}

          The diagnosis this run worked from:

          {diagnosis}

          What the host's build driver said when it was run before anything was
          changed:

          {verdict}

          Write the report, then reply DONE.|]
      done

-- | The table 'nixProgram' hands @'Agentic.Workflow.defining'@.
nixTable :: [SomeFn]
nixTable = [SomeFn nixReportFn]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | One symptom, one diagnosis, one repair, one rebuild.
--
-- Three inputs, shared by all three rungs so that the family has one invocation
-- shape. @subject@ is what the run is about — what the operator was doing when
-- the build failed, the alert payload, or the integration's name; @output@ is
-- the failing text where the operator has it — the build log at @Rebuild@, and at
-- @Integration@ a default of the skill's own example error; @host@ is the
-- machine, and it decides the driver in Haskell.
--
-- __Two programs, chosen before either exists.__ On VPS, 'hostDriver' has no
-- build to give, and the row is one report act that refuses and says why. Every
-- other host gets the shape below.
--
-- The shape, top to bottom: run the host's own driver once and read its verdict
-- three ways; on the arm this rung diagnoses, put the symptom to @nix-pro@ under
-- its own search strategy, apply the repair, and run the driver again as the
-- verification. Five endings across the three rungs — four reachable at each —
-- five provenance lines, and __one__ 'nixReportFn'.
--
-- __What differs between the rungs is which arm of the first verdict diagnoses.__
-- At @Rebuild@ the failure /is/ the subject, so the objecting arm is the working
-- one and an approving baseline means there is nothing to diagnose. At @Alert@ and
-- @Integration@ the failure is a runtime one, so an approving baseline is the
-- expected case and the working arm, and an /objecting/ baseline means the
-- configuration was already broken before this run touched it — which is a
-- different report and, more importantly, the fact that makes the verification at
-- the end attributable.
nixProgram :: NixRung -> Parameterized
nixProgram t =
  taking (input "subject" :> input "output" :> input "host" :> noInputs) \subject output host ->
    -- Tier 1, four times: the kind of host, the driver it builds with (or that
    -- it has none), what the diagnosis is told about working on it, and the
    -- whole symptom. None of them costs a question or a path.
    let kind = hostKind host
        sited = hostNote host
        symptom = symptomOf t subject output
        strategy = searchStrategy
        repaired = repairedNote t kind
        broken = stillBrokenNote t
     in case hostDriver kind of
          -- VPS: no local build is permitted, so there is no program to run but
          -- the refusal. A `case` and not an `if`: under `RebindableSyntax` an
          -- `if` is `Agentic.Workflow.ifThenElse` over a flag bound in a
          -- program, and there is no program yet.
          Nothing ->
            let refused = vpsRefusalNote t host
             in workflow (ask_ reporter [wf|{refused}|])
          Just driver -> defining nixTable case t of
            Rebuild -> W.do
              built <- ask driver [wf|{buildBrief}|] `answering` Verdict

              -- One build, three arms. The driver is run ONCE before anything
              -- is changed, and the verdict's own three tags are what separate
              -- "nothing to diagnose" from "here is the failing line" from "the
              -- driver said nothing".
              caseVerdict
                built
                ( W.do
                    call_ nixReportFn (arg nothingWrongNote :> arg sited :> arg built :> noArgs)
                    stop
                )
                ( W.do
                    diagnosis <- ask nixPro [wf|
                        {diagnoseBrief}

                        {sited}

                        {strategy}

                        {symptom}

                        What the build driver said:

                        {built}|]

                    act configurer [wf|
                        {repairPlanBrief}

                        {diagnosis}|]

                    gated <- gate driver repairBrief nixPro diagnosis (atMost 2)

                    case gated of
                      Settled final -> W.do
                        call_ nixReportFn (arg repaired :> arg final :> arg built :> noArgs)
                        stop
                      Unsettled final -> W.do
                        call_ nixReportFn (arg broken :> arg final :> arg built :> noArgs)
                        stop
                )
                ( W.do
                    call_ nixReportFn (arg driverSilentNote :> arg sited :> arg built :> noArgs)
                    stop
                )
            _ -> W.do
              built <- ask driver [wf|{buildBrief}|] `answering` Verdict

              caseVerdict
                built
                ( W.do
                    -- The symptom is a define here: assembled in Haskell from the
                    -- invocation and spliced whole.
                    diagnosis <- ask nixPro [wf|
                        {diagnoseBrief}

                        {sited}

                        {strategy}

                        {symptom}|]

                    act configurer [wf|
                        {repairPlanBrief}

                        {diagnosis}|]

                    gated <- gate driver repairBrief nixPro diagnosis (atMost 2)

                    case gated of
                      Settled final -> W.do
                        call_ nixReportFn (arg repaired :> arg final :> arg built :> noArgs)
                        stop
                      Unsettled final -> W.do
                        call_ nixReportFn (arg broken :> arg final :> arg built :> noArgs)
                        stop
                )
                ( W.do
                    call_ nixReportFn (arg redBaselineNote :> arg symptom :> arg built :> noArgs)
                    stop
                )
                ( W.do
                    call_ nixReportFn (arg driverSilentNote :> arg sited :> arg built :> noArgs)
                    stop
                )

-- ---------------------------------------------------------------------------
-- The registry's other column
-- ---------------------------------------------------------------------------

-- | The canned replies a @--scripted@ run of a rung answers from, keyed by
-- prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction: the build receipt's question opens with 'buildBrief'
-- and the diagnosis's with 'diagnoseBrief'.
--
-- __The baseline row is what steers the run, and it steers each rung down its own
-- working arm.__ The first build is a @verdict@, and the arm a rung diagnoses on
-- is not the same one:
--
--   * at @Rebuild@ the row answers with a real @nix@ error, which is not an
--     approving word, so the verdict objects and the run takes the /diagnosing/
--     arm — and the diagnosis's @{built}@ hole carries that line, which is the
--     whole point of the row;
--   * at @Alert@ and @Integration@ the row answers @APPROVE@, so the baseline is
--     green and those rungs take /their/ diagnosing arm. Change it to an error
--     line and the already-broken arm is what runs.
--
-- Delete the row entirely and @'Agentic.Exec.scriptedDefault'@ answers a verdict
-- @APPROVE@, which at @Rebuild@ rehearses the nothing-to-diagnose ending. All
-- five endings exit 0, which is the point of writing them, and so does the VPS
-- refusal, whose one act takes the @DONE@ default.
--
-- __The gate's default ends the run green.__ The gate's check is the same driver
-- at @verdict@ and its prompt is the candidate rather than a brief, so it has no
-- key here and takes the @APPROVE@ default: the driver passes on the first check
-- after the repair and the run ends in @Settled@. The @repairBrief@ row is here so
-- that the repair turn's own question has an answer on the trip where it is
-- reached.
nixScript :: NixRung -> [(Text, Text)]
nixScript t =
  [ (buildBrief, baseline),
    (diagnoseBrief, diagnosed),
    (repairBrief, "Renamed the option to `services.grafana.settings.server.http_port`.")
  ]
  where
    baseline = case t of
      Rebuild ->
        [wft|
        error: The option `services.grafana.protocol' does not exist. Definition values: [ "http" ]|]
      _ -> "APPROVE"

    diagnosed = case t of
      Rebuild ->
        [wft|
        1. Evidence: `error: The option `services.grafana.protocol' does not
           exist.` -- that is the driver's own line and it names the option.
        2. Cause: `hosts/vulcan/grafana.nix:14` sets
           `services.grafana.protocol`, which moved under
           `services.grafana.settings.server` in 23.05.
        3. Repair: in that file, replace the attribute with
           `services.grafana.settings.server.protocol`. Validated against the
           nixpkgs option list (step 1).
        4. Beyond the build: grafana answers on its port after activation.
        5. Not established: whether any other option in that file moved in the
           same release.|]
      Alert ->
        [wft|
        Host: vulcan. Service: the Nix store's filesystem, from
        `mountpoint=/nix`. Rule: `NodeFilesystemAlmostOutOfSpace` in
        `modules/monitoring/alerts/node.yaml`, free space below 10% for 30m.
        Logs: `nix-gc.service` has no runs in the journal since the last
        channel bump.

        1. Evidence: the payload's `alertname=NodeFilesystemAlmostOutOfSpace`
           and `mountpoint=/nix`, and the empty `nix-gc` journal.
        2. Cause: the Nix store has not been collected since the last channel
           bump; the threshold is right and the store is full.
        3. Repair: `nix.gc.automatic` is off in `hosts/vulcan/nix.nix`; turn it
           on with a weekly schedule. Validated against the nixpkgs option list
           (step 1).
        4. Beyond the build: after activation and the first collection, the
           mountpoint's free space rises and the alert clears.
        5. Not established: whether the growth rate makes weekly enough.|]
      Integration ->
        [wft|
        1. Evidence: `Config flow could not be loaded: {{"message":"Invalid
           handler specified"}`.
        2. Cause: the component is in the Home Assistant build, but its custom
           component directory name does not match the `domain` in its
           `manifest.json`, so Home Assistant cannot find the handler the config
           flow names. Its Python requirements are in the build's environment.
        3. Repair: rename the component directory to the manifest's domain in
           the package that installs it.
        4. Beyond the build: after activation, the integration appears in the
           add-integration dialog and its config flow opens.
        5. Not established: whether the component's own version constraint still
           matches the Home Assistant in this configuration.|]
