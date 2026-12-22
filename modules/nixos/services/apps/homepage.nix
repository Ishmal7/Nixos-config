{
  pkgs,
  config,
  lib,
  ...
}:

let
  inherit (lib) mkOption types;
  cfg = config.mySystem.apps.homepage;

  # Homepage substitutes {{HOMEPAGE_VAR_<NAME>}} from its environment at
  # request time, so the actual secret never appears in the Nix store.
in
{
  options.mySystem.apps.homepage = {
    enable = lib.mkEnableOption "homepage";

    port = mkOption {
      type = types.port;
      default = 8082;
      description = "Port Homepage listens on.";
    };

    allowedHosts = mkOption {
      type = types.str;
      default = "localhost:8082,127.0.0.1:8082";
      description = "Comma-separated Host headers Homepage accepts.";
    };

    #secretsFile = mkOption {
    #  type = types.path;
    #  description = "Sops file holding Homepage widget API keys.";
    #};
  };

  #Sets up all of the connected services
  services.homepage-dashboard = {
    enable = true;
    listenPort = cfg.port;
    inherit (cfg) allowedHosts;
    openFirewall = true;
    environmentFiles = [ (builtins.toPath config.sops.templates.homepage_env.path) ];

    # Bundle the dashboard-icons set so icon = "jellyfin.png" works offline.
    package = pkgs.homepage-dashboard.override { enableLocalIcons = true; };

    settings = {
      title = "Homelab";
      description = "Kearnslab Homepage";
      theme = "dark";
      color = "slate";
    };

    widgets = [
      {
        resources = {
          cpu = true;
          memory = true;
          disk = "/";
        };
      }
      {
        search = {
          provider = "duckduckgo";
          target = "_blank";
        };
      }
    ];

    services = [
      {
        "Media" = [
          {
            "Jellyfin" = {
              icon = "jellyfin.png";
              description = "Movies and TV";
              href = "https://jellyfin.kearnslab.com";
            };
          }
          {
            "Audiobookshelf" = {
              icon = "audiobookshelf.png";
              description = "Audiobooks";
              href = "https://audiobookshelf.kearnslab.com/";
            };
          }
          {
            "Immich" = {
              icon = "immich.png";
              description = "Pictures and Videos";
              href = "https://immich.kearnslab.com/";
            };
          }
          {
            "RomM" = {
              icon = "romm.png";
              description = "Game Emulation";
              href = "https://romm.kearnslab.com/";
            };
          }
        ];
        "Home" = [
          {
            "Tandoor" = {
              icon = "";
              description = "";
              href = "";
            };
            "Home Assistant" = {
              icon = "";
              description = "";
              href = "";
            };
            "Lube Logger" = {
              icon = "";
              description = "";
              href = "";
            };
          }
        ];
      }
    ];
  };
}
