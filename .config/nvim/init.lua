----------------------------
--*-* My neovim config *-*--
----------------------------

-- Currently the config only supports nvim 0.13 or up.
assert(vim.fn.has("nvim-0.13") ~= 0, "init.lua: unsupported nvim version!")

local map = vim.keymap.set
local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

----------------------
-- General settings --
----------------------
do
    vim.loader.enable()               -- Faster startup.
    require("vim._core.ui2").enable() -- Better cmdline/messages; will be default in 0.14.

    -- Visual
    vim.o.number = true         -- Enable line numbers.
    vim.o.relativenumber = true -- Relative line numbers.
    vim.o.colorcolumn = "80"
    vim.o.cursorline = true     -- Highlight the line the cursor is on.
    vim.o.foldlevelstart = 99   -- Always unfold everything in a new buffer.
    vim.o.pumborder = "single"
    vim.o.pumheight = 10
    vim.o.pummaxwidth = 40
    vim.o.scrolloff = 12       -- Never have less than 12 characters at the bottom or top.
    vim.o.showmode = false     -- Don't show mode in cmdline, statusline already shows it.
    vim.o.signcolumn = "yes"
    vim.o.winborder = "single" -- Set border for floating windows.
    vim.o.wrap = false         -- Don't use word wrapping.

    -- Indenting
    vim.o.expandtab = true -- Turn tabs into spaces.
    vim.o.list = true      -- Show tabs and spaces explicitly.
    vim.o.shiftwidth = 4
    vim.o.smartindent = true
    vim.o.softtabstop = 4
    vim.o.tabstop = 4

    -- Search options
    vim.o.hlsearch = false  -- Disable the noisy highlighting of the search results.
    vim.o.ignorecase = true -- Make search not be case-sensitive...
    vim.o.smartcase = true  -- ..unless a capital letter is in search.
    vim.o.infercase = true

    -- Misc
    vim.o.completeopt = { "menu", "menuone", "noinsert", "fuzzy", "popup" } -- Completion options.
    vim.o.confirm = true                                                    -- If attempting to close an unsaved file ask if you wanna save it.
    vim.o.exrc = true                                                       -- Allow project-local configs. Safe because of :trust.
    vim.o.jumpoptions = { "clean", "stack" }                                -- Make jumplist a stack.
    vim.o.splitbelow = true                                                 -- :split puts the window below.
    vim.o.splitright = true                                                 -- :vsplit puts the window to the right.
    vim.o.timeoutlen = 300                                                  -- How long it takes before a mapping times out.
    vim.o.undofile = true                                                   -- Allow persistent undo.
    vim.o.updatetime = 250                                                  -- Default is 4000 which is really unresponsive.
    vim.opt.shortmess:append("c")                                           -- Filter out all the autocompletion messages.

    -- Custom filetype for my little language.
    vim.filetype.add({ extension = { zn = "zen" } })

    -- Diagnostic setup.
    vim.schedule(function()
        -- Set handlers for the location list update.
        local function refresh_loclist(bufnr)
            for _, win in ipairs(vim.fn.getwininfo()) do
                if win.loclist == 0 and vim.api.nvim_win_get_buf(win.winid) == bufnr then
                    vim.diagnostic.setloclist({ winnr = win.winid, open = false })
                end
            end
        end
        vim.diagnostic.handlers.loclist = {
            show = function(_, bufnr) refresh_loclist(bufnr) end,
            hide = function(_, bufnr) refresh_loclist(bufnr) end,
        }

        local severity = vim.diagnostic.severity
        vim.diagnostic.config({
            signs = {
                priority = 9999,
                severity = { min = severity.WARN }
            },
            underline = true,
            virtual_text = {
                current_line = true,
                severity = { min = severity.ERROR },
            },
        })
    end)

    --- Common autocmds ---
    do
        local lsp_group = augroup("p18f.lsp", { clear = true })
        autocmd("BufWritePre", {
            group = lsp_group,
            -- Format on save when a LSP that supports formatting is attached.
            callback = function(args)
                local clients = vim.lsp.get_clients({
                    bufnr = args.buf,
                    method = "textDocument/formatting",
                })
                if #clients > 0 then
                    vim.lsp.buf.format({ bufnr = args.buf })
                end
            end
        })

        -- Filetype specific stuff.
        local filetype_group = augroup("p18f.filetype", { clear = true })
        autocmd("FileType", {
            group = filetype_group,
            pattern = "odin",
            callback = function(args)
                vim.bo[args.buf].expandtab = false
            end
        })

        -- Miscellaneous autocmds.
        do
            local misc_group = augroup("p18f.misc", { clear = true })

            -- Highlight when yanking text, very cool!
            autocmd("TextYankPost", {
                group = misc_group,
                callback = function() vim.hl.hl_op() end,
            })

            -- Enter insert mode automatically in terminal.
            autocmd("TermOpen", {
                group = misc_group,
                callback = function() vim.cmd.startinsert() end,
            })

            -- Resize all windows appropriately when nvim is resized.
            autocmd("VimResized", {
                group = misc_group,
                command = "wincmd ="
            })

            -- Clear directories from the arglist on start.
            -- Useful when I do `nvim .` for instance, I don't really want `.`
            -- to stay in the arglist.
            autocmd("VimEnter", {
                callback = function()
                    for _, arg in ipairs(vim.v.argf) do
                        if vim.fn.isdirectory(arg) == 1 then
                            vim.cmd("%argdelete")
                            break
                        end
                    end
                end
            })
        end
    end

    -- Lsps!
    vim.lsp.enable({
        "clangd", -- C, C++
        "gopls",  -- Go
        "lua_ls", -- Lua
        "ols",    -- Odin
        "ts_ls",  -- Typescript, Javascript
        "ty",     -- Python
        "zls",    -- Zig
    })
end

---------------------
-- General keymaps --
---------------------
do
    -- Map <space> as the leader.
    vim.g.mapleader = " "

    -- Move selected stuff up and down.
    map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move highlighted text down one line" })
    map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move highlighted text up one line" })

    -- Append next line at the front of current line. Pressing J in normal mode
    -- already does so, but this one does it without moving the cursor to the
    -- end of the line.
    map("n", "J", "mzJ`z",
        { desc = "Append next line to front of current line without moving cursor" })

    -- Press <leader>s to start replacing the word you pressed that on.
    map("n", "<leader>s", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]],
        { desc = "Replace all occurences of word under cursor" })

    -- Split mappings. The horizontal '-' to represent a horizontal split, and
    -- '\' for :vsplit as that key has the vertical '|'.
    map("n", "<leader>-", "<cmd>split<CR>", { desc = "Split horizontally" })
    map("n", "<leader>\\", "<cmd>vsplit<CR>", { desc = "Split vertically" })

    -- Double Esc to go to normal mode from terminal.
    map("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Go to normal mode from terminal" })

    -- Reselect after indenting. Useful QoL upgrade.
    map("v", "<", "<gv", { desc = "Indent left and reselect" })
    map("v", ">", ">gv", { desc = "Indent right and reselect" })

    -- Work with system clipboard.
    map("v", "gy", [["+y]], { desc = "Yank to system clipboard (register \"+)" })
    map("n", "gp", [["+p]], { desc = "Put from system clipboard (register \"+)" })
    map("n", "gP", [["+P]],
        { desc = "Put from system clipboard before the cursor (register \"+)" })

    -- Remap some defaults to be less hard on my hands.
    map("n", "<C-'>", "<C-^>", { desc = "Switch to alternate file" })
    map("i", "<C-c>", function()
        if vim.fn.complete_info().selected ~= -1 then
            return "<C-y>"
        else
            return "<C-c>"
        end
    end, { expr = true, desc = "Accept completion item if menu is open" })

    -- Make a tag jump add to the jumplist too.
    -- I know <C-t> exists, but it doesn't need to. And is too hard to reach.
    map("n", "<C-]>", "m'<C-]>",
        { desc = "Jump to a tag, appending current location to jumplist" })

    -- For some reason <CR> accepts completion and can't be directly disabled,
    -- so we need this workaround.
    map("i", "<CR>", function()
        if vim.fn.complete_info().selected ~= -1 then
            return "<C-e><CR>"
        else
            return "<CR>"
        end
    end, { expr = true })

    -- Arglist stuff.
    do
        map("n", "<leader>a", function()
            vim.cmd.argadd()
            vim.cmd.argdedupe()
            vim.cmd.args()
        end, { desc = "Add to argument list and dedupe" })
        map("n", "<leader>d", function()
            local idx = vim.v.count
            if idx == 0 then
                vim.cmd("%argdelete")
            else
                vim.cmd(idx .. "argdelete")
            end
            vim.cmd.args()
        end, { desc = "Delete current or [count]th buffer from arglist" })

        -- Make the arglist 'wrap around'. Should probably be the default
        -- honestly.
        local function argmove(delta)
            local n = vim.fn.argc()
            if n == 0 then return end

            local i = vim.fn.argidx()
            if i < 0 then
                i = delta > 0 and -1 or 0
            end

            i = (i + delta) % n
            vim.cmd.argument(i + 1)
        end

        -- Override builtin unimpaired arglist mappings to "wrap around".
        vim.keymap.set("n", "]a", function()
            argmove(vim.v.count1)
            vim.cmd.args()
        end)
        vim.keymap.set("n", "[a", function()
            argmove(-vim.v.count1)
            vim.cmd.args()
        end)
    end

    -- Quickfix and location list toggle mappings.
    map("n", "<leader>q", function()
        for _, win in ipairs(vim.fn.getwininfo()) do
            if win.quickfix == 1 then
                vim.cmd.cclose()
                return
            end
        end
        vim.cmd.copen()
    end, { desc = "Toggle quickfix list" })
    map("n", "<leader>;", function()
        for _, win in ipairs(vim.fn.getwininfo()) do
            if win.loclist == 1 then
                vim.cmd.lclose()
                return
            end
        end

        -- Silent to avoid it screaming about "NO LOCATION LIST"...
        vim.cmd("silent! lopen")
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
                    })
                else
                    state.win = vim.api.nvim_open_win(state.buf, true, {
                        split = "below",
                        height = 15,
                        style = "minimal",
                    })
                end

                -- Start terminal if not already running in buffer.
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

    -- Autocmds dealing with plugins.
    do
        local nvim_treesitter_group = augroup("p18f.plugin.nvim-treesitter", { clear = true })

        -- Setup treesitter alongside its indentation and folds.
        -- NOTE: Eventually neovim will probably upstream nvim-treesitter's
        -- indentexpr, at that point this autocmd should move outside of this
        -- augroup.
        autocmd("FileType", {
            group = nvim_treesitter_group,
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
        })

        -- Update treesitter parsers on plugin update.
        autocmd("PackChanged", {
            group = nvim_treesitter_group,
            callback = function(args)
                local name, kind = args.data.spec.name, args.data.kind
                if name == "nvim-treesitter" and kind == "update" then
                    if not args.data.active then
                        vim.cmd.packadd("nvim-treesitter")
                    end
                    vim.cmd.TSUpdate()
                end
            end
        })
    end

    -- All plugins!
    vim.pack.add({
        { src = gh "catppuccin/nvim",         name = "catppuccin" }, -- Cute theme :D
        { src = gh "barrettruth/canola.nvim", version = "canola" },  -- File explorer (oil.nvim fork)
        gh "j-hui/fidget.nvim",                                      -- Little eye candy for notifications :)
        gh "lewis6991/gitsigns.nvim",                                -- Git info in editor, staging hunks
        gh "nvim-mini/mini.completion",                              -- Autocomplete
        gh "nvim-mini/mini.icons",                                   -- Icon pack
        gh "nvim-mini/mini.pick",                                    -- Fuzzy finder
        gh "nvim-mini/mini.statusline",                              -- Statusline
        gh "neovim/nvim-lspconfig",                                  -- LSP config defaults
        gh "nvim-treesitter/nvim-treesitter",                        -- Overengineered syntax highlighting
    })

    -- If in TTY (linux VT), avoid 24-bit color and catppuccin.
    local in_tty = vim.env.TERM
        and vim.env.TERM:match("^linux")
        and not vim.g.neovide
    if not in_tty then
        vim.cmd.colorscheme("catppuccin-nvim")
    else
        vim.o.termguicolors = false
    end

    do
        require("mini.icons").setup()
        vim.g.canola = {
            hidden = { enabled = false },

            -- Canola doesn't allow recursive directory deletion by default.
            delete = { recursive = true },
        }

        -- Canola doesn't use the same highlight group for directories as Oil,
        -- so it looks off. Need to fix that manually.
        vim.api.nvim_set_hl(0, "CanolaDir", { link = "Directory" })

        -- Classic vinegar-style mapping.
        map("n", "-", "<cmd>Canola<CR>", { desc = "Open file explorer" })
    end

    do
        local pick = require("mini.pick")
        pick.setup()
        map("n", "<leader>f", pick.builtin.files, { desc = "Open file picker" })
        map("n", "<leader>/", pick.builtin.grep_live, { desc = "Open live grep" })

        -- Simple picker for the arglist.
        map("n", "<leader>m", function()
            pick.start({
                source = {
                    items = vim.fn.argv,
                    name = "Arglist",
                    choose = function(item)
                        local target = pick.get_picker_state().windows.target
                        vim.api.nvim_win_call(target, function()
                            vim.cmd.edit(vim.fn.fnameescape(item))
                        end)
                    end
                }
            })
        end, { desc = "Open arglist picker" })
    end

    require("mini.statusline").setup()
    require("mini.completion").setup()

    -- Some eye candy!
    require("fidget").setup({
        notification = {
            override_vim_notify = true,
        },
    })
end
