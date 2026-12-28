-- ============================================================================
-- Neovim Configuration (Single-file init.lua, Native-First)
-- ============================================================================
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- Disable netrw cleanly before nvim-tree loads
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- ============================================================================
-- Native Neovim Options & Defaults
-- ============================================================================
vim.o.number = true
vim.o.relativenumber = true
vim.o.signcolumn = 'yes'
vim.o.cursorline = true
vim.o.scrolloff = 8
vim.o.wrap = false

-- Indentation (C-friendly 4 spaces; .editorconfig overrides per-project natively)
vim.o.tabstop = 4
vim.o.softtabstop = 4
vim.o.shiftwidth = 4
vim.o.expandtab = true
vim.o.smartindent = true

-- Search
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.incsearch = true
vim.o.hlsearch = true

-- Splits & UI
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.termguicolors = true
vim.o.winborder = 'rounded'
vim.o.mouse = 'a'
vim.o.clipboard = 'unnamedplus'

-- Files & Responsiveness
vim.o.undofile = true
vim.o.swapfile = false
vim.o.backup = false
vim.o.updatetime = 250
vim.o.timeoutlen = 400

-- Native Completion Popup
vim.o.completeopt = 'menuone,noselect,popup,fuzzy'
vim.o.pumheight = 12

-- Built-in Colorscheme
pcall(vim.cmd.colorscheme, 'retrobox')

-- Native Highlight on Yank
vim.api.nvim_create_autocmd('TextYankPost', {
  group = vim.api.nvim_create_augroup('user_yank_highlight', { clear = true }),
  callback = function()
    vim.hl.on_yank({ timeout = 150 })
  end,
})

-- Native Tree-sitter Highlighting (uses Neovim's bundled parsers, e.g. C, Lua)
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('user_treesitter', { clear = true }),
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
  end,
})

-- ============================================================================
-- Native Plugin Manager (vim.pack, eager loading, no lazy.nvim)
-- ============================================================================
vim.pack.add({
  'https://github.com/nvim-lua/plenary.nvim',
  'https://github.com/nvim-telescope/telescope.nvim',
  'https://github.com/nvim-tree/nvim-tree.lua',
}, { confirm = false })

-- ============================================================================
-- Native LSP & Autocompletion
-- ============================================================================
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('user_lsp_attach', { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client then
      return
    end

    -- Enable native LSP autocompletion for any server that supports it
    if client:supports_method('textDocument/completion') then
      local provider = client.server_capabilities.completionProvider
      if provider then
        local triggers = vim.deepcopy(provider.triggerCharacters or {})
        for ch in ('abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_'):gmatch('.') do
          if not vim.tbl_contains(triggers, ch) then
            table.insert(triggers, ch)
          end
        end
        provider.triggerCharacters = triggers
      end
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end

    -- Buffer-local LSP keymaps (complements Neovim defaults: K, gra, grn, grr, gri, grt, gO, [d, ]d)
    vim.keymap.set('n', 'gd', vim.lsp.buf.definition, { buffer = ev.buf, desc = 'LSP: Go to definition' })
    vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, { buffer = ev.buf, desc = 'LSP: Go to declaration' })
    vim.keymap.set('n', '<leader>ld', vim.diagnostic.open_float, { buffer = ev.buf, desc = 'LSP: Show line diagnostics' })

    if client:supports_method('textDocument/formatting') then
      vim.keymap.set('n', '<leader>lf', function()
        vim.lsp.buf.format({ bufnr = ev.buf, id = client.id, async = true })
      end, { buffer = ev.buf, desc = 'LSP: Format buffer' })
    end

    if client:supports_method('textDocument/inlayHint') then
      vim.keymap.set('n', '<leader>lh', function()
        local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf })
        vim.lsp.inlay_hint.enable(not enabled, { bufnr = ev.buf })
      end, { buffer = ev.buf, desc = 'LSP: Toggle inlay hints' })
    end
  end,
})

vim.diagnostic.config({
  virtual_text = true,
  severity_sort = true,
  float = {
    border = 'rounded',
    source = true,
  },
})

vim.lsp.config('clangd', {
  cmd = {
    'clangd',
    '--background-index',
    '--clang-tidy',
    '--header-insertion=iwyu',
    '--completion-style=detailed',
    '--function-arg-placeholders',
    '--fallback-style=llvm',
  },
  filetypes = { 'c', 'cpp', 'objc', 'objcpp', 'cuda' },
  root_markers = {
    '.clangd',
    '.clang-tidy',
    '.clang-format',
    'compile_commands.json',
    'compile_flags.txt',
    'configure.ac',
    'Makefile',
    'CMakeLists.txt',
  },
  workspace_required = false,
  capabilities = {
    textDocument = {
      completion = {
        editsNearCursor = true,
      },
    },
    offsetEncoding = { 'utf-8', 'utf-16' },
  },
})

vim.lsp.enable('clangd')

-- ============================================================================
-- Telescope (Global Fuzzy File & Word Search + Default Keybinds Viewer)
-- ============================================================================
local builtin = require('telescope.builtin')

-- Global Project Fuzzy Search
vim.keymap.set('n', '<leader>ff', builtin.find_files, { desc = 'Telescope: Fuzzy find project files' })
vim.keymap.set('n', '<leader>fg', builtin.live_grep, { desc = 'Telescope: Fuzzy grep words globally' })
vim.keymap.set('n', '<leader>fw', builtin.grep_string, { desc = 'Telescope: Grep word under cursor globally' })
vim.keymap.set('n', '<leader>fb', builtin.buffers, { desc = 'Telescope: Search open buffers' })
vim.keymap.set('n', '<leader>fh', builtin.help_tags, { desc = 'Telescope: Search Neovim help' })
vim.keymap.set('n', '<leader>fd', builtin.diagnostics, { desc = 'Telescope: Search workspace diagnostics' })
vim.keymap.set('n', '<leader>fr', builtin.resume, { desc = 'Telescope: Resume last search' })
vim.keymap.set('n', '<leader>fk', builtin.keymaps, { desc = 'Telescope: Built-in active keymaps picker' })

-- ============================================================================
-- File Tree View (nvim-tree.lua on <leader>pv, expanded by default)
-- ============================================================================
require('nvim-tree').setup({
  hijack_cursor = true,
  sync_root_with_cwd = true,
  view = {
    width = 35,
    side = 'left',
  },
  renderer = {
    root_folder_label = ':~:s?$?/..?',
    indent_markers = {
      enable = true,
    },
    icons = {
      show = {
        file = false,
        folder = false,
        folder_arrow = true,
        git = true,
      },
      glyphs = {
        folder = {
          arrow_closed = '▸',
          arrow_open = '▾',
        },
        git = {
          unstaged = 'M',
          staged = 'S',
          unmerged = 'U',
          renamed = 'R',
          untracked = '?',
          deleted = 'D',
          ignored = 'I',
        },
      },
    },
  },
  filters = {
    dotfiles = false,
    custom = { '^\\.git$' },
  },
  git = {
    enable = true,
    ignore = false,
  },
  actions = {
    expand_all = {
      max_folder_discovery = 300,
      exclude = { '.git', 'node_modules', 'build', 'target', '.cache' },
    },
  },
})

local nvim_tree_api = require('nvim-tree.api')

-- Automatically expand all project folders whenever the tree opens
nvim_tree_api.events.subscribe(nvim_tree_api.events.Event.TreeOpen, function()
  nvim_tree_api.tree.expand_all()
end)

-- Toggle tree view and highlight the current file
vim.keymap.set('n', '<leader>pv', function()
  nvim_tree_api.tree.toggle({ find_file = true, focus = true })
end, { desc = 'Project: Toggle file tree view' })
