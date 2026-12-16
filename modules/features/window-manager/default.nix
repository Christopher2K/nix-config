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
    "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
    "org.freedesktop.impl.portal.ScreenShot" = [ "gnome" ];
    "org.freedesktop.impl.portal.RemoteDesktop" = [ "gnome" ];
    # Flatpak master secrets are stored in KWallet.
    "org.freedesktop.impl.portal.Secret" = [ "kwallet" ];
  };
in
{
  flake.modules.nixos.window-manager =
    { pkgs, lib, ... }:
    {

      nixpkgs.overlays = [
        inputs.niri.overlays.niri
      ];

      xdg.portal = {
        enable = true;
        config = {
          common = portalConfig;
          # nixpkgs' programs.niri defines `config.niri` with GNOME defaults
          # and gnome-keyring as the Secret provider, and it takes precedence
          # over `common` under niri, so it has to be replaced wholesale.
          niri = lib.mkForce portalConfig;
        };
        extraPortals = [
          pkgs.kdePackages.xdg-desktop-portal-kde
          # Provides the kwallet.portal definition used by the Secret override.
          pkgs.kdePackages.kwallet
          pkgs.xdg-desktop-portal-gtk
          # Required for screencasting under niri (see niri's README).
          pkgs.xdg-desktop-portal-gnome
        ];
      };

      services.displayManager.dux-greeter = {
        enable = true;
        compositor.name = "niri";
        configHome = "/home/${username}";
      };

      programs.niri.enable = true;

      # programs.niri installs Nautilus for portal-gnome's file chooser;
      # Dolphin replaces it (see the kde-apps module).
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
