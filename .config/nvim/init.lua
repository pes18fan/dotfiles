----------------------------
--*-* My neovim config *-*--
----------------------------

-- Occasionally I use nvim straight from the TTY to avoid a whole GUI
local in_tty = vim.env.TERM and vim.env.TERM:match("^linux")

local map = vim.keymap.set

-- Create autocmds specified in `autocmds`, all in the augroup `name`.
-- Provides similar organization as with :augroup.
-- If the augroup `name` already exists it will be cleared. So be careful to run
-- this only once for each augroup.
---@param name string
---@param autocmds [vim.api.keyset.events|vim.api.keyset.events[], vim.api.keyset.create_autocmd][]
local function augroup(name, autocmds)
    local g = vim.api.nvim_create_augroup(name, { clear = true })
    for _, autocmd in ipairs(autocmds) do
        local event = autocmd[1]
        local opts = vim.tbl_extend("force", autocmd[2], { group = g })
        vim.api.nvim_create_autocmd(event, opts)
    end
end

----------------------
-- General settings --
----------------------
do
    vim.loader.enable()               -- faster startup
    require("vim._core.ui2").enable() -- nicer UI

    -- Visual
    vim.o.nu = true             -- Enable line numbers
    vim.o.relativenumber = true -- Relative line numbers

    vim.o.colorcolumn = "80"
    vim.o.cursorline = true    -- Highlight the line the cursor is on
    vim.o.foldlevelstart = 99  -- Always unfold everything in a new buffer
    vim.o.pumborder = "single" -- border for popup menu
    vim.o.pumheight = 10
    vim.o.pummaxwidth = 40
    vim.o.scrolloff = 12       -- Never have less than 12 characters at the bottom or top
    vim.o.showmode = false     -- Don't show mode in cmdline, statusline already shows it
    vim.o.signcolumn = "yes"
    vim.o.winborder = "single" -- set border for floating windows
    vim.o.wrap = false         -- Don't use word wrapping

    -- Indenting
    vim.o.autoindent = true
    vim.o.breakindent = true
    vim.o.expandtab = true -- Turn tabs into spaces
    vim.o.list = true      -- Show tabs and spaces explicitly
    vim.o.shiftwidth = 4
    vim.o.smartindent = true
    vim.o.softtabstop = 4
    vim.o.tabstop = 4

    -- Search options
    vim.o.hlsearch = false  -- Do not highlight matches of search queries
    vim.o.ignorecase = true -- Make search not be case-sensitive
    vim.o.smartcase = true  -- ..unless a capital letter is in search
    vim.o.incsearch = true  -- Show search matches while typing search query
    vim.o.infercase = true

    -- Misc
    vim.o.confirm = true              -- If attempting to close an unsaved file ask if you wanna save it
    vim.o.exrc = true                 -- Project-local configs
    vim.o.jumpoptions = "clean,stack" -- Make jumplist a stack
    vim.o.splitbelow = true           -- Splitting puts the window below
    vim.o.splitright = true           -- Vsplit puts the window to the right
    vim.o.timeoutlen = 300            -- How long it takes before a mapping times out
    vim.o.undofile = true             -- Allow persistent undo
    vim.o.updatetime = 50

    -- custom filetype for my little language
    vim.filetype.add({ extension = { zn = "zen" } })

    -- Diagnostic setup
    -- Options stolen from minimax :P
    vim.schedule(function()
        local severity = vim.diagnostic.severity
        vim.diagnostic.config({
            -- Show signs on top of any other sign, but only for warnings and errors
            signs = {
                priority = 9999,
                severity = { min = severity.WARN, max = severity.ERROR, }
            },
            underline = {
                severity = { min = severity.HINT, max = severity.ERROR }
            },

            -- Show more details immediately for errors on the current line
            virtual_lines = false,
            virtual_text = {
                current_line = true,
                severity = { min = severity.ERROR, max = severity.ERROR },
            },

            -- Don't update diagnostics when typing
            update_in_insert = false,
        })
    end)

    --- Common autocmds ---
    do
        augroup("p18f.lsp", {
            -- Set LSP keybinds
            { "LspAttach", {
                callback = function(args)
                    map("n", "gd", vim.lsp.buf.definition,
                        { buf = args.buf, desc = "LSP: Go to definition" })
                end
            } },

            -- Format on save when a LSP that supports formatting is attached
            { "BufWritePre", {
                callback = function(args)
                    local clients = vim.lsp.get_clients({
                        bufnr = args.buf,
                        method = "textDocument/formatting",
                    })

                    if #clients > 0 then
                        vim.lsp.buf.format({ bufnr = args.buf })
                    end
                end
            } }
        })

        -- Filetype specific things
        augroup("p18f.filetype", {
            { "FileType", {
                pattern = "odin",
                callback = function(args)
                    vim.bo[args.buf].expandtab = false
                end
            } }
        })

        augroup("p18f.misc", {
            -- Highlight when yanking text, very cool
            { "TextYankPost", { callback = function() vim.hl.hl_op() end } },

            -- Resize all windows appropriately when nvim is resized
            { "VimResized",   { pattern = "*", command = [[ wincmd = ]] } }
        })
    end

    -- Lsps!
    vim.lsp.enable({
        "clangd",   -- C, C++
        "gopls",    -- Go
        "lua_ls",   -- Lua
        "ocamllsp", -- OCaml
        "ols",      -- Odin
        "roc_ls",
        "ts_ls",    -- Typescript, Javascript
        "ty",       -- Python
        "zls",      -- Zig
    })
end

---------------------
-- General keymaps --
---------------------
do
    -- map <space> as the leader
    vim.g.mapleader = " "
    vim.g.maplocalleader = "\\"

    -- move highlighted stuff around effortlessly pressing J and K
    map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move highlighted text down one line" })
    map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move highlighted text up one line" })

    -- Append next line at the front of current line. Pressing J in normal mode
    -- already does so, but this one does it without moving the cursor to the end
    -- of the line
    map("n", "J", "mzJ`z",
        { desc = "Append next line to front of current line without moving cursor" })

    -- Press <leader>s to start replacing the word you pressed that on
    map("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]],
        { desc = "Replace all occurences of word under cursor" })

    -- Quick shorthand for a local vimgrep
    map("n", "<leader>/", function()
        local opts = { prompt = "local-vimgrep: ", scope = "buffer" }
        vim.ui.input(opts, function(pattern)
            if not pattern or pattern == "" then
                return
            end
            vim.api.nvim_cmd({
                cmd = "vimgrep",
                args = { "/" .. vim.fn.escape(pattern, "/") .. "/gj", "%" },
                mods = { silent = true },
            }, {})
            vim.cmd("copen")
        end)
    end, { desc = "Run a vimgrep on the current buffer" })

    -- Split easily
    map("n", "<leader>-", ":split<CR>", { desc = "Split horizontally" })
    map("n", "<leader>\\", ":vsplit<CR>", { desc = "Split vertically" })

    -- Double esc to go to normal mode from terminal
    map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Go to normal mode from terminal" })

    -- Reselect after indenting
    map("v", "<", "<gv", { desc = "Indent left and reselect" })
    map("v", ">", ">gv", { desc = "Indent right and reselect" })

    -- Work with system clipboard
    map("v", "<leader>y", [["+y]], { desc = "Yank to system clipboard (register \"+)" })
    map("n", "<leader>p", [["+p]], { desc = "Put from system clipboard (register \"+)" })

    -- Remap some defaults to be more 'sane'
    map("n", "<C-'>", "<C-^>", { desc = "Switch to alternate file" })
    map("i", "<C-c>", "<C-y>", { desc = "Accept completion item" })

    -- Remove arrow keys
    -- Not really 'remaps' but more like 'unremaps'
    map({ "n", "i" }, "<Up>", "<nop>")
    map({ "n", "i" }, "<Down>", "<nop>")
    map({ "n", "i" }, "<Left>", "<nop>")
    map({ "n", "i" }, "<Right>", "<nop>")

    -- Quickfix and location list mappings
    map("n", "<leader>q", function()
        for _, win in ipairs(vim.fn.getwininfo()) do
            if win.quickfix == 1 then
                vim.cmd("cclose")
                return
            end
        end
        vim.cmd("copen")
    end, { desc = "Toggle quickfix list" })
    map("n", "<leader>;", function()
        for _, win in ipairs(vim.fn.getwininfo()) do
            if win.loclist == 1 then
                vim.cmd("lclose")
                return
            end
        end
        vim.diagnostic.setloclist()
    end, { desc = "Show diagnostics in location list if there are any, or close it" })
end

-------------------------------------
-- Terminal process spawner thingy --
-------------------------------------
do
    -- Create a function that when called for the first time runs a command in
    -- a new window, floating or bottom-split based on `opts`.
    -- Further calls to the returned function toggle the window's visibility.
    ---@param cmd string
    ---@param opts? { floating?: boolean }
    ---@return fun()
    function Runner(cmd, opts)
        local state = { buf = -1, win = -1 }
        opts = opts or {}

        return function()
            if not vim.api.nvim_win_is_valid(state.win) then
                if not vim.api.nvim_buf_is_valid(state.buf) then
                    state.buf = vim.api.nvim_create_buf(false, true)
                end

                if opts.floating then
                    local width = math.floor(vim.o.columns * 0.8)
                    local height = math.floor(vim.o.lines * 0.8)
                    state.win = vim.api.nvim_open_win(state.buf, true, {
                        relative = "editor",
                        width = width,
                        height = height,
                        row = math.floor((vim.o.lines - height) / 2),
                        col = math.floor((vim.o.columns - width) / 2),
                        style = "minimal",
                        border = "single",
                    })
                else
                    state.win = vim.api.nvim_open_win(state.buf, true, {
                        split = "below",
                        height = 15,
                        style = "minimal",
                    })
                end

                -- Start terminal if not already running in buffer
                if vim.bo[state.buf].buftype ~= "terminal" then
                    vim.fn.jobstart(cmd, {
                        term = true,
                        on_exit = function()
                            if vim.api.nvim_win_is_valid(state.win) then
                                vim.api.nvim_win_close(state.win, true)
                                state.win = -1
                            end
                            if vim.api.nvim_buf_is_valid(state.buf) then
                                vim.api.nvim_buf_delete(state.buf, { force = true })
                                state.buf = -1
                            end
                        end
                    })
                end

                vim.cmd("startinsert")
            else
                vim.api.nvim_win_hide(state.win)
            end
        end
    end

    local boterminal = Runner(vim.o.shell)
    local floaterminal = Runner(vim.o.shell, { floating = true })
    local lazygit = Runner("lazygit", { floating = true })

    map({ "n", "t" }, "<C-j>", boterminal, { desc = "Toggle bottom terminal" })
    map({ "n", "t" }, "<C-k>", floaterminal, { desc = "Toggle floating terminal" })
    map("n", "<leader>g", lazygit, { desc = "Open lazygit in floating terminal" })
end

--------------
-- Plugins! --
--------------
do
    ---@param name string
    ---@return string
    local function gh(name)
        return "https://github.com/" .. name
    end

    -- Autocmds dealing with plugins
    do
        augroup("p18f.plugin.nvim-treesitter", {
            -- Setup treesitter alongside its indentation and folds
            -- NOTE: Eventually neovim will probably upstream nvim-treesitter's
            -- indentexpr, at that point this autocmd should move outside of this
            -- augroup
            { "FileType", {
                callback = function(args)
                    local buf = args.buf
                    local lang = vim.treesitter.language.get_lang(vim.bo[buf].filetype)
                    if lang and vim.treesitter.language.add(lang) then
                        vim.treesitter.start(buf, lang)
                        vim.bo[buf].indentexpr = require("nvim-treesitter").indentexpr
                        vim.wo[0].foldmethod = "expr"
                        vim.wo[0].foldexpr = vim.treesitter.foldexpr
                    else
                        vim.wo[0].foldmethod = "syntax"
                    end
                end
            } },

            -- Update treesitter parsers when nvim-treesitter updates
            { "PackChanged", {
                callback = function(args)
                    local name, kind = args.data.spec.name, args.data.kind
                    if name == "nvim-treesitter" and kind == "update" then
                        if not args.data.active then
                            vim.cmd("packadd nvim-treesitter")
                        end
                        vim.cmd("TSUpdate")
                    end
                end
            } },
        })

        augroup("p18f.plugin.blink", {
            { "PackChanged", {
                callback = function(args)
                    local name, kind = args.data.spec.name, args.data.kind
                    if name == "blink.cmp" and (kind == "install" or kind == "update") then
                        local opts = {
                            prompt = "rebuild blink rust library? (y/N): ",
                            scope = "buffer",
                        }
                        vim.ui.input(opts, function(ans)
                            if ans == "y" or ans == "Y" then
                                require("blink.cmp").build():pwait()
                            end
                        end)
                    end
                end
            } }
        })
    end

    -- All plugins!
    vim.pack.add({
        gh "saghen/blink.lib", gh "saghen/blink.cmp",        -- Autocomplete
        { src = gh "catppuccin/nvim", name = "catppuccin" }, -- Cute theme :D
        gh "j-hui/fidget.nvim",                              -- Little eye candy for notifications :)
        gh "lewis6991/gitsigns.nvim",                        -- Git info in editor, staging hunks
        gh "nvim-mini/mini.icons",                           -- Icon pack
        gh "nvim-mini/mini.pick",                            -- Fuzzy finder
        gh "nvim-mini/mini.statusline",                      -- Statusline
        gh "neovim/nvim-lspconfig",                          -- LSP config defaults
        gh "nvim-treesitter/nvim-treesitter",                -- Overengineered syntax highlighting
        gh "stevearc/oil.nvim",                              -- File explorer
    })

    -- Catppuccin, the goated theme
    -- Don't use it in the TTY though... prefer the default
    if not in_tty then
        vim.cmd("colorscheme catppuccin-nvim")
    end

    -- Oil, the better netrw
    do
        require("mini.icons").setup()

        -- Prefer dir.lua in tty
        if in_tty then
            map("n", "-", "<Plug>(nvim-dir-up)")
        else
            require("oil").setup({
                default_file_explorer = true,
                view_options = {
                    show_hidden = true,
                },
                columns = { "icon" },
            })
            map("n", "-", "<cmd>Oil<CR>", { desc = "Open oil.nvim" })
        end
    end

    -- Fuzzy picker
    do
        local pick = require("mini.pick")
        pick.setup()
        map("n", "<leader>e", pick.builtin.files, { desc = "Find files" })
        map("n", "<leader>f", pick.builtin.grep_live, { desc = "Live grep" })
    end

    -- simple statusline
    require("mini.statusline").setup()

    -- eye candy!
    require("fidget").setup({
        notification = {
            override_vim_notify = true,
        },
    })

    -- Autocomplete
    do
        local blink = require("blink.cmp")
        blink.setup({
            keymap = {
                preset = "default",
                ["<C-c>"] = { "select_and_accept" },
            },
            signature = { enabled = true },
            completion = {
                documentation = { auto_show = true },
            },
        })
        vim.lsp.config("*", {
            capabilities = blink.get_lsp_capabilities(),
        })
    end
end
