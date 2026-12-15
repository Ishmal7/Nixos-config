{ ... }:

{
  # Every service module is imported on every host; each gates on mySystem, so a blanket import enables nothing by itself.
  imports = [
    ./tailscale.nix
    ./cups.nix
    ./ssh.nix
    ./steam.nix
    ./upower.nix
    ./nas.nix
    # Folder import; the media stack adds its own mySystem.media.enable gate.
    ./media
  ];
}
