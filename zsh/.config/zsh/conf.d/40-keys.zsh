#!/bin/zsh
# Key bindings. Carried over from the previous config.
#
# NOTE: zsh-vi-mode (loaded in 20-plugins.zsh) resets the keymap when it
# initialises, discarding bindings made before that point. Its documented
# escape hatch is the `zvm_after_init_commands` array, which it runs once
# initialisation finishes; bindings registered there survive.

_user_keybindings() {
  bindkey '^p' history-search-backward   # Ctrl-P: previous match for typed prefix
  bindkey '^n' history-search-forward    # Ctrl-N: next match
  bindkey '^[w' kill-region              # Alt-W: cut the selected region

  # fzf and atuin bind their widgets when 50-integrations.zsh sources them,
  # but zsh-vi-mode initialises at the first prompt and resets the keymap,
  # silently dropping those bindings (Ctrl-R fell back to bck-i-search).
  # Re-apply them here. Insert mode only: in vicmd Ctrl-R is redo.
  (( ${+widgets[fzf-file-widget]} )) && bindkey -M viins '^T' fzf-file-widget
  (( ${+widgets[fzf-cd-widget]} ))   && bindkey -M viins '^[c' fzf-cd-widget
  if (( ${+widgets[atuin-search]} )); then
    bindkey -M viins '^R' atuin-search
    bindkey -M viins '^[[A' atuin-up-search
    bindkey -M viins '^[OA' atuin-up-search
  elif (( ${+widgets[fzf-history-widget]} )); then
    bindkey -M viins '^R' fzf-history-widget
  fi
}

# `${+name}` tests parameter existence; zsh-vi-mode declares this array when
# sourced. Using $+functions[] here would be wrong; it is not a function.
if (( ${+zvm_after_init_commands} )); then
  zvm_after_init_commands+=(_user_keybindings)
else
  _user_keybindings   # zsh-vi-mode absent, bind immediately
fi
