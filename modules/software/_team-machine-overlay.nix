# Overlay adding Team Machine, which isn't packaged in nixpkgs yet; use the
# official signed, checksummed release binaries. Underscore prefix keeps
# import-tree from auto-importing this as a module; features/coding/coding.nix
# pulls it in explicitly. To bump: update version and every target hash.
final: prev: {
  team-machine = final.callPackage (
    {
      lib,
      stdenvNoCC,
      fetchurl,
    }:
    let
      version = "0.1.0";
      targets = {
        "x86_64-linux" = {
          target = "linux-x86_64";
          hash = "sha256-sRhabhPZDLuFGU+p0kGIcDlTC7fZ9SLytL7JTxPhfqw=";
        };
        "aarch64-linux" = {
          target = "linux-arm64";
          hash = "sha256-y9Nf8RCDlK74bU+aafG3mZuygGH+pQ6+TdrdtusMsmc=";
        };
        "aarch64-darwin" = {
          target = "macos-arm64";
          hash = "sha256-7eXbYBSURHBqnEKZZM8+AtCxrJ896tGe+Y9HSZdbjmw=";
        };
      };
      system = stdenvNoCC.hostPlatform.system;
      target = targets.${system} or (throw "team-machine: unsupported system ${system}");
    in
    stdenvNoCC.mkDerivation {
      pname = "team-machine";
      inherit version;

      src = fetchurl {
        url = "https://teammachine.sh/releases/v${version}/tm-${target.target}";
        inherit (target) hash;
      };

      dontUnpack = true;

      installPhase = ''
        runHook preInstall
        install -Dm755 "$src" "$out/libexec/tm"
        mkdir -p "$out/bin"
        cat > "$out/bin/tm" <<'EOF'
        #!/bin/sh
        set -eu
        source="@out@/libexec/tm"
        install_root="$HOME/.local/share/team-machine/nix-@version@"
        installed="$install_root/tm"
        if [ ! -x "$installed" ] || ! cmp -s "$source" "$installed"; then
          mkdir -p "$install_root"
          stage="$install_root/.tm.$$"
          cp "$source" "$stage"
          chmod 755 "$stage"
          mv -f "$stage" "$installed"
        fi
        exec "$installed" "$@"
        EOF
        substituteInPlace "$out/bin/tm" \
          --replace-fail '@out@' "$out" \
          --replace-fail '@version@' '${version}'
        chmod 755 "$out/bin/tm"
        runHook postInstall
      '';

      # Team Machine writes its embedded relay helper beside the real binary.
      # Execute a per-user copy so that never writes to the read-only Nix store.
      # Preserve upstream's signed Mach-O on macOS.
      dontStrip = true;

      meta = {
        description = "Run a fleet of coding agents across your machines";
        homepage = "https://teammachine.sh";
        license = lib.licenses.mit;
        mainProgram = "tm";
        sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
        platforms = builtins.attrNames targets;
      };
    }
  ) { };
}
