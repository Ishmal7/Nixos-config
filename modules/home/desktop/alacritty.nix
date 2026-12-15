{ config, lib, ... }:

let
  color = import ./color.nix;
in
{
  config = lib.mkIf config.myUser.desktop.enable {
    programs.alacritty = {
      enable = true;
      settings = {
        font.normal.family = "JetBrainsMono Nerd Font";
        # Transparency needs a compositor; without one Alacritty renders opaque.
        window.opacity = 0.8;
        colors = {
          primary = {
            background = color.background;
            foreground = color.foreground;
          };
          cursor = {
            text = color.background;
            cursor = color.foreground;
          };
          selection = {
            text = color.background;
            background = color.foreground;
          };
          normal = color.normal;
          bright = color.bright;

          # Bold text keeps the normal color instead of switching to the bright palette.
          draw_bold_text_with_bright_colors = false;
        };
        font.size = 14.0;
      };
    };
  };
}
