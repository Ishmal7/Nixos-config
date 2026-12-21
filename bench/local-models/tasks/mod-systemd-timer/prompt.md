Write a NixOS module in a single file. Output only the complete contents of `hello-timer.nix` and nothing else.

Requirements:
- The file is a NixOS module of the form `{ config, lib, pkgs, ... }:` with `let cfg = config.services.helloTimer; in`, an `options` attribute, and `config = lib.mkIf cfg.enable { ... };`.
- Define options under `services.helloTimer`:
  - `enable`: boolean, default false, declared with `lib.mkEnableOption`.
  - `message`: string, default `"hello"`.
  - `schedule`: string, default `"daily"`, a systemd OnCalendar expression.
- When enabled:
  - `systemd.services.hello-timer` has `description = "Print hello message"`, `serviceConfig.Type = "oneshot"`, `serviceConfig.ExecStart = "${pkgs.hello}/bin/hello"`, and `serviceConfig.Environment = [ "MESSAGE=${cfg.message}" ]`.
  - `systemd.timers.hello-timer` has `timerConfig.OnCalendar = cfg.schedule`, `timerConfig.Persistent = true`, and `wantedBy = [ "timers.target" ]`.
