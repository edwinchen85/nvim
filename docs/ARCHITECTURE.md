# Architecture notes

## Breadcrumbs

The winbar copies Zed's breadcrumbs (`path › function Name( )`). dropbar.nvim
only hosts the bar; the trail and its colours come from each language's
`queries/<lang>/outline.scm`. A language without that query falls back to
dropbar's own symbol names.

## Vue and TypeScript servers

`.vue` files get `vtsls` + `vue_ls`; plain TS/JS gets `ts_ls`. The LSP server
spec's comments explain why.
