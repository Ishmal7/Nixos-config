The following NixOS module parses, but evaluating it with `services.cacheCleaner.enable = true` fails:

```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.cacheCleaner;
in
{
  options.services.cacheCleaner = {
    enable = lib.mkEnableOption "cache cleaner";
    directory = lib.mkOption {
      type = lib.types.str;
      default = "/var/cache/cleaner";
      description = "Cache directory";
    };
  };
  config = lib.mkIf cfg.enable {
    systemd.tmpfiles."cache-cleaner" = {
      paths = [ "d ${cfg.directory} 0755 root root -" ];
    };
    systemd.services.cache-cleaner = {
      description = "Cache cleaner";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.coreutils}/bin/true";
      };
    };
  };
}
```

The error is:

```
error: The option `systemd.tmpfiles.cache-cleaner' does not exist.
```

Intended behavior: when enabled, create the tmpfiles rule `d ${cfg.directory} 0755 root root -` and define the `cache-cleaner` oneshot service shown above.

Fix the module so it evaluates and behaves as intended. Output only the complete corrected contents of `fixed.nix` and nothing else.
