{ config, lib, pkgs, ... }:

let
  inherit (lib) mkIf mkOption mkEnableOption mapAttrs nameValuePair optionals types;
  cfg = config.mySystem.apps.mqtt;

  #secrets for users contained in sops-nix
  secretName = user : "mqtt-${user}";
in
{
  
}
