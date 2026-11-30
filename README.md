First NixOS config

```text
.
├── flake.lock
├── flake.nix
├── home
│   ├── hypr-de
│   │   ├── default.nix
│   │   └── hyprland.lua
│   ├── noctalia
│   │   └── default.nix
│   └── programs
│       ├── alacritty.nix
│       ├── color.nix
│       ├── default.nix
│       ├── fastfetch.nix
│       ├── git.nix
│       ├── neovim.nix
│       ├── opencode.nix
│       └── ssh.nix
├── hosts
│   ├── nuc
│   │   ├── default.nix
│   │   └── hardware-configuration.nix
│   └── vivobook
│       ├── default.nix
│       └── hardware-configuration.nix
├── lib
│   ├── default.nix
│   └── mkHost.nix
├── modules
│   ├── core
│   │   ├── boot.nix
│   │   ├── default.nix
│   │   ├── fonts.nix
│   │   ├── locale.nix
│   │   ├── mount.nix
│   │   ├── networking.nix
│   │   ├── nix.nix
│   │   ├── packages.nix
│   │   └── secrets.nix
│   ├── desktop
│   │   ├── cosmic.nix
│   │   ├── default.nix
│   │   ├── hypr-de
│   │   │   └── hyprland.nix
│   │   ├── plymouth.nix
│   │   └── sddm.nix
│   ├── hardware
│   │   ├── audio.nix
│   │   ├── default.nix
│   │   ├── displaylink.nix
│   │   └── nvidia.nix
│   └── services
│       ├── cups.nix
│       ├── default.nix
│       ├── media
│       │   ├── arr.nix
│       │   ├── default.nix
│       │   ├── proxy.nix
│       │   ├── secrets.nix
│       │   ├── shelfmark.nix
│       │   ├── transmission.nix
│       │   └── vpn.nix
│       ├── ssh.nix
│       ├── steam.nix
│       ├── tailscale.nix
│       └── upower.nix
├── README.md
├── secrets
│   ├── github.yaml
│   ├── media.yaml
│   ├── Nas.yaml
│   └── nord.yaml
├── treefmt.nix
└── users
    └── james
        ├── default.nix
        └── home.nix
```
