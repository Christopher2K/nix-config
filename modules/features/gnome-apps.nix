{ inputs, config, ... }:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.nixos.gnome-apps =
    { ... }:
    {
      services.gvfs.enable = true;

      programs.appimage = {
        enable = true;
        binfmt = true;
      };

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
      theme = helpers.mkStylixDmsTheme { inherit lib config; };
    in
    {
      home.packages = with pkgs; [
        gnome-calculator
        gnome-disk-utility
        loupe
        evince
      ];

      imports = [
        inputs.dfiles.homeModules.dux-files
        inputs.dedit.homeModules.dux-edit
      ];

      programs.dux-edit.enable = true;

      programs.dux-files = {
        enable = true;
        systemd.enable = true;
        portal.enable = true;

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
