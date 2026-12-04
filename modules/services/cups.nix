{ config, pkgs, ... }:

{
  # Starts cups and avahi, which advertises printers over mDNS on the LAN.
  services.printing.enable = true;
}
