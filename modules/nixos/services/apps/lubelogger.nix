{ pkgs, config, lib, ... }:

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.lubelogger;
in

{
  options.mySystem.apps.homepage = {
    enable = lib.mkEnableOption "lubelogger";
}

