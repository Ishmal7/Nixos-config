# NixOS configuration

Flake-based NixOS + Home Manager configuration for a small set of machines.
Hosts are assembled from shared modules under `modules/`, per-user config under
`users/`, and per-machine hardware/options under `hosts/`.

## Layout

```text
.
├── flake.nix
├── flake.lock
├── .sops.yaml
├── home
│   ├── hypr-de
│   │   ├── default.nix
│   │   └── hyprland.lua
│   ├── noctalia
│   │   └── default.nix
│   └── programs
│       ├── alacritty.nix
│       ├── color.nix
│       ├── default.nix
│       ├── fastfetch.nix
│       ├── git.nix
│       ├── neovim.nix
│       ├── opencode.nix
│       └── ssh.nix
├── hosts
│   ├── nuc
│   │   ├── default.nix
│   │   └── hardware-configuration.nix
│   └── vivobook
│       ├── default.nix
│       └── hardware-configuration.nix
├── lib
│   ├── default.nix
│   └── mkHost.nix
├── modules
│   ├── core
│   ├── desktop
│   ├── hardware
│   └── services
├── secrets
│   ├── github.yaml
│   ├── media.yaml
│   ├── Nas.yaml
│   └── nord.yaml
├── treefmt.nix
└── users
    └── james
        ├── default.nix
        └── home.nix
```

## How hosts are wired

- Every directory under `hosts/` that contains a `default.nix` becomes a
  `nixosConfigurations.<name>` output. Adding a machine does **not** require
  editing `flake.nix`.
- `networking.hostName` is set from the directory name by `lib/mkHost.nix`, so
  the directory name and the flake attribute are always the same.
- `hosts/<name>/default.nix` imports the hardware config and the shared module
  trees, then sets `system.stateVersion` and the `myOptions` toggles.
- An optional `hosts/<name>/meta.nix` can override the defaults passed to
  `mkHost`:

  ```nix
  {
    users = [ "james" "alice" ];
    # system = "aarch64-linux";
  }
  ```

  Without it, the host gets `users = [ "james" ]`.

## Adding a new host

### 1. Create the host directory

```sh
mkdir -p hosts/newhost
```

The directory name becomes the hostname and the flake attribute (`.#newhost`).
Use a DNS-safe name.

### 2. Generate the hardware configuration

On the target machine, from the repo root:

```sh
sudo nixos-generate-config --dir hosts/newhost
sudo chown -R "$USER":users hosts/newhost
rm hosts/newhost/configuration.nix   # template; the host file is default.nix
```

From an installer ISO with the target mounted at `/mnt`:

```sh
sudo nixos-generate-config --root /mnt
sudo cp /mnt/etc/nixos/hardware-configuration.nix hosts/newhost/
```

Do not hand-edit `hardware-configuration.nix`; regenerate it when the hardware
changes.

### 3. Write `hosts/newhost/default.nix`

Start from this template and drop the imports the machine does not need:

```nix
{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/core/default.nix
    ../../modules/hardware/default.nix
    ../../modules/services/default.nix
    ../../modules/desktop/default.nix
  ];

  # Set this to the NixOS release you installed, then leave it alone.
  system.stateVersion = "26.11";

  myOptions = {
    desktop = "none";              # "hyprland" | "cosmic" | "none"
    packages.apps = true;
    gaming.enable = false;
    media.enable = false;          # only one host should own the media stack
    hardware.nvidia.enable = false;
    hardware.displaylink.enable = false;
  };
}
```

Notes:

- `modules/core` already enables systemd-boot with UEFI variables. For a BIOS
  machine, override `boot.loader` in the host file.
- `modules/core` also defines the TrueNAS CIFS mounts and expects user `james`
  plus the `truenas_smb` secret. If this host should not mount the NAS, do not
  import `modules/core/default.nix` wholesale; import only the pieces you need.
- Only one host should set `media.enable = true`; the stack binds fixed ports
  and paths.

### 4. Give the host access to secrets

Secrets are decrypted with the host's SSH host key
(`/etc/ssh/ssh_host_ed25519_key`). The key must exist before sops can unlock
anything.

On the new host, once its host key exists:

```sh
nix shell nixpkgs#ssh-to-age -c ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub
```

If you are installing from scratch and the key does not exist yet, create it
before the first boot:

```sh
sudo mkdir -p /mnt/etc/ssh
sudo ssh-keygen -t ed25519 -f /mnt/etc/ssh/ssh_host_ed25519_key -N ""
nix shell nixpkgs#ssh-to-age -c ssh-to-age < /mnt/etc/ssh/ssh_host_ed25519_key.pub
```

Add the printed `age1...` key to `.sops.yaml`:

```yaml
keys:
  - &newhost age1...
creation_rules:
  - path_regex: secrets/[^/]+\.(yaml|json|env|ini)$
    key_groups:
    - age:
      - *james
      - *vivobook
      - *nuc
      - *newhost
```

Then rewrap every secret so the new key can decrypt it. Run this on a machine
that already has access (for example, `vivobook` with
`SOPS_AGE_KEY_FILE=/home/james/.config/sops/age/keys.txt`):

```sh
sops updatekeys secrets/*.yaml
```

Commit `.sops.yaml` and the updated secret files together.

If the host boots before its key is in `.sops.yaml`, boot it once without the
secret-dependent services, add the key, then deploy the full config.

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

Users are declared in two places:

- `users/<name>/default.nix` — system account (uid, groups)
- `users/<name>/home.nix` — Home Manager profile

Then list the user on the host, either in `hosts/<host>/meta.nix`:

```nix
{ users = [ "james" "alice" ]; }
```

or by changing the default in `flake.nix` (`hostArgs`). The user's `home.nix`
must set `home.username`, `home.homeDirectory`, and `home.stateVersion`.

## Checking changes

```sh
nix fmt                    # format everything
nix flake check            # formatting only; does not evaluate hosts
nix eval --raw .#nixosConfigurations.newhost.config.system.build.toplevel.drvPath
```

`nix flake check` only runs the treefmt check, so a host can fail to evaluate
and still pass. The `nix eval` above is the quick smoke test; use
`nixos-rebuild build` for a full build.
