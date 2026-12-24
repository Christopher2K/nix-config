{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    nur.url = "github:nix-community/NUR";
    nur.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    homebrew-barutsrb-tap = {
      url = "github:BarutSRB/homebrew-tap";
      flake = false;
    };

    homebrew-tinycast-tap = {
      url = "github:abue-ammar/homebrew-tinycast";
      flake = false;
    };

    flake-parts.url = "github:hercules-ci/flake-parts";

    import-tree.url = "github:vic/import-tree";

    wrapper-modules.url = "github:BirdeeHub/nix-wrapper-modules";
    wrapper-modules.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    niri.url = "github:sodiboo/niri-flake";
    niri.inputs.nixpkgs.follows = "nixpkgs";

    neovim-nightly-overlay.url = "github:nix-community/neovim-nightly-overlay";
    neovim-nightly-overlay.inputs.nixpkgs.follows = "nixpkgs";
    tree-sitter.url = "github:tree-sitter/tree-sitter";
    tree-sitter.inputs.nixpkgs.follows = "nixpkgs";

    # Keep upstream nixpkgs: the fixed-output node_modules hash depends on Bun's version.
    opencode.url = "github:anomalyco/opencode/v2.4.1";

    openbot.url = "github:openbot-hub/openbot";
    openbot.inputs.nixpkgs.follows = "nixpkgs";

    # Helium browser for NixOS (darwin gets it via homebrew cask).
    helium.url = "github:amaanq/helium-flake";
    helium.inputs.nixpkgs.follows = "nixpkgs";

    vicinae.url = "github:vicinaehq/vicinae";
    vicinae.inputs.nixpkgs.follows = "nixpkgs";

    stylix.url = "github:nix-community/stylix";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    devenv.url = "github:cachix/devenv";
    devenv.inputs.nixpkgs.follows = "nixpkgs";

    sqlit.url = "github:maxteabag/sqlit";
    sqlit.inputs.nixpkgs.follows = "nixpkgs";

    # DMS (DankMaterialShell) was renamed to Dux; module names and the `dms`
    # binary/CLI are unchanged upstream, only the org moved to duxlabs-dev.
    dms.url = "github:duxlabs-dev/dux-shell/stable";
    dms.inputs.nixpkgs.follows = "nixpkgs";
    dms-plugin-registry.url = "github:duxlabs-dev/dux-plugin-registry";
    dms-plugin-registry.inputs.nixpkgs.follows = "nixpkgs";
    dux-greeter.url = "github:duxlabs-dev/dux-greeter";
    dux-greeter.inputs.nixpkgs.follows = "nixpkgs";
    dfiles.url = "github:duxlabs-dev/dux-files";
    dfiles.inputs.nixpkgs.follows = "nixpkgs";
    dedit.url = "github:duxlabs-dev/dux-edit";
    dedit.inputs.nixpkgs.follows = "nixpkgs";
    matugen.url = "github:/InioX/Matugen";
    matugen.inputs.nixpkgs.follows = "nixpkgs";

    proton-cachyos.url = "github:powerofthe69/proton-cachyos-nix";
    proton-cachyos.inputs.nixpkgs.follows = "nixpkgs";

    proton-drive-sync.url = "github:Christopher2K/proton-drive-sync-linux/0e425aa6872a74bcffcf69a57f82a2bd8138a989";
    proton-drive-sync.inputs.nixpkgs.follows = "nixpkgs";

    polyglot.url = "github:Christopher2K/polyglot";
    polyglot.inputs.nixpkgs.follows = "nixpkgs";

    herdr.url = "github:ogulcancelik/herdr";
    herdr.inputs.nixpkgs.follows = "nixpkgs";

    paneru.url = "github:karinushka/paneru";
    paneru.inputs.nixpkgs.follows = "nixpkgs";

    pippin.url = "github:jonesy827/pippin";
    pippin.inputs.nixpkgs.follows = "nixpkgs";

    open4k.url = "github:emaspa/open4k";
    open4k.inputs.nixpkgs.follows = "nixpkgs";

    wl-uinput-proxy = {
      url = "github:pgaskin/wl-uinput-proxy";
      flake = false;
    };
  };

  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./modules);
}
