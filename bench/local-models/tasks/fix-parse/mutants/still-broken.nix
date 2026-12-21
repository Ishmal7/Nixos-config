{ config, lib, pkgs, ... }:
let
  cfg = config.services.demoText;
in
{
  options.services.demoText = {
    enable = lib.mkEnableOption "demo text"
    text = lib.mkOption {
      type = lib.types.str;
      default = "hello";
      description = "Text to write";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.etc."demo-text".text = cfg.text;
  };
}
