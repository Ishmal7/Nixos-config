{ ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  system.stateVersion = "26.11";

  # Keep the server on wired Ethernet only.
  networking.networkmanager.unmanaged = [ "type:wifi" ];

  # Toggle settings
  mySystem = {
    desktop.environment = "none";
    # The NUC is a server and has no dGPU.
    hardware.nvidia.enable = false;
    nas.enable = true;
    media = {
      enable = true;
      secretsFile = ../../secrets/hosts/nuc/media.yaml;
      nordSecretsFile = ../../secrets/hosts/nuc/nord.yaml;
    };
    hardware.displaylink.enable = false;
  };
}
