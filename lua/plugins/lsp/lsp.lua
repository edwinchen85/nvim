return {
    -- its own spec, not an lspconfig dependency: a dependency loads with its
    -- parent, which ignored this ft trigger
    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = {
            library = {
                { path = "snacks.nvim", words = { "Snacks" } },
            },
        },
    },
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        dependencies = {
            { "b0o/schemastore.nvim" },
        },
        config = function()
            -- fileOperations declares what nvim-lsp-file-operations relies on. Per LSP
            -- spec a server may withhold workspace.fileOperations.willRename (which that
            -- plugin gates on) unless the client advertises support -- ts_ls happens to
            -- send it either way, so this is correctness insurance rather than a fix for
            -- observed breakage. Inlined rather than calling the plugin's
            -- default_capabilities(), because requiring it here would trip lazy.nvim's
            -- auto_load and drag nvim-tree back into startup. These six flags are the
            -- complete LSP fileOperations set and match that function's output.
            -- nvim merges its own default client capabilities underneath.
            vim.lsp.config("*", {
                capabilities = {
                    workspace = {
                        fileOperations = {
                            willCreate = true,
                            didCreate = true,
                            willRename = true,
                            didRename = true,
                            willDelete = true,
                            didDelete = true,
                        },
                    },
                },
            })

            -- ts_ls: JS/TS only (its default filetypes) — vue files handled by vtsls
            -- force ts_ls to use its bundled TS instead of the workspace TS:
            -- workspace TS 5.7.x tsserver has a bug where vue re-exports fail despite tsc working fine
            local ts_ls_tsserver = vim.fn.stdpath("data")
                .. "/mason/packages/typescript-language-server/node_modules/typescript/lib/tsserver.js"
            local ts_inlay_hints = {
                includeInlayParameterNameHints = "all",
                includeInlayParameterNameHintsWhenArgumentMatchesName = false,
                includeInlayFunctionParameterTypeHints = true,
                includeInlayVariableTypeHints = true,
                includeInlayPropertyDeclarationTypeHints = true,
                includeInlayFunctionLikeReturnTypeHints = true,
                includeInlayEnumMemberValueHints = true,
            }

            vim.lsp.config("ts_ls", {
                init_options = {
                    tsserver = { path = ts_ls_tsserver },
                },
                settings = {
                    typescript = { inlayHints = ts_inlay_hints },
                    javascript = { inlayHints = ts_inlay_hints },
                },
            })

            -- vtsls: handles .vue files with @vue/typescript-plugin 3.x (designed for vtsls, not ts_ls)
            -- vue_ls communicates with vtsls via tsserver/request bridge
            local vue_plugin_path = vim.fn.stdpath("data")
                .. "/mason/packages/vue-language-server/node_modules/@vue/typescript-plugin"
            local vtsls_inlay_hints = {
                parameterNames = { enabled = "all", suppressWhenArgumentMatchesName = true },
                parameterTypes = { enabled = true },
                variableTypes = { enabled = true, suppressWhenTypeMatchesName = true },
                propertyDeclarationTypes = { enabled = true },
                functionLikeReturnTypes = { enabled = true },
                enumMemberValues = { enabled = true },
            }

            vim.lsp.config("vtsls", {
                filetypes = { "vue" },
                settings = {
                    typescript = { inlayHints = vtsls_inlay_hints },
                    javascript = { inlayHints = vtsls_inlay_hints },
                    vtsls = {
                        tsserver = {
                            globalPlugins = {
                                {
                                    name = "@vue/typescript-plugin",
                                    location = vue_plugin_path,
                                    languages = { "vue" },
                                    configNamespace = "typescript",
                                    enableForWorkspaceTypeScriptVersions = true,
                                },
                            },
                        },
                    },
                },
                handlers = {
                    -- @vue/typescript-plugin loads from mason and can't resolve the project's
                    -- vue package; vue_ls gives the correct diagnostics, vtsls is only the
                    -- tsserver bridge. vtsls uses workspace TS which has a tsserver bug with vue re-exports;
                    -- drop the false-positive TS2305 errors for module '"vue"', and TS7016
                    ["textDocument/publishDiagnostics"] = function(err, result, ctx)
                        if result and result.uri and result.uri:match("%.vue$") and result.diagnostics then
                            result.diagnostics = vim.tbl_filter(function(d)
                                if d.code == 2305 and d.message and d.message:match('"vue"') then
                                    return false
                                end
                                -- 7016: "Could not find a declaration file for module ..."
                                if d.code == 7016 then
                                    return false
                                end
                                return true
                            end, result.diagnostics)
                        end
                        vim.lsp.diagnostic.on_publish_diagnostics(err, result, ctx)
                    end,
                },
            })

            -- jsonls: JSON schema validation via schemastore
            vim.lsp.config("jsonls", {
                settings = {
                    json = {
                        -- SIMPLIFIED: only the schemas that match real files here.
                        -- The full 1412-entry catalog gave manifest.json 3 competing
                        -- schemas (Foxx | WebExtensions | Web App Manifest). Add
                        -- names here as new file types show up.
                        schemas = require("schemastore").json.schemas({
                            select = { "package.json", "tsconfig.json" },
                        }),
                        validate = { enable = true },
                    },
                },
            })

            -- emmet: narrow the defaults to web filetypes, plus plain javascript
            vim.lsp.config("emmet_language_server", {
                filetypes = {
                    "css",
                    "html",
                    "javascript",
                    "javascriptreact",
                    "less",
                    "sass",
                    "scss",
                    "typescriptreact",
                    "vue",
                    "svelte",
                },
            })

            -- eslint: disable formatting (conform/prettier owns it); the default
            -- root_dir already requires a flat or legacy eslint config
            vim.lsp.config("eslint", {
                settings = {
                    format = false,
                },
                handlers = {
                    -- forward the full signature: the builtin reads ctx.client_id when
                    -- the message carries no actions, so dropping ctx crashes it
                    ["window/showMessageRequest"] = function(err, result, ctx, config)
                        if result.message:find("ENOENT") then
                            return vim.NIL
                        end
                        return vim.lsp.handlers["window/showMessageRequest"](err, result, ctx, config)
                    end,
                },
            })

            -- cssls: suppress unknown at-rule warnings (e.g. @tailwind, @apply, @layer)
            vim.lsp.config("cssls", {
                settings = {
                    css = { lint = { unknownAtRules = "ignore" } },
                    scss = { lint = { unknownAtRules = "ignore" } },
                    less = { lint = { unknownAtRules = "ignore" } },
                },
            })

            -- lua_ls: disable built-in formatter (stylua via conform), suppress missing-fields.
            -- Runtime version, library and checkThirdParty come from lazydev
            -- (lazydev/workspace.lua); inlay hints are on in lspconfig's lsp/lua_ls.lua.
            vim.lsp.config("lua_ls", {
                settings = {
                    Lua = {
                        format = { enable = false },
                        diagnostics = {
                            disable = { "missing-fields" },
                        },
                    },
                },
            })

            -- tailwindcss: narrow the defaults to web filetypes
            vim.lsp.config("tailwindcss", {
                filetypes = {
                    "css",
                    "html",
                    "mdx",
                    "javascript",
                    "typescript",
                    "javascriptreact",
                    "typescriptreact",
                    "vue",
                    "svelte",
                },
            })

            -- vue_ls: vtsls handles TS in .vue, vue_ls handles template/style
            vim.lsp.config("vue_ls", {
                settings = {
                    css = { lint = { unknownAtRules = "ignore" } },
                    scss = { lint = { unknownAtRules = "ignore" } },
                    less = { lint = { unknownAtRules = "ignore" } },
                },
            })

            -- Inlay hints are off by default; `:ToggleInlayHint` / `<leader><tab>i` turns
            -- them on per buffer. The `inlayHints` settings above pick which ones arrive.
        end,
    },
}
