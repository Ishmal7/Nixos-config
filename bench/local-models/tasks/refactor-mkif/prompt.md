Refactor the NixOS module below without changing its behavior. Output only the complete contents of `refactored.nix` and nothing else.

Original `original.nix`:
```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.workerPair;
in
{
  options.services.workerPair = {
    enable = lib.mkEnableOption "worker pair";
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.hello;
      description = "Package used by the workers";
    };
    withBeta = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to define the beta worker";
    };
    message = lib.mkOption {
      type = lib.types.str;
      default = "work";
      description = "Message passed to workers";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.worker-alpha = {
      description = "Worker alpha";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe cfg.package} --role alpha";
        Environment = [ "MESSAGE=${cfg.message}" ];
      };
    };

    systemd.services.worker-beta = lib.mkIf cfg.withBeta {
      description = "Worker beta";
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe cfg.package} --role beta";
        Environment = [ "MESSAGE=${cfg.message}" ];
      };
    };
  };
}
```

Requirements:
- `refactored.nix` must declare the same options with the same types and defaults.
- It must evaluate to the same `systemd.services.worker-alpha` and `systemd.services.worker-beta` configuration for every combination of options (including disabled, `withBeta = false`, custom package, and custom message).
- The two nearly identical service definitions must be generated from a single list of worker roles using `lib.genAttrs` or `lib.mapAttrs` rather than two duplicated literal blocks.
- The module must still evaluate cleanly.
