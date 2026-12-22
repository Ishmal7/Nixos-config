{ pkgs, config, lib, ... }:

let
  inherit (lib) mkEnableOption mkIf mkOption types;
  cfg = config.mySystem.apps.lubelogger;
in

{
  options.mySystem.apps.homepage = {
    enable = lib.mkEnableOption "lubelogger";
  };
  
  # configuration.nix
  services.lubelogger.port = 5000;
}

