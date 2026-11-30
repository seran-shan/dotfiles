#!/bin/bash
# agent-browser executablePath shim: launch the signed /Applications/Google Chrome.app through
# LaunchServices (`open`) instead of as a child process of agent-browser.
#
# Why (both verified from Chrome's own logs, 2026-11-30):
# - Chrome for Testing (agent-browser's default) is ad-hoc signed without the passkey
#   entitlements: "Touch ID authenticator unavailable because keychain-access-group
#   entitlement is missing", and no iCloud Keychain. Passkey logins only offer a USB key.
# - Even real Chrome, spawned directly by a CLI, is attributed to that CLI as its
#   "responsible" app: "Cannot use Bluetooth because the responsible app ... does not have
#   Bluetooth metadata". Launching via `open` makes Chrome its own responsible app.
#
# agent-browser cannot expand ~ in executablePath, so `just link` writes the absolute path
# of this file into ~/.agent-browser/config.json.
#
# agent-browser always passes --user-data-dir and --remote-debugging-port, so DevTools
# discovery works unchanged; Chrome's stderr is relayed so startup errors stay visible.
set -euo pipefail

CHROME_APP="/Applications/Google Chrome.app"
CHROME_BIN="$CHROME_APP/Contents/MacOS/Google Chrome"

if [[ "${1-}" == --version || "${1-}" == --product-version ]]; then
  exec "$CHROME_BIN" "$@"
fi

udd=""
for arg in "$@"; do
  if [[ $arg == --user-data-dir=* ]]; then udd=${arg#--user-data-dir=}; fi
done
if [[ -z $udd ]]; then
  echo "chrome-launchservices: --user-data-dir is required (refusing to touch the default profile)" >&2
  exit 64
fi

# Chrome main process for this profile only (helpers live under .../Helpers/ and exit with it).
chrome_pattern="^${CHROME_BIN} .*--user-data-dir=${udd}( |\$)"
stderr_fifo=$(mktemp -u "${TMPDIR:-/tmp}/chrome-launchservices.XXXXXX")
mkfifo "$stderr_fifo"

stop_chrome() {
  # pkill exits 1 when Chrome already quit on its own (the normal Browser.close path).
  pkill -TERM -f -- "$chrome_pattern" || [[ $? -eq 1 ]]
  rm -f "$stderr_fifo"
}
trap stop_chrome EXIT
trap 'exit 143' TERM INT HUP

# If this shim is SIGKILLed (no trap runs), still take Chrome down with it.
wrapper_pid=$$
(
  while kill -0 "$wrapper_pid" 2>/dev/null; do sleep 1; done
  pkill -TERM -f -- "$chrome_pattern" || [[ $? -eq 1 ]]
  rm -f "$stderr_fifo"
) &
disown

cat "$stderr_fifo" >&2 &
open -n -W -a "$CHROME_APP" --stdout /dev/null --stderr "$stderr_fifo" --args "$@"
