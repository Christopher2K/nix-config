{
  config,
  inputs,
  ...
}:
let
  helpers = config.flake.helpers;
in
{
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
        openbotExecutable = "${config.home.profileDirectory}/bin/openbot";
        openbotPackage =
          if pkgs.stdenv.hostPlatform.isLinux then
            openbot.overrideAttrs (old: {
              # Keep OpenBot's generated launcher on the FHS wrapper instead of
              # the raw AppImage binary. Use an absolute path because its XWayland
              # restart cannot resolve a bare command from inside the FHS env.
              extraPreBwrapCmds = ''
                ${old.extraPreBwrapCmds or ""}
                export APPIMAGE=${openbotExecutable}
              '';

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

        # GUI apps do not inherit the shell's secret cache. Materialize the
        # OmniRoute key for OpenCode's file substitution without using the store.
        home.activation.openCodeProviderSecrets = lib.mkIf (hostName != "macbook-cookunity") (
          lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            cacheFile="$HOME/.cache/env/.env.cache"
            secretDir="$HOME/.config/opencode/secrets"
            secretFile="$secretDir/omniroute-management-key"

            if [ -f "$cacheFile" ]; then
              (
                source "$cacheFile"
                if [ -n "''${OMNIROUTE_MANAGEMENT_KEY:-}" ]; then
                  newFile=$(${pkgs.coreutils}/bin/mktemp)
                  ${pkgs.coreutils}/bin/printf '%s' "$OMNIROUTE_MANAGEMENT_KEY" > "$newFile"
                  if [ ! -f "$secretFile" ] || ! ${pkgs.diffutils}/bin/cmp -s "$newFile" "$secretFile"; then
                    ${pkgs.coreutils}/bin/mkdir -p "$secretDir"
                    ${pkgs.coreutils}/bin/chmod 700 "$secretDir"
                    ${pkgs.coreutils}/bin/install -m 600 "$newFile" "$secretFile"
                  fi
                  ${pkgs.coreutils}/bin/rm -f "$newFile"
                fi
              )
            else
              echo "opencode: $cacheFile missing; run secure-env-refresh.sh --force, then re-switch"
            fi
          ''
        );

        # Global agent skills (~/.agents/skills). Out-of-store symlink so
        # `npx skills add ... -g` can install into it without a rebuild.
        home.file.".agents/skills".source = config.lib.file.mkOutOfStoreSymlink (
          helpers.mkAssetsStringPath config "/skills"
        );
      };

    linux =
      { config, ... }:
      {
        home.file.".config/opencode/opencode.json".source =
          helpers.mkAssetsPath "/opencode-config/opencode.linux.json";

        # OpenBot creates this entry with a direct AppImage binary path, which
        # bypasses the FHS wrapper and fails to load its shared libraries.
        home.file.".local/share/applications/openbot.desktop" = {
          force = true;
          text = ''
            [Desktop Entry]
            Type=Application
            Name=OpenBot
            Comment=A local-first multi-agent desktop workspace.
            Exec=${config.home.profileDirectory}/bin/openbot %U
            Icon=openbot
            Terminal=false
            StartupNotify=true
            Categories=Development;
            StartupWMClass=openbot
            MimeType=x-scheme-handler/openbot;
          '';
        };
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
