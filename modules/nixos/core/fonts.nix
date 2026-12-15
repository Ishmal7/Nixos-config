{ pkgs, ... }:

{
  # Fonts configuration
  # Only these Nerd Font variants are installed; Alacritty and Noctalia reference JetBrainsMono by name.
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.droid-sans-mono
    nerd-fonts.jetbrains-mono
  ];
}
