{
  flake.modules.homeManager.kde-apps =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.kdePackages.partitionmanager ];
    };
}
