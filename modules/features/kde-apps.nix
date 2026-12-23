{
  flake.modules.homeManager.kde-apps =
    { pkgs, ... }:
    {
      # Only KDE package left: PartitionManager, the only disk
      # partitioner kept. Secrets are GNOME Keyring, file management
      # is Dux Files, images/PDFs are Loupe/Evince.
      home.packages = [ pkgs.kdePackages.partitionmanager ];
    };
}
