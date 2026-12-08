# AGENTS.md

Personal Neovim config in Lua (lazy.nvim), tuned for TypeScript, Vue and React work.

- Run `scripts/check.sh` before reporting work as done: stylua, luacheck and
  every check. It is also the pre-commit hook.
- To try keys by hand, `scripts/drive.sh` drives a hidden nvim with real typing
  (usage at its top).
- `config.theme` lives in a separate repo, so it may be absent.

For writing or reviewing code, see `CODING_STANDARDS.md`. For domain terms
(hunk, Vue SFC block, conflict marker), see `CONTEXT.md`. For past decisions,
see `docs/adr/`. For how the breadcrumbs and the Vue language servers work, see
`docs/ARCHITECTURE.md`.
