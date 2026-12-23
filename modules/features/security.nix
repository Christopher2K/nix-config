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
        home.sessionVariables = {
          SSH_AUTH_SOCK = "$HOME/.ssh/proton-pass-agent.sock";
        };

        home.packages = [
          pkgs.bitwarden-cli
          pkgs.proton-pass
          pkgs.proton-pass-cli
          pkgs.rbw
        ];
      };

    linux =
      { pkgs, ... }:
      {
        # Secret Service provider; the system module (services.gnome.gnome-keyring)
        # provides the dbus activation, this runs the user daemon.
        services.gnome-keyring.enable = true;

        home.packages = [ pkgs.pinentry-gnome3 ];

        home.sessionVariables = {
          # Temporary fix for https://github.com/NixOS/nixpkgs/issues/497155
          PROTON_PASS_KEY_PROVIDER = "fs";
        };
        systemd.user.sessionVariables = {
          PROTON_PASS_KEY_PROVIDER = "fs";
        };

        systemd.user.services.proton-pass-ssh-agent = {
          Unit = {
            Description = "Proton Pass SSH agent";
            After = [ "default.target" ];
          };
          Service = {
            ExecStart = "${pkgs.proton-pass-cli}/bin/pass-cli ssh-agent start";
            Restart = "on-failure";
            RestartSec = "5s";
          };
          Install = {
            WantedBy = [ "default.target" ];
          };
        };

      };

    darwin =
      { pkgs, config, ... }:
      {
        home.packages = [
          pkgs.pinentry_mac
        ];

        # Auto-start the pass-cli SSH agent daemon at GUI login. Must use the
        # `gui` domain: background (user-domain) agents can't read the pass-cli
        # encryption key from the macOS keychain (errSecInteractionNotAllowed
        # -25308). `daemon start` self-daemonizes and exits (and no-ops with an
        # error if already running), so KeepAlive stays off.
        launchd.agents.pass-cli-ssh-agent = {
          enable = true;
          domain = "gui";
          config = {
            ProgramArguments = [
              "${pkgs.proton-pass-cli}/bin/pass-cli"
              "ssh-agent"
              "daemon"
              "start"
              "--log-file"
              "${config.home.homeDirectory}/Library/Logs/pass-cli-ssh-agent.log"
            ];
            RunAtLoad = true;
            StandardOutPath = "${config.home.homeDirectory}/Library/Logs/pass-cli-ssh-agent.log";
            StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/pass-cli-ssh-agent.log";
          };
        };

        # Fallback for sessions where the launchd agent never fired (SSH-only
        # logins) or can't exist at all (headless hosts rebuilt over SSH, where
        # the gui domain doesn't even exist). Detect a dead agent (ssh-add exit
        # code 2 = cannot connect) and start the daemon from this interactive
        # shell; over SSH the keychain must be unlocked first (prompts once for
        # the login password).
        programs.zsh.initContent = ''
          ssh-add -l &>/dev/null
          if [[ $? -eq 2 ]]; then
            echo "🔑 Proton Pass SSH agent not running — starting it..."
            if [[ -n "$SSH_CONNECTION" ]]; then
              security unlock-keychain
            fi
            ${pkgs.proton-pass-cli}/bin/pass-cli ssh-agent daemon start \
              --log-file "$HOME/Library/Logs/pass-cli-ssh-agent.log"
          fi
        '';
      };
  };
}
