{
  config,
  inputs,
  ...
}:
let
  username = config.flake.username;
  helpers = config.flake.helpers;
  splashOverlay = import ../software/_splash-overlay.nix;
in
{
  # Pine: reactive agent harness with its desktop app, from its own cask tap.
  # Unsloth Desktop: local LLM runner with Qwen4 engram/SSD offload support.
  flake.modules.darwin.ai =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      isStudio = config.networking.hostName == "studio";
      # Qwen stays in OpenCode as a fallback, but only one large local model
      # may have a launchd service while Glimmer is being evaluated.
      enableQwenService = false;
      homeDirectory = config.users.users.${username}.home;
      modelDirectory = "${homeDirectory}/Models/Qwen4-Heretic";
    in
    {
      nixpkgs.overlays = [ splashOverlay ];
      environment.systemPackages = lib.optionals isStudio [ pkgs.splash ];

      homebrew.casks = [
        "pmndre/pine/pmndre-pine"
        "unsloth"
      ];

      # Daily local Qwen4 service. NVFP4 KV keeps a 512K context below the
      # measured 653K resident-token capacity without SSD decode spill.
      launchd.agents.qwen4-splash = lib.mkIf (isStudio && enableQwenService) {
        serviceConfig = {
          ProgramArguments = [
            "${pkgs.splash}/bin/splash"
            "serve"
            "--model"
            "local/qwen4-heretic"
            "--model-dir"
            "${modelDirectory}/Qwen4-35B-A3B-Heretic-IQ4_XS.gguf"
            "--mmproj"
            "${modelDirectory}/mmproj-Qwen4-35B-A3B-Heretic-BF16.gguf"
            "--draft-model"
            "${modelDirectory}/DFlash2"
            "--port"
            "8099"
            "--no-webui"
            "--max-memory"
            "26G"
            "--max-context"
            "512K"
            "--kv-format"
            "nvfp4"
            "--max-cache-disk"
            "8G"
            "--idle-release"
            "off"
            "--served-model-name"
            "qwen4-her-35b-a3b"
          ];
          EnvironmentVariables = {
            HOME = homeDirectory;
            SPLASH_DATA_DIR = "${homeDirectory}/.local/share/splash";
            HF_HOME = "${homeDirectory}/.cache/huggingface";
            HF_HUB_CACHE = "${homeDirectory}/.cache/huggingface/hub";
            PATH = "/run/current-system/sw/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
          };
          WorkingDirectory = homeDirectory;
          UserName = username;
          GroupName = "staff";
          RunAtLoad = true;
          KeepAlive = true;
          ThrottleInterval = 10;
          StandardOutPath = "${homeDirectory}/Library/Logs/qwen4-splash.log";
          StandardErrorPath = "${homeDirectory}/Library/Logs/qwen4-splash.log";
        };
      };

      # Splash serves Meta's INT4 GGUF with DFlash2, images, video, and its
      # full 1M context. Keep it separate from Qwen's endpoint so either model
      # can be selected in OpenCode.
      launchd.agents.muse-glimmer = lib.mkIf isStudio {
        serviceConfig = {
          ProgramArguments = [
            "${pkgs.splash}/bin/splash"
            "serve"
            "--model"
            "meta-models/Muse-Glimmer-1.5-30B-GGUF:INT4-Q4_K"
            "--port"
            "8100"
            "--host"
            "0.0.0.0"
            "--allowed-host"
            "studio-ts.toyger-bass.ts.net"
            "--allowed-host"
            "100.97.251.105"
            "--allowed-host"
            "192.168.1.10"
            "--no-webui"
            "--max-memory"
            "26G"
            "--max-context"
            "1048576"
            "--kv-format"
            "int8"
            "--activations"
            "auto"
            "--max-cache-disk"
            "8G"
            "--idle-release"
            "off"
            "--served-model-name"
            "glimmer_1_5"
          ];
          EnvironmentVariables = {
            HOME = homeDirectory;
            SPLASH_DATA_DIR = "${homeDirectory}/.local/share/splash";
            HF_HOME = "${homeDirectory}/.cache/huggingface";
            HF_HUB_CACHE = "${homeDirectory}/.cache/huggingface/hub";
            PATH = "/run/current-system/sw/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin";
          };
          WorkingDirectory = homeDirectory;
          UserName = username;
          GroupName = "staff";
          RunAtLoad = true;
          KeepAlive = true;
          ThrottleInterval = 10;
          StandardOutPath = "${homeDirectory}/Library/Logs/muse-glimmer.log";
          StandardErrorPath = "${homeDirectory}/Library/Logs/muse-glimmer.log";
        };
      };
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
