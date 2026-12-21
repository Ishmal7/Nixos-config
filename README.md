# NixOS configuration

Flake-based NixOS + Home Manager configuration for a small set of machines.
System modules live in `modules/nixos` and expose `mySystem.*` options. Home
Manager modules live in `modules/home` and expose `myUser.*` options. Hosts only
choose hardware and features; they never name users or import dotfiles.

## Layout

```text
.
├── flake.nix                     # inputs and output wiring only
├── flake.lock
├── .sops.yaml                    # per-scope age recipients
├── treefmt.nix
├── lib/
│   ├── default.nix               # mkHost / mkHosts (host discovery)
│   └── mkHost.nix                # sops + HM + vpn-confinement + noctalia wiring
├── hosts/
│   ├── nuc/
│   │   ├── default.nix           # mySystem.* toggles
│   │   └── hardware-configuration.nix
│   └── vivobook/
│       ├── default.nix
│       ├── hardware-configuration.nix
│       └── disks.nix             # extra filesystems (/mnt/DATA)
├── modules/
│   ├── nixos/                    # mySystem.*
│   │   ├── default.nix
│   │   ├── core/                 # boot, locale, networking, nix, fonts, sops, users, packages
│   │   ├── desktop/              # default, hyprland, cosmic, sddm, plymouth
│   │   ├── hardware/             # audio, nvidia, displaylink
│   │   └── services/             # ssh, tailscale, cups, upower, steam, nas, apps/
│   │       └── apps/             # per-app modules; media/ is one complete app
│   └── home/                     # myUser.*
│       ├── default.nix
│       ├── host-bridge.nix       # the only HM file that reads osConfig
│       ├── shell/                # starship, fastfetch, ssh
│       ├── dev/                  # git, neovim, opencode
│       └── desktop/              # alacritty, hyprland/, noctalia/, color.nix
├── users/
│   ├── default.nix               # imports every users/*/
│   └── james/
│       ├── default.nix           # system account + home-manager.users.james
│       └── home.nix              # myUser.* profile
└── secrets/
    ├── hosts/
    │   ├── common/
    │   │   └── truenas.yaml      # all hosts + the admin user
    │   └── nuc/
    │       ├── media.yaml        # NUC + the admin user
    │       └── nord.yaml         # NUC + the admin user
    └── users/
        └── james/
            ├── github.yaml       # user only
            └── proxmox.yaml      # user only
```

## How hosts are wired

- Every directory under `hosts/` that contains a `default.nix` becomes a
  `nixosConfigurations.<name>` output. Adding a machine does not require
  editing `flake.nix`.
- `lib/mkHost.nix` imports `modules/nixos`, `users`, and the host, and wires
  `sops-nix`, `home-manager`, `vpn-confinement`, and Noctalia. There are no
  `specialArgs`, so modules never receive an `inputs` argument.
- `networking.hostName` is the host directory name.
- A host sets only `system.stateVersion`, hardware imports, disk mounts, and
  `mySystem.*` toggles. It never names users: every `users/*/` directory is
  discovered, and `mySystem.users` defaults to all of them.
- Home Manager modules gate on `myUser.*`. `modules/home/host-bridge.nix` is the
  only HM file that reads the host through `osConfig`.

## Adding a host

### 1. Create the host directory

```sh
mkdir -p hosts/newhost
```

The directory name becomes the hostname and the flake attribute (`.#newhost`).

### 2. Generate the hardware configuration

On the target machine, from the repo root:

```sh
sudo nixos-generate-config --dir hosts/newhost
sudo chown -R "$USER":users hosts/newhost
rm hosts/newhost/configuration.nix
```

From an installer ISO with the target mounted at `/mnt`:

```sh
sudo nixos-generate-config --root /mnt
sudo cp /mnt/etc/nixos/hardware-configuration.nix hosts/newhost/
```

Do not hand-edit `hardware-configuration.nix`; regenerate it when the hardware
changes. Put extra mounts in `hosts/newhost/disks.nix` and import it instead of
growing `default.nix`.

### 3. Write `hosts/newhost/default.nix`

```nix
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    # ./disks.nix
  ];

  # Set this to the NixOS release you installed, then leave it alone.
  system.stateVersion = "26.11";

  mySystem = {
    desktop.environment = "none";   # "hyprland" | "cosmic" | "none"
    packages.apps = true;
    nas.enable = true;
    hardware.nvidia.enable = false;
    hardware.displaylink.enable = false;
  };
}
```

Notes:

- `modules/nixos/core` enables systemd-boot with UEFI variables. For a BIOS
  machine, override `boot.loader` in the host file.
- `mySystem.nas.enable` mounts the TrueNAS CIFS shares and expects the
  `truenas_smb` secret. It grants the `truenas-*` groups to every user in
  `mySystem.users`.
- Only one host should enable `mySystem.media`. That host must also set
  `mySystem.media.secretsFile` and `mySystem.media.nordSecretsFile`; see the NUC
  host for the shape.

### 4. Give the host access to secrets

Host-scoped secrets are decrypted with the host SSH key
(`/etc/ssh/ssh_host_ed25519_key`). The key must exist before sops can unlock
anything.

On the new host, once its host key exists:

```sh
nix shell nixpkgs#ssh-to-age -c ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub
```

For a fresh install, create the key before the first boot:

```sh
sudo mkdir -p /mnt/etc/ssh
sudo ssh-keygen -t ed25519 -f /mnt/etc/ssh/ssh_host_ed25519_key -N ""
nix shell nixpkgs#ssh-to-age -c ssh-to-age < /mnt/etc/ssh/ssh_host_ed25519_key.pub
```

Add the printed `age1...` key to `.sops.yaml` under the scopes the host needs:

```yaml
keys:
  - &newhost age1...
creation_rules:
  - path_regex: secrets/hosts/common/[^/]+\.yaml$
    key_groups:
      - age: [*james, *vivobook, *nuc, *newhost]
```

Then rewrap the affected files on a machine that already has access:

```sh
export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt
sops updatekeys secrets/hosts/common/truenas.yaml
```

Commit `.sops.yaml` and the updated secret files together.

### 5. Build and switch

Always build before switching:

```sh
sudo nixos-rebuild build --flake .#newhost
sudo nixos-rebuild switch --flake .#newhost
```

For a remote machine:

```sh
nixos-rebuild switch --flake .#newhost \
  --target-host james@newhost --use-remote-sudo
```

## Adding a user

All `users/*/` directories are imported automatically by `users/default.nix`,
and every discovered user is active on every host by default.

1. Copy `users/james` to `users/<name>`.
2. In `users/<name>/default.nix`, set the uid, description, groups, and
   `home-manager.users.<name>.imports`. Keep the gate on `mySystem.users`.
3. In `users/<name>/home.nix`, set `home.stateVersion`, packages, and
   `myUser.*` options.

No flake or host edit is needed. A host that should exclude a discovered user
can set `mySystem.users` explicitly, but it should not need to name accounts
just to include them. Home Manager derives `home.username` and
`home.homeDirectory` from `users.users.<name>`.

## Secrets

| File | Scoped to | Declared in |
|---|---|---|
| `hosts/common/truenas.yaml` | all hosts + admin user | `services/nas.nix` |
| `hosts/nuc/media.yaml` | NUC + admin user | `services/apps/media/{transmission,arr}.nix` |
| `hosts/nuc/nord.yaml` | NUC + admin user | `services/apps/media/vpn.nix` |
| `users/james/github.yaml` | admin user | `users/james/home.nix` (HM sops) |
| `users/james/proxmox.yaml` | admin user | `users/james/home.nix` (HM sops) |

Host secrets decrypt with the host SSH key. User secrets use Home Manager sops
and decrypt with the user's age key at `~/.config/sops/age/keys.txt`; host keys
cannot read them. Bootstrap that key once per machine before switching, or the
Home Manager activation will fail.

Editing a secret requires the matching age key:

```sh
export SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt
sops secrets/hosts/nuc/media.yaml
```

Never decrypt a secret to a pipe or command line.

## Checking changes

```sh
nix fmt
nix eval --raw .#nixosConfigurations.nuc.config.system.build.toplevel.drvPath
nix eval --raw .#nixosConfigurations.vivobook.config.system.build.toplevel.drvPath
```

`nix flake check` now includes the host toplevels as well as the formatting
check, so it is heavy (kernel, NVIDIA). The two `nix eval` commands above are
the quick smoke test before a full `nixos-rebuild build`.
