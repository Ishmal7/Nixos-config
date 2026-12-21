Write a Nix package expression in a single file `pkg.nix` that packages two fixture data files. Output only the complete contents of `pkg.nix` and nothing else.

The repository contains a directory `data/` with these files:
- `data/one.txt` containing `alpha` followed by a newline (6 bytes).
- `data/two.txt` containing `beta` followed by a newline (5 bytes).

Requirements:
- `pkg.nix` must be a function `{ pkgs }:` returning a derivation built with `pkgs.stdenv.mkDerivation`.
- The derivation must have `pname = "bench-data"` and `version = "1.0"`.
- Its source must be the local `./data` directory (`src = ./data;`).
- The install phase must:
  - Install both text files into `$out/share/bench-data/` keeping their file names.
  - Create `$out/share/bench-data/index.txt` with one line per file, formatted as `<filename> <byte-size>` (for example `one.txt 6`), sorted by filename in ascending order.
- The expression must evaluate with `pkgs.callPackage ./pkg.nix { }` and build successfully with `nix build`.
