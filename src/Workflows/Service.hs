-- |
-- Module      : Workflows.Service
-- Description : A service on the NixOS host — nine obligations as nine calls, a
--               go-ahead no run can give itself, a test that waits for the
--               owner's activation, and a removal whose program holds no
--               removal argv and whose one acting turn is told to write a
--               script rather than run it.
--
-- == The map: the skills -> this program
--
-- +-----------------------------------------+--------------------------------------------------------------+
-- | @~\/src\/nix\/config\/ai@               | here                                                         |
-- +=========================================+==============================================================+
-- | @skills\/install-service\/SKILL.md@     | 'obligations' — nine of the ten, each a @call_@ of __one__    |
-- | items 1–9                               | 'obligationFn'                                               |
-- +-----------------------------------------+--------------------------------------------------------------+
-- | its item 10 (\"test to ensure the       | an owner @'Agentic.Workflow.confirm'@ that the approved       |
-- | newly installed service is working\")   | activation has landed, then                                   |
-- |                                         | @'Workflows.Evidence.systemctlStatus'@ and                     |
-- |                                         | @'Workflows.Evidence.httpHealth'@ — two receipts, three        |
-- |                                         | endings                                                       |
-- +-----------------------------------------+--------------------------------------------------------------+
-- | its asks of the owner: a new SOPS       | @'Workflows.Evidence.consentFile'@ as the go-ahead, and each  |
-- | secret, the TLS certificate (\"at       | obligation's own one-line ask; @'Agentic.Workflow.ask_'       |
-- | whichever step the need arises\")       | 'Workflows.Parties.owner'@ as the terminal without it         |
-- +-----------------------------------------+--------------------------------------------------------------+
-- | its database preference                 | 'housePreferences'                                            |
-- +-----------------------------------------+--------------------------------------------------------------+
-- | @skills\/remove-service\/SKILL.md@      | rung 'Remove' — 'removalRoster' at @text@, and one @act@ told |
-- |                                         | to write a script rather than run one                         |
-- +-----------------------------------------+--------------------------------------------------------------+
-- | @skills\/nixos\/SKILL.md@, which both   | "Workflows.Nix"'s reading of it: the driver as the gate, the  |
-- | skills say to use                       | prohibitions as absent argv, activation as the owner's, VPS   |
-- |                                         | as a refusal where this pair would build                      |
-- +-----------------------------------------+--------------------------------------------------------------+
--
-- Both skills are now user-invoked only (@disable-model-invocation: true@): the
-- owner starts them, and nothing selects them for him. A row is likewise only
-- ever started by whoever types @wf run@.
--
-- The Markdown was read as __data__. Nothing in @~\/src\/nix\/config\/ai@ is
-- modified by this module, and no party in it points at that tree.
--
-- == The leveling-up, item by item
--
--   1. __What is the owner's stays the owner's, and the run cannot give itself
--      the go-ahead.__ @install-service@ says \"never reveal secrets in this
--      chat …; when the service needs a new SOPS secret, ask me to create and
--      install it for you\", \"do not generate the certificate yourself; when
--      you reach that step, ask me to generate it for you\", and \"ask me before
--      you create any new SOPS secret or Web SSL certificate, at whichever step
--      the need arises.\" Two things carry that here. The /asks/ are where the
--      skill puts them, at the step that needs them: the secrets obligation and
--      the virtual-host obligation each end in a one-line request to the owner,
--      and the program's own argv can create neither — there is no @sops@
--      argv and no certificate command in "Workflows.Evidence". (The
--      obligations' acting turns are effects whose tool calls the transport
--      grants, so for them this is the request at the step, not an absence.) The /go-ahead/
--      to start at all is @'Workflows.Evidence.consentFile'@, and the reason it
--      is a file rather than a question is worth stating plainly: __a person's
--      question is not a real gate when unattended.__ @--scripted@ answers a
--      flag @yes@ and an unwatched run reaches nobody, so the owner's agreement
--      that this run declares what he will create is a file the program is
--      forbidden to create. Without it the run ends at
--      @'Agentic.Workflow.ask_' 'Workflows.Parties.owner'@ — @doc\/design.md@
--      §7.2 row 29's terminal — having changed nothing.
--
--   2. __Nine obligations, nine calls, one body.__ The skill's numbered list is
--      worked down by a reader who is also doing the work, and there is no way to
--      tell from the output whether item 6 happened. Here each is
--      @call_ 'obligationFn'@ with the obligation as an /argument/: nine nodes in
--      the elaborated program, in dependency order, each priced at the callee's
--      own body — so @wf plan service-install --raw@ lists all nine before the
--      first one is attempted, and an obligation nobody performed is a node whose
--      receipt is missing rather than a bullet somebody stopped at.
--
--   3. __Item 10 waits for the owner's activation, then is two receipts and
--      three endings.__ The nixos skill, which @install-service@ says to use,
--      puts a switch or any other activation behind the owner's explicit
--      approval and says \"fix and build first, ask before activating, and
--      confirm the outcome only after the approved activation.\" This program
--      neither builds nor activates, so a test run straight after the edits
--      would test the machine as it was. So item 10 opens with the ask: the
--      owner is told what is his to create and how this host is built and
--      activated ('Workflows.Nix.deployStep'), and answers whether the
--      approved activation has landed. A no is an ending of its own — declared,
--      not activated, with the remaining steps named. A yes reaches
--      @systemctl status@ and @curl@, each an exit code no model authored, and
--      the three states they distinguish are the ones an operator actually
--      needs: __the unit is up and the vhost answers__, __the unit is up and
--      the vhost does not__ (which is nginx, or the certificate, or the port — a
--      different problem entirely), and __the unit is not up__. The owner's
--      answer gates only those read-only receipts, which is why it can be a
--      person's question where the go-ahead could not.
--
--   4. __\"Whichever is best for my configuration\" is a question, once, at the
--      top.__ The skill offers a native NixOS service or a rootless quadlet
--      under home-manager and leaves the choice implicit in whatever the reader
--      does. Here it is one ask whose answer is bound and spliced into all nine
--      obligations, so the nine cannot disagree about what is being installed —
--      which is the failure mode of a list worked item by item.
--
--   5. __The removal's discovery is structurally read-only; its one act is
--      not.__ @remove-service@'s inversion — \"do not perform this removal
--      directly, however, rather generate a script that I can run at a later
--      time\" — is a rule in Markdown, and @doc\/design.md@ §7.2 row 51 names
--      this row as the exemplar: every discovery question in 'removalRoster' is
--      asked at @text@, a consultation, and @Agentic.Acp.permissionByIntent@
--      cancels every tool call a consultation asks for. So the twelve questions
--      that find out what to remove __cannot remove anything__, whatever they
--      are told, and the program's own argv removes nothing. The one act that
--      writes the script is an effect, and the transport grants every tool call
--      its turn asks for: that it writes a script and does not run the removal
--      is its brief's instruction, not something the program prevents, and
--      @--scratch@ sets its working directory without sandboxing it.
--
--   6. __The Nix edits the removal /is/ allowed are a separate authority.__
--      @remove-service@ says \"you are entirely free, although, to remove
--      declarations from the Nix files, but leave cleanup of the SOPS secrets to
--      me\", which is a permission and an exception in one sentence. The
--      permission is the single @act@; the exception is that act's
--      instruction: there is no @sops@ argv anywhere in this tree, so the
--      program cannot touch the secrets, and the script the act writes is told
--      to leave them to the operator by name.
--
-- == Three honest notes
--
-- __Why @service-install@ and @service-remove@, and no bare @service@.__ The
-- naming rule is family-first with the owner's own word as the suffix, and \"where
-- a family has a default rung, the bare family name is that rung\". This family
-- has no default rung: install and remove are opposites rather than two weights of
-- one thing, and a bare @service@ would have to pick one of them to be the
-- ordinary case. On a row whose ordinary case would then be reachable by typing
-- four fewer characters, and whose other case removes a service and its data, that
-- is not a saving worth having.
--
-- __'Workflows.Nix.hostKind' and 'Workflows.Nix.hostDriver' are imported and not
-- copied.__ This is the tree's first import of one program module by another, and
-- it is deliberate: which driver a host builds with, and that VPS builds with
-- none, is one fact about the machines, and two modules that both build on them
-- must not each carry their own reading of it. So @service-remove@, whose gate
-- is a build, refuses on VPS before its program exists, exactly as the @nix-*@
-- rows do; @service-install@, which never builds, runs there and names the
-- skill's VPS route in its question to the owner instead of the driver.
--
-- __The removal's script is not run, and this row cannot check that it works.__
-- That is the skill's own design and it is kept: what the operator gets is a
-- script to read before running. What the row /can/ check is that the tree still
-- builds after the Nix declarations came out, and that is the gate — so a removal
-- that broke the configuration is caught here, and a removal whose script is wrong
-- is caught by the operator reading it. The two halves of that sentence are
-- different guarantees, and the report is told to keep them apart.
{-# LANGUAGE BlockArguments #-}
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}
{-# LANGUAGE QualifiedDo #-}
{-# LANGUAGE QuasiQuotes #-}
{-# LANGUAGE RebindableSyntax #-}
{-# LANGUAGE TypeApplications #-}

module Workflows.Service
  ( -- * The two operations
    ServiceOp (..),
    serviceName,
    serviceDoc,
    serviceHelp,

    -- * The programs
    serviceProgram,
    serviceScript,

    -- * The nine obligations, and the twelve surfaces
    obligations,
    removalRoster,
    removalSurfaces,

    -- * The rubrics, transplanted
    housePreferences,
    secretsDiscipline,

    -- * The functions
    obligationFn,
    serviceReportFn,
    serviceTable,

    -- * The tier-1 readings of an invocation
    consentPath,
    unitName,
    healthUrl,
  )
where

import qualified Agentic.Workflow.Do as W
import Data.String (fromString)
import Data.Text (Text)
import qualified Data.Text as T
import Workflows.Nix (HostKind, deployStep, hostDriver, hostKind, vpsRule)
import Workflows.Prelude
import Prelude

-- ---------------------------------------------------------------------------
-- The two operations
-- ---------------------------------------------------------------------------

-- | Install, or remove. Two commands, two rows, one module.
data ServiceOp
  = -- | @skills\/install-service\/SKILL.md@
    Install
  | -- | @skills\/remove-service\/SKILL.md@
    Remove

-- | The name the operator types. See the module header for why there is no bare
-- @service@ row.
serviceName :: ServiceOp -> Text
serviceName Install = "service-install"
serviceName Remove = "service-remove"

-- | The one line @wf list@ prints beside each row.
serviceDoc :: ServiceOp -> Text
serviceDoc Install =
  "install-service: nine obligations as nine calls behind a consent file the run cannot create, then health receipts once you activate"
serviceDoc Remove =
  "remove-service: twelve read-only discovery questions, then one act told to write a script rather than run one"

-- | The page @wf help \<op\>@ prints under the computed header
-- ('Agentic.Cli.rowHelp').
--
-- One text at two settings. The pair shares three inputs and one machine, so
-- the inputs paragraph is written once; what differs is the opening, /why/ each
-- wants a watched pane — one asks a person and the other does not — and the
-- caveat that names what the run will and will not do to the host.
--
-- __The consent file is the paragraph that matters__, and it is @Install@'s
-- alone: the run cannot create it, so an operator who has not put it there gets
-- the cheapest ending and nothing on the machine changed. Saying so here is
-- what stops that ending being read as a failure.
--
-- __It states no price.__ The header above it carries the numbers off the same
-- 'Agentic.Plan.Facts' @wf list@ publishes.
serviceHelp :: ServiceOp -> Text
serviceHelp o =
  [wft|
  {opening}

  **Inputs.**

  * `service` — the service's name, and it names **both** the consent file and
    the systemd unit, so one flag is two arguments. An empty one names
    `.consent/service-unnamed`, which is exactly what a plan should print for an
    operator who forgot the flag — and what a run against it will fail to find.
  * `domain` — the virtual host, which names the health URL the run checks
    afterwards. Empty is legal and leaves the health check pointed at nothing
    useful, which the plan prints.
  * `host` — {hostLine}

  **Transport.** {transport}
  {paneNote}

  ```sh
  wf run {row} --session "$PANE" --require-pinned \
     --input-arg service=grafana --input-arg domain=grafana.example.com \
     --input-arg host=vulcan
  ```

  **Rehearsal.** All three inputs named empty, every question answered from the
  row's own canned table, consulting nobody:

  ```sh
  wf run {row} --scripted --input-arg service= --input-arg domain= --input-arg host=
  ```

  **Caveats.**

  {caveat}
  * Both rows edit a host's declarations, which is to say they edit *your
    configuration repository* and not the running machine directly. Nothing
    here switches or activates the machine: the nixos skill reserves that for
    your explicit approval, and the activation stays yours to run.
  |]
  where
    row = serviceName o

    opening = case o of
      Install ->
        [wft|
        `skills/install-service/SKILL.md` as a program: nine obligations as
        nine calls behind a consent file **the run cannot create**, each secret
        and the certificate asked of you at the step that needs it, and then —
        once you say the approved activation has landed — two health receipts.
        The consent file is your go-ahead expressed as a file on disk, so a run
        that reaches it without one ends at your desk.|]
      Remove ->
        [wft|
        `skills/remove-service/SKILL.md` as a program: twelve read-only
        discovery questions — what the unit is, what it owns, what points at
        it — and then exactly one act, which is **told to write a removal
        script rather than run one**, and a build to show the configuration still holds
        together without the service. The asymmetry with installing is
        deliberate: taking a service away is where a wrong answer costs the
        most.|]

    hostLine = case o of
      Install ->
        [wft|
        the machine the declarations belong to. This row never
          builds, so every host runs the same program; what the host decides,
          before the program exists, is how your question at item 10 tells
          you to build and activate — on VPS, the skill's `prep vps` route
          from Hera rather than any local build.|]
      Remove ->
        [wft|
        the machine the declarations belong to, read before the
          program exists. Any name containing `vps` makes the run refuse
          before anything runs: its last step is a local build, which the
          nixos skill forbids on VPS. `wf plan service-remove --input-arg
          host=vps` prints that one-step program.|]

    transport = case o of
      Install ->
        [wft|
        A watched pane. Its consent gate is a *person's*, and so is
        the question at item 10, and an unwatched run reaches nobody:
        `--scripted` answers a flag and an adapter of the run's own has no one
        to ask. Give it the pane you are sitting in front of.|]
      Remove ->
        [wft|
        A watched pane, for a different reason: there is no person gate here.
        It edits the host's declarations and writes a script you will want to
        read before running it, so the pane is where you can see both as they
        happen.|]

    caveat = case o of
      Install ->
        [wft|
        * The cheapest ending finds no consent file, changes nothing on the
          machine, and stops. That is not a failure — it is the gate working,
          and the fix is to put the file there deliberately rather than to
          re-run with a flag.
        * The run does not build or activate. After the nine obligations it
          asks whether your approved activation has landed: answer no and it
          ends with the edits in place and the remaining steps named; answer
          yes and it tests the service.
        * That is a divergence from the nixos skill, which says "Fix and build
          first, ask before activating": this row declares, and then asks you
          to build *and* activate, so a declaration that does not build is
          first found by your build, not by the run. (`service-remove` does
          build, with the host's own driver as its gate.)
        * The two health receipts are commands, so "it came up" is an exit code.
          A unit that installed and did not start is reported as such.|]
      Remove ->
        [wft|
        * **It writes a removal script; the program removes nothing.** The one
          act in the program is told to produce a file for you to read and run,
          which is why the twelve discovery questions are worth paying for:
          their whole output is a script whose every line you can check against
          what they found. The twelve are consultations, whose tool calls the
          transport refuses, so they cannot remove anything. The act is an
          acting turn, whose tool calls the transport grants: that it does not
          run the removal itself is its instruction, and `--scratch` sets
          where it works without sandboxing it.
        * Twelve read-only questions are its floor, and there is no arm in which
          fewer are asked. Discovery is not conditional here, because a removal
          script built from partial discovery is the failure this row exists to
          avoid.
        * The gate's repair trips are text: they propose a correction and re-run
          the build against the tree the one acting turn edited. A failure that
          needs a second edit ends the run with the proposal in the report.|]

-- ---------------------------------------------------------------------------
-- The two parties that are this program's own
-- ---------------------------------------------------------------------------

-- | The party that edits the host's configuration.
--
-- A @tool@ with __no__ argv, for "Workflows.Nix"'s reason: which Nix files an
-- obligation touches is whatever the obligation is, and an
-- @'Agentic.Workflow.act'@ at @'Agentic.Raw.CodeAck'@ is the only kind of answer
-- the ACP transport grants write authority to.
integrator :: Party 'IsTool
integrator = tool "service-configure"

-- | The party that writes the removal script.
--
-- A second tool and not 'integrator', deliberately: at @Remove@ the only writing
-- turn in the run is this one, and @wf plan service-remove --raw@ therefore shows
-- exactly one node with write authority against twelve without any. That is what
-- makes the read-only claim checkable from the printed program rather than from
-- this paragraph.
scriptwriter :: Party 'IsTool
scriptwriter = tool "service-script"

-- ---------------------------------------------------------------------------
-- The tier-1 readings of an invocation
-- ---------------------------------------------------------------------------

-- | The file whose presence is the operator's consent, named by the program.
--
-- /Source:/ @skills\/install-service\/SKILL.md@'s asks of the owner, and
-- @'Workflows.Evidence.consentFile'@'s haddock, which names this skill as one of
-- the two constructs it exists for.
--
-- __The path is program-authored, and it has to be.__ A gate whose file the
-- /answer/ named would be a gate a run could point at something that already
-- exists. This is ordinary Haskell over the service name — __tier 1__, zero
-- questions and zero paths — so @wf plan service-install --raw@ prints
-- @test -f .consent\/service-\<name\>@ and an operator can see the exact path he
-- has to create before the run will proceed. Nothing in "Workflows.Evidence" can
-- create it.
consentPath :: Text -> Text
consentPath svc = ".consent/service-" <> slug svc

-- | @\<name\>.service@ — the unit item 10's first receipt asks about.
--
-- __Tier 1__. A guess, and an honest one: most NixOS services name their unit
-- after themselves, and where this one does not the receipt fails loudly — a
-- @systemctl status@ on a unit that does not exist is a nonzero exit, which is a
-- @no@ and reaches the arm that says the unit is not up. The alternative was to
-- ask a model for the unit name and then run a command built from its answer,
-- which is exactly what an argv may never be.
unitName :: Text -> Text
unitName svc = slug svc <> ".service"

-- | The URL item 10's second receipt asks about.
--
-- __Tier 1__ over the @domain@ input, which is the vhost obligation 2 creates.
-- @https@ and not @http@, deliberately: obligation 2 is \"creating a TLS
-- certificate for the new domain so it can be accessed using HTTPS\", so a run
-- that only answers on port 80 has not met it, and the receipt should say so.
--
-- An absent domain becomes a URL no host serves, which is
-- 'Workflows.Git.Commit.treeNeedle'\''s rule: @wf plan --raw@ prints it, so an
-- operator who forgot the flag learns it from the plan rather than from a health
-- check that quietly passed against something else.
healthUrl :: Text -> Text
healthUrl d
  | T.null (T.strip d) = "https://no-domain-given.invalid/"
  | "http" `T.isPrefixOf` T.strip d = T.strip d
  | otherwise = "https://" <> T.strip d <> "/"

-- | A service name as a path component: lower-cased, spaces to hyphens.
slug :: Text -> Text
slug s
  | T.null (T.strip s) = "unnamed"
  | otherwise = T.toLower (T.replace " " "-" (T.strip s))

-- ---------------------------------------------------------------------------
-- The rubrics, transplanted
-- ---------------------------------------------------------------------------

-- | @skills\/install-service\/SKILL.md@'s standing constraints: coherence with
-- the machine, and the database preference.
--
-- /Source:/ its closing paragraphs — \"everything you do should be coherent with
-- the other services on this NixOS machine\" and \"if there is a choice of backing
-- database, I prefer to use the PostgreSQL and Redis services already running on
-- this server, even though you will likely need to create new users and databases
-- within those services\" — verbatim in substance.
housePreferences :: Text
housePreferences =
  [wft|
  Everything you do must be coherent with the other services already on this
  machine. Read how an existing service of the same shape is declared and
  follow it: the same module layout, the same naming, the same monitoring
  pattern, the same directory conventions. A service that works and looks
  nothing like its neighbours is a service the next person maintains twice.

  Where there is a choice of backing store, use the PostgreSQL and Redis
  services already running on this server rather than standing up new ones --
  you will need to create a new user and a new database inside them, and that
  is the intended cost.

  Where you must choose between a native NixOS service and a rootless quadlet
  container under a home-manager-managed user account, choose the one that fits
  this machine's existing practice for this kind of service, and say which and
  why. Do not introduce a second pattern for the sake of one service.|]

-- | @skills\/install-service\/SKILL.md@'s secrets and certificate rule, and what
-- makes it hold.
--
-- /Source:/ its item 1 (\"never reveal secrets in this chat (do not decrypt
-- SOPS files or print secret values, credentials or keys); when the service
-- needs a new SOPS secret, ask me to create and install it for you\"), its item
-- 2 (\"do not generate the certificate yourself; when you reach that step, ask
-- me to generate it for you\") and its closing \"ask me before you create any
-- new SOPS secret or Web SSL certificate, at whichever step the need arises\",
-- together with @skills\/nixos\/SKILL.md@'s \"never decrypt the SOPS
-- secrets.yaml file, for any purpose: its decrypted values would enter this
-- session's transcript\".
--
-- __What is carried and what is not.__ The prohibition on /decrypting/ is not in
-- this text and is not in any prompt in this tree: there is no @sops@ argv in
-- "Workflows.Evidence", so the program itself cannot decrypt, and
-- @doc\/design.md@ §7.4 row 26 asks that this policy \"ride on the argv …
-- never in prompt text\". That is a statement about the program, not about
-- the obligations' acting turns: each is an effect whose tool calls the
-- transport grants (@Agentic.Acp.permissionByIntent@), so nothing structural
-- stops one from running @sops@. This prompt omits the prohibition; the
-- acting turn is not prevented from breaking it. What /is/ carried is the part that
-- is a positive instruction — declare the secret, and ask the owner for it at
-- the step where it is needed — because that is a thing the acting turn has to
-- do rather than refrain from.
secretsDiscipline :: Text
secretsDiscipline =
  [wft|
  Secrets are declared here and created by the operator. Where this service
  needs a new one, add its SOPS declaration and wire the service to read it
  from the path that declaration produces -- and then, at this step, ask the
  operator in one line to create and install it: exactly which secret, and
  what it must contain.

  Do not put a secret's value anywhere: not in a file, not in a commit, not in
  your answer. A declaration names a secret; it does not carry one.

  The same applies to the TLS certificate: declare the virtual host and the
  certificate it uses, and when you reach that step ask the operator to
  generate the certificate rather than generating one.|]

-- ---------------------------------------------------------------------------
-- The nine obligations
-- ---------------------------------------------------------------------------

-- | @skills\/install-service\/SKILL.md@'s numbered list, items 1 through 9, in
-- the skill's own order.
--
-- /Source:/ the ten items, less item 10 — which is the verification and is an
-- owner's answer and two receipts here rather than a tenth call, as
-- @doc\/design.md@ §7.2 row 29 rules. The order is the skill's and it is
-- load-bearing: the secret before the
-- vhost that reads it, the vhost before the certificate monitoring that watches
-- it, the exporter before the alerting that reads it.
obligations :: [(Text, Text)]
obligations =
  [ ( "secrets",
      [wft|
      Manage every secret this service needs with SOPS. Add the declaration,
      wire the service to the path it produces, and for each new secret ask the
      operator, in one line, to create and install it: which secret, and what
      it must contain. Do not generate, read, print or commit a secret value.|]
    ),
    ( "vhost",
      [wft|
      Set up the nginx virtual host for this service, on the domain this run was
      given, so that it is reachable over HTTPS. Declare the virtual host and
      the certificate it uses, and do not generate the certificate: at this
      step, ask the operator in one line to generate it -- for which domain,
      and where this machine's declarations expect to find it. Follow the
      existing virtual hosts on this machine: the same certificate wiring, the
      same headers, the same proxy conventions.|]
    ),
    ( "cert-monitoring",
      [wft|
      Set up certificate monitoring and renewal for the new domain, exactly as
      it is already done for the other certificates this system manages. Find
      how an existing certificate is monitored and add this one to the same
      mechanism rather than inventing a second one.|]
    ),
    ( "prometheus",
      [wft|
      Set up Prometheus to gather metrics about this service: the exporter or
      the service's own metrics endpoint, the scrape configuration, and the
      labels that match this machine's existing convention. If the service
      exposes no metrics, say so plainly and say what could be scraped instead
      -- a process or a systemd unit collector.|]
    ),
    ( "alertmanager",
      [wft|
      Set up Alertmanager rules for the health of this service. Name the
      condition, the threshold, the duration, and the severity label -- and make
      the severity label match what this machine's existing rules use, because
      that label is what routes the page. A rule with no `for` duration is a
      rule that pages on a blip.|]
    ),
    ( "nagios",
      [wft|
      Set up a Nagios check confirming the health of this service, in addition
      to Prometheus. The two are deliberately redundant on this machine:
      Prometheus tells you how it is behaving and Nagios tells you whether it is
      there. Follow the existing checks.|]
    ),
    ( "grafana",
      [wft|
      If this service presents a full set of new metrics, create a Grafana
      dashboard for them. Prefer an existing published dashboard for this
      service where one fits -- say which, and where it came from -- over
      authoring panels from scratch. If the service's metrics are already
      covered by an existing dashboard on this machine, say so and add nothing.|]
    ),
    ( "glance",
      [wft|
      Add a link to this service under the appropriate existing section of the
      Glance dashboard. Name the section you chose and why it is the right one;
      do not create a new section for one service.|]
    ),
    ( "samba",
      [wft|
      If a new filesystem is being created to support this service, add it to
      the set of available Samba mounts, following the existing mounts'
      declaration and permissions. If no new filesystem is being created, say so
      in one line -- an absence stated is this obligation met, and an omission
      is not.|]
    )
  ]

-- ---------------------------------------------------------------------------
-- The twelve surfaces a removal must find
-- ---------------------------------------------------------------------------

-- | @skills\/remove-service\/SKILL.md@'s sweep, surface by surface.
--
-- /Source:/ its first paragraph — \"including nginx virtual hosts, monitoring,
-- alerting, systemd services and timers, containers, Nagios, Alertmanager,
-- Prometheus exporters, etc.\" — and its second, which extends the sweep to \"all
-- related configuration files, users, directories, data, etc.\" The @etc.@ is
-- where a Markdown sweep loses things, so the list is written out: twelve named
-- surfaces, and the twelfth is the one the file says to leave alone.
removalSurfaces :: [(Text, Text)]
removalSurfaces =
  [ ( "nix",
      [wft|
      Every declaration of this service in the Nix configuration: the module
      import, the service block, its options, its package, and any `let` binding
      or overlay that exists only for it. Name the file and the attribute path
      of each. This is the one surface this run may edit directly.|]
    ),
    ( "systemd",
      [wft|
      Every systemd unit, timer, socket, path unit and tmpfiles rule this
      service brings, including any generated by the module rather than written
      by hand. Name each unit and say whether it is enabled, and what stops and
      disables it.|]
    ),
    ( "containers",
      [wft|
      Any container or rootless quadlet this service runs under, its user
      account, its generated units, its volumes and its images. Name what has to
      be stopped, what has to be removed, and what would still occupy disk after
      the declaration is gone.|]
    ),
    ( "nginx",
      [wft|
      The nginx virtual host, its server names, its proxy targets, any redirect
      that points at it, and any include that exists only for it.|]
    ),
    ( "tls",
      [wft|
      The TLS certificate for its domain, its ACME configuration, and its
      renewal and monitoring entries -- including the monitoring this machine
      adds for every certificate, which is a place a removal is routinely
      forgotten.|]
    ),
    ( "prometheus",
      [wft|
      The Prometheus exporter, the scrape job, any relabelling that names this
      service, and any recording rule computed from its metrics.|]
    ),
    ( "alertmanager",
      [wft|
      Every Alertmanager rule and route that names this service, and any silence
      or inhibition that exists because of it.|]
    ),
    ( "nagios",
      "Every Nagios host, service, command and contact entry for it."
    ),
    ( "grafana",
      [wft|
      Its Grafana dashboard, any panel in a shared dashboard that queries only
      its metrics, and any datasource that exists only for it.|]
    ),
    ( "glance",
      [wft|
      Its link on the Glance dashboard, and the section that would be left empty
      by removing it.|]
    ),
    ( "state",
      [wft|
      Its users and groups, its home and state directories, its data, its
      database and database user inside the shared PostgreSQL and Redis, its
      Samba mount if it had one, and its backup entries. Say which of these hold
      DATA that would be destroyed, because those are the lines the operator
      will want to read twice before running anything.|]
    ),
    ( "sops",
      [wft|
      Its SOPS secrets: find them and name them, and DO NOT include their
      removal in the script. The operator cleans up secrets himself, by his own
      instruction. Your job on this surface is a list he can work from -- which
      secret, in which file, referenced from where.|]
    )
  ]

-- | The twelve surfaces, as a roster of questions asked at @text@.
--
-- __This roster is the exemplar.__ @doc\/design.md@ §7.2 row 51 says every
-- discovery question here is @'Agentic.Raw.CodeText'@, and that is the whole
-- mechanism of @remove-service@'s inversion: a reviewing question is asked at
-- @text@, a consultation, and @Agentic.Acp.permissionByIntent@ cancels every tool
-- call a consultation asks for — so none of these twelve /can/ remove anything,
-- whatever a prompt says to it. The one act in the run is told to write a
-- script; it is an effect, so that it does no more is its instruction.
--
-- Three rungs: @'Workflows.Parties.reasoning'@ for the three surfaces where
-- getting it wrong destroys something (the Nix declarations, the state, the
-- secrets), @'Workflows.Parties.lateral'@ for the two that are routinely
-- forgotten and therefore want a different reader, and
-- @'Workflows.Parties.broad'@ for the rest.
--
-- __The roster is fixed at twelve, so WR-1 has nothing to say here__: no input
-- shapes it and @'Agentic.Workflow.panelText' []@ is unreachable.
removalRoster :: Roster
removalRoster =
  [ Lens
      { lensName = n,
        lensOwns = "what to remove on the " <> n <> " surface, and what it would destroy",
        lensBrief = brief,
        lensParty = rungFor n (model ("service-remove-" <> n))
      }
  | (n, brief) <- removalSurfaces
  ]
  where
    rungFor n
      | n `elem` ["nix", "state", "sops"] = reasoning
      | n `elem` ["tls", "grafana"] = lateral
      | otherwise = broad

-- ---------------------------------------------------------------------------
-- The prompts
-- ---------------------------------------------------------------------------

-- | What the consent receipt is asked.
--
-- /Source:/ @skills\/install-service\/SKILL.md@'s asks of the owner. Asked as a
-- __flag__, because that is what an exit code is: @test -f@ answers yes or no
-- and nothing else.
consentBrief :: Text
consentBrief =
  [wft|
  The operator's consent file. Its presence is his go-ahead for this
  installation: he has agreed that this run declares the virtual host, the
  TLS certificate it uses and the SOPS secrets the service needs, and that each
  certificate and secret is his to create, asked of him at the step that needs
  it. Its absence means he has not, and this run does not proceed: nothing in
  this program can create this file.|]

-- | What the run says to the operator when the consent file is absent.
--
-- /Source:/ @skills\/install-service\/SKILL.md@ items 1 and 2 and its closing
-- \"ask me before you create any new SOPS secret or Web SSL certificate, at
-- whichever step the need arises\", said back to the person they are addressed
-- to. This is a __terminal__: the run ends here, having changed nothing.
prerequisitesBrief :: Text
prerequisitesBrief =
  [wft|
  This installation needs your go-ahead before it starts, because two things
  in it are yours and never this run's: any new SOPS secret the service needs,
  and the TLS certificate for its domain. This run creates neither. It
  declares them, and at the step where each need arises it asks you, by name,
  to create the secret or to generate the certificate.

  The run cannot know which secrets until it has read the service's
  configuration, so that is the order: if you are content for it to proceed on
  those terms, create the consent file named in this run's own plan and start
  the run again. Nothing has been changed on this machine.|]

-- | What the shape question asks.
--
-- /Source:/ @skills\/install-service\/SKILL.md@'s first sentence: \"either as a native NixOS
-- service or as a rootless quadlet container under a user account managed by
-- home-manager, whichever is best for my configuration.\"
shapeBrief :: Text
shapeBrief =
  [wft|
  Decide how this service should be installed on this machine, and answer with
  that decision and nothing else: it is spliced into every obligation below, so
  the nine of them cannot disagree about what is being installed.

  Choose between a native NixOS service and a rootless quadlet container under
  a home-manager-managed user account. Say which, and say why in terms of THIS
  machine's existing practice for services of this shape -- not in terms of
  which is better in general.

  Then state the concrete consequences of the choice that the obligations will
  need: the unit name, the user it runs as, the port it listens on, its state
  directory, and where its configuration will live. Where you are not sure of
  one, say so rather than picking: an obligation that acts on a guessed port
  produces a service that starts and answers nothing.|]

-- | What each obligation's planning question asks, above the obligation itself.
obligationBrief :: Text
obligationBrief =
  [wft|
  Carry out one obligation of a service installation, and only that one. The
  obligation is stated below; everything else about this installation is
  somebody else's turn.

  Answer with the plan: which file, which attribute, what it becomes, and what
  existing declaration on this machine you are following. Then it is applied.

  Say explicitly if this obligation does not apply to this service, and why.
  "Not applicable, because this service exposes no metrics" is a complete
  answer to an obligation and is worth more than a plausible one invented to
  fill the slot.|]

-- | What the applying act is told.
obligationApplyBrief :: Text
obligationApplyBrief =
  [wft|
  Apply the plan below, and only it. Do not do the next obligation, do not
  reformat the files you are in, and do not fix an unrelated thing you notice --
  each obligation is applied by its own turn precisely so that a failure can be
  attributed to one.

  Do not build the configuration and do not activate it: this run does
  neither. After the last obligation the operator builds and activates it
  himself, with his own approval, and only then is the service tested.

  Where the plan says this obligation does not apply, change nothing and say so.

  When you are done, reply DONE with one line per file changed.|]

-- | What the removal script act is told.
--
-- /Source:/ @skills\/remove-service\/SKILL.md@, whose inversion this is: \"do not perform this
-- removal directly, however, rather generate a script that I can run at a later
-- time that will carry out all of the action you would have performed. You are
-- entirely free, although, to remove declarations from the Nix files, but leave
-- cleanup of the SOPS secrets to me.\"
scriptBrief :: Text
scriptBrief =
  [wft|
  Two things, and they have different authority.

  First, remove this service's declarations from the Nix configuration. That is
  an edit you may make: the nix surface below says which files and which
  attribute paths, and you make exactly those removals. Leave the rest of each
  file alone.

  Second, write a shell script -- do not run it -- that carries out everything
  else the surfaces below describe: stopping and disabling units, removing
  containers and images, dropping the database and its user, removing users,
  groups, state directories and data, and removing the Samba mount and backup
  entries. This script is read by the operator before he runs it, so write it to
  be read:

  - `set -euo pipefail`, and no `rm -rf` without the path written out in full;
  - one commented section per surface, in the order the surfaces are given;
  - every destructive line preceded by a comment saying what data it destroys
    and whether it is recoverable;
  - a first section that is purely a dry run -- what exists, what would be
    removed -- so the operator can read the script's own findings before
    anything is deleted;
  - no secret values, and NOTHING that touches SOPS. The operator cleans up
    secrets himself. List the secrets in a comment at the end, by name and
    location, and stop there.

  Name the script for the service and put it where a human will find it. When
  you are done, reply DONE with the script's path and the files whose
  declarations you edited.|]

-- | What the unit receipt is asked.
--
-- /Source:/ @skills\/install-service\/SKILL.md@ item 10. Asked as a flag:
-- @systemctl status@ exits nonzero when the unit is not running, so this is an
-- exit code and not a reading.
unitBrief :: Text
unitBrief =
  [wft|
  The service's own systemd unit, as systemctl reports it. A pass here means
  the unit is loaded, enabled and running on this machine right now.|]

-- | What the endpoint receipt is asked.
--
-- /Source:/ @skills\/install-service\/SKILL.md@ items 2 and 10, together: the
-- vhost exists so that the service \"can be accessed using HTTPS\", and item 10
-- wants the service tested. This receipt tests the two at once, which is why its failure is a
-- distinct ending — the unit can be perfectly healthy while nginx, the
-- certificate, or the port is wrong.
endpointBrief :: Text
endpointBrief =
  [wft|
  The service over HTTPS, at the domain this run was given. A pass here means
  nginx is routing, the certificate is valid and trusted, and the service
  answered.|]

-- | What the owner is asked before item 10's receipts.
--
-- /Source:/ @skills\/nixos\/SKILL.md@, which @install-service@ says to use:
-- \"a switch or any other activation, local or remote, runs only with the user's
-- explicit approval. Fix and build first, ask before activating, and confirm
-- the outcome only after the approved activation.\" — and @install-service@'s
-- own asks, gathered at the one point where they all have to be met.
--
-- __A function of the host, tier 1__: what the owner is told to run is
-- 'Workflows.Nix.deployStep', so on VPS it names the skill's @prep vps@
-- route and never a local build. Asked as a __flag__ of a person, and that is
-- acceptable here where it was not for the go-ahead: a @yes@ reaches only two
-- read-only receipts, so a scripted @yes@ costs a test, never a change.
activationBrief :: HostKind -> Text
activationBrief kind =
  [wft|
  {activationLead}

  Before you build, create each SOPS secret and generate the TLS certificate
  the obligations above asked you for. This run declared them and created
  none.

  Then {nextStep}.

  Answer yes once the approved activation has landed, and this run checks the
  service's unit and its HTTPS endpoint. Answer no to stop here: the edits stay
  in place, nothing is activated, and the report names what is left to do.|]
  where
    nextStep = deployStep kind

-- | The constant opening of 'activationBrief', and therefore a prefix of its
-- rendered prompt at every host — which is what lets a scripted table key it.
activationLead :: Text
activationLead =
  [wft|
  The nine obligations are applied to the configuration, and nothing has been
  built or activated: this run does neither. What comes next -- testing that
  the service works -- only means something once the new configuration is
  running, and running it is yours.|]

-- ---------------------------------------------------------------------------
-- The provenance lines
-- ---------------------------------------------------------------------------

-- | The install arm where every obligation was met and both receipts passed.
installedNote :: Text
installedNote =
  [wft|
  Outcome: INSTALLED AND ANSWERING. The operator's consent file was present;
  nine obligations were each planned and applied in their own turn, in the
  skill's own order, each asking him for any secret or certificate it needed;
  he answered that the approved activation had landed; and both closing
  receipts passed -- the systemd unit is running and the service answers over
  HTTPS at its domain with a certificate this machine trusts. Report each
  obligation and what was changed for it, name every obligation that reported
  itself not applicable and why, and list every SOPS secret and certificate the
  obligations asked him for.|]

-- | The install arm where the owner has not activated the configuration.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s \"confirm the outcome only after the
-- approved activation\". Item 10 is not attempted here, and the ending says it
-- is still to do rather than reporting an untested service as installed.
notActivatedNote :: HostKind -> Text
notActivatedNote kind =
  [wft|
  Outcome: DECLARED, NOT ACTIVATED. The operator's consent file was present,
  and nine obligations were each planned and applied in their own turn; then
  the operator answered that the configuration has not been activated, so the
  service was not tested and item 10 of the installation is still to do.
  Nothing was built or activated by this run. Do not report the service as
  installed or working. Report each obligation and what was changed for it,
  every SOPS secret and certificate the obligations asked him for, and the
  steps that remain, in order: create those; {nextStep}; and then check the
  unit and the endpoint named below.|]
  where
    nextStep = deployStep kind

-- | The install arm where the unit is up and nothing answers.
--
-- This is the ending the skill's last item cannot have, and it is the most
-- useful of the three: a running unit and a dead endpoint is nginx, or the
-- certificate, or the port — and none of those is the service.
notAnsweringNote :: Text
notAnsweringNote =
  [wft|
  Outcome: RUNNING, NOT REACHABLE. The systemd unit is up, and the service did
  NOT answer over HTTPS at its domain. Do not report this installation as
  finished. The unit being healthy narrows it: the service itself started, so
  the fault is between the domain and the process -- the nginx virtual host and
  its proxy target, the certificate's validity or trust chain, or the port the
  service actually listens on against the port the virtual host proxies to. Say
  which of those three this run can rule out from what it changed, and which it
  cannot. Every obligation's edit is still in place.|]

-- | The install arm where the unit itself is not up.
notRunningNote :: Text
notRunningNote =
  [wft|
  Outcome: NOT RUNNING. `systemctl status` says the service's unit is not
  running, so the endpoint was not asked about -- there is nothing behind it to
  answer. Do not report this installation as finished and do not describe the
  monitoring as working: an exporter scraping a dead service is a dashboard of
  zeroes. Report the unit name that was asked about, since a unit named
  differently from the service would produce exactly this result, and then the
  obligations as applied. Every edit is still in place.|]

-- | The install arm where the operator has not done his part.
consentAbsentNote :: Text
consentAbsentNote =
  [wft|
  Outcome: NOT STARTED -- WAITING ON THE OPERATOR. The consent file this run
  requires was not there, so nothing was planned, nothing was changed and no
  obligation was attempted. The file is the operator's go-ahead for a run that
  declares a certificate and secrets he alone creates, asked of him at the step
  that needs each; a run that could satisfy the gate itself would not be a
  gate. Report the exact path the run looked for and what has to exist before
  it is started again.|]

-- | The remove arm where the tree still builds.
removedNote :: Text
removedNote =
  [wft|
  Outcome: DECLARATIONS REMOVED, SCRIPT WRITTEN, TREE STILL BUILDS. Twelve
  surfaces were swept by questions that had no authority to remove anything; the
  service's Nix declarations were removed; a script carrying out everything else
  was WRITTEN AND NOT RUN; and the host's own build driver was run afterwards
  and passed. Those are two different guarantees and the report must keep them
  apart: the build proves the configuration is still coherent without this
  service, and it proves nothing at all about the script -- which the operator
  reads before he runs it. Nothing was activated: the removal takes effect on
  the machine only when the operator activates it, with his own approval.
  Report the script's path, its destructive sections and what each destroys,
  and the SOPS secrets listed for him to clean up himself.|]

-- | The remove arm where the tree stopped building.
removalRedNote :: Text
removalRedNote =
  [wft|
  Outcome: THE CONFIGURATION NO LONGER BUILDS. The service's declarations were
  removed and the host's own build driver still objects after every check this
  run was given -- so something else on this machine depended on what came out.
  The checks after the first proposed corrections in text and applied none of
  them: the edit in the tree is the acting turn's, and the last proposal is
  below as a plan, not as a change. Do not report the removal as complete and do not suggest running the
  script: a script that tears down state for a service whose declaration cannot
  be removed cleanly is a script run against a half-configured machine. Quote
  the driver's own failing line, name what it says still references the service,
  and say what would have to change first. The script was written and is not to
  be run yet.|]

-- | The ending of the program a VPS host gets at @Remove@ instead of the sweep.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s VPS bullet, quoted whole as
-- 'Workflows.Nix.vpsRule' in the closing evidence. __Tier 1__: decided before
-- the program exists, because the removal's last step is a local build and the
-- skill forbids one there. A removal whose Nix edits could not be checked is not
-- one this row makes, so it sweeps, edits and writes nothing either.
removeRefusedNote :: Text -> Text
removeRefusedNote host =
  [wft|
  Outcome: REFUSED -- THE HOST IS VPS. The host this run was given
  (`{hostName}`) names the parked VPS. This row's last step is the host's own
  build driver, run locally to show the configuration still builds without the
  service, and the nixos skill forbids evaluating or compiling the
  configuration locally on VPS -- its rule is the closing evidence below. So
  nothing was swept, edited, written or built, and no command ran. Report that
  in a few lines, quote the rule, and name what the operator runs instead: the
  removal's Nix edits are deployed to VPS from Hera with `prep vps`, and on VPS
  itself only the runbook's `build --prebuilt -- COMMAND ...` route is used. Do
  not propose a local build or switch on VPS in any form.|]
  where
    hostName = T.strip host

-- | What a refused run did, which is nothing.
refusedWork :: Text
refusedWork =
  [wft|
  Nothing. The run was refused before its program existed, so no question was
  asked, no surface was swept, no file was edited, no script was written and no
  command ran.|]

-- ---------------------------------------------------------------------------
-- The functions
-- ---------------------------------------------------------------------------

-- | One obligation: plan it, then apply it.
--
-- Two parameters and two statements, and it is called __nine times__. A function
-- rather than nine copies for "Workflows.Report"'s reason: a call is priced at the
-- callee's own body with the arguments ignored, so the nine call sites share one
-- body and cannot drift, and the elaborated program still shows nine nodes in
-- dependency order.
obligationFn :: Fn '[ 'CodeText, 'CodeText] 'CodeAck
obligationFn =
  function
    "service.obligation"
    ( takes @"obligation" Text
        . takes @"shape" Text
        $ noParams
    )
    \obligation shape -> W.do
      plan <- ask nixPro [wf|
          {obligationBrief}

          {preferences}

          {secrets}

          How this service is being installed, decided once for every obligation:

          {shape}

          The obligation:

          {obligation}|]

      act integrator [wf|
          {obligationApplyBrief}

          {plan}|]
      done
  where
    preferences = housePreferences
    secrets = secretsDiscipline

-- | The brief the report is written through.
serviceReportBrief :: Text
serviceReportBrief =
  [wft|
  Write the report for a service run on this NixOS host. It is read by the
  operator of the machine, who will decide from it what to do next.

  Open with the provenance line you were given, verbatim, on its own line. It is
  the run's own account of how it ended, and it is not yours to soften or to
  restate.

  Then, from the work below and nothing else:

  - one line per obligation or surface, saying what was done, or that it did not
    apply and why;
  - every SOPS secret the operator must create or clean up, by name and
    location, and no secret values;
  - what the closing receipts said -- the unit, the endpoint, or the build
    driver -- verbatim;
  - what this run did NOT establish;
  - what to do next, in order.

  Two things you must not write. Do not describe monitoring as working because
  it was declared: a scrape job is not a metric. And do not describe anything as
  verified that a receipt did not verify -- say which claims rest on a command's
  exit code and which rest on a reading.|]

-- | One act, seven provenance lines: four at @Install@ (the fifth install
-- ending, the absent consent file, is the owner's terminal and not a report),
-- two at @Remove@, and the VPS refusal.
--
-- Three parameters: the provenance first, for "Workflows.Report"'s reason; then
-- what the run did, which is the obligations or the surfaces; then the closing
-- evidence, which is whichever receipt the arm ended on — or, refused, the rule
-- that refused it.
serviceReportFn :: Fn '[ 'CodeText, 'CodeText, 'CodeText] 'CodeAck
serviceReportFn =
  function
    "service.report"
    ( takes @"provenance" Text
        . takes @"work" Text
        . takes @"evidence" Text
        $ noParams
    )
    \provenance work evidence -> W.do
      act reporter [wf|
          {serviceReportBrief}

          Provenance:

          {provenance}

          What this run did:

          {work}

          The closing evidence:

          {evidence}

          Write the report, then reply DONE.|]
      done

-- | The table 'serviceProgram' hands @'Agentic.Workflow.defining'@.
--
-- Two entries, and @'Agentic.Workflow.defining'@ checks that every call names one
-- the list declared — so the @Remove@ operation, which never calls
-- 'obligationFn', still declares it. That is the table being the /family's/ and
-- not the operation's, which is "Workflows.Report"'s arrangement.
serviceTable :: [SomeFn]
serviceTable = [SomeFn obligationFn, SomeFn serviceReportFn]

-- ---------------------------------------------------------------------------
-- The program
-- ---------------------------------------------------------------------------

-- | Install behind a gate the run cannot pass, or remove with questions that
-- cannot remove and one act told not to.
--
-- Three inputs, shared by both operations. @service@ is the service's name, and
-- it names the consent file and the unit in Haskell; @domain@ is the virtual
-- host, and it names the health URL; @host@ is the machine, and it decides in
-- Haskell, exactly as "Workflows.Nix" does, which driver the removal's gate
-- runs — or, on VPS, that there is none and the removal refuses — and what the
-- owner is told to run at item 10.
--
-- At @Install@: the consent flag, then — and only then — the shape question,
-- nine obligation calls in the skill's own order, the owner's answer that the
-- approved activation has landed, and two health receipts read as three
-- endings. At @Remove@: twelve read-only surface questions, one act that edits
-- the Nix declarations and is told to write a script, not run it, and the host's own
-- driver as the gate. Eight endings in all — five at @Install@, two at
-- @Remove@, and the VPS refusal, which is a different program — seven
-- provenance lines, and __one__ 'serviceReportFn'.
serviceProgram :: ServiceOp -> Parameterized
serviceProgram op =
  taking (input "service" :> input "domain" :> input "host" :> noInputs) \svc domain host ->
    -- Tier 1, five times: the consent file's path, the unit's name, the health
    -- URL, the kind of host, and what the owner is told at item 10. All five are
    -- ordinary Haskell over the invocation; the first three are in the printed
    -- argv, and the fourth chooses the gate's argv or that there is none.
    let consent = consentPath svc
        unit = unitName svc
        url = healthUrl domain
        kind = hostKind host
        checked = checkedNote unit url
        activating = activationBrief kind
        undeployed = notActivatedNote kind
     in case op of
          Install -> defining serviceTable W.do
            -- The go-ahead. A file the program is forbidden to create, so an
            -- unattended run cannot pass it by answering its own question.
            ready <- passes (consentFile consent) [wf|{consentBrief}|]

            if ready
              then W.do
                -- Decided once, spliced into all nine. The skill leaves this
                -- implicit in whatever the reader happens to do first.
                shape <- ask nixPro [wf|
                    {shapeBrief}

                    {preferences}

                    The service: {svc}
                    Its domain: {domain}|]

                -- Nine obligations, nine calls, in the skill's own order. Each
                -- asks the owner for any secret or certificate it needs.
                call_ obligationFn (arg (obligationText "secrets") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "vhost") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "cert-monitoring") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "prometheus") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "alertmanager") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "nagios") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "grafana") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "glance") :> arg shape :> noArgs)
                call_ obligationFn (arg (obligationText "samba") :> arg shape :> noArgs)

                -- Item 10 opens with the ask the nixos skill puts before any
                -- activation: nothing has been built or activated, and the test
                -- below means something only after the owner's has landed.
                activated <- confirm owner [wf|
                    {activating}

                    The unit this run will check: {unit}
                    The URL this run will check: {url}|]

                if activated
                  then W.do
                    -- Item 10, as two exit codes and three endings.
                    up <- passes (systemctlStatus unit) [wf|{unitBrief}|]

                    if up
                      then W.do
                        reachable <- passes (httpHealth url) [wf|{endpointBrief}|]

                        if reachable
                          then W.do
                            call_ serviceReportFn (arg installedNote :> arg shape :> arg checked :> noArgs)
                            stop
                          else W.do
                            call_ serviceReportFn (arg notAnsweringNote :> arg shape :> arg checked :> noArgs)
                            stop
                      else W.do
                        call_ serviceReportFn (arg notRunningNote :> arg shape :> arg checked :> noArgs)
                        stop
                  else W.do
                    call_ serviceReportFn (arg undeployed :> arg shape :> arg checked :> noArgs)
                    stop
              else
                -- The terminal `doc/design.md` §7.2 row 29 asks for. The run ends
                -- at the owner's desk, and nothing on the machine has changed.
                ask_ owner [wf|
                    {prerequisitesBrief}

                    The service: {svc}
                    Its domain: {domain}
                    The consent file this run requires: {consent}

                    {absent}|]
          Remove -> case hostDriver kind of
            -- VPS: the removal's gate is a local build, which the nixos skill
            -- forbids there, so the row refuses before its program exists. A
            -- `case` and not an `if`: there is no program yet to bind a flag in.
            Nothing ->
              let refused = removeRefusedNote host
                  rule = vpsRule
               in defining [SomeFn serviceReportFn] W.do
                    call_ serviceReportFn (arg refused :> arg refusedWork :> arg rule :> noArgs)
                    stop
            Just driver -> defining serviceTable W.do
              -- Twelve questions at `text`, which is what makes them unable to
              -- remove anything. See the module header, item 5.
              surfaces <- panelText (zip (lensNames removalRoster) (asksOver removalRoster removalClosing svc))

              -- The one act, and the only node in this program with write
              -- authority.
              act scriptwriter [wf|
                  {scriptBrief}

                  The service: {svc}
                  Its domain: {domain}

                  What the twelve surface sweeps found:

                  {surfaces}|]

              -- The host's own driver, at its non-activating mode, as the
              -- verification that what came out could come out.
              gated <- gate driver repairBrief nixPro surfaces (atMost 2)

              case gated of
                Settled final -> W.do
                  call_ serviceReportFn (arg removedNote :> arg final :> arg surfaces :> noArgs)
                  stop
                Unsettled final -> W.do
                  call_ serviceReportFn (arg removalRedNote :> arg final :> arg surfaces :> noArgs)
                  stop
  where
    preferences = housePreferences
    absent = consentAbsentNote

-- | What the closing receipts asked about, named for the report.
--
-- __Tier 1__: both names were computed from the invocation, so the report can say
-- which unit and which URL were tested without a receipt being spent on saying it
-- — which matters most on the not-running arm, where a unit named differently
-- from the service produces exactly the observed result and is the first thing to
-- rule out.
checkedNote :: Text -> Text -> Text
checkedNote unit url =
  "The two closing receipts asked about `systemctl status "
    <> unit
    <> "` and `curl -fsS "
    <> url
    <> [wft|
       `. Both names were derived from this run's inputs, not discovered: if the
       service's unit is not called that, or its virtual host is not at that
       address, then the receipt tested the wrong thing and that is the first
       possibility to rule out.|]

-- | One obligation's text, by name.
--
-- The list is 'obligations' and the lookup is total: a name this module does not
-- carry is a programming error here and not a run-time one, so the fallback says
-- so rather than passing an empty obligation to a turn that would then invent one.
obligationText :: Text -> Text
obligationText n = case [b | (k, b) <- obligations, k == n] of
  (b : _) -> "(" <> n <> ") " <> b
  [] -> "(" <> n <> ") NO OBLIGATION OF THIS NAME IS DEFINED. Change nothing and report this."

-- | What each removal surface is told about the shape of its answer.
removalClosing :: Text
removalClosing =
  [wft|
  Sweep your own surface and nothing else. Your answer is one block of a
  document whose other blocks are the other surfaces', each fenced under its own
  name: do not sweep theirs and do not summarise the whole.

  You are reading, not writing. Report what exists, where it is declared, what
  removes it, and what data -- if any -- removing it destroys. Do not remove
  anything and do not propose a command you have not established is needed.

  Where your surface is empty for this service, say so. An empty surface stated
  is a surface accounted for, and it is what stops the script from carrying a
  line that removes something that was never there.|]

-- ---------------------------------------------------------------------------
-- The registry's other column
-- ---------------------------------------------------------------------------

-- | The canned replies a @--scripted@ run of an operation answers from, keyed by
-- prefix.
--
-- __The keys are the defines themselves__, so each is a prefix of the rendered
-- prompt by construction: the shape question opens with 'shapeBrief', every
-- obligation's planning question opens with 'obligationBrief' — /all nine/, which
-- is what one row here covers — and each surface's with its own
-- 'Workflows.Panels.lensBrief'.
--
-- __At @Install@ the flag defaults do the steering and they steer it well.__
-- @'Agentic.Exec.scriptedDefault'@ answers a flag @yes@, so the consent file is
-- present, the owner says the activation has landed, the unit is up and the
-- endpoint answers: the run walks the whole installation and ends in
-- 'installedNote', which is the arm an operator wants rehearsed. The other four
-- arms are one line each — @(consentBrief, \"no\")@ reaches the owner's
-- terminal, @(activationLead, \"no\")@ the declared-not-activated ending,
-- @(unitBrief, \"no\")@ the not-running ending, and @(endpointBrief, \"no\")@ the
-- most interesting one — and all five exit 0. At @Remove@ with @host=vps@ the
-- refusal's one report act takes the @DONE@ default and exits 0 too.
--
-- __The nine obligations share one canned answer, and that is correct here.__ They
-- share an opening chunk by construction, because 'obligationFn' is one body
-- called nine times and its question opens with 'obligationBrief'. A scripted
-- table matches the first key that is a prefix of the rendered prompt, so one row
-- answers all nine — which is what a shared body /means/, and it is the same fact
-- @wf cost@ reports when it prices nine calls at one body's worth of nodes.
--
-- __One consequence is worth reading correctly in a rehearsal's transcript.__
-- The nine planning questions differ, because each carries its own obligation,
-- but the nine applying acts are handed the same canned plan and are therefore
-- the same words nine times over. They are still nine acts — an act is an
-- effect, and the run bills every effect occurrence — so a scripted
-- @service-install@ reports @billFresh 24@ and @billMemo 24@. Under a real
-- engine the nine plans differ and the nine acts differ with them.
serviceScript :: ServiceOp -> [(Text, Text)]
serviceScript Install =
  [ (shapeBrief, shaped),
    (obligationBrief, planned)
  ]
  where
    shaped =
      [wft|
      Native NixOS service. This machine declares its other metrics-exposing
      services natively and reserves quadlets for upstreams that ship only
      images; this one has a nixpkgs module.
      Unit: paperless.service. User: paperless. Port: 28981. State:
      /var/lib/paperless. Configuration: hosts/vulcan/paperless.nix.
      Not sure of: whether the module's default port is overridden elsewhere on
      this host.|]

    planned =
      [wft|
      hosts/vulcan/paperless.nix -- add the declaration this obligation needs,
      following hosts/vulcan/grafana.nix, which is the nearest existing service
      of the same shape. Applied as written.|]
serviceScript Remove =
  [ (repairBrief, "Removed the last reference to the service from hosts/vulcan/monitoring.nix.")
  ]
    <> [(lensBrief l, sweptAnswer l) | l <- removalRoster]
  where
    sweptAnswer l
      | lensName l == "sops" =
          [wft|
          sops/secrets.yaml carries `paperless/admin-password`, referenced from
          hosts/vulcan/paperless.nix:22. Listed for the operator and NOT in the
          script.|]
      | lensName l == "state" =
          [wft|
          /var/lib/paperless (DATA: documents and their index; not recoverable
          once removed), the `paperless` user and group, and the `paperless`
          database and role in the shared PostgreSQL (DATA).|]
      | otherwise =
          [wft|
          On {owns}: found and named, with the file and the attribute path, and
          nothing removed. (the {name} surface)|]
      where
        owns = lensOwns l
        name = lensName l
