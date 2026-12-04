#!/usr/bin/env bash
#
# Dock layout. Never runs on its own: `just dock`.
#
# Rebuilds the Dock from this list, so the layout is the same on every Mac.
# Apple apps that stay keep their macOS default order and come first; your
# own apps follow; System Settings stays last, as macOS ships it. Removed
# Apple apps are only taken off the Dock, never uninstalled.
#
# An app that is not installed yet is skipped with a note, so this is safe to
# run before `just brew` has finished.

set -euo pipefail

command -v dockutil >/dev/null 2>&1 || { echo "dockutil missing: run 'just brew' first" >&2; exit 1; }

apps=(
  # Apple, in macOS's default order. Safari is the browser; Google Chrome
  # stays installed only for agent-browser (signed Chrome for passkeys).
  "/Applications/Safari.app"
  "/System/Applications/Messages.app"
  "/System/Applications/Mail.app"
  "/System/Applications/Calendar.app"
  "/System/Applications/Notes.app"
  # Your apps
  "/Applications/Rex.app"
  "/Applications/Slack.app"
  "/Applications/Microsoft Teams.app"
  "/Applications/Granola.app"
  "/Applications/Claude.app"
  "/Applications/Grok Build.app"
  # Last, as macOS ships it
  "/System/Applications/System Settings.app"
)

others=(
  "${HOME}/Downloads"
)

# Every change below is staged with --no-restart; the Dock restarts once.
dockutil --remove all --no-restart >/dev/null

for app in "${apps[@]}"; do
  if [[ -d "$app" ]]; then
    dockutil --add "$app" --no-restart >/dev/null
  else
    echo "skip (not installed): $(basename "$app" .app)"
  fi
done

for dir in "${others[@]}"; do
  [[ -d "$dir" ]] && dockutil --add "$dir" --view fan --display stack --sort dateadded --no-restart >/dev/null
done

# No "Recent applications" section: it reshuffles the Dock on its own.
defaults write com.apple.dock show-recents -bool false
# Auto-hide, with no delay before it appears (macos.sh also sets the delay).
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 0
# Slightly smaller than the 64 px default.
defaults write com.apple.dock tilesize -int 48

killall Dock
echo "Dock rebuilt."
