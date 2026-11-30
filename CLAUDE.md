# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a NixOS flake configuration ("Moskas' Dendritic Flake") managing multiple hosts using flake-parts for modular composition. It uses Lix (a Nix fork) as the package manager on all hosts.

## Common Commands

Enter the devshell first to get the development tools (nixfmt, deadnix, statix, sops, etc.):
```bash
nix develop
```

**Build a host configuration:**
```bash
nixos-rebuild build --flake ".#<hostname>"
```

**Switch a local host:**
```bash
nixos-rebuild switch --flake ".#<hostname>"
# Or using nh (preferred, wraps nixos-rebuild with better output):
nh os switch . -- --flake ".#<hostname>"
```

**Deploy to a remote host (devshell command):**
```bash
deploy <hostname>
# Equivalent to: nixos-rebuild switch --flake ".#<hostname>" --target-host <hostname> --ask-sudo-password
```

**Run the Doom Emacs config standalone** (fallback theme/font from `config.el`, state in
`~/.local/share/nix-doom-standalone`):
```bash
nix run .#doom-emacs
```

**Format Nix files:**
```bash
nixfmt-tree .    # formatter configured via flake's perSystem
# or inside devshell:
nixfmt <file>
```

**Lint/check:**
```bash
deadnix .        # find dead Nix code
statix check .   # lint Nix code
```

## Architecture

### Flake Structure

The flake uses `flake-parts` with `importTree` to automatically import all `.nix` files under `modules/` (excluding `flake.nix` itself). This means **every `.nix` file in `modules/` is automatically loaded** — no manual import list needed.

### Module Layout

```
modules/
  parts.nix               # flake-parts config: systems, home-manager flakeModule
  shells/default.nix      # devshell with tools + deploy command
  features/
    mosnix.nix            # moskasOptions: the moskas.* settings knobs (theme, fonts, bar position)
    hm.nix                # moskasHomeManager nixosModule (wires home-manager for moskas)
    profiles/
      server.nix          # `base` homeModule (shell essentials) + `server` nixosModule (headless hosts)
      terminal.nix        # `terminal` aggregate (nixosModule + homeModule): base + personal CLI apps
      graphical.nix       # `graphical` aggregate: terminal + niri/ly + GUI feature set
      lightweight.nix     # `lightweight` aggregate: terminal + sway/ly + light GUI set (no GL 3 needed)
    home/                 # individual home-manager program modules (each exported as homeModule)
    nixos/
      common/             # common nixosModule (nix settings, packages, overlays)
      stylix.nix          # stylixConfig nixosModule with moskas.colorscheme option
      niri.nix            # niri wayland compositor module
      laptop.nix, ly.nix, secureboot.nix
  hosts/
    <hostname>/
      default.nix         # imports hardware, disko, configuration, style
      configuration.nix   # host-specific nixosConfiguration + nixosModule definition
      hardware.nix        # hardware-configuration.nix equivalent
      disko.nix           # disk partitioning layout
      style.nix           # host-specific stylix/colorscheme settings (where present)
```

### Hosts

| Host | Role | Notes |
|------|------|-------|
| nagato | server | `server` |
| laffey | server | `server`, self-hosted services, nvidia |
| kasumi | server | `server`, kojin |
| kashino | desktop | `graphical`, Japanese keyboard layout |
| kinu | — | imports neither `terminal` nor `graphical` |
| shimakaze | WSL | `terminal` |
| noshiro | desktop | `graphical`, solarized-dark |
| glasgow | laptop | ThinkPad X220, `graphical`, niri, UPEK fingerprint reader via fprintd |
| akashi | laptop | ThinkPad X60 (GMA 950), `lightweight`, sway, foot |

### Key nixosModules (defined via flake-parts)

- `common` — baseline NixOS config: Lix, nix settings, dev tools (nh, nix-tree, nixd, etc.); imports `caches`
- `caches` — binary caches (nix-community, moskas, noctalia, nixos-cuda); shared by `common` and the installer ISO so installs substitute what hosts would
- `moskasHomeManager` — wires home-manager for user `moskas`: overlays, `moskasOptions` on both sides, and mirrors the NixOS `moskas.*` settings into home-manager
- `moskasOptions` — the `moskas.*` settings knobs (colorscheme, fonts, `desktop.bar.position`, `obs.cuda`); shared by NixOS and home-manager
- `server` — headless aggregate: `common` + `commonServer` (no docs) + home-manager with only the `base` homeModule (shell essentials, no mail/chat/feeds/AI tools).
- `terminal` / `graphical` / `lightweight` — feature aggregates, exported as both a nixosModule and a homeModule of the same name; the `terminal` homeModule is `base` plus personal CLI apps. The nixosModule wires home-manager and imports the matching homeModule; `graphical` also enables niri + ly; `lightweight` enables sway + ly with waybar and foot for hosts whose GPU cannot run niri, noctalia or kitty. Hosts import exactly one, then add extra features with plain imports (e.g. `home-manager.users.moskas.imports = [ self.homeModules.obs ];`). To add a feature to every host, add it to the aggregate's import list.
- `stylixConfig` — theming via stylix/base16; reads `moskas.colorscheme` (default: `gruvbox-dark-medium`)

### Adding a New Host

1. Create `modules/hosts/<hostname>/` with `default.nix`, `configuration.nix`, `hardware.nix`, `disko.nix`, and optionally `style.nix`. Host-specific home-manager settings go in `configuration.nix` under `home-manager.users.moskas`.
2. In `configuration.nix`, define `flake.nixosConfigurations.<hostname>` and `flake.nixosModules.<hostname>`, composing from existing modules (`common`, `terminal` or `graphical`, `stylixConfig`, etc.), then set any `moskas.*` overrides.
3. Files are auto-imported — no changes needed to `flake.nix`.

### Secrets

SOPS + age is used for secrets management (`sops-nix` input, `sops` and `age` in devshell).

### Theming

All theming goes through stylix. Override `moskas.colorscheme` per host to change the base16 scheme. The font stack defaults to Terminess Nerd Font throughout (`moskas.fonts.mono`).
