{ config, lib, ... }:

let
  color = import ../desktop/color.nix;
in
{
  options.myUser.tmux.enable = lib.mkEnableOption "tmux configuration";

  config = lib.mkIf config.myUser.tmux.enable {
    programs.tmux = {
      enable = true;
      # tmux is installed system-wide in modules/nixos/core/packages.nix.
      package = null;

      sensibleOnTop = true;
      prefix = "C-a";
      baseIndex = 1;
      mouse = true;
      keyMode = "vi";
      customPaneNavigationAndResize = true;
      resizeAmount = 5;
      historyLimit = 10000;
      terminal = "tmux-256color";
      focusEvents = true;
      aggressiveResize = true;
      clock24 = true;
      newSession = true;

      extraConfig = ''
        # Reload configuration from inside tmux.
        bind r source-file ~/.config/tmux/tmux.conf \; display-message "tmux config reloaded"

        # Split panes in the current working directory.
        bind | split-window -h -c "#{pane_current_path}"
        bind - split-window -v -c "#{pane_current_path}"

        # Open new windows in the current working directory.
        bind c new-window -c "#{pane_current_path}"

        # Vi-style copy mode selection.
        bind -T copy-mode-vi v send-keys -X begin-selection
        bind -T copy-mode-vi y send-keys -X copy-selection-and-cancel

        # General behavior.
        set -g renumber-windows on
        setw -g automatic-rename on
        setw -g monitor-activity on
        set -g visual-activity off
        set -s set-clipboard on
        set -as terminal-features ",*:RGB"

        # Catppuccin Mocha status bar and pane styling.
        set -g status-interval 5
        set -g status-justify left
        set -g status-left-length 40
        set -g status-right-length 80
        set -g status-style "bg=${color.mantle},fg=${color.text}"
        set -g status-left "#[bg=${color.blue},fg=${color.crust},bold] #S "
        set -g status-right "#[fg=${color.subtext1},bg=${color.mantle}] %H:%M  %d-%b #[bg=${color.blue},fg=${color.crust},bold] #h "
        setw -g window-status-separator ""
        setw -g window-status-style "fg=${color.subtext0},bg=${color.mantle}"
        setw -g window-status-current-style "fg=${color.crust},bg=${color.green},bold"
        setw -g window-status-format " #I:#W "
        setw -g window-status-current-format "#[bg=${color.green},fg=${color.crust},bold] #I:#W "
        setw -g window-status-activity-style "fg=${color.yellow},bg=${color.mantle}"
        setw -g pane-border-style "fg=${color.surface2}"
        setw -g pane-active-border-style "fg=${color.blue}"
        set -g message-style "bg=${color.surface0},fg=${color.text}"
        set -g message-command-style "bg=${color.surface0},fg=${color.text}"
        set -g mode-style "bg=${color.blue},fg=${color.crust}"
      '';
    };
  };
}
