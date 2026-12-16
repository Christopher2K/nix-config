{
  config,
  inputs,
  ...
}:
let
  helpers = config.flake.helpers;
in
{
  flake.modules.nixos.theme = {
    imports = [
      inputs.stylix.nixosModules.stylix
    ];
  };

  flake.modules.darwin.theme = {
    imports = [
      inputs.stylix.darwinModules.stylix
    ];
  };

  flake.modules.homeManager.theme = helpers.mkHybrid {
    common =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        imports = [
          inputs.stylix.homeModules.stylix
        ];

        home.packages = with pkgs; [
          base16-schemes
        ];

        stylix = {
          enable = true;
          # Stylix targets 26.11 while nixpkgs and Home Manager unstable track 27.05.
          enableReleaseChecks = false;
          autoEnable = false;
          polarity = "dark";
          base16Scheme = "${pkgs.base16-schemes}/share/themes/gruvbox-material-dark-medium.yaml";

          cursor = {
            size = 32;
            name = "phinger-cursors";
            package = pkgs.phinger-cursors;
          };
          fonts = {
            monospace = {
              package = pkgs.nerd-fonts.jetbrains-mono;
              name = "JetBrainsMono Nerd Font Mono";
            };
            sansSerif = config.stylix.fonts.monospace;
            serif = config.stylix.fonts.monospace;
            emoji = {
              package = pkgs.whatsapp-emoji-font;
              name = "WhatsAppEmoji";
            };

            sizes = {
              terminal = 10;
              desktop = 10;
              applications = 10;
            };
          };
        };

        # Common stylix targets
        stylix.targets.kitty.enable = true;
        stylix.targets.fontconfig.enable = true;
        stylix.targets.starship.enable = true;
      };

    linux =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        c = config.lib.stylix.colors;
        rgb = name: "${c."${name}-rgb-r"},${c."${name}-rgb-g"},${c."${name}-rgb-b"}";

        palette = {
          BackgroundNormal = rgb "base00";
          BackgroundAlternate = rgb "base01";
          DecorationFocus = rgb "base0D";
          DecorationHover = rgb "base0D";
          ForegroundActive = rgb "base05";
          ForegroundInactive = rgb "base05";
          ForegroundLink = rgb "base05";
          ForegroundNegative = rgb "base08";
          ForegroundNeutral = rgb "base0D";
          ForegroundNormal = rgb "base05";
          ForegroundPositive = rgb "base0B";
          ForegroundVisited = rgb "base05";
        };

        selection = palette // {
          BackgroundNormal = rgb "base0D";
          BackgroundAlternate = rgb "base0D";
          ForegroundActive = rgb "base00";
          ForegroundInactive = rgb "base00";
          ForegroundLink = rgb "base00";
          ForegroundNormal = rgb "base00";
          ForegroundVisited = rgb "base00";
        };

        font = "${config.stylix.fonts.sansSerif.name},${toString config.stylix.fonts.sizes.applications},-1,5,50,0,0,0,0,0";
        fixed = "${config.stylix.fonts.monospace.name},${toString config.stylix.fonts.sizes.terminal},-1,5,50,0,0,0,0,0";

        # KDE scheme names are used as file names, so strip everything that is
        # not a letter (the base16 name is e.g. "Gruvbox Material Dark, Medium").
        schemeName = lib.concatStrings (lib.filter lib.isString (builtins.split "[^a-zA-Z]" c.scheme));
        scheme = lib.generators.toINI { } {
          "ColorEffects:Disabled" = {
            ColorEffect = 0;
            ColorAmount = 0;
            ContrastEffect = 1;
            ContrastAmount = 0.5;
            IntensityEffect = 0;
            IntensityAmount = 0;
          };
          "ColorEffects:Inactive" = {
            ColorEffect = 0;
            ColorAmount = 0;
            ContrastEffect = 1;
            ContrastAmount = 0.5;
            IntensityEffect = 0;
            IntensityAmount = 0;
          };
          "Colors:Button" = palette;
          "Colors:Complementary" = palette;
          "Colors:Selection" = selection;
          "Colors:Tooltip" = palette;
          "Colors:View" = palette;
          "Colors:Window" = palette;
          General = {
            ColorScheme = schemeName;
            inherit font fixed;
            desktopFont = font;
            menuFont = font;
            taskbarFont = font;
            toolBarFont = font;
            smallestReadableFont = font;
          };
          UiSettings.ColorScheme = schemeName;
          WM = {
            activeFont = font;
            activeBackground = rgb "base00";
            activeForeground = rgb "base05";
            inactiveBackground = rgb "base00";
            inactiveForeground = rgb "base05";
          };
        };
      in
      {
        gtk = {
          enable = true;
          iconTheme = {
            package = pkgs.gruvbox-plus-icons;
            name = "Gruvbox-Plus-Dark";
          };
        };

        qt = {
          enable = true;
        };

        # Keep the gnome target: libadwaita/GTK apps read its dconf font and
        # color-scheme settings even outside a GNOME session.
        stylix.targets.gnome.enable = true;
        stylix.targets.kde.enable = true;
        stylix.targets.gtk.enable = true;
        stylix.targets.qt.enable = true;
        stylix.targets.vicinae.enable = true;

        # Stylix puts its kdeglobals in a store directory on XDG_CONFIG_DIRS,
        # but the niri session inherits XDG_CONFIG_DIRS from
        # /etc/set-environment, which does not contain that directory. KDE
        # apps therefore never saw the colour scheme and fell back to Breeze
        # Light (white alternating rows in Dolphin). Write it where KDE always
        # looks, and ship the matching colour scheme file alongside it.
        xdg.configFile."kdeglobals".text = scheme;
        xdg.dataFile."color-schemes/${schemeName}.colors".text = scheme;
      };

    darwin = { };
  };
}
