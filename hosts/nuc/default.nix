{ ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  system.stateVersion = "26.11";

  # Toggle settings
  mySystem = {
    users = [ "james" ];
    desktop.environment = "none";
    # The NUC is a server and has no dGPU.
    hardware.nvidia.enable = false;
    packages.apps = true;
    nas.enable = true;
    media.enable = true;
    hardware.displaylink.enable = true;
  };
}
