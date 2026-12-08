-- LSP + completion setup (Neovim 0.11+ style: vim.lsp.config / vim.lsp.enable)
--
-- C / C++        -> clangd        (completion, hover docs, signatures, clang-tidy, go-to-def)
-- SystemVerilog  -> slang-server  (completion, hover, go-to-def, semantic diagnostics)
--                   verible       (formatting; optional fallback language server)
--
-- Pick which SystemVerilog language server to run. Running both gives you
-- duplicate completions and diagnostics, so only one is enabled.
--   "slang_server" : smarter (understands types, packages, hierarchy)
--   "verible"      : lighter, lint-focused
local SV_SERVER = "slang_server"

return {
    "neovim/nvim-lspconfig",
    dependencies = {
        "stevearc/conform.nvim",
        "williamboman/mason.nvim",
        "williamboman/mason-lspconfig.nvim",
        "hrsh7th/cmp-nvim-lsp",
        "hrsh7th/cmp-nvim-lsp-signature-help", -- shows the function signature while you type args
        "hrsh7th/cmp-buffer",
        "hrsh7th/cmp-path",
        "hrsh7th/cmp-cmdline",
        "hrsh7th/nvim-cmp",
        "L3MON4D3/LuaSnip",
        "saadparwaiz1/cmp_luasnip",
        "rafamadriz/friendly-snippets", -- ready-made snippets (always_ff, case, module, UVM, ...)
        "j-hui/fidget.nvim",
    },

    config = function()
        ---------------------------------------------------------------------
        -- Formatting
        ---------------------------------------------------------------------
        require("conform").setup({
            formatters_by_ft = {
                c = { "clang_format" },
                cpp = { "clang_format" },
                systemverilog = { "verible" },
                verilog = { "verible" },
            },
        })

        ---------------------------------------------------------------------
        -- Mason: installs the language servers / tools
        ---------------------------------------------------------------------
        require("fidget").setup({})
        require("mason").setup()

        -- Non-LSP tools (and servers mason-lspconfig doesn't know about)
        local mason_tools = { "clang-format", "verible", "slang-server" }
        local registry = require("mason-registry")
        registry.refresh(function()
            for _, name in ipairs(mason_tools) do
                local ok, pkg = pcall(registry.get_package, name)
                if ok and not pkg:is_installed() and not pkg:is_installing() then
                    pkg:install()
                end
            end
        end)

        ---------------------------------------------------------------------
        -- Capabilities from nvim-cmp, applied to every server
        ---------------------------------------------------------------------
        local cmp_lsp = require("cmp_nvim_lsp")
        vim.lsp.config("*", {
            capabilities = cmp_lsp.default_capabilities(),
        })

        ---------------------------------------------------------------------
        -- Per-server settings
        ---------------------------------------------------------------------
        vim.lsp.config("clangd", {
            cmd = {
                "clangd",
                "--background-index",          -- index the whole project for go-to-def / references
                "--clang-tidy",                -- extra lint warnings
                "--completion-style=detailed", -- show each overload separately
                "--function-arg-placeholders=true",
                "--header-insertion=iwyu",     -- auto-add #includes when completing
                "--header-insertion-decorators",
                "--fallback-style=llvm",
            },
            init_options = {
                usePlaceholders = true,
                completeUnimported = true,
                clangdFileStatus = true,
            },
        })

        -- slang-server isn't in nvim-lspconfig yet, so define it here.
        -- Project settings (include dirs, defines, top module) go in .slang/server.json
        vim.lsp.config("slang_server", {
            cmd = { "slang-server" },
            filetypes = { "systemverilog", "verilog" },
            root_markers = { ".slang", ".git" },
        })

        vim.lsp.config("lua_ls", {
            settings = {
                Lua = {
                    format = {
                        enable = true,
                        -- NOTE: the value should be STRING!!
                        defaultConfig = {
                            indent_style = "space",
                            indent_size = "2",
                        },
                    },
                },
            },
        })

        vim.lsp.config("zls", {
            root_markers = { ".git", "build.zig", "zls.json" },
            settings = {
                zls = {
                    enable_inlay_hints = true,
                    enable_snippets = true,
                    warn_style = true,
                },
            },
        })
        vim.g.zig_fmt_parse_errors = 0
        vim.g.zig_fmt_autosave = 0

        vim.lsp.config("tailwindcss", {
            filetypes = { "html", "css", "scss", "javascript", "javascriptreact", "typescript", "typescriptreact", "vue", "svelte" },
            settings = {
                tailwindCSS = {
                    experimental = {
                        classRegex = {
                            "tw`([^`]*)",
                            "tw=\"([^\"]*)",
                            "tw={\"([^\"}]*)",
                            "tw\\.\\w+`([^`]*)",
                            "tw\\(.*?\\)`([^`]*)",
                        },
                    },
                },
            },
        })

        ---------------------------------------------------------------------
        -- Install + enable servers
        ---------------------------------------------------------------------
        local exclude = {}
        if SV_SERVER ~= "verible" then
            table.insert(exclude, "verible")
        end

        require("mason-lspconfig").setup({
            ensure_installed = {
                "clangd",
                "lua_ls",
                "rust_analyzer",
                "gopls",
                "tailwindcss",
            },
            -- Installed servers are enabled automatically (except the ones excluded)
            automatic_enable = { exclude = exclude },
        })

        if SV_SERVER == "slang_server" then
            vim.lsp.enable("slang_server")
        end

        ---------------------------------------------------------------------
        -- Keymaps + features when a server attaches to a buffer
        ---------------------------------------------------------------------
        vim.api.nvim_create_autocmd("LspAttach", {
            group = vim.api.nvim_create_augroup("vimfart-lsp", { clear = true }),
            callback = function(ev)
                local client = vim.lsp.get_client_by_id(ev.data.client_id)
                local map = function(mode, lhs, rhs, desc)
                    vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, desc = "LSP: " .. desc })
                end

                map("n", "K", function() vim.lsp.buf.hover({ border = "rounded" }) end, "Hover docs")
                map("i", "<C-h>", function() vim.lsp.buf.signature_help({ border = "rounded" }) end, "Signature help")
                map("n", "gd", vim.lsp.buf.definition, "Go to definition")
                map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
                map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
                map("n", "gr", vim.lsp.buf.references, "References")
                map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
                map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action / quick fix")
                map("n", "<leader>ds", vim.lsp.buf.document_symbol, "Document symbols")
                map("n", "<leader>vd", vim.diagnostic.open_float, "Show line diagnostics")
                map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Previous diagnostic")
                map("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
                map({ "n", "v" }, "<leader>f", function()
                    require("conform").format({ async = true, lsp_format = "fallback" })
                end, "Format")

                -- Inline type / parameter-name hints (like IntelliJ's grey hints)
                if client and client:supports_method("textDocument/inlayHint") then
                    vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
                    map("n", "<leader>ih", function()
                        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
                    end, "Toggle inlay hints")
                end

                -- C/C++: jump between foo.cpp and foo.h
                if client and client.name == "clangd" then
                    map("n", "<leader>sh", "<cmd>LspClangdSwitchSourceHeader<CR>", "Switch source/header")
                end
            end,
        })

        ---------------------------------------------------------------------
        -- Completion menu
        ---------------------------------------------------------------------
        local cmp = require("cmp")
        local luasnip = require("luasnip")
        local cmp_select = { behavior = cmp.SelectBehavior.Select }

        -- Completion window colors: background a bit lighter than the editor,
        -- border colored like Telescope's. Recomputed whenever the colorscheme
        -- changes, so it works with every theme.
        local CMP_TINT = 0.06 -- how much lighter (0 = same as editor, 0.15 = very noticeable)

        local function tint(color, amount)
            local r, g, b = math.floor(color / 65536) % 256, math.floor(color / 256) % 256, color % 256
            local light = vim.o.background == "light"
            local function shift(c)
                -- lighten on dark themes, darken on light themes
                return math.floor(light and c * (1 - amount) or c + (255 - c) * amount)
            end
            return shift(r) * 65536 + shift(g) * 256 + shift(b)
        end

        local function set_cmp_colors()
            local get = function(name) return vim.api.nvim_get_hl(0, { name = name, link = false }) end
            local normal = get("Normal")
            local border = get("TelescopeBorder")
            if not border.fg then border = get("FloatBorder") end
            local bg = normal.bg and tint(normal.bg, CMP_TINT) or nil
            vim.api.nvim_set_hl(0, "CmpWin", { fg = normal.fg, bg = bg })
            vim.api.nvim_set_hl(0, "CmpWinBorder", { fg = border.fg, bg = normal.bg })
        end
        set_cmp_colors()
        vim.api.nvim_create_autocmd("ColorScheme", {
            group = vim.api.nvim_create_augroup("vimfart-cmp-colors", { clear = true }),
            callback = set_cmp_colors,
        })
        local cmp_winhl = "Normal:CmpWin,FloatBorder:CmpWinBorder,CursorLine:PmenuSel,Search:None"

        -- Load friendly-snippets, and SystemVerilog keyword completion
        require("luasnip.loaders.from_vscode").lazy_load()
        cmp.register_source("sv_keywords", require("vimfart.sv_keywords").new())

        cmp.setup({
            snippet = {
                expand = function(args)
                    luasnip.lsp_expand(args.body)
                end,
            },
            window = {
                completion = cmp.config.window.bordered({ border = "rounded", winhighlight = cmp_winhl }),
                documentation = cmp.config.window.bordered({ border = "rounded", winhighlight = cmp_winhl }), -- docs popup next to the menu
            },
            formatting = {
                fields = { "abbr", "kind", "menu" },
                format = function(entry, item)
                    item.menu = ({
                        nvim_lsp = "[LSP]",
                        nvim_lsp_signature_help = "[Sig]",
                        luasnip = "[Snip]",
                        sv_keywords = "[Key]",
                        buffer = "[Buf]",
                        path = "[Path]",
                    })[entry.source.name]
                    return item
                end,
            },
            mapping = cmp.mapping.preset.insert({
                ["<C-p>"] = cmp.mapping.select_prev_item(cmp_select),
                ["<C-n>"] = cmp.mapping.select_next_item(cmp_select),
                ["<Tab>"] = cmp.mapping.confirm({ select = true }),
                ["<C-Space>"] = cmp.mapping.complete(),
                ["<C-u>"] = cmp.mapping.scroll_docs(-4),
                ["<C-d>"] = cmp.mapping.scroll_docs(4),
                -- Jump between the argument placeholders clangd fills in
                ["<C-l>"] = cmp.mapping(function(fallback)
                    if luasnip.locally_jumpable(1) then luasnip.jump(1) else fallback() end
                end, { "i", "s" }),
                ["<C-j>"] = cmp.mapping(function(fallback)
                    if luasnip.locally_jumpable(-1) then luasnip.jump(-1) else fallback() end
                end, { "i", "s" }),
            }),
            sources = cmp.config.sources({
                { name = "nvim_lsp" },
                { name = "nvim_lsp_signature_help" },
                { name = "luasnip" },
                { name = "sv_keywords" },
                { name = "path" },
            }, {
                { name = "buffer" },
            }),
        })

        -- Reopen the menu after deleting characters (nvim-cmp doesn't by default).
        -- Only fires when the line got shorter, so it won't pop back up after
        -- you accept a suggestion.
        local line_len = {}
        local cmp_group = vim.api.nvim_create_augroup("vimfart-cmp-backspace", { clear = true })
        vim.api.nvim_create_autocmd("InsertEnter", {
            group = cmp_group,
            callback = function(ev)
                line_len[ev.buf] = { vim.api.nvim_win_get_cursor(0)[1], #vim.api.nvim_get_current_line() }
            end,
        })
        vim.api.nvim_create_autocmd("TextChangedI", {
            group = cmp_group,
            callback = function(ev)
                local line = vim.api.nvim_get_current_line()
                local row, col = unpack(vim.api.nvim_win_get_cursor(0))
                local prev = line_len[ev.buf]
                line_len[ev.buf] = { row, #line }
                -- only when text was deleted on the same line
                if not prev or prev[1] ~= row or #line >= prev[2] or cmp.visible() then
                    return
                end
                if line:sub(1, col):match("[%w_$]$") then
                    cmp.complete()
                end
            end,
        })

        ---------------------------------------------------------------------
        -- Diagnostics display
        ---------------------------------------------------------------------
        vim.diagnostic.config({
            virtual_text = { spacing = 2, prefix = "●" },
            severity_sort = true,
            float = {
                focusable = false,
                style = "minimal",
                border = "rounded",
                source = true,
                header = "",
                prefix = "",
            },
        })
    end,
}
