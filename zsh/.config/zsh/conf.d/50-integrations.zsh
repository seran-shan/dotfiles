#!/bin/zsh
# Third-party shell integrations. Every one is guarded, so a fresh machine
# mid-bootstrap degrades quietly instead of erroring on every prompt.

# ── fzf ──────────────────────────────────────────────────────────────────────
(( $+commands[fzf] )) && source <(fzf --zsh)

# ── uv / uvx (Python tooling) ────────────────────────────────────────────────
(( $+commands[uv] ))  && eval "$(uv generate-shell-completion zsh)"
(( $+commands[uvx] )) && eval "$(uvx --generate-shell-completion zsh)"

# ── atuin (shell history) ────────────────────────────────────────────────────
# Binary from the Brewfile. Loaded after fzf so atuin owns Ctrl-R; fzf keeps
# Ctrl-T and Alt-C. zsh-vi-mode wipes both tools' bindings when it initialises,
# so 40-keys.zsh re-applies them from zvm_after_init_commands.
(( $+commands[atuin] )) && eval "$(atuin init zsh)"

# ── zoxide (`z <partial name>` jumps to frecent directories) ─────────────────
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# ── starship prompt (config: ~/.config/starship.toml) ────────────────────────
(( $+commands[starship] )) && eval "$(starship init zsh)"

# REMOVED: ngrok completions. Public URLs now go through Tailscale Funnel.

# ── bun ──────────────────────────────────────────────────────────────────────
# The previous config sourced /private/tmp/bun1313/_bun, a temp path wiped on
# every reboot, so bun completions were silently broken. Use the stable
# location, and only if bun has actually generated it (`bun completions`).
[[ -s "${BUN_INSTALL:-$HOME/.bun}/_bun" ]] && source "${BUN_INSTALL:-$HOME/.bun}/_bun"
