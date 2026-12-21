Write a NixOS module in a single file. Output only the complete contents of `webroot.nix` and nothing else.

Requirements:
- The file is a NixOS module of the form `{ config, lib, pkgs, ... }:` with `let cfg = config.services.webRoot; in`, an `options` attribute, and `config = lib.mkIf cfg.enable { ... };`.
- Define options under `services.webRoot`:
  - `enable`: boolean, default false, declared with `lib.mkEnableOption`.
  - `hostName`: string, default `"example.local"`.
  - `port`: port, default `8080`.
  - `environment`: enum of `"dev"`, `"staging"`, `"prod"`, default `"dev"`.
  - `acmeEmail`: null or string (`lib.types.nullOr lib.types.str`), default `null`.
  - `extraAllowedHosts`: list of strings, default `[]`.
- When enabled:
  - Add an assertion that fails when `environment == "prod"` and `acmeEmail == null`. Any clear message is fine.
  - Write `environment.etc."webroot/config.json".text = builtins.toJSON { inherit (cfg) hostName port environment acmeEmail; allowedHosts = cfg.extraAllowedHosts; };`
