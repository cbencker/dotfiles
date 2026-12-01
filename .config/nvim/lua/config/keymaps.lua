--
--  ██╗  ██╗███████╗██╗   ██╗███╗   ███╗ █████╗ ██████╗ ███████╗
--  ██║ ██╔╝██╔════╝╚██╗ ██╔╝████╗ ████║██╔══██╗██╔══██╗██╔════╝
--  █████╔╝ █████╗   ╚████╔╝ ██╔████╔██║███████║██████╔╝███████╗
--  ██╔═██╗ ██╔══╝    ╚██╔╝  ██║╚██╔╝██║██╔══██║██╔═══╝ ╚════██║
--  ██║  ██╗███████╗   ██║   ██║ ╚═╝ ██║██║  ██║██║     ███████║
--  ╚═╝  ╚═╝╚══════╝   ╚═╝   ╚═╝     ╚═╝╚═╝  ╚═╝╚═╝     ╚══════╝

-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Make arrow keys respect wrapped lines
vim.keymap.set("i", "<Up>", "<C-o>gk")
vim.keymap.set("i", "<Down>", "<C-o>gj")
vim.keymap.set({ "n", "v" }, "<Up>", "gk")
vim.keymap.set({ "n", "v" }, "<Down>", "gj")

vim.keymap.set("i", "jk", "<ESC>", { desc = "Leave insert mode" })
vim.keymap.set("i", "<C-BS>", "<C-w>", { desc = "Delete by word" })

-- Don't replace registers when using x or X
vim.keymap.set({ "n", "x" }, "x", '"_x')
vim.keymap.set({ "n", "x" }, "X", '"_X')

-- Use a function because "ggVG" sometimes fails after switching from another program
vim.keymap.set("n", "<C-a>", function()
    vim.api.nvim_win_set_cursor(0, { 1, 0 })
    vim.cmd("normal! VG")
end, { desc = "Select all" })

-- Indenting
vim.keymap.set("i", "<S-Tab>", "<C-d>", { desc = "Indent left" })
vim.keymap.set("n", "<M-h>", "<<", { desc = "Indent left" })
vim.keymap.set("n", "<M-l>", ">>", { desc = "Indent right" })
vim.keymap.set("v", "<M-h>", "<gv", { desc = "Indent left" })
vim.keymap.set("v", "<M-l>", ">gv", { desc = "Indent right" })

-- Move buffer left/right in buffer line
vim.keymap.set("n", "<M-,>", "<Cmd>BufferLineMovePrev<CR>", { desc = "Move buffer left" })
vim.keymap.set("n", "<M-.>", "<Cmd>BufferLineMoveNext<CR>", { desc = "Move buffer right" })

-- Use <ESC> to exit terminal mode
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>")

-- Toggle fullscreen in Neovide
if vim.g.neovide then
    vim.keymap.set("n", "<F11>", function()
        vim.g.neovide_fullscreen = not vim.g.neovide_fullscreen
    end, { desc = "Toggle fullscreen" })
end

-- Don't touch registers when using `dd` on a blank or whitespace-only line
vim.keymap.set("n", "dd", function()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local lines = vim.api.nvim_buf_get_lines(0, row - 1, row - 1 + vim.v.count1, false)
    for _, line in ipairs(lines) do
        if not line:match("^%s*$") then
            return "dd"
        end
    end
    return '"_dd'
end, { expr = true, desc = "Delete line (blank lines skip register)" })
