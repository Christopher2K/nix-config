# Orca (https://orca.dev) — Stably's agent IDE for running parallel coding
# agents in per-task worktrees. nixpkgs only has the GNOME screen reader under
# `orca`, so this packages the IDE as `orca-ide` (upstream's Linux executable
# and desktop-entry name) from the official release artifacts.
#
# Linux packaging is adapted from the pending nixpkgs init PR
# (NixOS/nixpkgs#591444); macOS uses the arm64 zip because upstream's dmg is
# LZFSE-compressed and the app bundle inside the zip is identical.
#
# Underscore prefix keeps import-tree from auto-importing this as a module;
# features/coding/coding.nix imports it explicitly and applies it per platform.
#
# To bump: set `version` and refresh the hashes with
#   nix store prefetch-file --json --hash-type sha256 \
#     https://github.com/stablyai/orca/releases/download/v<version>/orca-linux.AppImage
#     https://github.com/stablyai/orca/releases/download/v<version>/Orca-<version>-arm64-mac.zip
pkgs:
let
  inherit (pkgs) lib stdenv;

  pname = "orca-ide";
  version = "1.4.291";

  # Both artifacts come from the same release tag, so the version is bumped in
  # one place.
  src =
    if stdenv.hostPlatform.isDarwin then
      pkgs.fetchurl {
        url = "https://github.com/stablyai/orca/releases/download/v${version}/Orca-${version}-arm64-mac.zip";
        hash = "sha256-NHzoslC3+5xofqsGln6CnEJT8+ykKcgGgjOFoGtgCrM=";
      }
    else
      pkgs.fetchurl {
        url = "https://github.com/stablyai/orca/releases/download/v${version}/orca-linux.AppImage";
        hash = "sha256-Mm0hrACwVc3hQqeTqCDo6aLSWkr7QtYadHkWZBeyu5s=";
      };

  meta = {
    description = "Agent IDE for running coding agents in parallel worktrees";
    homepage = "https://orca.dev/";
    downloadPage = "https://github.com/stablyai/orca/releases";
    license = lib.licenses.mit;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = pname;
  };
in
if stdenv.hostPlatform.isDarwin then
  # Home Manager's darwin linkApps exposes $out/Applications as
  # ~/Applications/Nix Apps, so a plain app-bundle derivation is enough.
  stdenv.mkDerivation {
    pname = "orca-ide-mac";
    inherit version src;

    nativeBuildInputs = [ pkgs.unzip ];

    # The zip has no wrapping directory: Orca.app sits at the archive root.
    sourceRoot = ".";

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/Applications" "$out/bin"
      cp -R Orca.app "$out/Applications/"

      # The bundle ships its own symlink-resolving CLI, which `orca serve` and
      # the headless daemon need on PATH.
      ln -s "$out/Applications/Orca.app/Contents/Resources/bin/orca" "$out/bin/orca-ide"

      runHook postInstall
    '';

    meta = meta // {
      platforms = lib.platforms.darwin;
    };
  }
else
  let
    appimageContents = pkgs.appimageTools.extract { inherit pname version src; };
  in
  pkgs.appimageTools.wrapType2 {
    inherit pname version src;

    extraInstallCommands = ''
      install -m 444 -D ${appimageContents}/${pname}.desktop $out/share/applications/${pname}.desktop
      substituteInPlace $out/share/applications/${pname}.desktop \
        --replace-fail 'Exec=AppRun' 'Exec=${pname}'

      cp -r ${appimageContents}/usr/share/icons $out/share/ || true
    '';

    meta = meta // {
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
      ];
    };
  }
