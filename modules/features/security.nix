{ inputs, config, ... }:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.nixos.security =
    { ... }:
    {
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
        services.gnome-keyring.enable = true;

        home.packages = [
          pkgs.pinentry-gnome3
          pkgs.bitwarden-desktop
        ];

        home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/rbw/ssh-agent-socket";
      };

    darwin =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.pinentry_mac ];

        home.sessionVariables.SSH_AUTH_SOCK = "$(getconf DARWIN_USER_TEMP_DIR)/rbw-$(id -u)/ssh-agent-socket";
      };
  };
}
