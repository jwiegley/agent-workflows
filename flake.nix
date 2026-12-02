{
  description = "agent-workflows — John's AI skills and this repository's own rows as priced agent-cat programs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    flake-utils.url = "github:numtide/flake-utils";

    # Read agent-cat source directly: root hosts its one Cabal package. Pinning
    # source makes `nix build` reproducible; `cabal.project` keeps local
    # iteration fast.
    agent-cat = {
      url = "github:jwiegley/agent-cat/8349c0781d99b0e323cbd96f18e71d4cd9685019";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      agent-cat,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };

        # Everything `nix build` should not have to look at: build products, the
        # direnv cache, the `result` symlinks (which are DANGLING until
        # something has been built, and a dangling symlink in a source tree is
        # an evaluation error rather than a slow copy).
        src = pkgs.lib.cleanSourceWith {
          src = ./.;
          filter =
            path: type:
            let
              base = baseNameOf (toString path);
            in
            !(builtins.elem base [
              "dist-newstyle"
              ".direnv"
              "result"
              ".git"
            ])
            && !(pkgs.lib.hasPrefix "result-" base);
        };

        # Evaluating this flake builds nothing: the Haskell packages come from
        # the cabal2nix expressions checked in under nix/, not from
        # callCabal2nix or callHackageDirect. See nix/expressions.nix.
        ghcPackages = pkgs.haskell.packages.ghc910;
        expressions = import ./nix/expressions.nix {
          inherit pkgs;
          inherit (ghcPackages) ghc;
        };

        # agent-cat exposes one public Cabal package from its repository root.
        # Its overrides ask for Hackage releases through callHackageDirect,
        # which the first extension serves from nix/hackage.
        hs = (ghcPackages.extend expressions.hackageExtension).extend (
          final: prev:
          (import "${agent-cat}/nix/haskell-overrides.nix") pkgs final prev
          // {
            agentic = pkgs.haskell.lib.overrideCabal (expressions.call final "agentic" agent-cat { }) (old: {
              # The workflow executable needs unprofiled libraries/tests, not development checkers.
              buildTarget = "lib:agentic lib:examples lib:bisim-support lib:verification";
              buildFlags = (old.buildFlags or [ ]) ++ [
                "test:engine-api-test"
                "test:engine-decisions-test"
                "test:runtime-contract-test"
                "test:tui-model-test"
              ];
              enableLibraryProfiling = false;
            });
            agent-workflows = pkgs.haskell.lib.overrideCabal (expressions.call final "agent-workflows" src {
              agentic = final.agentic;
            }) (old: {
              enableLibraryProfiling = false;
              testToolDepends = (old.testToolDepends or [ ]) ++ [ pkgs.python3 ];
              # tools/* start with `#!/usr/bin/env python3` or `bash`, and the
              # Linux build sandbox has no /usr/bin/env, so translate-en-flow
              # cannot spawn tools/wf-translate-stage (posix_spawnp ENOENT).
              # Darwin has /usr/bin/env, which is why it passes on Hera.
              preCheck = (old.preCheck or "") + ''
                patchShebangs --build tools
              '';
            });
          }
        );

        workflowExe = hs.agent-workflows;
        taskmasterStage = pkgs.writeShellScriptBin "wf-taskmaster-stage" ''
          exec ${pkgs.python3}/bin/python3 ${src}/tools/wf-taskmaster-stage "$@"
        '';
        translationStage = pkgs.writeShellScriptBin "wf-translate-stage" ''
          exec ${pkgs.python3}/bin/python3 ${src}/tools/wf-translate-stage "$@"
        '';
        consultRuntime = pkgs.runCommand "wf-consult-runtime" { nativeBuildInputs = [ pkgs.python3 ]; } ''
          root="$out/libexec/wf-consult"
          mkdir -p "$out/bin" "$root/tools" "$root/test/fixtures"
          cp ${./tools/wf-council-batch} "$root/tools/wf-council-batch"
          cp ${./tools/wf-council-aggregate} "$root/tools/wf-council-aggregate"
          cp ${./tools/council_receipts.py} "$root/tools/council_receipts.py"
          cp ${./tools/scoped_council.py} "$root/tools/scoped_council.py"
          cp ${./test/fixtures/council-acp.py} "$root/test/fixtures/council-acp.py"
          chmod +x "$root"/tools/wf-council-* "$root/test/fixtures/council-acp.py"
          patchShebangs --build "$root"
          ln -s "$root/tools/wf-council-batch" "$out/bin/wf-council-batch"
        '';
      in
      {
        packages.default = pkgs.symlinkJoin {
          name = "agent-workflows";
          paths = [
            workflowExe
            taskmasterStage
            translationStage
            consultRuntime
          ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram "$out/bin/wf" --prefix PATH : "${taskmasterStage}/bin:${translationStage}/bin"
          '';
        };
        packages.agent-workflows = self.packages.${system}.default;

        # What tools/update-nix-expressions copies into nix/.
        packages.nix-expressions = expressions.regenerated hs {
          agentic = agent-cat;
          agent-workflows = src;
        };

        # `cabal build`, `cabal run wf`, `./ci/workflows.sh`.
        #
        # `agentic` supplies agent-cat dependencies while Cabal resolves its
        # sibling working-tree copy from `cabal.project`.
        devShells.default = hs.shellFor {
          packages = p: [
            p.agent-workflows
            p.agentic
          ];
          nativeBuildInputs = [
            pkgs.cabal-install
            pkgs.emacs
            pkgs.python3
            pkgs.openssh
            pkgs.haskell-language-server
            pkgs.pkg-config
          ];
          WF_CONTROL_ADAPTERS = "${agent-cat}/engine/acp/test";
          buildInputs = [ pkgs.zlib ];
        };
      }
    );
}
