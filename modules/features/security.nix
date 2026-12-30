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
        # rbw prompts for the master password via pinentry-tty, which reads
        # from /dev/tty — no GUI pinentry, D-Bus, or gcr needed, so unlock
        # works on Niri/Wayland and in macOS terminals alike. Unlocks must
        # run from a terminal (secure-env-refresh.sh, via zsh init, does).
        # Home Manager owns config.json: change email/base_url here, not
        # with `rbw config set`, or the next switch overwrites it.
        programs.rbw = {
          enable = true;

          settings = {
            email = "me@christopher2k.dev";
            base_url = "https://vaultwarden.toyger-bass.ts.net";
            pinentry = pkgs.pinentry-tty;
          };
        };

        home.packages = [ pkgs.bitwarden-cli ];
      };

    linux =
      { pkgs, ... }:
      {
        services.gnome-keyring.enable = true;

        home.packages = [ pkgs.bitwarden-desktop ];

        home.sessionVariables.SSH_AUTH_SOCK = "$XDG_RUNTIME_DIR/rbw/ssh-agent-socket";
      };

    darwin =
      { ... }:
      {
        # rbw-agent listens on $TMPDIR/rbw-<uid>/ssh-agent-socket (its
        # runtime-dir fallback; terminal.nix sets TMPDIR to $HOME/.tmp).
        # getconf DARWIN_USER_TEMP_DIR points at /var/folders/.../T instead,
        # where no socket exists.
        home.sessionVariables.SSH_AUTH_SOCK = "$HOME/.tmp/rbw-$(id -u)/ssh-agent-socket";
      };
  };
}
