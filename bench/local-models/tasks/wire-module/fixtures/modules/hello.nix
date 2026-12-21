{ config, lib, ... }:
let
  cfg = config.services.hello;
in
{
  options.services.hello = {
    enable = lib.mkEnableOption "hello service";
    greeting = lib.mkOption {
      type = lib.types.str;
      default = "hello";
      description = "Greeting text";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.etc."hello-greeting".text = cfg.greeting;
  };
}
