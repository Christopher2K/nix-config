{
  lib,
  config,
  ...
}:
{
  config.systems = [
    "x86_64-linux"
    "aarch64-darwin"
  ];

  # Allow multiple host files to each define their own darwinConfigurations entry
  # without flake-parts complaining about multiple definitions of an undeclared option.
  options.flake.darwinConfigurations = lib.mkOption {
    type = lib.types.attrsOf lib.types.raw;
    default = { };
  };

  # Custom types
  options.flake.username = lib.mkOption {
    type = lib.types.str;
    default = "";
    description = "Username";
  };

  options.flake.helpers = lib.mkOption {
    type = lib.types.attrsOf lib.types.anything;
    default = { };
    description = "Shared utilities";
  };

  # Custom options
  config.flake.username = "christopher";
  config.flake.helpers = {
    # Get a file or a directory from the assets folder.
    mkAssetsPath = filename_or_dir: ../assets + "${filename_or_dir}";
    mkAssetsStringPath =
      hmConfig: filename_or_dir:
      "${hmConfig.home.homeDirectory}/nix-config/assets/" + (lib.removePrefix "/" filename_or_dir);
    # Relative path under $HOME/.config suitable for use as a `home.file` key.
    # Home Manager requires keys to be relative to $HOME, so do NOT prepend
    # $HOME here. `filename_or_dir` may be passed with or without a leading `/`.
    mkConfigPath = _hmConfig: filename_or_dir: ".config/" + (lib.removePrefix "/" filename_or_dir);
    # Relative path under $HOME suitable for use as a `home.file` key.
    mkHomePath = _hmConfig: filename_or_dir: lib.removePrefix "/" filename_or_dir;

    # Build a DUX/DMS custom theme JSON from the Stylix palette. Both Dux Shell
    # (programs.dank-material-shell.settings.customThemeFile) and Dux Files
    # (programs.dux-files.settings.customThemeFile) consume the same
    # { dark, light } shape; dfiles cannot use colorSource = "auto" when
    # dynamic theming is off, since no dms-colors.json is published.
    mkStylixDmsTheme =
      { lib, config }:
      let
        colors = config.lib.stylix.colors.withHashtag;
        darken =
          hex: amount:
          let
            h = builtins.substring 1 6 hex;
            channel = i: (builtins.fromTOML ("v = 0x" + builtins.substring (i * 2) 2 h)).v;
            digits = "0123456789abcdef";
            toHex2 = n: builtins.substring (n / 16) 1 digits + builtins.substring (lib.mod n 16) 1 digits;
            scale = v: builtins.floor (v * (1 - amount));
          in
          "#"
          + lib.concatMapStrings (v: toHex2 (scale v)) [
            (channel 0)
            (channel 1)
            (channel 2)
          ];
      in
      {
        name = "Stylix";
        primary = colors.base0D;
        primaryText = colors.base00;
        # Dark shade of the accent so `primary` text stays readable on it
        primaryContainer = darken colors.base0D 0.6;
        secondary = colors.base0E;
        surface = colors.base01;
        surfaceText = colors.base05;
        surfaceVariant = colors.base02;
        surfaceVariantText = colors.base04;
        surfaceTint = colors.base0D;
        background = colors.base00;
        backgroundText = colors.base05;
        outline = colors.base03;
        surfaceContainer = colors.base01;
        surfaceContainerHigh = colors.base02;
        surfaceContainerHighest = colors.base03;
        error = colors.base08;
        warning = colors.base0A;
        info = colors.base0C;
      };

    # Create a hybrid Home Manager module that applies platform-specific config.
    # Usage:
    #   flake.modules.homeManager.foo = helpers.mkHybrid {
    #     common = { pkgs, config, ... }: { ... };   # applied on all platforms
    #     linux  = { pkgs, config, ... }: { ... };   # applied on Linux only
    #     darwin = { pkgs, config, ... }: { ... };   # applied on macOS only
    #   };
    # Any of common/linux/darwin may be omitted or set to null.
    mkHybrid =
      {
        linux ? null,
        darwin ? null,
        common ? null,
      }:
      # This is a valid Home Manager module function. HM calls it with full args.
      # Each platform sub-module is wrapped so that:
      #   - its `imports` are always included (they only declare options, not config)
      #   - all other config attrs are gated behind lib.mkIf for the correct platform
      { lib, ... }:
      let
        # Build a wrapper module for `mod` that activates only when `isDarwin` matches
        # `forDarwin`. `imports` from the sub-module are passed through unconditionally
        # so that any options they declare are available on all platforms.
        wrapPlatform =
          forDarwin: mod:
          { pkgs, lib, ... }@args:
          let
            isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
            result = if lib.isFunction mod then mod args else mod;
            subImports = result.imports or [ ];
            rest = builtins.removeAttrs result [ "imports" ];
          in
          {
            imports = subImports;
          }
          // lib.mkIf (isDarwin == forDarwin) rest;
      in
      {
        imports =
          lib.optional (common != null) common
          ++ lib.optional (linux != null) (wrapPlatform false linux)
          ++ lib.optional (darwin != null) (wrapPlatform true darwin);
      };
  };
}
