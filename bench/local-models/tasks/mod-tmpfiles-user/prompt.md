Write a NixOS module in a single file. Output only the complete contents of `appdata.nix` and nothing else.

Requirements:
- The file is a NixOS module of the form `{ config, lib, pkgs, ... }:` with `let cfg = config.services.appData; in`, an `options` attribute, and `config = lib.mkIf cfg.enable { ... };`.
- Define options under `services.appData`:
  - `enable`: boolean, default false, declared with `lib.mkEnableOption`.
  - `user`: string, default `"appdata"`.
  - `group`: string, default `"appdata"`.
  - `directory`: string, default `"/var/lib/appdata"`.
  - `mode`: string, default `"0750"`.
- When enabled:
  - Define `users.users.${cfg.user} = { isSystemUser = true; group = cfg.group; home = cfg.directory; createHome = true; };`
  - Define `users.groups.${cfg.group} = { };`
  - Define `systemd.tmpfiles.rules = [ "d ${cfg.directory} ${cfg.mode} ${cfg.user} ${cfg.group} -" ];`
