{ ... }:

{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    # Hardlink duplicate store files; real space is only reclaimed by the garbage collection below.
    auto-optimise-store = true;
  };

  # Unfree access applies to every host. A predicate would keep proprietary packages off hosts that do not need them.
  nixpkgs.config.allowUnfree = true;

  nix.gc = {
    automatic = true;
    # Weekly GC bounds store growth; 30 days of generations keeps rollback practical.
    dates = "weekly";
    # The flag and its value must be separate whitespace-separated tokens; "--delete-older-than-30d" is rejected as an unknown flag.
    options = "--delete-older-than 30d";
  };
}
