{ config, lib, ... }:

{
  options.myOptions.opencode.ollamaUrl = lib.mkOption {
    type = lib.types.str;
    default = "http://192.168.0.156:11434/v1";
    description = "Base URL for the Ollama OpenAI-compatible API used by OpenCode.";
  };

  config = {
    programs.opencode = {
      enable = true;

      # opencode-desktop is installed in users/james/home.nix.
      # Keep Home Manager to config generation only.
      package = null;

      settings = {
        plugins = [
          "superpowers@git+https://github.com/obra/superpowers.git"
        ];

        # Built-in Ollama provider. OpenCode discovers /api/tags and /api/show
        # from this base URL.
        providers.ollama = {
          name = "Ollama";
          settings.baseURL = config.myOptions.opencode.ollamaUrl;

          models = {
            "gemma-4-26B-A4B-it" = {
              modelID = "hf.co/unsloth/gemma-4-26B-A4B-it-GGUF:UD-Q4_K_M";
              name = "Gemma 4 26B A4B";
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
              limit.context = 32768;
              # limit.output = 8192;
            };
          };
        };
      };
    };
  };
}
