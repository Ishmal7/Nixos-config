Write a NixOS module in a single file. Output only the complete contents of `fetchfeed.nix` and nothing else.

Requirements:
- The file is a NixOS module of the form `{ config, lib, pkgs, ... }:` with `let cfg = config.services.fetchFeed; in`, an `options` attribute, and `config = lib.mkIf cfg.enable { ... };`.
- Define options under `services.fetchFeed`:
  - `enable`: boolean, default false, declared with `lib.mkEnableOption`.
  - `url`: string, required (no default).
  - `outputDir`: string, default `"/var/lib/fetchfeed"`.
- When enabled, define `systemd.services.fetch-feed` with:
  - `description = "Fetch feed"`
  - `after = [ "network-online.target" ]`
  - `wants = [ "network-online.target" ]`
  - `serviceConfig.Type = "oneshot"`
  - `serviceConfig.ExecStart` running `${pkgs.curl}/bin/curl` with `--fail`, `--silent`, `--show-error`, `--output`, the file `${cfg.outputDir}/feed.xml`, and `cfg.url`.
  - `serviceConfig.DynamicUser = true`
  - `serviceConfig.StateDirectory = "fetchfeed"`
  - `serviceConfig.ReadWritePaths = [ cfg.outputDir ]`
  - `serviceConfig.ProtectSystem = "strict"`
  - `serviceConfig.ProtectHome = true`
  - `serviceConfig.PrivateTmp = true`
  - `serviceConfig.NoNewPrivileges = true`
