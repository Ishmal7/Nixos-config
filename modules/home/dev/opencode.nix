{ config, lib, ... }:

{
  options.myUser.opencode.enable = lib.mkEnableOption "OpenCode configuration";

  options.myUser.opencode.ollamaUrl = lib.mkOption {
    type = lib.types.str;
    # Points at the LAN Ollama box, not localhost; hosts without that box cannot use the provider.
    # default = handled in userspace for user specific server;
    description = "Base URL for the Ollama OpenAI-compatible API used by OpenCode.";
  };

  options.myUser.opencode.proxmoxTokenFile = lib.mkOption {
    type = lib.types.str;
    # Matches sops-nix's default path for sops.secrets.proxmox_mcp_token.
    default = "/run/secrets/proxmox_mcp_token";
    description = "File holding the bearer token for the Proxmox MCP server.";
  };

  config = lib.mkIf config.myUser.opencode.enable {
    programs.opencode = {
      enable = true;

      # opencode-desktop is installed in users/james/home.nix.
      # Keep Home Manager to config generation only.
      package = null;

      settings = {
        # Fetched from git on first run, not pinned by the flake, so the plugin can change without a rebuild.
        plugins = [
          "superpowers@git+https://github.com/obra/superpowers.git"
        ];

        # Remote MCP servers. Proxmox authenticates with a bearer token read from
        # the sops secret at runtime, so no secret is stored in the repo.
        mcp.servers = {
          nixos = {
            type = "remote";
            url = "http://192.168.0.182:8000/mcp";
          };

          home-assistant = {
            type = "remote";
            # Public HTTPS endpoint; uses OAuth (the default for remote servers),
            # so sign in once with /mcps after the rebuild.
            url = "https://ha.kearnslab.com/api/mcp";
          };

          proxmox-mcp = {
            type = "remote";
            url = "http://192.168.0.182:8811/mcp";
            # Header auth only; without this OpenCode attempts OAuth first.
            oauth = false;
            headers.Authorization = "Bearer {file:${config.myUser.opencode.proxmoxTokenFile}}";
          };
        };

        # Built-in Ollama provider. OpenCode discovers /api/tags and /api/show
        # from this base URL.
        providers.ollama = {
          name = "Ollama";
          settings.baseURL = config.myUser.opencode.ollamaUrl;

          models = {
            "gemma-4-26B-A4B-it" = {
              modelID = "hf.co/unsloth/gemma-4-26B-A4B-it-GGUF:UD-Q4_K_M";
              name = "Gemma 4 26B A4B";
              # Declared context must stay within the model's trained window.
              limit.context = 65536;
            };

            "qwen3.5-9b" = {
              modelID = "qwen3.5:9b";
              name = "Qwen 3.5 9B";
              limit.context = 131072;
              # limit.output = 8192;
            };

            "qwen3.8-27b" = {
              modelID = "qwen3.8:27b";
              name = "Qwen 3.8 27B";
              # Matches the server's num_ctx; a larger value makes requests truncate silently.
              limit.context = 32768;
              # limit.output = 8192;
            };
          };
        };
      };
    };
  };
}
