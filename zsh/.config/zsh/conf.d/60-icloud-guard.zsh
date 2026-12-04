#!/bin/zsh
# iCloud guard: warn when a command that creates a repository or a dependency
# tree runs inside an iCloud-synced folder.
#
# Why: iCloud Drive syncs file by file and has no notion of a repository.
# Thousands of small files in node_modules or .git jam its upload queue for
# EVERYTHING else (files then fail to open or download), and it can rename
# .git internals ("HEAD 2", "index 2") and corrupt the repo. Code lives in
# ~/Developer, which iCloud never touches; GitHub is its backup.
# `just doctor` catches anything that slipped through.
#
# A warning, not a block: preexec cannot cancel a command, and rebinding
# Enter to intercept it would fight zsh-vi-mode and zsh-autosuggestions.

autoload -Uz add-zsh-hook

typeset -ga _icloud_roots=(
  "$HOME/Desktop"
  "$HOME/Documents"
  "$HOME/Library/Mobile Documents"
)

_icloud_guard_preexec() {
  # Cheap test first: only commands that create a repo or a dependency tree.
  local verbs='git[[:space:]]+(clone|init)|(npm|pnpm|bun|yarn)[[:space:]]+(i|install|ci|add|create)|uv[[:space:]]+(init|sync|venv)|python3?[[:space:]]+-m[[:space:]]+venv|cargo[[:space:]]+(new|init|build)|go[[:space:]]+mod[[:space:]]+init'
  [[ $1 =~ "(^|[;&|[:space:]])($verbs)([[:space:]]|\$)" ]] || return 0

  local dir=${PWD:A} root
  for root in $_icloud_roots; do
    if [[ $dir == ${root:A} || $dir == ${root:A}/* ]]; then
      print -u2 -P "%F{red}%Bicloud guard:%b%f ${dir/#$HOME/~} is synced by iCloud."
      print -u2 -P "  Code belongs in %B~/Developer%b. Press %BCtrl-C%b now if this was a mistake."
      return 0
    fi
  done
}

add-zsh-hook preexec _icloud_guard_preexec
