{ inputs, config, ... }:
let
  helpers = config.flake.helpers;
  username = config.flake.username;

  # niri implements the GNOME Shell screencast API, and
  # xdg-desktop-portal-kde's ScreenCast backend needs a running KWin, so
  # screencasting has to stay on the gnome portal. Access and Notification
  # also stay on gtk, matching nixpkgs' niri defaults.
  portalConfig = {
    default = [ "kde" ];
    "org.freedesktop.impl.portal.Access" = [ "gtk" ];
    "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
    "org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];
    "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
    "org.freedesktop.impl.portal.ScreenShot" = [ "gnome" ];
    "org.freedesktop.impl.portal.RemoteDesktop" = [ "gnome" ];
    "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
  };
in
{
  flake.modules.nixos.window-manager =
    { pkgs, lib, ... }:
    {
      imports = [ inputs.dux-greeter.nixosModules.default ];

      nixpkgs.overlays = [
        inputs.niri.overlays.niri
      ];

      xdg.portal = {
        enable = true;
        config = {
          common = portalConfig;
          niri = lib.mkForce portalConfig;
        };
        extraPortals = [
          pkgs.kdePackages.xdg-desktop-portal-kde
          pkgs.gnome-keyring
          pkgs.xdg-desktop-portal-gtk
          # Required for screencasting under niri (see niri's README).
          pkgs.xdg-desktop-portal-gnome
        ];
      };

      programs.dms-greeter = {
        enable = true;
        compositor.name = "niri";
        configHome = "/home/${username}";
      };

      programs.niri.enable = true;

      programs.niri.useNautilus = false;
    };

  flake.modules.darwin.window-manager =
    { ... }:
    {
    };

  flake.modules.homeManager.window-manager = helpers.mkHybrid {
    linux = import ./_window-manager.linux.nix { inherit inputs helpers; };
    darwin = import ./_window-manager.darwin.nix { inherit inputs helpers; };
  };
}
