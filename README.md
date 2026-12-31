# nix-config

A cross-machine, cross-OS Nix flake configuration for NixOS and macOS (nix-darwin), managing
packages, dotfiles and system settings for a single user across multiple hosts.

Built around the [Dendritic Pattern](#the-dendritic-pattern).

---

## The Dendritic Pattern

This repository follows the **Dendritic Pattern**: configuration files (except the entry points
`flake.nix` and host `default.nix` files) are [flake-parts](https://flake.parts) modules. Modules are
organised by **feature** and **hardware**, not by host or configuration class, while reusable package
and overlay helpers live under `modules/software/`. A single feature or hardware file can cover NixOS
system config, nix-darwin system config and Home Manager config all in one place.

New files directly under `modules/features/` are reserved for broad, cohesive capability categories,
not individual apps or tools. Add app/tool configuration to an existing category first (such as
`communication`, `coding`, `gaming`, or `music`), use `modules/hardware/` for device-specific
configuration, and use `modules/software/` for package/overlay helpers. Create a feature file only
when no existing category fits and it forms a genuinely distinct, reusable capability category. This
convention applies to new work; existing legacy files do not all need to be reorganized.

```nix
# modules/features/terminal.nix — one file owns everything "terminal" touches
{
  flake.modules.nixos.terminal     = { ... };   # system-level (NixOS)
  flake.modules.darwin.terminal    = { ... };   # system-level (macOS)
  flake.modules.homeManager.terminal = { ... }; # user-level (both platforms)
}
```

[`import-tree`](https://github.com/vic/import-tree) auto-imports module `.nix` files under
`modules/`, so dropping a new module in is enough — no manual registration in `flake.nix` needed.
Raw package and overlay helpers imported by other files begin with `_` so they are not auto-imported.

**Why this pattern?**

- **Locality** - all config for a feature lives in one file.
- **No `specialArgs` pass-thru** - values are shared through the top-level `config` attrset
  instead of being threaded through `specialArgs`/`extraSpecialArgs`.
- **Free file paths** - files can be renamed, moved, or split without breaking anything. The path
  is just a name.
- **Automatic importing** - any module file added under `modules/` is picked up immediately;
  underscore-prefixed raw helpers are imported explicitly.

**Sources & further reading**

- [`mightyiam/dendritic`](https://github.com/mightyiam/dendritic) — canonical pattern documentation
- [NixOS Discourse - The dendritic pattern](https://discourse.nixos.org/t/the-dendritic-pattern/61271) — original discussion thread
- [YouTube — Elevate Your Nix Config With Dendritic Pattern](https://www.youtube.com/watch?v=-TRbzkw6Hjs) — video walkthrough

---

## Folder Architecture

```
NixConfig/
├── flake.nix                        # Entry point — delegates to flake-parts via import-tree
├── flake.lock                       # Pinned input revisions
│
├── modules/                         # All Nix configuration logic (auto-imported by import-tree)
│   ├── flake-modules.nix            # Registers flake-parts + home-manager flake modules
│   ├── helpers.nix                  # Global options: username, supported systems, path helpers
│   ├── features/                    # Feature modules — one file per capability
│   ├── hardware/                    # Hardware-specific modules (graphics, RODECaster)
│   ├── models/                      # Local model serving (Splash launchd agents; Studio only)
│   ├── software/                    # Reusable package/overlay helpers; raw files start with _
│   ├── hosts/
│   │   ├── nixstation/              # Primary Linux host (fully configured)
│   │   │   ├── default.nix          # Assembles nixosConfiguration from feature modules
│   │   │   ├── configuration.nix    # Boot, networking, display manager, users, locale
│   │   │   └── hardware-configuration.nix  # Filesystems, Bluetooth, AMD CPU
│   │   ├── macbook/
│   │   │   ├── default.nix          # Personal macOS host (nix-darwin + Homebrew)
│   │   │   └── configuration.nix    # macOS system settings, apps, Homebrew config
│   │   ├── macbook-cookunity/
│   │   │   ├── default.nix          # Work macOS host (nix-darwin + Homebrew)
│   │   │   └── configuration.nix    # macOS system settings, apps, Homebrew config
│   │   └── studio/
│   │       ├── default.nix          # Studio macOS host (nix-darwin)
│   │       └── configuration.nix    # macOS system settings
│   └── users/
│       └── christopher.nix          # Minimal Home Manager base: username + stateVersion
└── assets/                          # Static files symlinked into $HOME at activation time
```

### Key design decisions

| Decision | Rationale |
|---|---|
| `config.flake.username` | Username is declared once in `helpers.nix`, never hardcoded elsewhere |
| `helpers.mkAssetsPath` | Returns a Nix store path to `assets/<path>` — used at eval time |
| `helpers.mkAssetsStringPath` | Returns a string `~/nix-config/assets/<path>` — used for live symlinks that must not enter the store |
| `helpers.mkConfigPath` / `mkHomePath` | All `~/.config/` and `~/` paths go through helpers; no raw string paths scattered around |
| `helpers.mkHybrid` | Wraps a Home Manager module to conditionally apply config per platform (Linux vs. macOS) |
| `mkOutOfStoreSymlink` for `assets/nvim/` | Neovim config edits take effect immediately without a rebuild |
| Secret pipeline | `env.template` + `secure-env-refresh.sh` — rbw secrets render to a local cache, never into the Nix store |

---

## Hosts

| Host | Platform | Status | Description |
|---|---|---|---|
| `nixstation` | `x86_64-linux` | Active | Main Linux desktop — AMD, Niri, DankMaterialShell |
| `macbook` | `aarch64-darwin` | Active | Personal MacBook — nix-darwin + Homebrew |
| `macbook-cookunity` | `aarch64-darwin` | Active | Work MacBook — nix-darwin + Homebrew |
| `studio` | `aarch64-darwin` | Active | Studio Mac — nix-darwin |

---

## Getting Started

### Validate (no build)

```bash
nix flake check
```

### Build without applying

```bash
nix build .#nixosConfigurations.nixstation.config.system.build.toplevel
```

### Dry-run (build without activating)

```bash
sudo nixos-rebuild dry-activate --flake .#nixstation
```

### Apply — Linux

```bash
sudo nixos-rebuild switch --flake .#nixstation
```

> **One-time setup — make `switch` work without `--flake`**
>
> `nixos-rebuild` only auto-detects this flake if `/etc/nixos/flake.nix` exists. Create it as a
> symlink to the repo (this is why the `switch` alias is just `sudo nixos-rebuild switch`):
>
> ```bash
> sudo ln -sfn /home/christopher/nix-config/flake.nix /etc/nixos/flake.nix
> ```
>
> With that in place, `nixos-rebuild` resolves the symlink, uses its parent directory as the flake
> path, and picks `nixosConfigurations.nixstation` from the hostname. Without it, plain `switch`
> fails with `file 'nixos-config' was not found in the Nix search path`. The symlink lives in
> `/etc/nixos`, a mutable directory NixOS leaves alone, so it survives every rebuild.

### Apply — macOS

```bash
darwin-rebuild switch --flake .#macbook
# or using the shell alias:
switch
```

### Update all inputs

```bash
nix flake update
```

### Update a single input

```bash
nix flake update nixpkgs
```

### Format all Nix files

```bash
nixfmt **/*.nix
```

---

## Tools configuration

### Howdy

For adding a face for howdy, run:
```bash
sudo howdy add
```

### Ankama Launcher

The launcher (`pkgs.ankama-launcher`) is pinned in nixpkgs to a Wayback Machine snapshot of the
official AppImage. The overlay in `modules/software/_ankama-launcher-overlay.nix` additionally
disables its built-in auto-updater (it crashes on NixOS — it only works when running as a real
AppImage), so launcher updates always come from the package, never from the app itself.

To update to a newer launcher version:

1. Check the latest upstream version:
   ```bash
   curl -s https://launcher.cdn.ankama.com/installers/production/latest-linux.yml | head -1
   ```
2. Update the nixpkgs pin — the package is usually bumped within days of a release:
   ```bash
   nix flake update nixpkgs
   ```
3. If nixpkgs hasn't caught up yet, bump it manually in
   `modules/software/_ankama-launcher-overlay.nix`:
   - Create a snapshot of
     `https://launcher.cdn.ankama.com/installers/production/Ankama%20Launcher-Setup-x86_64.AppImage`
     on [web.archive.org](https://web.archive.org/save) — don't use the CDN URL directly, it is not
     versioned and breaks on every upstream release.
   - In the overlay, replace `inherit (prev.ankama-launcher) pname version src;` with an explicit
     `pname`, `version` and `src = fetchurl { url = "<snapshot-url>"; hash = "<hash>"; };`
   - Get the hash with:
     ```bash
     nix store prefetch-file --hash-type sha256 "<snapshot-url>"
     ```
4. Apply the update:
   ```bash
   sudo nixos-rebuild switch --flake .#nixstation
   ```

Note: if Ankama ever changes the auto-updater config key, the build fails loudly with
`updater feed URL not found in app.asar` — adjust the `postExtract` patch in
`modules/software/_ankama-launcher-overlay.nix` accordingly (the replacement string must stay the
exact same byte length).

### Local models

Local inference is configured in `modules/models/`, a `flake.modules.darwin.models` module imported
**only by `studio`** (`modules/hosts/studio/default.nix`). It serves models with
[Splash](https://github.com/incoai/splash) — an Apple Silicon inference server packaged by the
`_splash-overlay` in `modules/software/` — and installs the Unsloth Desktop cask. The agent CLIs
that talk to these models (OpenCode, OpenBot, Codex, Claude Code) live separately in
`modules/features/ai.nix`.

Layout:

| File | Role |
|---|---|
| `modules/models/default.nix` | Entry point: splash overlay, `pkgs.splash`, Unsloth cask, and the `launchd.agents` wiring |
| `modules/models/_glimmer.nix` | Muse Glimmer 1.5 30B Abliterated declaration — port 8100, INT4, 651K context, default reasoning effort `medium`, bound to all interfaces with an allowed-host allowlist |
| `modules/models/_qwen4.nix` | Qwen4 35B A3B Heretic declaration — port 8099, NVFP4 KV, 512K context, currently `enabled = false` |
| `modules/models/_splash-agent.nix` | Shared `launchd.serviceConfig` builder (env vars, `RunAtLoad`/`KeepAlive`, log paths); each `_*.nix` spec only carries its splash arguments |

Model weights are **not** stored in this repo. Qwen4 is disabled and its weights are not currently
installed; its configuration expects `~/Models/Qwen4-Heretic/` (GGUF + mmproj + draft model) when
re-enabled. Glimmer is fetched from Hugging Face
(`Nu0p/Muse-Glimmer-1.5-30B-Abliterated-GGUF:INT4-Q4_K`) into the Splash
cache under `~/.local/share/splash` (Hugging Face cache: `~/.cache/huggingface`).

**Maintaining models**

- **Add a model**: create `modules/models/_<name>.nix` returning `enabled`, `logName`, and `args`
  (splash arguments after `serve`), then register it in the `launchd.agents` set in
  `modules/models/default.nix`. Add a matching OpenCode provider in
  `assets/opencode-config/opencode.darwin.json` — port, `--served-model-name`, and context/output
  limits are duplicated there and must be kept in sync with the spec.
- **Enable / disable a model**: flip `enabled` in its spec. Only one large local model runs at a
  time — enabling a second one will contend for memory (the Qwen service is disabled while Glimmer
  is being evaluated).
- **Bump Splash**: update `version`, URL, `sourceRoot`, and hash in
  `modules/software/_splash-overlay.nix` (see its header comment).
- **Verify**: `nix flake check --all-systems`, then `sudo darwin-rebuild switch --flake .#studio`
  and confirm the agent in `launchctl list | grep -i splash` (enabled models only) and its log
  under `~/Library/Logs/<logName>.log`.
