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
    # Dux Files serves open/save dialogs (see the gnome-apps module).
    "org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];
    "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
    "org.freedesktop.impl.portal.ScreenShot" = [ "gnome" ];
    "org.freedesktop.impl.portal.RemoteDesktop" = [ "gnome" ];
    # Flatpak master secrets go to GNOME Keyring (also the default
    # Secret backend in nixpkgs' programs.niri).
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
          # nixpkgs' programs.niri defines `config.niri` with GNOME defaults
          # (including gnome-keyring as the Secret provider), and it takes
          # precedence over `common` under niri, so it has to be replaced
          # wholesale.
          niri = lib.mkForce portalConfig;
        };
        extraPortals = [
          pkgs.kdePackages.xdg-desktop-portal-kde
          # Provides the gnome-keyring.portal definition used by the
          # Secret override; services.gnome.gnome-keyring adds the same
          # package itself, kept here for clarity.
          pkgs.gnome-keyring
          pkgs.xdg-desktop-portal-gtk
          # Required for screencasting under niri (see niri's README).
          pkgs.xdg-desktop-portal-gnome
        ];
      };

      # The greeter moved to its own repo; the option is still
      # programs.dms-greeter (and the PAM service stays dms-greeter).
      programs.dms-greeter = {
        enable = true;
        compositor.name = "niri";
        configHome = "/home/${username}";
      };

      programs.niri.enable = true;

      # programs.niri installs Nautilus for portal-gnome's file chooser;
      # Dux Files takes over the FileChooser portal instead (see the
      # gnome-apps module).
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
