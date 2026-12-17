{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Put your chosen background in this folder (relative to this module):
  #   background.png  static image, or poster frame when a video is present
  #   background.mp4  optional video; takes priority over background.png
  # If neither exists, SDDM falls back to the stock pixel_sakura theme.
  backgroundImage = ./sddm-assets/vader_frame.png;
  backgroundVideo = ./sddm-assets/sw-darth-vader.mp4;

  hasImage = builtins.pathExists backgroundImage;
  hasVideo = builtins.pathExists backgroundVideo;
  hasBackground = hasVideo || hasImage;

  sddm-astronaut =
    if hasBackground then
      let
        backgroundName = if hasVideo then "custom-background.mp4" else "custom-background.png";
        backgroundSource = if hasVideo then backgroundVideo else backgroundImage;
        hasPlaceholder = hasVideo && hasImage;
      in
      (pkgs.sddm-astronaut.override {
        embeddedTheme = "pixel_sakura";
        themeConfig = {
          Background = "Backgrounds/${backgroundName}";
          # Match the jake_the_dog default layout: login form on the right.
          FormPosition = "right";
          VirtualKeyboardPosition = "right";

          # pixel_sakura's default colors are dark-on-dark against a dark video,
          # so use a light palette (borrowed from jake_the_dog) with a translucent
          # form panel and dark text inside the light input fields.
          HaveFormBackground = "false";
          PartialBlur = "false";
          FormBackgroundColor = "#1b1b2f";
          HeaderTextColor = "#e8e8ff";
          DateTextColor = "#e8e8ff";
          TimeTextColor = "#e8e8ff";
          LoginFieldBackgroundColor = "#d8d8ff";
          PasswordFieldBackgroundColor = "#d8d8ff";
          LoginFieldTextColor = "#a30709";
          PasswordFieldTextColor = "#a30709";
          PlaceholderTextColor = "#5f5f85";
          UserIconColor = "#d8d8ff";
          PasswordIconColor = "#d8d8ff";
          LoginButtonTextColor = "#a30709";
          LoginButtonBackgroundColor = "#d8d8ff";
          SystemButtonsIconsColor = "#d8d8ff";
          SessionButtonTextColor = "#d8d8ff";
          VirtualKeyboardButtonTextColor = "#d8d8ff";
          DropdownTextColor = "#a30709";
          DropdownBackgroundColor = "#d8d8ff";
          DropdownSelectedBackgroundColor = "#9a9ac8";
          HighlightTextColor = "#a30709";
          HighlightBackgroundColor = "#d8d8ff";
          HighlightBorderColor = "transparent";
          WarningColor = "#ff9e9e";
          HoverUserIconColor = "#ffffff";
          HoverPasswordIconColor = "#ffffff";
          HoverSystemButtonsIconsColor = "#ffffff";
          HoverSessionButtonTextColor = "#ffffff";
          HoverVirtualKeyboardButtonTextColor = "#ffffff";
        }
        // lib.optionalAttrs hasPlaceholder {
          BackgroundPlaceholder = "Backgrounds/custom-background.png";
        };
      }).overrideAttrs
        (old: {
          installPhase =
            old.installPhase
            + ''
              chmod u+w $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds
              install -Dm644 ${backgroundSource} \
                $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds/${backgroundName}
            ''
            + lib.optionalString hasPlaceholder ''
              install -Dm644 ${backgroundImage} \
                $out/share/sddm/themes/sddm-astronaut-theme/Backgrounds/custom-background.png
            '';
        })
    else
      pkgs.sddm-astronaut.override {
        embeddedTheme = "pixel_sakura";
      };
in
{
  config = lib.mkIf (config.mySystem.desktop.environment == "hyprland") {
    environment.systemPackages = [ sddm-astronaut ];

    services.displayManager.sddm = {
      enable = true;
      # Runs the greeter on Wayland; required to start a Hyprland session without an X server.
      wayland.enable = true;
      theme = "sddm-astronaut-theme";
      # Theme assets must be in the greeter's own environment; a system package alone is not visible to SDDM.
      extraPackages = [ sddm-astronaut ];
    };
  };
}
