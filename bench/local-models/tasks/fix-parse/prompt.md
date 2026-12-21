The following NixOS module fails to parse because of syntax errors:

```nix
{ config, lib, pkgs, ... }:
let
  cfg = config.services.demoText;
in
{
  options.services.demoText = {
    enable = lib.mkEnableOption "demo text"
    text = lib.mkOption {
      type = lib.types.str;
      default = "hello";
      description = "Text to write";
    };
  };
  config = lib.mkIf cfg.enable {
    environment.etc."demo-text".text = cfg.text
  };
}
```

The intended behavior: `services.demoText.enable` is an enable option (default false), `services.demoText.text` is a string option defaulting to `"hello"`, and when enabled the module sets `environment.etc."demo-text".text` to the configured text.

Fix the syntax errors without changing the intended behavior. Output only the complete corrected contents of `fixed.nix` and nothing else.
