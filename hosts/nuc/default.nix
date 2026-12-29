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
      homepage = {
        enable = true;
        allowedHosts = "homepage.kearnslab.com,192.168.0.145:8082,nuc.lan:8082,nuc:8082,localhost:8082,127.0.0.1:8082";
      };
      lubelogger.enable = true;
      ntfy.enable = true;
      audiobookshelf.enable = true;
      technitium = {
        enable = false;
        exposeWebUI = false;
      };
    };
    media = {
      enable = false;
      secretsFile = ../../secrets/hosts/nuc/media.yaml;
      nordSecretsFile = ../../secrets/hosts/nuc/nord.yaml;
    };
  };
}
