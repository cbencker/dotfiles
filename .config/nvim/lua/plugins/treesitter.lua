-- lua/plugins/treesitter.lua

return {
    {
        "nvim-treesitter/nvim-treesitter",
        init = function()
            vim.treesitter.language.register("html", "jsp")
        end,
    },
}
