#!/usr/bin/env bash
#
# macOS system preferences.
#
# Never runs automatically. Run it with `just macos`.
# Every setting here was individually approved; nothing was added beyond that
# list. See the "Not set" note at the bottom.
#
# Reversing any of these: swap `-bool true` for `-bool false` (or use
# `defaults delete <domain> <key>` to restore the system default), then log out.

set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Not macOS, nothing to do." >&2
  exit 0
fi

echo "Applying macOS defaults…"

# Ask for the admin password up front, then keep the sudo timestamp alive until
# this script exits. Avoids a password prompt appearing midway through.
sudo -v
while true; do sudo -n true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &

# ─── Date, time and units ────────────────────────────────────────────────────
# A fresh Mac set up in English starts on US defaults: Pacific time, a 12-hour
# clock, Fahrenheit and inches. The UI stays in English; everything below is
# Norwegian region conventions.

# Home time zone, used until location-based switching takes over (below).
# Override for one run: TIMEZONE=Europe/London just macos
TIMEZONE="${TIMEZONE:-Europe/Oslo}"
sudo systemsetup -setusingnetworktime on >/dev/null
sudo systemsetup -settimezone "$TIMEZONE" >/dev/null
# Follow the time zone when travelling. Only takes effect while Location
# Services is on (System Settings > Privacy & Security > Location Services);
# otherwise the zone above stays.
sudo defaults write /Library/Preferences/com.apple.timezone.auto Active -bool true

# 24-hour clock everywhere, the menu bar clock included.
defaults write NSGlobalDomain AppleICUForce24HourTime -bool true
defaults write com.apple.menuextra.clock ShowAMPM -bool false

# Metric units, Celsius, and weeks that start on Monday.
defaults write NSGlobalDomain AppleMeasurementUnits -string "Centimeters"
defaults write NSGlobalDomain AppleMetricUnits -bool true
defaults write NSGlobalDomain AppleTemperatureUnit -string "Celsius"
defaults write NSGlobalDomain AppleFirstWeekday -dict gregorian 2

# ─── Touch ID for sudo ───────────────────────────────────────────────────────
# Goes in sudo_local, which macOS includes from /etc/pam.d/sudo and leaves
# alone on updates (edits to /etc/pam.d/sudo itself get reverted).
# pam_reattach reconnects to the login session first. Rex and tmux keep their
# server running apart from that session, and without it Touch ID silently
# falls back to the password inside them. ignore_ssh: over SSH there is no
# finger to ask, so go straight to the password.
reattach="$(brew --prefix)/lib/pam/pam_reattach.so"
[[ -f "$reattach" ]] || { echo "error: $reattach missing; run 'just brew' first" >&2; exit 1; }
sudo tee /etc/pam.d/sudo_local >/dev/null <<EOF
# Managed by ~/dotfiles/setup/macos.sh
auth       optional       ${reattach} ignore_ssh
auth       sufficient     pam_tid.so
EOF

# ─── Finder ──────────────────────────────────────────────────────────────────

# Always show file extensions. Hidden extensions make ".pdf.app" style
# disguises possible, so this is a mild security win as well as a clarity one.
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Show dotfiles in Finder. Directly relevant now that you manage them.
defaults write com.apple.finder AppleShowAllFiles -bool true

# Path bar along the bottom of every Finder window.
defaults write com.apple.finder ShowPathbar -bool true

# Search the current folder by default instead of the whole Mac.
# SCcf = "current folder"; the macOS default SCev = "this Mac".
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"

# Do not litter network shares and USB drives with .DS_Store files.
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# ─── Keyboard ────────────────────────────────────────────────────────────────

# Fast key repeat. KeyRepeat is the interval between repeats and
# InitialKeyRepeat the delay before the first one; both are in units of 15ms.
# System Settings cannot go this low. Matters for zsh-vi-mode and Neovim,
# where holding j/k to move is routine.
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Holding a key repeats it instead of opening the accent picker.
# Without this, holding `j` in Neovim shows a diacritic menu rather than moving.
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# Free ⌘Space for Raycast: turn off Spotlight's shortcut (symbolic hotkey 64).
# Spotlight itself stays, still reachable from the menu bar. activateSettings
# applies it without a logout.
defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
  "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array><key>type</key><string>standard</string></dict></dict>"
/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u

# ─── Spotlight ───────────────────────────────────────────────────────────────
# Keep these folders out of Spotlight, the same as adding them under System
# Settings > Spotlight > Search Privacy:
#   ~/Developer: repos churn the index with build output and dependency trees,
#     and Raycast finds files with its own index.
#   The coding agents' app folders: thousands of session and state files that
#     change constantly and never belong in search results (5,050 indexed for
#     Claude alone, Dec 2026). Their dot-folders (~/.claude, ~/.codex, ...) need
#     no entry: Spotlight already skips hidden folders.
# The list lives in a root-only plist that macOS also guards for privacy, so
# a terminal without Full Disk Access may be refused even with sudo.
# Restarting mds makes it reread the list and drop the folders from the index.
# A folder that does not exist yet is skipped; run this again once the app
# has created it. Reversing: remove the folder from that list.
spotlight_excluded=(
  "$HOME/Developer"
  "$HOME/Library/Application Support/Claude"
  "$HOME/Library/Application Support/Codex"
  "$HOME/Library/Application Support/Cursor"
)
spotlight_cfg=/System/Volumes/Data/.Spotlight-V100/VolumeConfiguration.plist
if ! sudo plutil -lint "$spotlight_cfg" >/dev/null; then
  echo "error: cannot read $spotlight_cfg; give your terminal Full Disk Access (System Settings > Privacy & Security)" >&2
  exit 1
fi
# A Mac that has never had an exclusion has no Exclusions key yet.
if sudo plutil -extract Exclusions xml1 -o /dev/null "$spotlight_cfg" 2>/dev/null; then
  exclusions="$(sudo plutil -extract Exclusions xml1 -o - "$spotlight_cfg")"
else
  sudo plutil -insert Exclusions -array "$spotlight_cfg"
  exclusions=""
fi
spotlight_changed=false
for folder in "${spotlight_excluded[@]}"; do
  if [[ ! -d "$folder" ]]; then
    echo "Spotlight: skipping $folder, which does not exist yet"
  elif [[ "$exclusions" != *"<string>$folder</string>"* ]]; then
    sudo plutil -insert Exclusions -string "$folder" -append "$spotlight_cfg"
    spotlight_changed=true
  fi
done
if $spotlight_changed; then
  sudo killall mds
fi

# ─── Screenshots ─────────────────────────────────────────────────────────────

# Screenshots go to the Desktop, Apple's default. The Desktop is the inbox:
# it syncs through iCloud, so a screenshot is on every device, and anything
# worth keeping gets filed into Documents. A custom ~/Screenshots folder was
# outside iCloud and quietly became a second, unsynced pile. Deleting the key
# (rather than writing ~/Desktop) also undoes an override from an older run.
defaults delete com.apple.screencapture location 2>/dev/null || true

# Drop the window drop-shadow, which otherwise adds transparent padding.
defaults write com.apple.screencapture disable-shadow -bool true

# ─── Dock ────────────────────────────────────────────────────────────────────

# Remove the delay before an auto-hidden Dock appears.
defaults write com.apple.dock autohide-delay -float 0

# ─── Rectangle ───────────────────────────────────────────────────────────────

# Quarter-width columns for a wide monitor: ⌃⌥1 … ⌃⌥4, left to right. The
# "Recommended" shortcut set leaves fourths unbound. Key codes 18–21 are the
# 1–4 keys; 786432 is Control + Option. Rectangle reads these at launch.
mods=$((262144 + 524288))
key=18
for cmd in firstFourth secondFourth thirdFourth lastFourth; do
  defaults write com.knollsoft.Rectangle "$cmd" -dict keyCode -int "$key" modifierFlags -int "$mods"
  key=$((key + 1))
done

# ─── Application lifecycle ───────────────────────────────────────────────────

# Stop macOS silently quitting apps it decides are idle.
defaults write NSGlobalDomain NSDisableAutomaticTermination -bool true

# ─── Apply ───────────────────────────────────────────────────────────────────
# Restart the affected apps so changes take effect without a full logout.
for app in Finder Dock SystemUIServer; do
  killall "${app}" >/dev/null 2>&1 || true
done

echo
echo "Done. Some settings only apply fully after a logout."
echo
echo "Not set (excluded during review):"
echo "  • Finder default list view (FXPreferredViewStyle = Nlsv)"
