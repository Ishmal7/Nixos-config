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
      background = {
        image = "https://thumb.wikimedia.org/wikipedia/commons/thumb/a/a5/Morning_views_from_the_summit_of_Mount_Kosciuszko%2C_Kosciuszko_National_Park_21.jpg/1280px-Morning_views_from_the_summit_of_Mount_Kosciuszko%2C_Kosciuszko_National_Park_21.jpg?utm_source=en.wikipedia.org&utm_campaign=imageinfo&utm_content=thumbnail";
        blur = "md"; # sm, md, xl
        brightness = 50; # 0-100
        opacity = 40; # 0-100
        saturate = 50; # 0-100
      };
      layout = {
        Media = {
          style = "row";
          columns = 4; };
        Home = {
          style = "row";
          columns = 4; };
        Infrastructure = {
          style = "row";
          columns = 4; };
        "Arr Stack" = {
          style = "row";
          columns = 6; };
      };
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
              icon = "tandoor.png";
              description = "Recipes";
              href = "https://tandoor.kearnslab.com/";
            };
            "Home Assistant" = {
              icon = "home-assistant-alt.png";
              description = "Home Automation";
              href = "https://ha.kearnslab.com/";
            };
            "Lube Logger" = {
              icon = "lubelogger.png";
              description = "Car Maintenance";
              href = "https://lubelogger.kearnslab.com/";
            };
            "BabyBuddy" = {
              icon = "";
              description = "Baby Tracking";
              href = "https://baby.kearnslab.com/";
            };
          }
        ];
        "Infrastructure" = [
          {
            "Opnsense" = {
              icon = "opnsense.png";
              description = "Router";
              href = "http://192.168.0.1";
            };
            "Authentik" = {
              icon = "authentik.png";
              description = "OAth";
              href = "https://Authentik.kearnslab.com/";
            };
            "Homelabable" = {
              icon = "homelabable.png";
              description = "Infrastructure Mapping";
              href = "https://homelab.kearnslab.com/";
            };
            "Technitium" = {
              icon = "technitium.png";
              description = "DNS and Ad-blocking";
              href = "https://technitium.kearnslab.com/";
            };
          }
        ];
        "Arr Stack" = [
          "Seer" = {
            icon = "seer.png";
            description = "All Media Requests";
            href = "https://seer.kearnslab.com/";
          }
          "Prowlarr" = {
            icon = "prowlarr.png";
            description = "Trackers";
            href = "https://prowlarr.kearnslab.com/";
          }
          "Sonarr" = {
            icon = "sonarr.png";
            description = "TV Show Downloader"
            href = "https://sonarr.kearnslab.com/"
          }
          "Radarr" = {
            icon = "radarr.png";
            description = "Movie Downloader";
            href = "https://radarr.kearnslab.com/";
          };
          "Transmission" = {
            icon = "transmission.png";
            description = "Torrent Client";
            href = "https://transmission.kearnslab.com/";
          };
          "Shelfmark" = {
            icon = "shelfmark.png";
            description = "Book Downloader";
            href = "https://shelfmark.kearnslab.com/";
          };
        ];            
      }
    ];
  };
}
