{
  config,
  inputs,
  lib,
  ...
}:
let
  username = config.flake.username;
in
{
  flake.modules.darwin.homebrew =
    { config, ... }:
    {
      nix-homebrew = {
        enable = true;
        enableRosetta = false;
        mutableTaps = false;
        user = username;
        taps = {
          "homebrew/homebrew-core" = inputs.homebrew-core;
          "homebrew/homebrew-cask" = inputs.homebrew-cask;
          "BarutSRB/homebrew-tap" = inputs.homebrew-barutsrb-tap;
          "abue-ammar/homebrew-tinycast" = inputs.homebrew-tinycast-tap;
          # Pine taps as `pmndre/pine`, but Homebrew always stores a tap
          # under `homebrew-<name>`, so the directory must carry the prefix.
          "pmndre/homebrew-pine" = inputs.homebrew-pine-tap;
        };
      };

      homebrew = {
        enable = true;
        onActivation.cleanup = "uninstall";
        # `pmndre/homebrew-pine` is only a storage directory: Homebrew knows
        # the tap by its short name, and a Brewfile `tap` line built from the
        # directory name would resolve to the wrong repository.
        taps = lib.filter (tap: tap != "pmndre/homebrew-pine") (
          builtins.attrNames config.nix-homebrew.taps
        );
      };
    };
}
