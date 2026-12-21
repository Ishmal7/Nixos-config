Write a Nix expression in a single file `greet.nix` that builds a shell application with `pkgs.writeShellApplication`. Output only the complete contents of `greet.nix` and nothing else.

Requirements:
- `greet.nix` must be a function `{ pkgs }:` that returns `pkgs.writeShellApplication { name = "greet"; ... }`.
- Include `pkgs.coreutils` in `runtimeInputs` so commands like `tr` are available.
- The generated `greet` program behaves as follows:
  - If the first argument is `--shout`, enable shout mode and remove that argument. In shout mode, names are converted to uppercase in the output.
  - Any remaining arguments are names. If no names are given, read names from standard input, one per line. Skip blank lines.
  - For each name, print exactly `Hello, <name>!` (or `HELLO, <UPPERCASE_NAME>!` in shout mode), one per line.
  - If the first argument starts with `-` and is not `--shout`, print `greet: unknown option: <arg>` to standard error and exit with status 2.
- The expression must evaluate with `pkgs.callPackage ./greet.nix { }` and build successfully with `nix build`.
