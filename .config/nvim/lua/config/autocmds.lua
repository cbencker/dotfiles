--
--  ██████╗███╗   ███╗██████╗ ███████╗
-- ██╔════╝████╗ ████║██╔══██╗██╔════╝
-- ██║     ██╔████╔██║██║  ██║███████╗
-- ██║     ██║╚██╔╝██║██║  ██║╚════██║
-- ╚██████╗██║ ╚═╝ ██║██████╔╝███████║
--  ╚═════╝╚═╝     ╚═╝╚═════╝ ╚══════╝

-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

local trim_group = vim.api.nvim_create_augroup("TrimWhitespace", { clear = true })

-- Remove trailing whitespace on save
vim.api.nvim_create_autocmd("BufWritePre", {
    group = trim_group,
    pattern = "*",
    callback = function(args)
        local ignore = {
            markdown = true,
            gitcommit = true,
        }

        if ignore[vim.bo[args.buf].filetype] then
            return
        end

        local view = vim.fn.winsaveview()
        vim.cmd([[%s/\s\+$//e]]) -- Remove trailing whitespace
        vim.fn.winrestview(view)
    end,
})

-- Save and restore folds with views
local view_group = vim.api.nvim_create_augroup("AutoView", { clear = true })

-- Save view when leaving a window/buffer
vim.api.nvim_create_autocmd({ "BufWinLeave" }, {
    group = view_group,
    callback = function(args)
        if vim.bo[args.buf].buftype == "" then
            vim.cmd("silent! mkview")
        end
    end,
})

-- Load view when entering a buffer
vim.api.nvim_create_autocmd("BufWinEnter", {
    group = view_group,
    callback = function(args)
        if vim.bo[args.buf].buftype ~= "" or vim.api.nvim_buf_get_name(args.buf) == "" then
            return
        end

        -- Only load the view the first time this buffer is shown
        if vim.b[args.buf].view_loaded then
            return
        end
        vim.b[args.buf].view_loaded = true

        vim.schedule(function()
            -- Make sure we're still in the same buffer when the scheduled call runs
            if not (vim.api.nvim_buf_is_valid(args.buf) and vim.api.nvim_get_current_buf() == args.buf) then
                return
            end
            -- Remember where the cursor (and scroll position) is before the view runs
            local saved = vim.fn.winsaveview()
            vim.cmd("silent! loadview")
            -- Put it back; the view should only contribute folds
            pcall(vim.fn.winrestview, saved)
        end)
    end,
})

-- Disable semantic token highlighting for Java files, and only rely on Treesitter.
-- Semantic tokens cause highlighting to get out of sync for some reason.
vim.api.nvim_create_autocmd("LspAttach", {
    callback = function(args)
        if vim.bo[args.buf].filetype ~= "java" then
            return
        end

        vim.lsp.semantic_tokens.enable(false, {
            bufnr = args.buf,
        })
    end,
})

-- Use built-in formatting for Markdown files
vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function()
        vim.opt_local.formatexpr = ""
        vim.opt_local.formatprg = ""
        vim.opt_local.textwidth = 100
        vim.opt_local.formatlistpat = [[^\s*[-*+]\s\+\|^\s*\d\+[.)]\s\+]]
        vim.opt_local.formatoptions:append("n") -- Recognize numbered lists
    end,
})

-- If the cursor is in a method's header (annotation through the line with the body's `{`
-- when inclusive, otherwise stopping before that line), returns 1-based lines:
-- { start = <first line, incl. annotations>,
--   body  = <line of `{`>,
--   row   = <cursor line> }
local function method_header(inclusive)
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    local col = (vim.api.nvim_get_current_line():find("%S") or 1) - 1

    local node = vim.treesitter.get_node({ pos = { row, col } })
    while node and node:type() ~= "method_declaration" and node:type() ~= "constructor_declaration" do
        node = node:parent()
    end

    if not node then
        return nil
    end

    local body = node and node:field("body")[1]

    if not body then
        return nil
    end

    local start_row = node:range()
    local body_row = body:range()
    if row < body_row or (inclusive and row == body_row) then
        return { start = start_row + 1, body = body_row + 1, row = row + 1 }
    end
    return nil
end

local function goto_prev_function(count)
    local ok, move = pcall(require, "nvim-treesitter-textobjects.move")
    if not ok then
        move = require("nvim-treesitter.textobjects.move")
    end
    for _ = 1, count do
        move.goto_previous_start("@function.outer", "textobjects")
    end
end

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("java_fold_keymaps", { clear = true }),
    pattern = "java",
    callback = function(args)
        -- zc / zo: act on the method's fold from anywhere in its header
        vim.keymap.set("n", "zc", function()
            local h = method_header()
            vim.cmd(h and (h.body .. "foldclose") or "normal! zc")
        end, { buffer = args.buf, desc = "Close fold (method-aware)" })

        vim.keymap.set("n", "zo", function()
            local h = method_header()
            -- Only redirect when the method's fold is actually closed
            if h and vim.fn.foldclosed(h.body) ~= -1 then
                vim.cmd(h.body .. "foldopen")
            else
                vim.cmd("normal! zo")
            end
        end, { buffer = args.buf, desc = "Open fold (method-aware)" })

        -- [f: from anywhere in a multi-line header, go to the previous method
        -- instead of the start of the current one
        vim.keymap.set({ "n", "x", "o" }, "[f", function()
            local h = method_header(true)
            if h and h.row > h.start then
                vim.api.nvim_win_set_cursor(0, { h.start, 0 })
            end
            goto_prev_function(vim.v.count1)
        end, { buffer = args.buf, desc = "Previous function (header-aware)" })
    end,
})
