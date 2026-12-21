Write the host module `hosts/gamma.nix` for a small NixOS flake repository. Output only the complete contents of `hosts/gamma.nix` and nothing else.

The repository already contains these files:

`flake.nix`:
```nix
{
  description = "bench mini flake";
  outputs = { self }:
    let
      pkgs = import <nixpkgs> { };
      host = name: import <nixpkgs/nixos> {
        system = "x86_64-linux";
        configuration = {
          imports = [ ./hosts/${name}.nix ];
          nixpkgs.pkgs = pkgs;
        };
      };
    in
    {
      nixosConfigurations.gamma = host "gamma";
    };
}
```

`modules/base.nix`:
```nix
{ lib, ... }:
{
  options.bench.hostName = lib.mkOption {
    type = lib.types.str;
    default = "unnamed";
    description = "Name of this host";
  };
  options.bench.role = lib.mkOption {
    type = lib.types.enum [ "server" "client" ];
    default = "client";
    description = "Role of this host";
  };
}
```

`modules/worker.nix`:
```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.workers;
in
{
  options.services.workers = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule ({ name, ... }: {
      options = {
        enable = lib.mkEnableOption "worker instance";
        message = lib.mkOption {
          type = lib.types.str;
          default = name;
          description = "Message passed to the worker";
        };
        priority = lib.mkOption {
          type = lib.types.int;
          default = 10;
          description = "Scheduling priority";
        };
      };
    }));
    default = { };
    description = "Worker instances";
  };
  config = lib.mkIf (cfg != { }) {
    systemd.services = lib.mapAttrs' (name: w: lib.nameValuePair "worker-${name}" (lib.mkIf w.enable {
      description = "Worker ${name}";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.hello}/bin/hello";
        Environment = [
          "MESSAGE=${w.message}"
          "PRIORITY=${toString w.priority}"
        ];
      };
    })) cfg;
  };
}
```

Requirements for `hosts/gamma.nix`:
- It is a NixOS module that imports `../modules/base.nix` and `../modules/worker.nix`.
- It sets `bench.hostName = "gamma"` and `bench.role = "server"`.
- It defines three worker instances under `services.workers`:
  - `alpha`: enabled, message `"alpha job"`, priority `5`.
  - `beta`: enabled, leaving message and priority at their defaults.
  - `disabled`: not enabled.
- The resulting host configuration must evaluate cleanly.
