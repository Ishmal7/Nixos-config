Write a NixOS module in a single file. Output only the complete contents of `hello-daemon.nix` and nothing else.

Requirements:
- The file is a NixOS module of the form `{ config, lib, pkgs, ... }:` with `let cfg = config.services.helloDaemon; in`, an `options` attribute, and `config = lib.mkIf cfg.enable { ... };`.
- Define options under `services.helloDaemon`:
  - `enable`: boolean, default false, declared with `lib.mkEnableOption`.
  - `package`: package, default `pkgs.hello`.
  - `listenAddress`: string, default `"127.0.0.1"`.
  - `port`: port, default `8080`.
  - `extraArgs`: list of strings, default `[]`.
- When enabled, define `systemd.services.hello-daemon` with:
  - `description = "Hello daemon"`
  - `wantedBy = [ "multi-user.target" ]`
  - `after = [ "network.target" ]`
  - `serviceConfig.Restart = "on-failure"`
  - `serviceConfig.DynamicUser = true`
  - `serviceConfig.ExecStart` set to `lib.getExe cfg.package` followed by `--listen <listenAddress>:<port>` and then every entry of `extraArgs` shell-escaped (for example with `lib.escapeShellArg`).
