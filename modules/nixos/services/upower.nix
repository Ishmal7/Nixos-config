{ config, pkgs, ... }:

{
  # Feeds the Noctalia battery widget and the idle/suspend policy; without it the bar shows no battery.
  services.upower.enable = true;
}
