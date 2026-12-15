{ config, lib, ... }:
let
  color = import ../desktop/color.nix;
in
{
  options.myUser.starship.enable = lib.mkEnableOption "starship prompt";

  config = lib.mkIf config.myUser.starship.enable {
    programs.starship = {
      enable = true;
      settings = {
        # "$schema" = "https://starship.rs/config-schema.json";
        add_newline = true;
        command_timeout = 500;
        continuation_prompt = "[∙](${color.overlay1}) ";
        format = "$username$localip$shlvl$singularity$kubernetes$directory$vcsh$git_branch$git_commit$git_state$git_metrics$git_status$hg_branch$docker_context$package$buf$c$cmake$cobol$container$daml$dart$deno$dotnet$elixir$elm$erlang$golang$haskell$helm$java$julia$kotlin$lua$nim$nodejs$ocaml$perl$php$pulumi$purescript$python$rlang$red$ruby$rust$scala$swift$terraform$vlang$vagrant$zig$nix_shell$conda$spack$memory_usage$aws$gcloud$openstack$azure$env_var$crystal$custom$sudo$cmd_duration$line_break$jobs$battery$time$status$shell$character";
        right_format = "";
        scan_timeout = 30;

        battery = {
          format = "[$symbol$percentage]($style) ";
          charging_symbol = " ";
          discharging_symbol = " ";
          empty_symbol = " ";
          full_symbol = " ";
          unknown_symbol = " ";
          disabled = false;
          display = [
            {
              style = "bold ${color.red}";
              threshold = 10;
            }
          ];
        };
        buf = {
          format = "[$symbol ($version)]($style)";
          version_format = "v$raw";
          symbol = "";
          style = "bold ${color.blue}";
          disabled = false;
          detect_extensions = [ ];
          detect_files = [
            "buf.yaml"
            "buf.gen.yaml"
            "buf.work.yaml"
          ];
          detect_folders = [ ];
        };
        c = {
          format = "[$symbol($version(-$name) )]($style)";
          version_format = "v$raw";
          style = "bold ${color.blue}";
          symbol = " ";
          disabled = false;
          detect_extensions = [
            "c"
            "h"
          ];
          detect_files = [ ];
          detect_folders = [ ];
          commands = [
            [
              "cc"
              "--version"
            ]
            [
              "gcc"
              "--version"
            ]
            [
              "clang"
              "--version"
            ]
          ];
        };
        character = {
          format = "$symbol ";
          vicmd_symbol = "[❮](bold ${color.mauve})";
          disabled = false;
          success_symbol = "[➜](bold ${color.green}) ";
          error_symbol = "[✗](bold ${color.red}) ";
        };

        cmd_duration = {
          min_time = 2000;
          format = " [$duration]($style) ";
          style = "bold ${color.yellow}";
          show_milliseconds = false;
          disabled = false;
          show_notifications = false;
          min_time_to_notify = 45000;
        };

        container = {
          format = "[$symbol [$name]]($style) ";
          symbol = "";
          style = "bold ${color.red} dimmed";
          disabled = false;
        };
        directory = {
          disabled = false;
          fish_style_pwd_dir_length = 0;
          format = "[$path]($style)[$read_only]($read_only_style) ";
          home_symbol = "~";
          read_only = " ";
          read_only_style = "${color.red}";
          repo_root_format = "[$before_root_path]($style)[$repo_root]($repo_root_style)[$path]($style)[$read_only]($read_only_style) ";
          style = "bold ${color.blue}";
          truncate_to_repo = true;
          truncation_length = 3;
          truncation_symbol = "…/";
          use_logical_path = true;
          use_os_path_sep = true;

          substitutions = {
            # Here is how you can shorten some long paths by text replacement;
            # similar to mapped_locations in Oh My Posh:;
            "Documents" = " ";
            "Downloads" = " ";
            "Music" = " ";
            "Pictures" = " ";
            # Keep in mind that the order matters. For example:;
            # "Important Documents" = "  ";
            # will not be replaced, because "Documents" was already substituted before.;
            # So either put "Important Documents" before "Documents" or use the substituted version:;
            # "Important  " = "  ";
            "Important " = " ";
          };
        };
        docker_context = {
          format = "[$symbol$context]($style) ";
          style = "bold ${color.sapphire}";
          symbol = " ";
          only_with_files = true;
          disabled = false;
          detect_extensions = [ ];
          detect_files = [
            "docker-compose.yml"
            "docker-compose.yaml"
            "Dockerfile"
          ];
          detect_folders = [ ];
        };
        git_branch = {
          format = "[$symbol$branch(:$remote_branch)]($style) ";
          symbol = " ";
          style = "bold ${color.mauve}";
          truncation_length = 9223372036854775807;
          truncation_symbol = "…";
          only_attached = false;
          always_show_remote = false;
          ignore_branches = [ ];
          disabled = false;
        };
        git_commit = {
          commit_hash_length = 7;
          format = "[($hash$tag)]($style) ";
          style = "bold ${color.teal}";
          only_detached = true;
          disabled = false;
          tag_symbol = "   ";
          tag_disabled = true;
        };
        git_metrics = {
          added_style = "bold ${color.green}";
          deleted_style = "bold ${color.red}";
          only_nonzero_diffs = true;
          format = "([+$added]($added_style) )([-$deleted]($deleted_style) )";
          disabled = false;
        };
        git_state = {
          am = "AM";
          am_or_rebase = "AM/REBASE";
          bisect = "BISECTING";
          cherry_pick = "CHERRY-PICK";
          disabled = false;
          format = "([$state( $progress_current/$progress_total)]($style)) ";
          merge = "MERGING";
          rebase = "REBASING";
          revert = "REVERTING";
          style = "bold ${color.yellow}";
        };
        git_status = {
          ahead = "$count";
          behind = "$count";
          conflicted = "";
          deleted = "";
          disabled = false;
          diverged = "";
          format = "([\\[$all_status$ahead_behind\\]]($style) )";
          ignore_submodules = false;
          modified = "";
          renamed = "»";
          staged = "[++$count](${color.green})";
          stashed = "";
          style = "bold ${color.red}";
          untracked = "";
          up_to_date = "✓";
        };
        hostname = {
          disabled = false;
          format = "[$ssh_symbol](bold ${color.blue})[$hostname]($style) ";
          ssh_only = false;
          style = "${color.subtext0}";
          trim_at = ".";
        };
        lua = {
          format = "[$symbol($version )]($style)";
          version_format = "v$raw";
          symbol = " ";
          style = "bold ${color.blue}";
          lua_binary = "lua";
          disabled = false;
          detect_extensions = [ "lua" ];
          detect_files = [ ".lua-version" ];
          detect_folders = [ "lua" ];
        };
        memory_usage = {
          disabled = false;
          format = "$symbol[$ram]($style) ";
          style = "${color.subtext1}";
          symbol = " ";
          # threshold = 75;
          threshold = 0;
        };
        nix_shell = {
          format = "[$symbol$state( ($name))]($style) ";
          disabled = false;
          impure_msg = "[impure](bold ${color.red})";
          pure_msg = "[pure](bold ${color.green})";
          style = "bold ${color.blue}";
          symbol = " ";
        };
        python = {
          format = "[$symbol$pyenv_prefix($version )(($virtualenv) )]($style)";
          python_binary = [
            "python"
            "python3"
            "python2"
          ];
          pyenv_prefix = "pyenv ";
          pyenv_version_name = true;
          style = "bold ${color.yellow}";
          symbol = " ";
          version_format = "v$raw";
          disabled = false;
          detect_extensions = [ "py" ];
          detect_files = [
            "requirements.txt"
            ".python-version"
            "pyproject.toml"
            "Pipfile"
            "tox.ini"
            "setup.py"
            "__init__.py"
          ];
          detect_folders = [ ];
        };
        rlang = {
          format = "[$symbol($version )]($style)";
          version_format = "v$raw";
          style = "bold ${color.blue}";
          symbol = "R ";
          disabled = false;
          detect_extensions = [
            "R"
            "Rd"
            "Rmd"
            "Rproj"
            "Rsx"
          ];
          detect_files = [ ".Rprofile" ];
          detect_folders = [ ".Rproj.user" ];
        };
        shell = {
          format = "[$indicator]($style) ";
          bash_indicator = "bsh";
          cmd_indicator = "cmd";
          elvish_indicator = "esh";
          fish_indicator = "fish";
          ion_indicator = "ion";
          nu_indicator = "nu";
          powershell_indicator = "_";
          style = "${color.subtext0}";
          tcsh_indicator = "tsh";
          unknown_indicator = "mystery shell";
          xonsh_indicator = "xsh";
          zsh_indicator = "zsh";
          disabled = false;
        };
        status = {
          format = "[$symbol$status]($style) ";
          map_symbol = true;
          not_executable_symbol = "";
          not_found_symbol = "";
          pipestatus = false;
          pipestatus_format = "[$pipestatus] => [$symbol$common_meaning$signal_name$maybe_int]($style)";
          pipestatus_separator = "|";
          recognize_signal_code = true;
          signal_symbol = "";
          style = "bold ${color.red}";
          success_symbol = "✓ SUCCESS";
          symbol = " ";
          disabled = true;
        };
        sudo = {
          format = "[as $symbol]($style)";
          symbol = " ";
          style = "bold ${color.yellow}";
          allow_windows = false;
          disabled = true;
        };
        time = {
          format = "[$symbol $time]($style) ";
          style = "bold ${color.peach}";
          use_12hr = false;
          disabled = false;
          utc_time_offset = "local";
          # time_format = "%R"; # Hour:Minute Format;
          time_format = "%T"; # Hour:Minute:Seconds Format;
          time_range = "-";
        };
        username = {
          format = "[$user]($style) ";
          show_always = true;
          style_root = "bold ${color.red}";
          style_user = "bold ${color.text}";
          disabled = false;
        };
      };
    };
  };
}
