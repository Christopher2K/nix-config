# Overlay installing the latest upstream t3code (0.1.13) ahead of nixpkgs,
# which still ships 0.1.8. The packaging in _t3code/ is vendored from the
# pending nixpkgs update PR (NixOS/nixpkgs#589125) so every host gets the
# current stable release without waiting for a nixpkgs bump.
#
# Underscore prefix keeps import-tree from auto-importing this as a module;
# features/coding/coding.nix applies it as (import ../../software/_t3code-overlay.nix).
#
# To bump: update version/src hash and pnpmDeps hash in _t3code/unwrapped.nix
# (and the Rust cargo hashes in _t3code/{resource-monitor,capture-helper}.nix).
final: prev: {
  t3code-unwrapped = final.callPackage ./_t3code/unwrapped.nix { };

  t3code = final.callPackage ./_t3code/package.nix {
    t3code-unwrapped = final.t3code-unwrapped;
  };
}
