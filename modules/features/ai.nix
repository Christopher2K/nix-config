{
  config,
  inputs,
  ...
}:
let
  helpers = config.flake.helpers;
in
{
  # Pine: reactive agent harness with its desktop app, from its own cask tap.
  # Unsloth Desktop: local LLM runner with Qwen4 engram/SSD offload support.
  flake.modules.darwin.ai = {
    homebrew.casks = [
      "pmndre/pine/pmndre-pine"
      "unsloth"
    ];
  };

  flake.modules.homeManager.ai = helpers.mkHybrid {
    common =
      {
        pkgs,
        config,
        lib,
        ...
      }@args:
      let
        hostName = args.hostName or null;
        openbot = inputs.openbot.packages.${pkgs.stdenv.hostPlatform.system}.openbot;
        openbotPackage =
          if pkgs.stdenv.hostPlatform.isLinux then
            openbot.overrideAttrs (old: {
              # OpenBot 0.77.0 removed --no-sandbox from its desktop entry.
              extraInstallCommands =
                lib.replaceString "Exec=AppRun --no-sandbox %U" "Exec=AppRun %U"
                  old.extraInstallCommands;
            })
          else
            openbot;
      in
      {
        home.packages = [
          inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.opencode
          openbotPackage
          pkgs.paseo
          pkgs.paseo-desktop
        ]
        ++ lib.optionals (hostName == "macbook-cookunity") [
          pkgs.codex
          pkgs.claude-code
        ];

        home.file.".config/opencode" = {
          source = helpers.mkAssetsPath "/opencode";
          force = true;
          recursive = true;
        };

        home.file.".config/opencode/opencode.jsonc" = lib.mkIf (hostName != "macbook-cookunity") {
          source = helpers.mkAssetsPath "/opencode-config/opencode.shared.json";
        };

        # Global agent skills (~/.agents/skills). Out-of-store symlink so
        # `npx skills add ... -g` can install into it without a rebuild.
        home.file.".agents/skills".source = config.lib.file.mkOutOfStoreSymlink (
          helpers.mkAssetsStringPath config "/skills"
        );
      };

    linux =
      { ... }:
      {
        home.file.".config/opencode/opencode.json".source =
          helpers.mkAssetsPath "/opencode-config/opencode.linux.json";
      };

    darwin =
      { ... }@args:
      {
        home.file.".config/opencode/opencode.json".source = helpers.mkAssetsPath (
          if (args.hostName or null) == "macbook-cookunity" then
            "/opencode-config/opencode.cookunity.json"
          else
            "/opencode-config/opencode.darwin.json"
        );
      };
  };
}
