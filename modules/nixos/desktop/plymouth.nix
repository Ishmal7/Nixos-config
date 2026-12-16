{
  lib,
  config,
  pkgs,
  ...
}:

{
  config = lib.mkIf (config.mySystem.desktop.environment == "hyprland") {
    boot = {
      plymouth = {
        enable = true;
        theme = "darth_vader";
        themePackages = with pkgs; [
          # By default we would install all themes
          (adi1090x-plymouth-themes.override {
            # Override builds one theme; the default package would install the entire adi1090x set.
            selected_themes = [ "darth_vader" ];
          })
        ];
      };

      # Load the Intel GPU driver before Plymouth starts so the boot splash
      # renders on i915 from the first frame. Otherwise Plymouth starts on
      # simpledrm and the later simpledrm -> i915 modeset briefly flashes the
      # firmware (ASUS) logo back through the splash.
      initrd.kernelModules = [ "i915" ];

      # Enable "Silent boot"
      # Hides kernel messages behind the splash; pairs with quiet/splash and the zero bootloader timeout.
      consoleLogLevel = 3;
      kernelParams = [
        "quiet"
        "splash"
        "rd.udev.log_level=3"
        "rd.systemd.show_status=auto"
      ];

      # Hide the OS choice for bootloaders.
      # It's still possible to open the bootloader list by pressing any key
      # It will just not appear on screen unless a key is pressed
      loader.timeout = 0;
    };
  };
}
