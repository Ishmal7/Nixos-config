{
  config,
  lib,
  pkgs,
  ...
}:

let
  color = import ../desktop/color.nix;
  paletteKeys = [
    "base"
    "mantle"
    "crust"
    "surface0"
    "surface1"
    "surface2"
    "overlay0"
    "overlay1"
    "overlay2"
    "subtext0"
    "subtext1"
    "text"
    "rosewater"
    "flamingo"
    "pink"
    "mauve"
    "red"
    "maroon"
    "peach"
    "yellow"
    "green"
    "teal"
    "sky"
    "sapphire"
    "blue"
    "lavender"
  ];
  paletteLua = lib.concatMapStringsSep "\n" (k: "            ${k} = \"${color.${k}}\",") paletteKeys;
in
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
          rainbow-delimiters-nvim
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

        -- Leader keys
        vim.g.mapleader = " "
        vim.g.maplocalleader = ","

        -- Editing behavior
        vim.opt.clipboard = "unnamedplus"
        vim.opt.updatetime = 250
        vim.opt.signcolumn = "yes"
        vim.opt.splitright = true
        vim.opt.splitbelow = true
        vim.opt.inccommand = "split"
        vim.opt.confirm = true
        vim.opt.completeopt = "menuone,noselect,popup"

        local undodir = vim.fn.stdpath("state") .. "/undo"
        vim.fn.mkdir(undodir, "p")
        vim.opt.undodir = undodir
        vim.opt.undofile = true

        -- Theme: Catppuccin Mocha, palette driven from color.nix
        require("catppuccin").setup({
          flavour = "mocha",
          color_overrides = {
            mocha = {
        ${paletteLua}
            },
          },
        })
        vim.cmd.colorscheme("catppuccin")

        -- Tree-sitter highlighting and indentation, per buffer
        vim.api.nvim_create_autocmd("FileType", {
          callback = function(ev)
            if pcall(vim.treesitter.start, ev.buf) then
              vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
            end
          end,
        })

        -- LSP: lua_ls needs the Neovim runtime on its library path
        vim.lsp.config("lua_ls", {
          settings = {
            Lua = {
              runtime = { version = "LuaJIT" },
              diagnostics = { globals = { "vim" } },
              workspace = {
                checkThirdParty = false,
                library = vim.api.nvim_get_runtime_file("", true),
              },
              telemetry = { enable = false },
            },
          },
        })

        vim.lsp.enable({ "nixd", "lua_ls", "basedpyright", "clangd", "bashls" })

        vim.api.nvim_create_autocmd("LspAttach", {
          callback = function(ev)
            local map = function(lhs, rhs, desc)
              vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc })
            end
            map("gd", vim.lsp.buf.definition, "Go to definition")
            map("gD", vim.lsp.buf.declaration, "Go to declaration")
            map("gr", vim.lsp.buf.references, "References")
            map("gi", vim.lsp.buf.implementation, "Implementation")
            map("K", vim.lsp.buf.hover, "Hover")
            map("<leader>rn", vim.lsp.buf.rename, "Rename")
            map("<leader>ca", vim.lsp.buf.code_action, "Code action")
            map("[d", function() vim.diagnostic.jump({ count = -1 }) end, "Previous diagnostic")
            map("]d", function() vim.diagnostic.jump({ count = 1 }) end, "Next diagnostic")
            vim.lsp.completion.enable(true, ev.data.client_id, ev.buf, { autotrigger = true })
          end,
        })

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

        -- Telescope
        local function tel(name)
          return function()
            require("telescope.builtin")[name]()
          end
        end
        vim.keymap.set("n", "<leader>ff", tel("find_files"), { desc = "Find files" })
        vim.keymap.set("n", "<leader>fg", tel("live_grep"), { desc = "Live grep" })
        vim.keymap.set("n", "<leader>fb", tel("buffers"), { desc = "Buffers" })
        vim.keymap.set("n", "<leader>fr", tel("oldfiles"), { desc = "Recent files" })
        vim.keymap.set("n", "<leader>fh", tel("help_tags"), { desc = "Help tags" })
        vim.keymap.set("n", "<leader>fd", tel("diagnostics"), { desc = "Diagnostics" })

        -- File tree
        require("nvim-tree").setup({
          view = { width = 30 },
          renderer = { group_empty = true },
        })
        vim.keymap.set("n", "<leader>e", "<cmd>NvimTreeToggle<CR>", { silent = true })

        -- Formatting
        require("conform").setup({
          formatters_by_ft = {
            nix = { "nixfmt" },
            lua = { "stylua" },
            python = { "ruff_format" },
            sh = { "shfmt" },
            bash = { "shfmt" },
            c = { "clang-format" },
            cpp = { "clang-format" },
          },
        })
        vim.keymap.set("n", "<leader>F", function()
          require("conform").format({ async = true, lsp_format = "fallback" })
        end, { desc = "Format buffer" })

        -- Bracket depth colors (Catppuccin supplies the RainbowDelimiter* groups)
        require("rainbow-delimiters.setup").setup({})
      '';
    };
  };
}
