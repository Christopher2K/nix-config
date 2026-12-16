{
  flake.modules.nixos.kde-apps =
    { ... }:
    {
      # gvfs is the GIO backend behind GTK and xdg-desktop-portal file
      # dialogs, not a GNOME Shell dependency. KIO covers the KDE side.
      services.gvfs.enable = true;

      programs.appimage = {
        enable = true;
        binfmt = true;
      };
    };

  flake.modules.homeManager.kde-apps =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        kdePackages.dolphin
        kdePackages.kio-extras
        kdePackages.ark
        kdePackages.kcalc
        kdePackages.partitionmanager
        kdePackages.kate
        kdePackages.gwenview
        kdePackages.okular
        kdePackages.kwalletmanager
      ];
    };
}
