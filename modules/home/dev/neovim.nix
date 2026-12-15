{
  config,
  lib,
  pkgs,
  ...
}:

{
  options.myUser.neovim.enable = lib.mkEnableOption "Neovim";

  config = lib.mkIf config.myUser.neovim.enable {
    programs.neovim = {
      enable = true;

      plugins =
        let
          nvim-treesitter-with-plugins = pkgs.vimPlugins.nvim-treesitter.withPlugins (
            treesitter-plugins: with treesitter-plugins; [
              bash
              c
              cpp
              diff
              gitcommit
              json
              lua
              markdown
              markdown_inline
              nix
              python
              query
              toml
              vim
              vimdoc
              yaml
            ]
          );
        in
        with pkgs.vimPlugins;
        [
          catppuccin-nvim
          conform-nvim
          nvim-lspconfig
          telescope-nvim
          # withPlugins pins the parser set; languages not listed above are not built.
          nvim-treesitter-with-plugins
          nvim-web-devicons
          nvim-tree-lua
        ];

      # Provides vi and vim shims that launch Neovim.
      viAlias = true;
      vimAlias = true;

      extraPackages = with pkgs; [
        nixd
        lua-language-server
        basedpyright
        clang-tools
        bash-language-server
        shellcheck
        nixfmt
        stylua
        ruff
        shfmt
        fd
        ripgrep
      ];

      initLua = ''
        -- Disable netrw so nvim-tree owns directory browsing (must come first)
        vim.g.loaded_netrw = 1
        vim.g.loaded_netrwPlugin = 1

        -- Numbers and navigation
        vim.opt.number = true
        vim.opt.scrolloff = 8

        -- Indentation
        vim.opt.tabstop = 4
        vim.opt.shiftwidth = 4
        vim.opt.expandtab = true

        -- Basic UI
        vim.opt.termguicolors = true
        vim.opt.cursorline = true

        -- Search
        vim.opt.ignorecase = true
        vim.opt.smartcase = true

        -- Mouse
        vim.opt.mouse = "a"

        -- File tree
        require("nvim-tree").setup({
          view = { width = 30 },
          renderer = { group_empty = true },
          filters = { dotfiles = false },
        })
        vim.keymap.set("n", "<leader>e", "<cmd>NvimTreeToggle<CR>", { silent = true, noremap = true })
      '';
    };
  };
}
