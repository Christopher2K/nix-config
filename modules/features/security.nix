{ inputs, config, ... }:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.nixos.security =
    { ... }:
    {
      # GNOME Keyring is the Secret Service provider. nixpkgs' programs.niri
      # enables services.gnome.gnome-keyring (mkDefault) and the gnome-keyring
      # portal backend; only auto-unlock at the greeter needs to be opted in.
      security.pam.services.dms-greeter.enableGnomeKeyring = true;
    };

  flake.modules.darwin.security = {
    homebrew.casks = [ "bitwarden" ];

    security.pam.services.sudo_local = {
      enable = true;
      reattach = true;
      touchIdAuth = true;
    };
  };

  flake.modules.homeManager.security = helpers.mkHybrid {
    common =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.bitwarden-cli
          pkgs.rbw
        ];
      };

    linux =
      { pkgs, ... }:
      {
        # Secret Service provider; the system module (services.gnome.gnome-keyring)
        # provides the dbus activation, this runs the user daemon.
        services.gnome-keyring.enable = true;

        home.packages = [
          pkgs.pinentry-gnome3
          pkgs.bitwarden-desktop
        ];

        # rbw's built-in SSH agent (starts on first `rbw unlock`).
        home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/rbw/ssh-agent-socket";
      };

    darwin =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.pinentry_mac ];

        # rbw's built-in SSH agent (starts on first `rbw unlock`).
        home.sessionVariables.SSH_AUTH_SOCK = "$(getconf DARWIN_USER_TEMP_DIR)/rbw-$(id -u)/ssh-agent-socket";
      };
  };
}
