{ pkgs }:
pkgs.writeShellApplication {
  name = "greet";
  runtimeInputs = [ pkgs.coreutils ];
  text = ''
    shout=0
    if [ "$#" -gt 0 ]; then
      case "$1" in
        --shout)
          shout=1
          shift
          ;;
        -*)
          echo "greet: unknown option: $1" >&2
          exit 2
          ;;
      esac
    fi

    emit() {
      name="$1"
      if [ "$shout" -eq 1 ]; then
        name="$(printf '%s' "$name" | tr '[:lower:]' '[:upper:]')"
        printf 'HELLO, %s!\n' "$name"
      else
        printf 'Hello, %s!\n' "$name"
      fi
    }

    if [ "$#" -gt 0 ]; then
      for name in "$@"; do
        [ -n "$name" ] && emit "$name"
      done
    else
      while IFS= read -r name || [ -n "$name" ]; do
        [ -n "$name" ] && emit "$name"
      done
    fi
  '';
}
