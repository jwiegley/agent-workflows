-- |
-- Module      : Workflows.Evidence
-- Description : The receipts the world authors — every "if available, run X",
--               as a command.
--
-- __Provenance.__ The skills under @~\/src\/nix\/config\/ai\/skills@ that name a
-- command — @restack@'s @git@ and @gt@ argv, @resolve@, @fix@, @fix-ci@,
-- @bugbot@, @halt@, @sitrep@, @bankruptcy@, @refocus@, @journal@,
-- @productize@, @fix-transcript@, @nixos@, @install-service@,
-- @comment-audit@, @eliminate-dead-code@, @autoresearch@, @system-analysis@'s
-- macOS reference, and @wiggum\/resources\/git.md@'s ancestry proof
-- ('gitIsAncestor') — each cited on its binding.
--
-- __Some bindings were transcribed from corpus files that have since been
-- retired__, and their argv are now this repository's own: the linters, from
-- the @## Tool integration@ blocks of the
-- @agents\/{bash,cpp,haskell,nix,python,rust,typescript}-reviewer.md@ files
-- (deleted in nix @983877a2@, 2026-11-13); the security sweeps, from
-- @commands\/sec-audit.md@ (deleted in nix @b8979411@, 2026-10-29); and a few
-- single bindings whose haddocks say so. A haddock marked /Source (retired):/
-- names where its text was read, not a file that exists today.
--
-- == Why this module is the largest honesty gain in the tree
--
-- \"If available, run @ruff check \<file\> --output-format=json@\" was a
-- sentence addressed to a model in the corpus's reviewer agents. The model may
-- run it, may claim to have run it, or may produce output that looks like it
-- ran it — and the corpus's own @skills\/fess\/SKILL.md@ names both failure
-- modes it invites (/fallback smuggling/ and the /verification gap/).
--
-- Under @'Agentic.Workflow.running'@ the argv is __program-authored__:
-- "Agentic.Shell" runs it with @proc@, never @sh -c@, so the unquoted
-- @\<file\>@ placeholders of the corpus stop being an injection surface; the
-- prompt goes to the child's __standard input__, where a splice is data; and
-- the receipt is bytes the answering model did not write. The argv is part of
-- the printed program, so a command that changed is a program that changed.
--
-- == The distinction the corpus has never had
--
-- "Agentic.Shell"'s answer table gives a gate three outcomes where prose had
-- one. At @verdict@: exit 0 __approves__, nonzero __objects with the command's
-- own first failing line__, and a command that is missing or outran its clock
-- is a __gap__ — a transport refusal, not an answer. In the owner's own terms:
-- the gate did not say no; it did not run. Prose that asks a model to run a
-- command cannot tell those apart.
--
-- == The one rule this module exists to keep
--
-- __No party here points at @~\/src\/nix\/config\/ai@.__ The corpus is
-- read-only, absolutely, and the single place in this tree where that rule could
-- be broken is an argv — so every argv is here, and this module is reviewable as
-- a unit.
{-# LANGUAGE DataKinds #-}
{-# LANGUAGE OverloadedStrings #-}

module Workflows.Evidence
  ( -- * Git
    gitStatus,
    gitDiff,
    gitDiffNames,
    gitDiffCheck,
    gitRangeDiff,
    gitRevParse,
    gitBranch,
    gitLogSeries,
    gitShowCommit,
    gitPush,
    gitPushRestacked,
    gitCounterpart,
    gitFetch,
    gitLocalAhead,
    gitRemoteDefault,
    gitLogDecorated,
    gitBranchTips,
    gitIsAncestor,
    gitCherry,
    gitOnBranch,
    gitRebaseOnto,
    gitCommitYears,
    gitUnmerged,
    gitConflictMarkers,
    gitStagedNames,

    -- * Graphite
    gtParent,
    gtTrunk,
    gtLs,
    gtGet,
    gtRestack,
    gtSubmitStack,

    -- * GitHub
    ghPrChecks,
    ghPrView,
    ghPrCurrent,
    ghPrSearch,
    ghPrCreate,
    ghIssueView,

    -- * The linters the retired reviewer agents asked for
    hlint,
    shellcheck,
    ruff,
    mypy,
    clippy,
    cargoAudit,
    clangTidy,
    cppcheck,
    statix,
    deadnix,
    tsc,
    eslint,

    -- * The security sweeps
    secretsGrep,
    dangerousPatternsGrep,
    hardcodedAddressGrep,

    -- * The scaffolding a dead-code pass must not leave behind
    dceMarkers,

    -- * The comment-audit extractor, subcommand by subcommand
    commentsInventory,
    commentsPending,
    commentsStats,

    -- * The NixOS host
    nixosBuild,
    darwinBuild,
    systemctlStatus,
    httpHealth,

    -- * The file an operator names
    fileContents,
    filesHeaded,
    lsPath,
    mdFilesIn,
    filePresent,

    -- * The experiment an operator authors
    operatorCommand,
    scoreTaken,
    collate,
    makeDirectory,
    gitStatusOutside,
    gitTracked,
    gitStagePaths,
    gitRestorePaths,
    gitCleanPaths,
    gitDiffSaved,
    gitDiffPaths,
    contractUnmet,

    -- * The clock
    utcNow,

    -- * The machine's own baseline (macOS)
    localNow,
    swVers,
    pmsetBatt,
    pmsetCustom,
    pmsetTherm,
    sysctlBaseline,
    memoryPressure,
    topSample,
    topExtended,

    -- * The gates
    nixFlakeCheck,
    makeTest,

    -- * Taskmaster workflow support
    taskmasterReview,
    taskmasterCanonical,
    taskmasterRenderer,
    taskmasterWriteReport,
    taskmasterWriteIncomplete,

    -- * Translation document and response validation
    translationStage,

    -- * The one probe that is about the run itself
    consentFile,
  )
where

import Agentic.Workflow (Party, PartyK (IsTool), running, tool)
import Data.Text (Text)
import qualified Data.Text as T

-- | UTC clock receipt for @skills/refocus/SKILL.md@'s hourly checkpoints, and
-- for @skills/journal/SKILL.md@'s \"absolute timestamp read from a clock, with
-- the timezone when known\" — the zone here is UTC, and the trailing @Z@ says so.
utcNow :: Party 'IsTool
utcNow = tool "utc-now" `running` ("date", ["-u", "+%Y-%m-%dT%H:%M:%SZ"])

-- ---------------------------------------------------------------------------
-- The machine's own baseline (macOS)
-- ---------------------------------------------------------------------------

-- $baseline
--
-- /Source:/ @skills\/system-analysis\/SKILL.md@ steps 1 and 2 (\"Establish the
-- question and environment\", \"Take the cheapest useful baseline\") and
-- @skills\/system-analysis\/references\/macos.md@'s @## Baseline@ and
-- @## CPU, process identity, and memory@ blocks, whose commands these are,
-- character for character. "Workflows.SystemBaseline" is their one caller.
--
-- __Every path is absolute, and that is the reference's own lesson.__ It says
-- \"Prefer Apple-shipped diagnostic binaries: Nix-built @ps@ and @top@ may lack
-- the entitlements needed for complete metrics. During the recorded
-- investigation, Nix @ps@ reported @requires entitlement@ and Nix @top@
-- rejected @mem@; Apple's @\/bin\/ps@ and @\/usr\/bin\/top@ worked.\" A bare
-- @top@ resolves on the run's @PATH@, which on a Nix-managed host is the
-- binary that failed; @\/usr\/bin\/top@ cannot.
--
-- __Nine argv, none taking an argument, none writing, none needing @sudo@.__
-- Each is a constant: no input, no answer and no earlier receipt reaches any of
-- them, so the read-only claim is one screen of this module. What the skill
-- asks for and is __not__ here, and why, is in "Workflows.SystemBaseline"'s
-- header: every probe it says must pass through an allowlisting parser
-- (@pmset -g assertions@, @system_profiler@, @ioreg@, @log show@, @sample@) and
-- every probe that follows a PID chosen from an answer (@ps -p@, @sample@).

-- | @\/bin\/date \'+%Y-%m-%d %H:%M:%S %z\'@ — the local time, with its offset.
--
-- /Source:/ @references\/macos.md@ @## Baseline@, first line, for step 1's
-- \"Record local timestamp and timezone\". Not 'utcNow': the skill asks for the
-- zone, because the sleep history a later investigation reads is local.
localNow :: Party 'IsTool
localNow = tool "local-now" `running` ("/bin/date", ["+%Y-%m-%d %H:%M:%S %z"])

-- | @\/usr\/bin\/sw_vers@ — product name, version and build.
--
-- /Source:/ @references\/macos.md@ @## Baseline@, for step 1's \"OS
-- version\/build\".
swVers :: Party 'IsTool
swVers = tool "sw-vers" `running` ("/usr/bin/sw_vers", [])

-- | @\/usr\/bin\/pmset -g batt@ — the power source and, where there is a
-- battery, its charge and state.
--
-- /Source:/ @references\/macos.md@ @## Baseline@, for step 1's \"power
-- source\" and step 2's \"power\/health state\". The reference's reading rule
-- travels with it into the diagnosis brief: \"Record AC versus battery
-- explicitly.\"
pmsetBatt :: Party 'IsTool
pmsetBatt = tool "pmset-batt" `running` ("/usr/bin/pmset", ["-g", "batt"])

-- | @\/usr\/bin\/pmset -g custom@ — the power settings, per source.
--
-- /Source:/ @references\/macos.md@ @## Baseline@; its later sentence \"Check
-- whether network wake and sleep policies differ on AC and battery\" is what
-- this receipt is read for.
pmsetCustom :: Party 'IsTool
pmsetCustom = tool "pmset-custom" `running` ("/usr/bin/pmset", ["-g", "custom"])

-- | @\/usr\/bin\/pmset -g therm@ — recorded thermal and performance warnings.
--
-- /Source:/ @references\/macos.md@ @## Baseline@, for step 2's \"thermal
-- indications\" — with the reference's limit beside it: \"An absence of
-- recorded thermal warnings is not a temperature measurement or proof that the
-- machine is cool.\"
pmsetTherm :: Party 'IsTool
pmsetTherm = tool "pmset-therm" `running` ("/usr/bin/pmset", ["-g", "therm"])

-- | @\/usr\/sbin\/sysctl kern.boottime hw.logicalcpu vm.swapusage@ — uptime's
-- anchor, the logical CPU count, and cumulative swap.
--
-- /Source:/ @references\/macos.md@ @## Baseline@, for step 1's \"uptime\". The
-- CPU count is what makes a per-process percentage readable (\"Treat 100%
-- process CPU as approximately one logical CPU's full utilization\").
sysctlBaseline :: Party 'IsTool
sysctlBaseline =
  tool "sysctl-baseline"
    `running` ("/usr/sbin/sysctl", ["kern.boottime", "hw.logicalcpu", "vm.swapusage"])

-- | @\/usr\/bin\/memory_pressure -Q@ — the system-wide free-memory percentage.
--
-- /Source:/ @references\/macos.md@ @## Baseline@, for step 2's \"memory
-- pressure\" — read under its own rule: \"Do not infer memory exhaustion from
-- low free RAM alone.\"
memoryPressure :: Party 'IsTool
memoryPressure = tool "memory-pressure" `running` ("/usr/bin/memory_pressure", ["-Q"])

-- | @\/usr\/bin\/top -l 3 -s 5 -n 25 -o cpu -stats pid,command,cpu,power,mem,time@
-- — three samples five seconds apart, the top twenty-five by CPU.
--
-- /Source:/ @references\/macos.md@ @## CPU, process identity, and memory@,
-- \"Take an initial repeated sample\", and step 2's \"Take repeated samples.
-- Discard initialization samples whose counters have no measurement interval.\"
-- The first of the three is that initialization sample, which is why there are
-- three: two remain with an interval behind them. Executable names and PIDs
-- only — @command@ is @top@'s truncated name column, not the argument vector the
-- skill's safety boundary forbids dumping.
topSample :: Party 'IsTool
topSample =
  tool "top-sample"
    `running` ("/usr/bin/top", ["-l", "3", "-s", "5", "-n", "25", "-o", "cpu", "-stats", "pid,command,cpu,power,mem,time"])

-- | @\/usr\/bin\/top -l 7 -s 10 -n 25 -o cpu -stats pid,command,cpu,power,mem,time@
-- — the extension: seven samples ten seconds apart.
--
-- /Source:/ @references\/macos.md@, the second line of the same block: \"then
-- extend only if an anomaly persists … The longer command supplies six
-- subsequent intervals of roughly ten seconds each\"; and step 2's \"If a
-- candidate persists, extend to about a minute rather than drawing a conclusion
-- from a spike.\" About seventy seconds of wall clock, inside "Agentic.Shell"'s
-- two-minute command clock.
topExtended :: Party 'IsTool
topExtended =
  tool "top-extended"
    `running` ("/usr/bin/top", ["-l", "7", "-s", "10", "-n", "25", "-o", "cpu", "-stats", "pid,command,cpu,power,mem,time"])

-- ---------------------------------------------------------------------------
-- Git
-- ---------------------------------------------------------------------------

-- | @git status --porcelain@ — the working tree, as bytes.
gitStatus :: Party 'IsTool
gitStatus = tool "git-status" `running` ("git", ["status", "--porcelain"])

-- | @git diff REV...@ — the change under review.
gitDiff :: [Text] -> Party 'IsTool
gitDiff revs = tool "git-diff" `running` ("git", "diff" : revs)

-- | @git diff --name-only REV...@ — the file list every language dispatch is a
-- pure function of.
--
-- /Source (retired):/ @commands\/deep-review.md@ Step 1 (deleted in nix
-- @b8979411@), which asked for exactly this and then asked a model to classify
-- the result. Its caller today is @review-heavy@, which hands the list to every
-- pass as the @files@ receipt.
gitDiffNames :: [Text] -> Party 'IsTool
gitDiffNames revs = tool "git-diff-names" `running` ("git", ["diff", "--name-only"] <> revs)

-- | @git diff --check@ — whitespace errors and conflict markers, as an exit
-- code.
--
-- /Source (retired):/ @commands\/cleanup.md@'s obligations (deleted in nix
-- @b8979411@). Its callers today are the two @wiggum@ rows' currency step,
-- which test it as a postcondition of bringing the branch current.
gitDiffCheck :: Party 'IsTool
gitDiffCheck = tool "git-diff-check" `running` ("git", ["diff", "--check"])

-- | @git range-diff BASE OLD NEW@ — what a restack actually did to each commit.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9, which asks for
-- @git range-diff \<recorded base\>..\<recorded tip\> \<new parent\>..\<branch\>@
-- per moved branch. This three-argument form is the same comparison for the one
-- branch whose recorded tip is an argv here: @BASE..OLD@ against @BASE..NEW@.
gitRangeDiff :: Text -> Text -> Text -> Party 'IsTool
gitRangeDiff base old new =
  tool "git-range-diff" `running` ("git", ["range-diff", base, old, new])

-- | @git rev-parse REV@ — an object id, for a head pin that must not have
-- moved.
gitRevParse :: Text -> Party 'IsTool
gitRevParse rev = tool "git-rev-parse" `running` ("git", ["rev-parse", rev])

-- | @git rev-parse --abbrev-ref HEAD@ — the branch name, as bytes.
--
-- /Source:/ @skills\/sitrep\/SKILL.md@'s filename scheme,
-- @YYYYMMDDTHHMM-SITREP-$PROJECT-$BRANCH.md@, whose @$BRANCH@ is exactly this
-- command's answer and in the corpus is a shell variable somebody has to have
-- set. A second binding rather than @'gitRevParse' \"--abbrev-ref HEAD\"@
-- because that spelling is two arguments and 'gitRevParse' takes one — the
-- constraint is the argv's, and this is where argv constraints live.
gitBranch :: Party 'IsTool
gitBranch = tool "git-branch" `running` ("git", ["rev-parse", "--abbrev-ref", "HEAD"])

-- | @git log --oneline --reverse BASE..HEAD@ — the series of commits that
-- exists between a base and here, oldest first.
--
-- /Source:/ @skills\/bankruptcy\/SKILL.md@'s re-commit over @main@,
-- @skills\/sitrep\/SKILL.md@'s \"recent commits\" and @skills\/fix\/SKILL.md@'s
-- \"already been addressed in an earlier commit\" — and the audit's and the
-- loop's histories, each wanting the branch's own series over a base for a
-- different reason — one argv, one
-- binding, because two spellings of one command is exactly the duplication this
-- module exists to prevent. The command exits @0@ whether the range is empty or
-- not, so it is safe to ask at @text@, which is the distinction this module
-- spells out for @grep@ below.
gitLogSeries :: Text -> Party 'IsTool
gitLogSeries base =
  tool "git-log-series" `running` ("git", ["log", "--oneline", "--reverse", base <> "..HEAD"])

-- | @git show --find-renames --find-copies --stat --patch REV@ — one commit,
-- with its stat and its patch, as bytes.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@, the reviewer
-- role's Review procedure step 3 (successor of the retired
-- @commands\/partner-reviewer.md@), and the retired
-- @commands\/partner-collaborator.md@ (deleted in nix @b8979411@, no
-- successor), which name this exact command — flag for flag — as what to review
-- when the @heavy-review@ skill will not take a @\<sha\>^!@ argument. Here it is
-- the /only/ way the commit is read, which is the point: the fallback in those
-- files is the reliable half, and the branch that decides between them is a fact
-- about somebody else's tooling.
gitShowCommit :: Text -> Party 'IsTool
gitShowCommit rev =
  tool "git-show"
    `running` ("git", ["show", "--find-renames", "--find-copies", "--stat", "--patch", rev])

-- | @git push@ — a plain push of the current branch to its configured remote
-- branch, and nothing more.
--
-- /Source:/ @skills\/halt\/SKILL.md@ step 5 and its Hand-off: \"Push only when
-- the halt request names it (\'and push\')\" and \"a halt \'and push\' authorizes
-- a plain push only, and a force-push or a submit must be named as well\"; and
-- @skills\/fix\/SKILL.md@'s \"push the fixes\", which names no flag. No force
-- flag of any kind, so a remote that moved refuses the push rather than losing
-- somebody else's work. No refspec either, so where it goes is the
-- repository's push configuration: with an upstream, that branch; with none,
-- git refuses — unless @push.autoSetupRemote@ (or @push.default=current@) is
-- set, in which case it creates a remote branch of the same name, sets it as
-- the upstream and publishes. A refusal is a nonzero exit, and at an @act@
-- that abandons the run at once: no later statement, the report included,
-- runs.
gitPush :: Party 'IsTool
gitPush = tool "git-push" `running` ("git", ["push"])

-- | @git push --force-with-lease --force-if-includes REMOTE HEAD@ — the
-- plain-git restack's publish of the current branch, and of nothing else.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 10: \"push the current branch
-- only, and only if it already has a remote counterpart, with
-- @git push --force-with-lease --force-if-includes \<its remote\> \<branch\>@\".
-- The remote is explicit, as the skill writes it. The branch is named by
-- position: @HEAD@ as a refspec pushes the checked-out branch to the remote
-- branch of the same name, and the branch's name is a receipt, which can never
-- become an argv. 'gitCounterpart' is the counterpart test that must pass
-- first.
gitPushRestacked :: Text -> Party 'IsTool
gitPushRestacked remote =
  tool "git-push-restacked"
    `running` ("git", ["push", "--force-with-lease", "--force-if-includes", remote, "HEAD"])

-- | @git -c push.default=simple -c remote.pushDefault=REMOTE for-each-ref
-- --format=… refs\/heads\/@ — does the current branch already have
-- @REMOTE\/\<its own name\>@ as its remote counterpart? One line for the
-- checked-out branch, exactly @counterpart@ when it does; @none@, @gone …@ or
-- @elsewhere …@ when it does not; nothing at all on a detached @HEAD@. Read by
-- 'Workflows.Git.Stack.hasCounterpart'.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 10's \"only if it already has a
-- remote counterpart\", for the push 'gitPushRestacked' makes: @REMOTE HEAD@,
-- which writes @REMOTE\/\<current branch\>@ whatever the upstream is.
--
-- __Why not @\@{upstream}@ or @\@{push}@.__ Both were tried in scratch
-- repositories with a local bare remote. @\@{upstream}@ resolves for a branch
-- made with @git checkout -b feature origin\/main@, whose push would create
-- @origin\/feature@; @\@{push}@ resolves for a branch whose upstream is on a
-- second remote, and under @push.default=current@ for a branch with no
-- upstream at all. Here the two @-c@ settings fix what the user's own push
-- configuration would otherwise decide: under @simple@, git's @%(push)@ is
-- non-empty only when the upstream /is/ the remote-tracking ref of the same
-- name on the push remote, and @remote.pushDefault@ makes that remote
-- @REMOTE@ unless the branch names a @pushRemote@ of its own, which the
-- @remotename@ test then reports as @elsewhere@. @%(push:track)@ says @gone@
-- when the remote-tracking ref no longer exists. @push.autoSetupRemote@ plays
-- no part in either this receipt or the explicit-refspec push. A branch that
-- has @REMOTE\/\<name\>@ but no upstream configured is @none@: not proven to
-- be its counterpart, so not pushed. One configuration is not covered: a
-- @remote.REMOTE.push@ refspec of the owner's own gives @%(push)@ a value with
-- no upstream set, and one that maps to another name makes the receipt test a
-- different ref from the one @git push REMOTE HEAD@ writes.
--
-- It exits @0@ in every case, so it is safe at @text@.
gitCounterpart :: Text -> Party 'IsTool
gitCounterpart remote =
  tool "git-counterpart"
    `running` ( "git",
                [ "-c",
                  "push.default=simple",
                  "-c",
                  "remote.pushDefault=" <> remote,
                  "for-each-ref",
                  "--format=%(if)%(HEAD)%(then)%(if)%(push)%(then)%(if:equals="
                    <> remote
                    <> ")%(push:remotename)%(then)%(if:equals=gone)%(push:track,nobracket)%(then)gone %(push:short)%(else)counterpart%(end)%(else)elsewhere %(push:remotename)%(end)%(else)none%(end)%(end)",
                  "refs/heads/"
                ]
              )

-- | @git fetch REMOTE@ — the plain-git restack's sync.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 1: \"Fetch it (@git fetch
-- \<remote\>@)\", which on the plain-git path is also step 3's sync.
gitFetch :: Text -> Party 'IsTool
gitFetch remote = tool "git-fetch" `running` ("git", ["fetch", remote])

-- | @git branch --list --format=ahead:%(refname:short) --no-merged=REMOTE\/T T@
-- — one line, @ahead:T@, when the local target holds a commit its
-- remote-tracking ref does not; nothing at all otherwise.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 1's comparison of the local
-- target with @\<remote\>\/\<target\>@. A local branch not merged into the
-- remote one is the skill's \"ahead\" or its \"diverged\" case; no local
-- branch, or one behind or equal, prints nothing, which is the case in which
-- the skill rebases onto the remote-tracking ref. It exits @0@ either way, so it
-- is safe at @text@; it exits nonzero only when @REMOTE\/T@ does not exist.
-- See 'Workflows.Deciders.baseUnsafe'.
gitLocalAhead :: Text -> Text -> Party 'IsTool
gitLocalAhead remote target =
  tool "git-local-ahead"
    `running` ( "git",
                [ "branch",
                  "--list",
                  "--format=ahead:%(refname:short)",
                  "--no-merged=" <> remote <> "/" <> target,
                  target
                ]
              )

-- | @git for-each-ref --format=… refs\/remotes\/REMOTE\/HEAD@ — @other:\<ref\>@
-- when the remote's default branch is not @REMOTE\/T@, and nothing otherwise.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 1: with no target the base is
-- \"the branch that @git symbolic-ref --short refs\/remotes\/\<remote\>\/HEAD@
-- names, with its @\<remote\>\/@ prefix stripped …, else @main@\". That answer
-- is a receipt and cannot become the rebase's argv, so the program rebases onto
-- @main@'s and asks this one question of the default instead: @%(if:equals=…)@
-- prints nothing when the default is the target and @other:\<ref\>@ when it is
-- not. A remote with no @HEAD@ prints nothing, which is the skill's \"else
-- @main@\". It exits @0@ either way. See 'Workflows.Deciders.baseUnsafe'.
gitRemoteDefault :: Text -> Text -> Party 'IsTool
gitRemoteDefault remote target =
  tool "git-remote-default"
    `running` ( "git",
                [ "for-each-ref",
                  "--format=%(if:equals=" <> remote <> "/" <> target <> ")%(symref:short)%(then)%(else)other:%(symref:short)%(end)",
                  "refs/remotes/" <> remote <> "/HEAD"
                ]
              )

-- | @git log --oneline --decorate BASE..HEAD@ — the plain-git restack's record
-- of its starting state.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 2: \"on the plain-git path
-- @git log --oneline --decorate \<base\>..HEAD@, which shows every branch
-- @--update-refs@ will move\".
gitLogDecorated :: Text -> Party 'IsTool
gitLogDecorated base =
  tool "git-log-decorated" `running` ("git", ["log", "--oneline", "--decorate", base <> "..HEAD"])

-- | @git for-each-ref@ over the local heads: every branch, and its tip.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 2: \"For each branch that will
-- move, record its tip (@git rev-parse \<branch\>@)\" — a loop over branches,
-- which is one argv here and therefore one receipt.
gitBranchTips :: Party 'IsTool
gitBranchTips =
  tool "git-branch-tips"
    `running` ("git", ["for-each-ref", "--format=%(objectname) %(refname:short)", "refs/heads"])

-- | @git merge-base --is-ancestor BASE HEAD@ — is the branch up to date with
-- its base? As an exit code.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9: \"For each branch that moved,
-- @git merge-base --is-ancestor \<base\> \<branch\>@ must succeed\" — asked
-- here of the branch the run is on.
--
-- The Wiggum rows ask the same question of their own currency step
-- (@skills\/wiggum\/resources\/git.md@, Bringing the branch current, step 6:
-- \"@git merge-base --is-ancestor \<remote\>\/\<base\> \<new-tip\>@ succeeds\"), and
-- they use this binding: one argv, one spelling.
gitIsAncestor :: Text -> Party 'IsTool
gitIsAncestor base =
  tool "git-up-to-date" `running` ("git", ["merge-base", "--is-ancestor", base, "HEAD"])

-- | @git cherry HEAD TIP@ — whether every pre-run commit was carried, as lines
-- a decider can read.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 9's \"prove nothing was lost\".
-- For every commit reachable from @TIP@ (the pre-run tip) and not from @HEAD@,
-- @git cherry@ prints @-@ when a patch-equivalent commit exists in @HEAD@ and
-- @+@ when none does. No @+@ line is a proof that nothing was lost. A @+@ line
-- is not a proof of loss: a patch id includes the diff's context lines, so a
-- commit the rebase applied cleanly beside a change in the base is a @+@ too.
-- See 'Workflows.Git.Stack.commitUnmatched'.
gitCherry :: Text -> Party 'IsTool
gitCherry tip = tool "git-cherry" `running` ("git", ["cherry", "HEAD", tip])

-- | @git symbolic-ref HEAD@ — has the rewrite finished? As an exit code.
--
-- /Source:/ @skills\/restack\/SKILL.md@ steps 5 to 7: a rebase or restack
-- that stops on a conflict leaves @HEAD@ detached until the last
-- @continue@ (or an @abort@) puts the branch back, and @git symbolic-ref@
-- exits nonzero, naming the detached @HEAD@, for exactly that long. It is the
-- one test that is true after a clean start, true after the last continue and
-- false in between — which is what a loop review must be.
gitOnBranch :: Party 'IsTool
gitOnBranch = tool "git-on-branch" `running` ("git", ["symbolic-ref", "HEAD"])

-- | @env GIT_EDITOR=true git -c rerere.enabled=true rebase --update-refs
-- --no-autostash BASE@ — the plain-git restack, started by the program.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 4, character for character
-- apart from @env@: there is no shell here, so the variable is one more
-- argument.
gitRebaseOnto :: Text -> Party 'IsTool
gitRebaseOnto base =
  tool "git-rebase"
    `running` ( "env",
                [ "GIT_EDITOR=true",
                  "git",
                  "-c",
                  "rerere.enabled=true",
                  "rebase",
                  "--update-refs",
                  "--no-autostash",
                  base
                ]
              )

-- | @git log --reverse --date=format:%Y --format=%ad@ — one four-digit year per
-- commit, oldest first.
--
-- /Source:/ @skills\/productize\/SKILL.md@'s first deliverable (it was
-- @commands\/productize.md@ deliverable 2 until nix @9d654160@), which asks
-- for a @LICENSE.md@ whose copyright line reads
-- @Copyright (c) \<earliest\>-\<latest\>, John Wiegley@ where the \"year
-- range\" matches the earliest to latest Git commit years.
--
-- __Why this is a receipt and not a sentence.__ The corpus states the rule and
-- leaves both numbers to whoever is writing the file, which is a model reading a
-- repository it cannot count. Here the first and the last line of this receipt
-- /are/ the range, and the model writing the header is holding the years rather
-- than recalling them.
--
-- __Why no shell pipeline.__ The obvious spelling is
-- @git log --format=%ad | sort -u | sed -n '1p;$p'@ — three processes and two
-- pipes, which is a shell, and "Agentic.Shell" runs an argv with @proc@. One
-- year per commit in commit order is the same information at the cost of a
-- longer receipt, and @--reverse@ is what puts the earliest on line one.
gitCommitYears :: Party 'IsTool
gitCommitYears =
  tool "git-years"
    `running` ("git", ["log", "--reverse", "--date=format:%Y", "--format=%ad"])

-- | @git ls-files --unmerged@ — every index entry still in conflict, one
-- @MODE OID STAGE\\tPATH@ line each, and nothing at all when none is.
--
-- /Source:/ @skills\/resolve\/SKILL.md@, whose subject is \"the merge
-- conflicts in the current working tree\" and whose closing clause is \"use
-- @git add@ to mark them resolved\". Both are facts about the index, and this
-- is the index's own listing of them: a path is in conflict exactly while it
-- has entries at stages 1–3, and @git add@ is what collapses them to stage 0.
--
-- Safe to ask at @text@: it exits @0@ inside a repository whether or not
-- anything is listed, and nonzero outside one — so a run started somewhere
-- that is not a checkout ends saying so before anything is asked of a model.
-- See 'Workflows.Deciders.unmergedRemain'.
gitUnmerged :: Party 'IsTool
gitUnmerged = tool "git-unmerged" `running` ("git", ["ls-files", "--unmerged"])

-- | @git grep -n -I -E '^(\<{7}|>{7}|[|]{7})( |$)'@ — did a conflict marker
-- survive the resolution?
--
-- /Source:/ @skills\/resolve\/SKILL.md@'s \"resolve the merge conflicts\",
-- whose first postcondition is that no conflict block is left behind, and
-- @'Workflows.Deciders.noConflictMarkers'@, which spells the same three
-- markers for a receipt already in hand.
--
-- __Asked as a flag__, for the @$sweeps@ note's reason: @git grep@ exits @1@
-- for \"no match\", which is the /good/ outcome here, and a @text@ ask on a
-- nonzero exit abandons the run. The answer is @yes@ when a marker is still
-- there.
--
-- __Why not 'gitDiffCheck'.__ @git diff --check@ compares the working tree
-- with the __index__, so once a resolution is @git add@ed — which is what the
-- skill asks for — a marker that was staged with it is invisible to it; and it
-- objects to trailing whitespace as well, so a resolution that kept either
-- side's whitespace verbatim would read as a leftover conflict. Its
-- @--cached@ form has the second defect against @HEAD@. This argv reads the
-- tracked files themselves and matches markers only.
--
-- The pattern is the three markers @git@ writes at column one — ours, the
-- diff3 base, theirs — each followed by a space or the end of the line. A
-- line of @=======@ alone is deliberately absent: it is a legitimate Markdown
-- and reStructuredText underline, and a sweep that fired on every document
-- with a heading would be a sweep nobody reads. @[|]@ rather than an escaped
-- bar, because an escaped bar is alternation in GNU's extended syntax. @-I@
-- skips binary files, whose bytes are not text a marker could be in.
gitConflictMarkers :: Party 'IsTool
gitConflictMarkers =
  tool "git-conflict-markers"
    `running` ("git", ["grep", "-n", "-I", "-E", "^(<{7}|>{7}|[|]{7})( |$)"])

-- | @git diff --cached --name-status@ — what is staged against @HEAD@, one
-- @STATUS\\tPATH@ line per path, and nothing at all when nothing is.
--
-- /Source:/ @skills\/resolve\/SKILL.md@'s closing sentence: \"Do not commit
-- your work when you're done, just leave the resolved files in the working
-- tree after you use @git add@ to mark them resolved.\" A resolution that was
-- added and not committed is a difference between the index and @HEAD@, and
-- this is that difference, listed.
--
-- __A receipt and not @--quiet@'s exit code__, though @--quiet@ answers the
-- same yes\/no: the listing is the evidence the report quotes, and
-- @--name-status@ gives every line a first column from a fixed alphabet,
-- which is what lets a free decider read \"anything at all\". It exits @0@
-- either way, so it is safe at @text@. See
-- 'Workflows.Deciders.somethingStaged'.
gitStagedNames :: Party 'IsTool
gitStagedNames =
  tool "git-staged-names" `running` ("git", ["diff", "--cached", "--name-status"])

-- ---------------------------------------------------------------------------
-- Graphite
-- ---------------------------------------------------------------------------

-- $gt
--
-- /Source:/ @skills\/restack\/SKILL.md@ and @skills\/bugbot\/SKILL.md@:
-- \"Run every @gt@ command … with @GIT_EDITOR=true@ so nothing blocks waiting on
-- an editor\", and \"give every @gt@ command that can restack or continue
-- (@gt get@, @gt restack@, @gt move@, @gt continue@) the prefix
-- @GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=rerere.enabled GIT_CONFIG_VALUE_0=true@\".
-- "Agentic.Shell" runs an argv with @proc@ and never @sh -c@, so every variable
-- is set by @env@: one argument list, printed in the plan.

-- | The rerere prefix, as @env@ arguments.
rerereEnv :: [Text]
rerereEnv =
  [ "GIT_CONFIG_COUNT=1",
    "GIT_CONFIG_KEY_0=rerere.enabled",
    "GIT_CONFIG_VALUE_0=true"
  ]

-- | @GIT_EDITOR=true gt parent@ — does Graphite track the current branch? As
-- an exit code.
--
-- /Source:/ @skills\/restack\/SKILL.md@'s path choice and
-- @skills\/bugbot\/SKILL.md@'s publishing rule: \"Graphite tracks the current
-- branch (@GIT_EDITOR=true gt parent@ names its parent)\". Asked as a flag; a
-- machine without @gt@ answers no, because @env@ exits nonzero.
gtParent :: Party 'IsTool
gtParent = tool "gt-parent" `running` ("env", ["GIT_EDITOR=true", "gt", "parent"])

-- | @GIT_EDITOR=true gt trunk@ — the stack's trunk, as bytes.
--
-- /Source:/ @skills\/restack\/SKILL.md@'s Graphite path: \"The base is the
-- stack's trunk (@GIT_EDITOR=true gt trunk@)\".
gtTrunk :: Party 'IsTool
gtTrunk = tool "gt-trunk" `running` ("env", ["GIT_EDITOR=true", "gt", "trunk"])

-- | @GIT_EDITOR=true gt ls@ — the stack, as Graphite sees it.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 2's Graphite record.
gtLs :: Party 'IsTool
gtLs = tool "gt-ls" `running` ("env", ["GIT_EDITOR=true", "gt", "ls"])

-- | @\<rerere prefix\> GIT_EDITOR=true gt get --no-interactive@ — sync trunk
-- and the stack from the remote, never with @--force@.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 3, character for character apart
-- from @env@.
gtGet :: Party 'IsTool
gtGet =
  tool "gt-get"
    `running` ("env", rerereEnv <> ["GIT_EDITOR=true", "gt", "get", "--no-interactive"])

-- | @\<rerere prefix\> GIT_EDITOR=true gt restack --no-interactive@ — the
-- Graphite restack, started by the program.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 4, character for character apart
-- from @env@.
gtRestack :: Party 'IsTool
gtRestack =
  tool "gt-restack"
    `running` ("env", rerereEnv <> ["GIT_EDITOR=true", "gt", "restack", "--no-interactive"])

-- | @GIT_EDITOR=true gt submit --stack --no-edit --no-interactive@ — publish
-- the whole stack.
--
-- /Source:/ @skills\/restack\/SKILL.md@ step 10, character for character apart
-- from @env@.
gtSubmitStack :: Party 'IsTool
gtSubmitStack =
  tool "gt-submit"
    `running` ("env", ["GIT_EDITOR=true", "gt", "submit", "--stack", "--no-edit", "--no-interactive"])

-- ---------------------------------------------------------------------------
-- GitHub
-- ---------------------------------------------------------------------------

-- $gh
--
-- /Source:/ @skills\/fix-ci\/SKILL.md@, @skills\/bugbot\/SKILL.md@ and
-- @skills\/fix\/SKILL.md@, which shell out to @gh@ and then reason about what a
-- model said it saw.
--
-- __None of them carries the skills' account wrapper__,
-- @GH_TOKEN=\"$(gh auth token --hostname github.com --user jwiegley)\" gh …@:
-- it is shell, and "Agentic.Shell" runs an argv with @proc@ and never @sh -c@.
-- See 'ghIssueView' for what that costs and how it fails.

-- | @gh pr checks N --watch --fail-fast@ — watch the pull request's checks
-- until they finish, stopping at the first failure. Nonzero when one failed,
-- which is what makes it a gate rather than a report.
--
-- /Source:/ @skills\/bugbot\/SKILL.md@ Phase 5 step 4, the @checks@ mode's
-- watch: \"@gh pr checks \<pr-number\> --watch --fail-fast@\". Without
-- @--watch@ a pending check exits nonzero too, and a gate would hand a repair
-- trip a check that had not failed. __The watch runs under "Agentic.Shell"'s
-- two-minute command clock__: checks that outlast it end the question as a gap
-- (the gate did not run), never as green.
ghPrChecks :: Text -> Party 'IsTool
ghPrChecks n = tool "gh-pr-checks" `running` ("gh", ["pr", "checks", n, "--watch", "--fail-fast"])

-- | @gh pr view N --json …@ — the fields a review needs, as JSON.
ghPrView :: Text -> Party 'IsTool
ghPrView n =
  tool "gh-pr-view"
    `running` ("gh", ["pr", "view", n, "--json", "number,title,headRefOid,files,reviews"])

-- | @gh pr view --json …@ with __no number__ — the pull request of the branch
-- the run is on.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s closing section, which sweeps the bot
-- comments on a pull request the same run has just created.
--
-- __This is the one @gh@ receipt whose subject is not in the invocation, and
-- that is why it exists.__ A run that opens a pull request cannot know its
-- number: the number arrives in a receipt, and a receipt can never become an
-- argv — the argv is part of the printed program, which is what makes it
-- program-authored. What such a run /does/ know is the branch it is on, so the
-- subject is named by position rather than by number, and the acting half of
-- the fix skill becomes reachable where @green-ci@'s numbered gate is not. The limit
-- is named in "Workflows.Issue"'s header rather than papered over.
ghPrCurrent :: Party 'IsTool
ghPrCurrent =
  tool "gh-pr-current"
    `running` ("gh", ["pr", "view", "--json", "number,title,headRefOid,files,reviews"])

-- | @gh pr list --state open --search N --json url --jq '.[].url'@ — one URL per
-- open pull request whose text mentions @N@, and __nothing at all__ when there
-- are none.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s @NOTE@ — \"Do not work on a bug that
-- already has a PR open that addresses it. In that case, just give the PR
-- number and stop immediately\" — which is the cheapest gate in the corpus and
-- is checked by nothing.
--
-- __Why @--jq@ and not the default table.__ A decider's needles are literal
-- program text, so the receipt has to have a shape this module chose: one line
-- per hit, each beginning @https:@, and no header row. @gh@'s human table would
-- make the test depend on @gh@'s formatting, and its \"no pull requests match
-- your search\" sentence would make it depend on @gh@'s prose. Both exit @0@, so
-- neither is a failure — which is why the distinction has to be in the argv.
-- See 'Workflows.Deciders.openPullRequest'.
ghPrSearch :: Text -> Party 'IsTool
ghPrSearch n =
  tool "gh-pr-search"
    `running` ("gh", ["pr", "list", "--state", "open", "--search", n, "--json", "url", "--jq", ".[].url"])

-- | @gh pr create --fill@.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s \"Create a PR using my jwiegley user on
-- GitHub\". The user is the host's @gh@ credential, not an argument.
ghPrCreate :: Party 'IsTool
ghPrCreate = tool "gh-pr-create" `running` ("gh", ["pr", "create", "--fill"])

-- | @gh issue view N --json number,title,state,labels,body,comments@ — the
-- issue, as JSON.
--
-- /Source:/ @skills\/fix\/SKILL.md@ step 1, which spells it
--
-- > GH_TOKEN="$(gh auth token --hostname github.com --user jwiegley)" gh issue view
--
-- __The token wrapper is not carried, and cannot be.__ It is shell — a command
-- substitution assigning an environment variable — and "Agentic.Shell" runs an
-- argv with @proc@ and never @sh -c@, which is the rule that makes every
-- placeholder in this module safe. A @gh@ invoked without it reads the same
-- credential from the host's own keychain; a @gh@ that cannot authenticate exits
-- nonzero, and a @text@ ask on a nonzero exit abandons the run — so the failure
-- is loud and names itself, where in the corpus a missing token yields a
-- plausible-looking empty issue.
ghIssueView :: Text -> Party 'IsTool
ghIssueView n =
  tool "gh-issue-view"
    `running` ("gh", ["issue", "view", n, "--json", "number,title,state,labels,body,comments"])

-- ---------------------------------------------------------------------------
-- The linters
-- ---------------------------------------------------------------------------

-- $linters
--
-- One per @## Tool integration@ block in the corpus's reviewer agents, argv for
-- argv, transcribed before nix @983877a2@ deleted those agents; the argv are
-- now this repository's own. The @\<file\>@ of the corpus becomes a real
-- argument list, which is the difference between a wish and a receipt.
--
-- Their one caller today is @dead-code@'s analyzer table
-- ('Workflows.EliminateDeadCode.analyzerTable'), whose current source is
-- @skills\/eliminate-dead-code\/references\/phases.md@ §1.3 and whose haddock
-- says which of these that section names.

-- | /Source (retired):/ @agents\/haskell-reviewer.md@ — @hlint \<file\> --json@.
hlint :: [Text] -> Party 'IsTool
hlint fs = tool "hlint" `running` ("hlint", fs <> ["--json"])

-- | /Source (retired):/ @agents\/bash-reviewer.md@ — @shellcheck -f json \<file\>@.
shellcheck :: [Text] -> Party 'IsTool
shellcheck fs = tool "shellcheck" `running` ("shellcheck", ["-f", "json"] <> fs)

-- | /Source (retired):/ @agents\/python-reviewer.md@ —
-- @ruff check \<file\> --output-format=json@.
ruff :: [Text] -> Party 'IsTool
ruff fs = tool "ruff" `running` ("ruff", ["check"] <> fs <> ["--output-format=json"])

-- | /Source (retired):/ @agents\/python-reviewer.md@ —
-- @mypy \<file\> --no-error-summary@.
mypy :: [Text] -> Party 'IsTool
mypy fs = tool "mypy" `running` ("mypy", fs <> ["--no-error-summary"])

-- | /Source (retired):/ @agents\/rust-reviewer.md@, whose flags are carried verbatim.
clippy :: Party 'IsTool
clippy =
  tool "clippy"
    `running` ( "cargo",
                [ "clippy",
                  "--all-targets",
                  "--all-features",
                  "--",
                  "-D",
                  "warnings",
                  "-W",
                  "clippy::pedantic",
                  "-W",
                  "clippy::unwrap_used"
                ]
              )

-- | /Source (retired):/ @agents\/rust-reviewer.md@ — @cargo audit@.
cargoAudit :: Party 'IsTool
cargoAudit = tool "cargo-audit" `running` ("cargo", ["audit"])

-- | /Source (retired):/ @agents\/cpp-reviewer.md@, whose check list is carried verbatim.
--
-- The reviewer file wrote the check list inside single quotes because it was
-- written for a shell. There is no shell here, so the quotes are gone and the value is
-- one argument — which is what the quotes were for.
clangTidy :: [Text] -> Party 'IsTool
clangTidy fs =
  tool "clang-tidy"
    `running` ( "clang-tidy",
                "--checks=bugprone-*,cppcoreguidelines-*,modernize-*,cert-*,performance-*" : fs
              )

-- | /Source (retired):/ @agents\/cpp-reviewer.md@ —
-- @cppcheck --enable=all --inconclusive \<file\>@.
cppcheck :: [Text] -> Party 'IsTool
cppcheck fs = tool "cppcheck" `running` ("cppcheck", ["--enable=all", "--inconclusive"] <> fs)

-- | /Source (retired):/ @agents\/nix-reviewer.md@ — @statix check \<file\>@.
statix :: [Text] -> Party 'IsTool
statix fs = tool "statix" `running` ("statix", "check" : fs)

-- | /Source (retired):/ @agents\/nix-reviewer.md@ — @deadnix \<file\>@.
deadnix :: [Text] -> Party 'IsTool
deadnix fs = tool "deadnix" `running` ("deadnix", fs)

-- | /Source (retired):/ @agents\/typescript-reviewer.md@ —
-- @tsc --noEmit --pretty \<file-or-project\>@.
tsc :: [Text] -> Party 'IsTool
tsc fs = tool "tsc" `running` ("tsc", ["--noEmit", "--pretty"] <> fs)

-- | /Source (retired):/ @agents\/typescript-reviewer.md@ —
-- @eslint \<file\> --format json@.
eslint :: [Text] -> Party 'IsTool
eslint fs = tool "eslint" `running` ("eslint", fs <> ["--format", "json"])

-- ---------------------------------------------------------------------------
-- The security sweeps
-- ---------------------------------------------------------------------------

-- $sweeps
--
-- /Source (retired):/ @commands\/sec-audit.md@ steps 1–3, whose three regexes
-- were carried byte for byte before nix @b8979411@ deleted that command with no
-- successor; the regexes are now this repository's own. They made three
-- quarters of that command's evidence world-authored, on the one command where
-- a fabricated \"no secrets found\" cost the most. No row calls them today.
--
-- __A note the author of a program using these owes the reader.__ @grep@ exits
-- @1@ for \"no match\", which is an answer and not a failure, and
-- "Agentic.Shell" abandons a @text@ ask on a nonzero exit. So a sweep is asked
-- as a __flag__ (\"did anything match?\") or as a __verdict__ (no match
-- approves), never as text.

-- | @grep -rn -E '(password|secret|token|api_key|private_key|BEGIN (RSA|OPENSSH|PGP))'@
secretsGrep :: [Text] -> Party 'IsTool
secretsGrep fs =
  tool "secrets-grep"
    `running` ( "grep",
                ["-rn", "-E", "(password|secret|token|api_key|private_key|BEGIN (RSA|OPENSSH|PGP))"] <> fs
              )

-- | @grep -rn -E '(eval\\(|exec\\(|system\\(|popen\\(|pickle\\.load|yaml\\.load[^_])'@
dangerousPatternsGrep :: [Text] -> Party 'IsTool
dangerousPatternsGrep fs =
  tool "dangerous-grep"
    `running` ( "grep",
                ["-rn", "-E", "(eval\\(|exec\\(|system\\(|popen\\(|pickle\\.load|yaml\\.load[^_])"] <> fs
              )

-- | @grep -rn -E 'https?:\/\/[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+'@
hardcodedAddressGrep :: [Text] -> Party 'IsTool
hardcodedAddressGrep fs =
  tool "hardcoded-address-grep"
    `running` ("grep", ["-rn", "-E", "https?://[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+"] <> fs)

-- ---------------------------------------------------------------------------
-- The scaffolding a dead-code pass must not leave behind
-- ---------------------------------------------------------------------------

-- | @grep -rn -E 'DCE-BEGIN|DCE-END' .@ — did any marker survive the run?
--
-- /Source:/ @skills\/eliminate-dead-code\/SKILL.md@ operating principle 9
-- (\"markers never escape … must be fully gone before VERIFY reports success\")
-- and @references\/phases.md@ Phase 4 step 1, which spells the same check as
-- @rg --hidden -n 'DCE-BEGIN|DCE-END' && echo \"FAIL: markers remain\"@.
--
-- __Asked as a flag, and that is a deviation worth naming.__ @doc\/design.md@
-- §7.4 row 13 writes this as @containsLine \"DCE-BEGIN\"@, and a
-- @'Agentic.Workflow.matches'@ needs a receipt to read — but @grep@ exits @1@ for
-- \"no match\", which is the /good/ outcome here, and a @text@ ask on a nonzero
-- exit abandons the run. So the sweep is a flag over an exit code, exactly as
-- the @$sweeps@ note above requires: the answer is @yes@ when a marker is still
-- there. Same test, one fewer question, and no arm that fires because a clean
-- tree looked like a failure.
--
-- @-r@ walks the tree the run was given; the corpus's @--hidden@ has no @grep@
-- spelling and the markers it looks for are in source files, not dotfiles.
dceMarkers :: Party 'IsTool
dceMarkers =
  tool "dce-markers" `running` ("grep", ["-rn", "-E", "DCE-BEGIN|DCE-END", "."])

-- ---------------------------------------------------------------------------
-- The comment-audit extractor
-- ---------------------------------------------------------------------------

-- $extractor
--
-- /Source:/ @skills\/comment-audit\/SKILL.md@ steps 2, 3 and 6, whose four
-- invocations of @scripts\/inventory_comments.py@ — @inventory@,
-- @pending --limit@, @show \<id\>@ and @update --id@ — are the corpus's most
-- textbook receipt party: a program that already exists, already prints a fixed
-- shape, and is already told to a model as a command to remember.
--
-- __The script's path is an input, and it has to be.__ The corpus resolves it as
-- @$SKILL/scripts/inventory_comments.py@, where @$SKILL@ is \"this skill's own
-- directory -- the same directory this SKILL.md was loaded from\" — a fact the
-- reading agent is asked to remember. The authoritative copy of that file lives
-- under @~\/src\/nix\/config\/ai@, which __no party in this tree may point at__,
-- so the path arrives as a program input naming wherever the harness installed
-- it. An operator's path is not a party this module aims (see @$files@), and
-- @wf plan --raw@ prints the argv, so which script a run used is visible before
-- it runs.
--
-- @show \<id\>@ is deliberately __absent__: its argument is an id that exists
-- only inside the @pending@ receipt, and a receipt can never become an argv —
-- the argv is part of the printed program, which is what makes it
-- program-authored. "Workflows.CommentAudit" reads the batch through the acting
-- agent instead, and its header says so.

-- | @python3 SCRIPT inventory [--diff-base BASE]@ — build or refresh the
-- manifest, and print the denominator.
--
-- The flag list is the caller's, computed in Haskell from the run's inputs:
-- whole-project mode is the empty list and pull-request mode is
-- @[\"--diff-base\", base]@. The receipt's own lines carry @files scanned@,
-- @files skipped@, @comments found@ and @pending@, which is the reconciliation
-- denominator the skill's step 6 demands and the corpus asks a reader to compare
-- by eye.
commentsInventory :: Text -> [Text] -> Party 'IsTool
commentsInventory script flags =
  tool "comments-inventory" `running` ("python3", [script, "inventory"] <> flags)

-- | @python3 SCRIPT pending --limit N@ — the next batch, one @id path:lines
-- [form]@ line each.
--
-- /Source:/ step 3's loop. The @10-15 comments per file@ batch size is the
-- corpus's context-budget workaround; here it is this argument, and the number of
-- batches is the number of rounds the program is written with, which
-- @'Agentic.Plan.costSummary'@ prices.
commentsPending :: Text -> Int -> Party 'IsTool
commentsPending script limit =
  tool "comments-pending"
    `running` ("python3", [script, "pending", "--limit", T.pack (show limit)])

-- | @python3 SCRIPT stats@ — the counts, and the completion sentence.
--
-- /Source:/ step 6's completion gate. The script's last line is either
-- @AUDIT INCOMPLETE: \<n\> comment(s) still pending.@ or
-- @EXTRACTED INVENTORY COMPLETE: every extracted entry has a verdict.@ followed
-- by @File\/comment denominator reconciliation is still required.@ — which is
-- the gate's two conjuncts, printed by the tool itself, one decidable for
-- nothing and one that is not. See 'Workflows.Deciders.auditIncomplete'.
commentsStats :: Text -> Party 'IsTool
commentsStats script =
  tool "comments-stats" `running` ("python3", [script, "stats"])

-- ---------------------------------------------------------------------------
-- The NixOS host
-- ---------------------------------------------------------------------------

-- | @.\/build build@ — a managed NixOS host's own build driver, at the one mode
-- of it that builds without activating.
--
-- /Source:/ @skills\/nixos\/SKILL.md@: \"on a managed NixOS host, run builds and
-- switches through the host's build driver from @\/etc\/nixos@, for example
-- @cd \/etc\/nixos && .\/build switch@ … the driver owns the @.nixos-build@
-- lock; never create, remove, or seize that path manually. If the driver cannot
-- acquire its lock, report its error and stop\", and \"a switch or any other
-- activation, local or remote, runs only with the user's explicit approval. Fix
-- and build first, ask before activating\".
--
-- __Four things this argv makes structural.__
--
--   * __The subcommand is a literal, and it is @build@.__ The skill's own
--     example is @switch@, which activates; the driver's own default, with no
--     subcommand at all, is also @switch@. So the mode is never left to the
--     driver and never chosen by an input: there is no binding in this module
--     whose argv can activate a configuration, and the activation the skill
--     reserves for the owner's approval is one this tree cannot perform.
--   * __The @cd@ is gone, because a @cd@ is shell.__ "Agentic.Shell" runs an
--     argv with @proc@ in the run's own working directory, so the skill's
--     @cd \/etc\/nixos &&@ becomes a requirement on where the run is started —
--     and @wf plan --raw@ prints @.\/build build@, so a reader can see which
--     directory the receipt is about. A relative @.\/build@ rather than an
--     absolute path is deliberate: the driver is the /host's/, and hard-coding
--     one machine's layout into this repository would make the argv a lie on the
--     next one.
--   * __The lock cannot be seized by this tree, because nothing here can seize
--     it.__ There is no @rm@ and no @touch@ in this module, so \"never create,
--     remove, or seize that path\" is not a rule a run is trusted with; it is a
--     command that does not exist. What the driver does with its own lock is
--     the driver's.
--   * __No flags, and no VPS form.__ The skill forbids evaluating or compiling
--     the configuration locally on VPS, so no run builds there at all:
--     'Workflows.Nix.hostDriver' answers 'Nothing' for that host, and the rows
--     that would have built refuse before their program exists.
nixosBuild :: Party 'IsTool
nixosBuild = tool "nixos-build" `running` ("./build", ["build"])

-- | @.\/build system@ — a nix-darwin checkout's own build driver.
--
-- /Source:/ @skills\/nixos\/SKILL.md@'s last bullet: \"when the user reports
-- that @.\/build system@ fails on Hera or Clio: it builds the nix-darwin system
-- from the checkout the user is working in, without activating it. Diagnose
-- from the first real error in the build log, fix the cause in that checkout
-- only, and rebuild.\"
--
-- __A second binding and not a parameter of 'nixosBuild', deliberately.__ The
-- two drivers share a file name and nothing else: the nix-darwin one knows the
-- modes @system@, @pkg@, @emacs@, @python@ and @haskell@ and refuses @build@ with
-- a usage error, and the NixOS one does not know @system@ and would read it as
-- an extra argument to its default, which is @switch@. So which of the two a run
-- names is decided in Haskell from the @host@ input
-- ('Workflows.Nix.hostKind'), only an explicit @hera@ or @clio@ selects this
-- one, and the two printed party names — @darwin-build@ against
-- @nixos-build@ — say which a plan chose.
darwinBuild :: Party 'IsTool
darwinBuild = tool "darwin-build" `running` ("./build", ["system"])

-- | @systemctl status UNIT@ — is the unit up? Nonzero when it is not.
--
-- /Source:/ @skills\/install-service\/SKILL.md@ item 10 (\"test to ensure the
-- newly installed service is working before you finish your work\"). In the
-- skill that test is a thing an agent is told to do at the end; here it is an
-- exit code, so it is asked as a flag and never as text.
systemctlStatus :: Text -> Party 'IsTool
systemctlStatus unit = tool "systemctl" `running` ("systemctl", ["status", unit])

-- | @curl -fsS -m 10 URL@ — does the service answer over HTTPS? Nonzero when it
-- does not.
--
-- /Source:/ @skills\/install-service\/SKILL.md@ items 2 and 10: an nginx
-- virtual host with a TLS certificate, and a test that the service works. @-f@
-- makes an HTTP error status a nonzero exit, which is what turns \"test it
-- works\" into a flag; @-m 10@ is what keeps a hung host from becoming a hung
-- run, and a timeout is a __gap__ rather than a @no@ — the distinction
-- "Agentic.Shell"'s answer table makes and prose cannot.
httpHealth :: Text -> Party 'IsTool
httpHealth url = tool "http-health" `running` ("curl", ["-fsS", "-m", "10", url])

-- ---------------------------------------------------------------------------
-- The file an operator names
-- ---------------------------------------------------------------------------

-- $files
--
-- One argv whose /argument/ is a program input rather than a literal, which is
-- the one shape in this module that deserves a sentence of its own.
--
-- The retired @commands\/process-checklist.md@ and @commands\/meeting-notes.md@
-- both opened with @$ARGUMENTS@ naming a __file__, and in the corpus that file
-- was opened by whatever agent read the command. Here it is opened by @proc@, in the run's own
-- working directory, and what comes back is bytes. The path is an input and
-- therefore the operator's; the /command/ is the program's, and neither of these
-- writes anything.
--
-- The read-only rule is unaffected. It says no party in this tree __points at__
-- @~\/src\/nix\/config\/ai@, and none does: a path an operator types is not a
-- party this module aims, exactly as @'gitDiff'@'s revisions are not.

-- | @cat PATH@ — a file the operator named, as bytes.
--
-- /Source (retired):/ @commands\/process-checklist.md@ (\"a Markdown checklist
-- of tasks in: $ARGUMENTS\"; deleted in nix @b8979411@) and
-- @commands\/meeting-notes.md@ (\"the notes can be found in the file
-- $ARGUMENTS\"; a skill from nix @9d654160@ until @983877a2@ deleted it). The
-- binding outlived both; its callers today are @comments@, the @account@ rows
-- and the prose dial.
--
-- Safe to ask at @text@, and the failure is the useful one: @cat@ exits @0@ with
-- the contents and nonzero only when the file is missing or unreadable, and
-- "Agentic.Shell" abandons a @text@ ask on a nonzero exit — so a run pointed at
-- a file that is not there ends saying so, rather than analysing the empty
-- string.
fileContents :: Text -> Party 'IsTool
fileContents path = tool "file" `running` ("cat", [path])

-- | @tail -n +1 PATH…@ — several files the operator named, whole, each under a
-- @==> PATH \<==@ header @tail@ itself writes.
--
-- /Source:/ @skills\/fix-transcript\/SKILL.md@'s Markdown copy, which is a
-- second file holding the same cleaned text: the fidelity check reads the
-- source and the copy together, and needs to know which bytes are which. @cat@
-- would join them with no boundary; @tail@ given more than one file prints the
-- whole of each (@-n +1@ is \"from line one\") under a header naming it, so the
-- boundary is world-authored rather than a label a model wrote.
--
-- Read-only, and it fails the way 'fileContents' fails: a missing file is a
-- nonzero exit, which abandons a @text@ ask rather than reporting on nothing.
filesHeaded :: [Text] -> Party 'IsTool
filesHeaded paths = tool "files" `running` ("tail", ["-n", "+1"] <> paths)

-- | @ls -1 PATH@ — one name per line, which is the shape a decider can test.
--
-- /Source (retired):/ @commands\/initialize.md@'s \"if there's already a
-- @CLAUDE.md@, suggest improvements to it\" (deleted in nix @b8979411@), a
-- question about a directory that the corpus left to whichever agent read the
-- command. The observations drain, which @doc\/design.md@ §7.2 row 37 settled
-- with an @ls@, reads 'mdFilesIn' instead (see there for why). This binding's
-- caller today is @dead-code@, whose analyzer receipts open
-- with a listing of the tree's top level
-- ('Workflows.EliminateDeadCode.analyzers').
--
-- @-1@ keeps the receipt one name per line whatever @ls@ is writing to, which
-- is the shape @'Agentic.Workflow.matches'@ at @'Agentic.Workflow.ContainsLine'@
-- (exact line equality) can test.
--
-- Safe to ask at @text@ for @'fileContents'@'s reason and with the same useful
-- failure: @ls@ exits @0@ on a directory that is there, including an empty one,
-- and nonzero on one that is not — so a run pointed at a directory that does not
-- exist ends saying so rather than draining nothing and reporting success.
lsPath :: Text -> Party 'IsTool
lsPath path = tool "ls" `running` ("ls", ["-1", path])

-- | @find DIR -maxdepth 1 -type f -name '*.md' -not -name '.*'@ — one path per
-- line, and no line at all when the directory is drained.
--
-- /Source:/ @skills\/wiggum\/resources\/partner-review.md@, the consumer
-- role's @**Scope.**@ (successor of @commands\/partner-cleanup.md@'s): \"only
-- process regular,
-- non-hidden @*.md@ files directly inside the observations directory; ignore
-- temp files, dotfiles, and nested directories\". Four clauses, four flags:
-- @-type f@, @-name '*.md'@, @-not -name '.*'@, @-maxdepth 1@.
--
-- __@find@ where @doc\/design.md@ §7.2 row 37 says @ls@__, and the reason is the
-- decider. That row reads \"settled by an @ls@ receipt read by a decider\", and
-- @'Agentic.Workflow.AnyLineStartsWith'@ tests a line's /prefix/: @ls -1@ yields
-- bare names whose prefix is an ISO timestamp, so the needle would have to be a
-- date. @find@ prints each hit under the directory it was given, so the needle
-- is the directory — which is a program input, exactly as
-- @'Workflows.Git.Commit.treeNeedle'@'s is. See
-- 'Workflows.Deciders.observationsPending'.
--
-- The four filters are also what makes the receipt honest about the same file's
-- @**Atomic write requirement.**@: a half-written observation lives at
-- @.\<stamp\>.md.tmp.\<pid\>@, which @-not -name '.*'@ excludes, so a drain loop
-- cannot pick up a file the reviewing half is still writing.
mdFilesIn :: Text -> Party 'IsTool
mdFilesIn dir =
  tool "observations"
    `running` ("find", [dir, "-maxdepth", "1", "-type", "f", "-name", "*.md", "-not", "-name", ".*"])

-- | @test -f PATH@ — asked as a __flag__, because that is what an exit code is.
--
-- /Source:/ @skills\/fix\/SKILL.md@'s @# If present, change confirmation tests into
-- regression tests@ section, whose whole condition is whether
-- @test\/todo\/\<ISSUE-NUMBER\>.test@ exists.
--
-- __The same argv as 'consentFile', and deliberately a second binding.__ A
-- consent gate is a file the program is /forbidden/ to create and whose only way
-- through is a human; this is an ordinary question about the tree. The two party
-- names differ in the printed program — @consent@ against @file-present@ — and
-- that is the point: a reader of @wf plan --raw@ can tell which of the two a
-- @test -f@ is, and one binding serving both meanings would make that
-- undecidable.
filePresent :: Text -> Party 'IsTool
filePresent path = tool "file-present" `running` ("test", ["-f", path])

-- ---------------------------------------------------------------------------
-- The experiment an operator authors
-- ---------------------------------------------------------------------------

-- $experiment
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@, whose fixed protocol names an
-- \"evaluation command: the exact command, data, settings, and metric
-- extraction method\", \"mutable files: the small, reviewable set of paths that
-- may change\" and \"outputs: an approved directory … separate from files
-- reverted between experiments\". Twelve argv, every one built in Haskell from the
-- run's inputs or from a literal in "Workflows.Autoresearch", before the
-- 'Agentic.Builder.Program' exists — so @wf plan autoresearch --raw@ prints each
-- of them, and a command that changed is a program that changed.
--
-- __Six of them write, and each write is bounded by its argv.__ The
-- restore, the clean and the stage take the operator's declared mutable paths
-- as their whole pathspec after @--@, so none of them can reach a path outside
-- that set; 'makeDirectory', 'scoreTaken' and 'gitDiffSaved' write only under
-- the run's own output directory. None of the twelve is an @rm@, a @reset@, a
-- branch @checkout@, a commit or a push: the skill's \"never reset or switch
-- the user's working tree … or rewrite history to discard an experiment\" is
-- an absence, not a rule.

-- | __The evaluation command, as the operator typed it: the one argv in this
-- tree whose program name is a program input.__
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@, @## Inputs and fixed protocol@:
-- \"Evaluation command: the exact command, data, settings, and metric
-- extraction method\", which the skill calls \"the human's experiment contract\"
-- and requires to be \"fixed for all comparisons\".
--
-- __This is a widening of this module, and it is stated here so it can be
-- reviewed as one.__ Every other argv above names its program in this file; the
-- nearest precedent ('commentsInventory') lets an input name a /script/ under
-- a program this file chose. Here the operator
-- chooses the program too, because what decides an experiment is the
-- repository's own evaluator and nothing this tree could name in advance.
--
-- __Why it is acceptable: the argv is operator-authored and can never be
-- model-authored.__ The text arrives through @--input-arg@ or @--input-file@,
-- typed by the person invoking the run, and is split here — on whitespace, in
-- ordinary Haskell, before the 'Agentic.Builder.Program' exists. No receipt and
-- no answer can reach it: an argv is part of the printed program and a handle
-- never becomes one, so the experimenting model can change what the evaluation
-- /measures/ only by editing a mutable file, which is the experiment, and never
-- what is /run/. There is no shell: "Agentic.Shell" runs @proc@, so quoting,
-- pipes, redirects and @$VAR@ mean nothing — a command that needs them is a
-- script the operator commits and names here. The words of the question reach
-- the command's standard input as data, exactly as everywhere else in this
-- module. And the read-only rule is unchanged: a program an operator names is
-- not a party this module aims, as an operator's path in 'fileContents' is not.
--
-- __Total on @\"\"@ (house rule 6).__ An empty command is @false@: a fixed,
-- harmless argv that exits 1, so the run's baseline gate fails for a reason
-- the world gives rather than an evaluation being invented, and nothing after the
-- baseline is reached. @true@ was considered and refused: it would pass the
-- baseline and let a run compare candidates against no evaluator at all, which
-- is the one thing the skill says to stop for (\"if the project lacks a usable
-- evaluator or repeatable score, stop and resolve that setup first\").
operatorCommand :: Text -> Party 'IsTool
operatorCommand t = case T.words t of
  [] -> tool "evaluate" `running` ("false", [])
  (cmd : args) -> tool "evaluate" `running` (cmd, args)

-- | @awk PROGRAM PATH@ — the question's words, then the score file's bytes, or
-- the line @SCORE NOT WRITTEN@ when the file is missing, empty or blank, and
-- then the file overwritten with @SCORE NOT WRITTEN@; exit 0 whether or not the
-- file was there.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@, @## Experiment loop@ step 6:
-- \"parse the real metric from saved output. A missing, non-finite, or otherwise
-- invalid score is a failed run, never an improvement.\"
--
-- __Why a score is read from a file and not from the evaluation's own output.__
-- An evaluation is a gate, asked as a __flag__ so that its exit code decides;
-- a flag carries no output. Asked at __text__ instead, a nonzero exit abandons
-- the run (the answer table in "Agentic.Shell") and leaves a failed candidate's
-- edits standing, unreverted — the outcome the skill most wants avoided. So the
-- evaluation writes its score to a file and this reads it.
--
-- __Why @awk@ and not @cat@.__ @cat@ of a missing file exits nonzero, and at
-- text that is the same abandoned run. This never fails: @getline@ from a file
-- that is not there reads nothing. A missing, empty or blank score therefore
-- reaches the judge as the line @SCORE NOT WRITTEN@, which its brief rules a
-- failed run.
--
-- __Why the words come first.__ The receipt is the evidence so far followed by
-- the new score, so one bind carries both — which is what lets the experiment
-- block in "Workflows.Autoresearch" thread a single handle from the baseline to
-- the judge. Every byte in it is the world's: the words are earlier receipts
-- spliced by the program, and the score is the file.
--
-- __Why the file is overwritten after it is read.__ A score the evaluation did
-- not write must not be read as one it did. Once read, the file holds the marker
-- until the next evaluation overwrites it, so a stale score from the previous
-- run, or one the experimenting turn wrote by hand, cannot be read as this run's.
-- Its one caller passes the run's own path (@.autoresearch\/score@), fixed in
-- Haskell, so the one file this argv writes is a file the run owns.
scoreTaken :: Text -> Party 'IsTool
scoreTaken path = tool "score" `running` ("awk", [readThenMark, path])
  where
    readThenMark =
      "BEGIN { while ((getline line < \"/dev/stdin\") > 0) print line; "
        <> "n = 0; while ((getline line < ARGV[1]) > 0) { print line; if (line ~ /[^ \t]/) n++ } close(ARGV[1]); "
        -- An evaluation that truncated the score file wrote no score either:
        -- say so in the receipt, or its last line would be whatever came on
        -- standard input.
        <> "if (n == 0) print \"SCORE NOT WRITTEN\"; "
        <> "print \"SCORE NOT WRITTEN\" > ARGV[1]; exit 0 }"

-- | @cat@ with no arguments — the question's words, echoed: two receipts bound
-- as one.
--
-- A program has no free way to join two handles into one: a splice puts them
-- into a /question/, and only an answer is bound. This is the answer that adds
-- nothing. The words are spliced receipts and @cat@ returns them byte for byte,
-- so the joined handle is exactly as world-authored as its parts. One tool
-- question each time, priced like any other, and no model.
collate :: Party 'IsTool
collate = tool "collate" `running` ("cat", [])

-- | @mkdir -p DIR@ — the run's output directory, before anything writes into it.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@'s \"Outputs: an approved directory
-- for logs, results, patches, and reproduction instructions, separate from files
-- reverted between experiments\". 'gitDiffSaved' and 'scoreTaken' write into it
-- and neither creates a directory, so it exists first.
makeDirectory :: Text -> Party 'IsTool
makeDirectory dir = tool "make-directory" `running` ("mkdir", ["-p", dir])

-- | @git status --porcelain --untracked-files=all -- ':\/' ':(exclude)P'…@ —
-- every change in the __whole repository__ outside the given paths, as bytes;
-- nothing at all when there is none.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@'s Scope gate: \"only approved
-- mutable files changed; protected files and protocol remain intact\".
--
-- Read by 'Workflows.Deciders.treeDirty', whose needles are the porcelain
-- format's whole alphabet, so \"anything outside the declared set changed\" is
-- decided for nothing. @--untracked-files=all@ lists each new file rather than
-- its directory, so an excluded directory cannot hide a new file beside it.
-- Ignored files are invisible to @git status@ and therefore to this receipt;
-- "Workflows.Autoresearch"' help says so.
--
-- __Why @:\/@ and not @.@.__ @.@ is the directory the run was started in, so
-- a run started below the top of the checkout could not see an edit anywhere
-- else in it. @:\/@ is git's top-level magic: the whole working tree, from any
-- subdirectory. The excludes keep plain @:(exclude)@ magic, which is relative
-- to the current directory exactly as the mutable paths and the output
-- directory are (the restore, the clean and the stage below read them the same
-- way). Tested in a scratch repository from a subdirectory: an edit at the top
-- level is listed, an edit to the excluded path is not, and a file at the top
-- level with the same name as an excluded one is still listed.
gitStatusOutside :: [Text] -> Party 'IsTool
gitStatusOutside ps =
  tool "git-status-outside"
    `running` ( "git",
                ["status", "--porcelain", "--untracked-files=all", "--", ":/"]
                  <> map (":(exclude)" <>) ps
              )

-- | @git ls-files --error-unmatch -- P…@ — exits nonzero unless every path
-- matches a tracked file. Asked as a flag.
--
-- The restore below takes the same pathspec, and @git restore@ refuses a path
-- the index does not know — which, at a receipt, would abandon the run with a
-- candidate's edits still standing. So the paths are proved restorable before
-- the baseline, where refusing costs nothing.
gitTracked :: [Text] -> Party 'IsTool
gitTracked ps = tool "git-tracked" `running` ("git", ["ls-files", "--error-unmatch", "--"] <> ps)

-- | @git add -A -- P…@ — a kept candidate becomes the verified best, in the
-- index.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@ step 9: \"Keep an accepted
-- candidate as the new best\", and @## Isolation and permissions@, which asks
-- for \"a recoverable patch against the identified starting version\" and
-- forbids rewriting history. The index is that patch: @git diff --cached@ shows
-- it, and nothing is committed.
gitStagePaths :: [Text] -> Party 'IsTool
gitStagePaths ps = tool "git-stage-paths" `running` ("git", ["add", "-A", "--"] <> ps)

-- | @git restore --worktree -- P…@ — the declared paths put back to the
-- verified best, which is the index.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@ step 9: \"remove only that
-- candidate's changes and restore the previous verified best\". The source is
-- the index and not @HEAD@, so a kept experiment survives the revert of the
-- next one.
gitRestorePaths :: [Text] -> Party 'IsTool
gitRestorePaths ps = tool "git-restore-paths" `running` ("git", ["restore", "--worktree", "--"] <> ps)

-- | @git clean -fdq -- P…@ — the untracked files a candidate created under the
-- declared paths, removed.
--
-- __The one destructive argv in this module, and it is scoped twice.__ Its
-- pathspec is the declared mutable set, and the run that uses it started from a
-- tree with nothing untracked outside its output directory (its first gate), so
-- the only untracked files under those paths are the run's own. Ignored files
-- are kept: there is no @-x@. The paths are refused in Haskell, before the
-- program exists, when one could make this argv reach further than the
-- operator meant: the whole tree (@.@, the root, an empty path), a @..@
-- segment, an absolute path, pathspec magic or a glob, or the run's own output
-- directory — whose saved patches a clean over it would delete. See
-- "Workflows.Autoresearch"'s @mutablePath@.
gitCleanPaths :: [Text] -> Party 'IsTool
gitCleanPaths ps = tool "git-clean-paths" `running` ("git", ["clean", "-fdq", "--"] <> ps)

-- | @git diff --output=FILE -- P…@ — a candidate's patch against the verified
-- best, written to a file by @git@ itself.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@ step 9: \"Preserve the candidate
-- patch and all failure or rejection evidence in the output directory.\" Taken
-- before the restore, so the patch survives the revert, and written by the
-- command rather than transcribed by a model. Untracked files are not in a
-- @git diff@; the record says so.
gitDiffSaved :: Text -> [Text] -> Party 'IsTool
gitDiffSaved file ps = tool "git-diff-saved" `running` ("git", ["diff", "--output=" <> file, "--"] <> ps)

-- | @git diff -- P…@ — a candidate's change against the verified best, over the
-- declared mutable paths only, as a receipt.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@ @## Experiment loop@ step 4:
-- \"Confirm the diff changes only the intended variable and leaves the fixed
-- protocol intact.\" The same pathspec as 'gitDiffSaved', so the judge reads
-- the bytes the preserved patch holds. Read-only; new untracked files are not
-- in a @git diff@, and the brief that introduces it says so.
gitDiffPaths :: [Text] -> Party 'IsTool
gitDiffPaths ps = tool "git-diff-paths" `running` ("git", ["diff", "--"] <> ps)

-- | @false@ — the gate of an experiment contract that is missing a field.
--
-- /Source:/ @skills\/autoresearch\/SKILL.md@: \"Ask a focused question when
-- a missing field affects safe execution or comparability\" and \"if the
-- project lacks a usable evaluator or repeatable score, stop and resolve that
-- setup first\". Which fields are missing is decided in Haskell before the
-- program exists; this is the argv a run with one missing gets in place of
-- 'gitTracked', so the world says no for nothing and the run stops before it
-- writes anything. It is a separate party rather than an empty
-- 'operatorCommand' so that @wf plan --raw@ names it for what it is. Asked as a
-- flag, it is answered @yes@ by a @--scripted@ run like every flag, which is
-- what keeps the all-empty rehearsal walking the loop the gate prices.
contractUnmet :: Party 'IsTool
contractUnmet = tool "contract-unmet" `running` ("false", [])

-- ---------------------------------------------------------------------------
-- The gates
-- ---------------------------------------------------------------------------

-- | @nix flake check@ — the owner's own green gate.
--
-- /Source:/ @skills\/productize\/SKILL.md@ (\"Ensure that @nix flake check@
-- builds and runs all of the checks specified in this list\"), which names it as
-- the one command every other check is gathered under.
nixFlakeCheck :: Party 'IsTool
nixFlakeCheck = tool "green" `running` ("nix", ["flake", "check"])

-- | @make test@ — the gate for a tree that has one.
makeTest :: Party 'IsTool
makeTest = tool "green" `running` ("make", ["test"])

-- ---------------------------------------------------------------------------
-- Taskmaster workflow support
-- ---------------------------------------------------------------------------

-- | Validate one model-produced Taskmaster stage as a verdict.
taskmasterReview :: Text -> Party 'IsTool
taskmasterReview schema =
  tool ("taskmaster-" <> schema <> "-schema")
    `running` ("wf-taskmaster-stage", ["review", schema])

-- | Validate and canonicalize one Taskmaster stage as text.
taskmasterCanonical :: Text -> Party 'IsTool
taskmasterCanonical schema =
  tool ("taskmaster-" <> schema <> "-canonical")
    `running` ("wf-taskmaster-stage", ["canonical", schema])

-- | Render the final report from the manifest and validated stage values.
taskmasterRenderer :: Party 'IsTool
taskmasterRenderer =
  tool "taskmaster-report-renderer" `running` ("wf-taskmaster-stage", ["render"])

-- | Write the complete report in the run's working directory.
taskmasterWriteReport :: Party 'IsTool
taskmasterWriteReport =
  tool "taskmaster-write-report"
    `running` ("tee", ["taskmaster-agent-cat-framework.md"])

-- | Write the compact exhausted-stage marker in the run's working directory.
taskmasterWriteIncomplete :: Text -> Party 'IsTool
taskmasterWriteIncomplete stage =
  tool ("taskmaster-" <> stage <> "-incomplete")
    `running` ("tee", ["taskmaster-framework-incomplete.json"])

-- | Deterministic translation I/O and validation. The command never calls a model.
translationStage :: Text -> [Text] -> Party 'IsTool
translationStage stage arguments =
  tool ("translate-en-" <> T.intercalate "-" (stage : arguments))
    `running` ("wf-translate-stage", stage : arguments)

-- ---------------------------------------------------------------------------
-- The consent file
-- ---------------------------------------------------------------------------

-- | @test -f PATH@ — a gate the run itself cannot pass.
--
-- /Source:/ @skills\/install-service\/SKILL.md@'s rule that the owner creates
-- what is his (\"ask me before you create any new SOPS secret or Web SSL
-- certificate, at whichever step the need arises\"), and Isaac's @stack-prs@
-- consent file — the same construct twice: a go-ahead only a person can give.
--
-- __A person's question is not a real gate when unattended__: a scripted run
-- answers a flag @yes@, and a live run reaches whoever is watching — or nobody.
-- A file the program is forbidden to create is a gate whose only way through is
-- a human, and the workflow can be run unattended without that fact being
-- silently lost. Nothing in this tree writes it.
consentFile :: Text -> Party 'IsTool
consentFile path = tool "consent" `running` ("test", ["-f", path])
