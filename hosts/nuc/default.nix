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
    hardware.displaylink.enable = false;
    
    # The Nuc has nas access for media downloading    
    nas.enable = true;
    
    # List of server web-apps
    apps = {
      homepage.enable = true;
      lubelogger.enable = true;
    };
    media = {
      enable = true;
      secretsFile = ../../secrets/hosts/nuc/media.yaml;
      nordSecretsFile = ../../secrets/hosts/nuc/nord.yaml;
    };
  };
}
