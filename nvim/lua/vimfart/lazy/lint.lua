-- Runs standalone linters (ones that aren't language servers) and shows
-- their warnings inline, the same way LSP errors show up.
return {
    "mfussenegger/nvim-lint",
    event = { "BufReadPost", "BufWritePost" },
    config = function()
        local lint = require("lint")

        lint.linters_by_ft = {
            zig = { "zlint" },
        }

        -- zlint checks files on disk, so run it on open and after each save
        vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
            group = vim.api.nvim_create_augroup("vimfart-lint", { clear = true }),
            callback = function()
                lint.try_lint()
            end,
        })
    end,
}
