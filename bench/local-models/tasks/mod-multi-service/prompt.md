Write a NixOS module in a single file. Output only the complete contents of `stack.nix` and nothing else.

Requirements:
- The file is a NixOS module of the form `{ config, lib, pkgs, ... }:` with `let cfg = config.services.stack; in`, an `options` attribute, and `config = lib.mkIf cfg.enable { ... };`.
- Define options under `services.stack`:
  - `enable`: boolean, default false, declared with `lib.mkEnableOption`.
  - `package`: package, default `pkgs.hello`.
  - `frontendPort`: port, default `3000`.
  - `backendPort`: port, default `8000`.
- When enabled define two systemd services:
  - `systemd.services.stack-backend`: `description = "Stack backend"`, `wantedBy = [ "multi-user.target" ]`, `serviceConfig.Restart = "on-failure"`, `serviceConfig.ExecStart = "${lib.getExe cfg.package} --backend ${toString cfg.backendPort}"`.
  - `systemd.services.stack-frontend`: `description = "Stack frontend"`, `after = [ "stack-backend.service" ]`, `wants = [ "stack-backend.service" ]`, `wantedBy = [ "multi-user.target" ]`, `serviceConfig.Restart = "on-failure"`, `serviceConfig.ExecStart = "${lib.getExe cfg.package} --frontend ${toString cfg.frontendPort}"`.
