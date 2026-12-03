{ config, ... }:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.homeManager.notes = helpers.mkHybrid {
    common = {
      programs.obsidian.enable = true;
    };

    # Obsidian 1.15.1 built against Electron >= 44.11.5 / >= 45.4.0 crashes on
    # startup ("Cannot read properties of undefined (reading 'origin')") and fails
    # to index vaults; see electron/electron#55119. Upstream nixpkgs pins electron
    # 43 for the same reason — drop this once NixOS/nixpkgs#594743 is resolved.
    linux =
      { pkgs, ... }:
      {
        programs.obsidian.package = pkgs.obsidian.override { electron = pkgs.electron_43; };
      };
  };
}
