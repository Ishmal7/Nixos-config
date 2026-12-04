{ ... }:

{
  # Every service module is imported on every host; each gates on myOptions, so a blanket import enables nothing by itself.
  imports = [
    ./tailscale.nix
    ./cups.nix
    ./ssh.nix
    ./steam.nix
    ./upower.nix
    # Folder import; the media stack adds its own myOptions.media.enable gate.
    ./media
  ];
}
