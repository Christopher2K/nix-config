{ inputs, ... }:
{
  flake.modules.nixos.gnome-apps =
    { ... }:
    {
      # gvfs is the GIO backend behind GTK and xdg-desktop-portal file
      # dialogs, not a GNOME Shell dependency. KIO covers the KDE side.
      services.gvfs.enable = true;

      programs.appimage = {
        enable = true;
        binfmt = true;
      };

      # Dux Search replaces Nautilus' Tracker index; the shell launcher
      # queries it instead of tinysparql/localsearch.
      programs.dux-search.enable = true;
    };

  flake.modules.homeManager.gnome-apps =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        gnome-calculator
        gnome-disk-utility
        gnome-text-editor
        loupe
        evince
      ];

      # Dux Files (dfiles) replaces Nautilus, Ark and Gwenview. Keep the
      # systemd service resident; it also owns org.freedesktop.FileManager1.
      # portal.preferred is not set: the window-manager module writes the
      # FileChooser entry itself, since its portalConfig is mkForce'd.
      # (gnome-text-editor stands in for Dux Edit, which has no Nix
      # package yet.)
      imports = [ inputs.dfiles.homeModules.dux-files ];

      programs.dux-files = {
        enable = true;
        systemd.enable = true;
        portal.enable = true;
      };
    };
}
