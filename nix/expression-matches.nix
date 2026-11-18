# True when the checked-in cabal2nix expression `checked` says what the
# freshly generated one says, and builds from its src argument. Used by the
# checks of nix/expressions.nix; evaluated with nix-instantiate, so it takes
# Nixpkgs' lib alone.
{
  lib,
  checked,
  # The checked file's path in the repository; checked itself is a store path.
  checkedPath,
  generated,
}:
let
  apply =
    path: mkDerivation:
    let
      recipe = import path;
      arguments = builtins.functionArgs recipe;
    in
    recipe (
      builtins.mapAttrs (name: _: name) arguments
      // builtins.intersectAttrs arguments { inherit lib mkDerivation; }
    );
  # cabal2nix writes the store path it was given as src; the checked-in file
  # takes src as an argument instead.
  metadata = path: apply path (attrs: builtins.removeAttrs attrs [ "src" ]);
  checkedSource = apply checked (attrs: attrs.src or null);
in
assert lib.assertMsg (checkedSource == "src") ''
  ${checkedPath} does not build from its src argument. Run tools/update-nix-expressions.
'';
assert lib.assertMsg (metadata checked == metadata generated) ''
  ${checkedPath} differs from the cabal2nix output of its source. Run tools/update-nix-expressions.
'';
true
