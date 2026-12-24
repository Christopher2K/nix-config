{ inputs, config, ... }:
let
  username = config.flake.username;
  helpers = config.flake.helpers;
in
{
  flake.modules.darwin.desktop-shell = {
    homebrew.casks = [
      "switchresx"
    ];
  };

  flake.modules.homeManager.desktop-shell =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      # Shared with Dux Files via helpers.mkStylixDmsTheme (gnome-apps module).
      theme = helpers.mkStylixDmsTheme { inherit lib config; };
    in
    {
      imports = [
        inputs.dms.homeModules.dank-material-shell
        inputs.dms.homeModules.niri
        inputs.dms-plugin-registry.homeModules.default
      ];

      programs.dank-material-shell = {
        enable = true;
        enableSystemMonitoring = true;
        enableCalendarEvents = false;

        systemd = {
          enable = true;
          restartIfChanged = true;
        };

        niri.includes = {
          enable = true;
          override = false;
        };

        enableVPN = false;
        enableDynamicTheming = false;
        enableClipboardPaste = false;

        settings = {
          currentThemeName = "custom";
          customThemeFile = pkgs.writeText "dms-stylix-theme.json" (
            builtins.toJSON {
              dark = theme;
              light = theme;
            }
          );

          useAutoLocation = true;
          fontFamily = config.stylix.fonts.monospace.name;
          nightModeEnabled = false;
          widgetOutlineEnabled = true;
          # Let DMS auto-apply the matching display profile from monitors.json
          displayProfileAutoSelect = true;
          # Identify monitors by make/model/serial instead of connector name,
          # so profiles match a specific monitor regardless of the port used
          displayNameMode = "model";
        };

        session = {
          wallpaperPath = "${config.home.homeDirectory}/.config/wallpapers/wallpaper-1.jpg";
        };

        clipboardSettings = {
          disabled = true;
        };
      };
    };
}
