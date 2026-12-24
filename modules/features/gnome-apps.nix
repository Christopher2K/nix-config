{ inputs, config, ... }:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.nixos.gnome-apps =
    { ... }:
    {
      # gvfs is the GIO backend behind GTK and xdg-desktop-portal file
      # dialogs, not a GNOME Shell dependency. KIO covers the KDE side.
      services.gvfs.enable = true;

      programs.appimage = {
        enable = true;
        binfmt = true;
      };

      # Dux Search replaces Nautilus' Tracker index; the shell launcher
      # queries it instead of tinysparql/localsearch.
      programs.dux-search.enable = true;
    };

  flake.modules.homeManager.gnome-apps =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      # Same Stylix palette as the Dux Shell custom theme
      # (desktop-shell module), so both apps render identically.
      theme = helpers.mkStylixDmsTheme { inherit lib config; };
    in
    {
      home.packages = with pkgs; [
        gnome-calculator
        gnome-disk-utility
        loupe
        evince
      ];

      # Dux Files (dfiles) replaces Nautilus, Ark and Gwenview. Keep the
      # systemd service resident; it also owns org.freedesktop.FileManager1.
      # portal.preferred is not set: the window-manager module writes the
      # FileChooser entry itself, since its portalConfig is mkForce'd.
      # Dux Edit (dedit) replaces gnome-text-editor below; it saves
      # root-owned files through polkit, whose policy is already served
      # via the system /share/polkit-1 link (see pathsToLink).
      imports = [
        inputs.dfiles.homeModules.dux-files
        inputs.dedit.homeModules.dux-edit
      ];

      programs.dux-edit.enable = true;

      programs.dux-files = {
        enable = true;
        systemd.enable = true;
        portal.enable = true;

        # The "auto" colorSource reads ~/.cache/dms/dms-colors.json, which
        # is only published when dynamic theming runs. With a static
        # custom theme (enableDynamicTheming = false) dfiles falls back
        # to its stock purple preset, so point it at the same custom
        # theme file the shell uses instead.
        settings = {
          colorSource = "custom";
          customThemeFile = pkgs.writeText "dfiles-stylix-theme.json" (
            builtins.toJSON {
              dark = theme;
              light = theme;
            }
          );
          themeMode = "dark";
        };
      };
    };
}
