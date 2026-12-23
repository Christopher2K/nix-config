{
  config,
  ...
}:
let
  username = config.flake.username;
in
{
  flake.modules.darwin.studioConfiguration = {
    # Disable nix-darwin self version management
    nix.enable = false;
    nixpkgs.hostPlatform = "aarch64-darwin";
    nixpkgs.config.allowUnfree = true;

    environment.etc.nix-darwin.source = "/Users/${username}/nix-config";

    users.users.${username}.home = "/Users/${username}";

    # macOS appended "-2" to the Bonjour name after a name collision. Pin all
    # three names so the host keeps matching its config.
    networking = {
      computerName = "studio";
      localHostName = "studio";
      hostName = "studio";
    };

    power.sleep = {
      computer = "never";
      display = 30;
      harddisk = "never";
    };

    # Don't reopen old windows when an app launches after reboot.
    system.defaults.CustomUserPreferences.NSGlobalDomain.NSQuitAlwaysKeepsWindows.value = false;

    system = {
      primaryUser = username;
      # Set Git commit hash for darwin-version.
      configurationRevision = (config.rev or config.dirtyRev or null);

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      stateVersion = 6;

      keyboard = {
        enableKeyMapping = true;
        remapCapsLockToEscape = true;
      };
    };
  };
}
