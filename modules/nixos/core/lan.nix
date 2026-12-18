{ lib, ... }:
{
  options.mySystem.lan = {
    nas = lib.mkOption {
      type = lib.types.str;
      default = "192.168.0.158";
      description = "truenas address";
    };
    ollama = lib.mkOption {
      type = lib.types.str;
      default = "192.168.0.156";
      description = "Ollama server address";
    };
  };
}
