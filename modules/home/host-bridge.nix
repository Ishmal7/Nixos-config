{ lib, osConfig, ... }:

let
  environment = osConfig.mySystem.desktop.environment;
in
{
  # The only Home Manager file that reads the host. Every value is mkDefault so a
  # user profile can override what the host selected.
  myUser.desktop = {
    enable = lib.mkDefault (environment != "none");
    hyprland.enable = lib.mkDefault (environment == "hyprland");
    noctalia.enable = lib.mkDefault (environment == "hyprland");
  };
  
  myUser.opencode.ollamaUrl = lib.mkDefault "http://{osConfig.mySystem.lan.ollama}:11434/v1";
}
