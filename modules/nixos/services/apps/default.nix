{ ... }:

{
  # Each entry is one complete app. Single-file apps are ./<name>.nix; a
  # multi-service bundle like media/ keeps its internals and its own
  # mySystem.media.enable gate, and is listed here as one app.
  imports = [
    ./media
    ./homepage.nix
    ./lubelogger.nix
  ];
}
