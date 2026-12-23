# Overlay adding Splash, an Apple Silicon inference server not yet packaged
# in nixpkgs. Use upstream's signed, checksummed release with its bundled
# Python runtime. To bump: update the version, URL, sourceRoot, and hash.
final: prev: {
  splash = final.callPackage (
    {
      lib,
      stdenvNoCC,
      fetchurl,
    }:
    let
      version = "1.8.0";
      system = stdenvNoCC.hostPlatform.system;
      target =
        {
          "aarch64-darwin" = {
            archive = "splash-${version}-arm64-macos26";
            hash = "sha256-t8FlRvZjqLpAJwlRJI2w7nxy7EgvZE+ldMrDDoCpJVo=";
          };
        }
        .${system} or (throw "splash: unsupported system ${system}");
    in
    stdenvNoCC.mkDerivation {
      pname = "splash";
      inherit version;

      src = fetchurl {
        url = "https://github.com/incoai/splash/releases/download/${version}/${target.archive}.tar.gz";
        inherit (target) hash;
      };
      sourceRoot = target.archive;

      installPhase = ''
        runHook preInstall
        mkdir -p "$out/libexec/splash" "$out/bin"
        cp -R . "$out/libexec/splash/"
        cat > "$out/bin/splash" <<'EOF'
        #!/bin/sh
        set -eu
        root='@out@/libexec/splash'
        exec "$root/python/bin/python3" "$root/install/launcher.py" "$@"
        EOF
        substituteInPlace "$out/bin/splash" --replace-fail '@out@' "$out"
        chmod 755 "$out/bin/splash"
        runHook postInstall
      '';

      # Preserve upstream's signed Mach-O binaries and bundled Python runtime.
      dontStrip = true;

      meta = {
        description = "Local inference engine for Apple Silicon";
        homepage = "https://github.com/incoai/splash";
        license = lib.licenses.asl20;
        mainProgram = "splash";
        sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
        platforms = [ "aarch64-darwin" ];
      };
    }
  ) { };
}
