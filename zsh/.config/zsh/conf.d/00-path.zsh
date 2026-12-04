#!/bin/zsh
# PATH and core environment. Loaded first; everything after this assumes it.

# ── PATH hygiene ─────────────────────────────────────────────────────────────
# zsh keeps $path and $PATH bound to each other. `typeset -U path` makes the
# array unique, so re-sourcing this file (or a duplicated entry anywhere) can
# never produce the doubled PATH the previous config had.
typeset -U path PATH

# prepend() adds a directory only if it actually exists. Dead entries were a
# real problem before: two LM Studio paths were being exported that no longer
# exist on disk.
_prepend_path() { [[ -d "$1" ]] && path=("$1" $path) }
_append_path()  { [[ -d "$1" ]] && path=($path "$1") }

# ── Language toolchains ──────────────────────────────────────────────────────
export PNPM_HOME="${HOME}/Library/pnpm"
_prepend_path "$PNPM_HOME"

# openjdk arrives as a Maven dependency. Only export JAVA_HOME when it exists,
# so dropping Maven cannot leave a dangling JAVA_HOME behind.
if [[ -d /opt/homebrew/opt/openjdk ]]; then
  export JAVA_HOME=/opt/homebrew/opt/openjdk
  _prepend_path "${JAVA_HOME}/bin"
fi

# REMOVED: google-cloud-sdk/bin (the gcloud-cli cask links into
# /opt/homebrew/bin already), /usr/local/keycloak-26.3.3/bin (an Intel-era
# manual install) and ~/.antigravity/antigravity/bin (no longer used).
# Machine-specific additions belong in ~/.zshrc.local.

# ── AI tooling ───────────────────────────────────────────────────────────────
_prepend_path "${HOME}/.opencode/bin"

# ── User binaries: last prepend wins, so this sits ahead of the rest ─────────
_prepend_path "${HOME}/.local/bin"

unset -f _prepend_path _append_path

# ── Editor ───────────────────────────────────────────────────────────────────
# A terminal editor, deliberately. Git, crontab and friends block until
# $EDITOR exits; bare `cursor` returns immediately, so `git commit` aborted
# with "empty commit message", and `cursor --wait` has reported crashes when
# used as git's editor. Open projects in Grok Build with `cursor .` as usual
# (the CLI kept its name through the rename).
# `$+commands[x]` is a zsh builtin table lookup, no subshell per prompt.
if (( $+commands[nvim] )); then
  export EDITOR=nvim
else
  export EDITOR=vi
fi
export VISUAL="$EDITOR"

# ── Secure Enclave SSH key (see setup/ssh-key.sh) ────────────────────────────
# git's SSH commit signing calls ssh-keygen directly, which does not read
# ~/.ssh/config's SecurityKeyProvider; without this it fails "device not found".
export SSH_SK_PROVIDER=/usr/lib/ssh-keychain.dylib

# ── Locale ───────────────────────────────────────────────────────────────────
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
