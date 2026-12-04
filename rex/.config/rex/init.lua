-- Rex configuration: key bindings and resume rules only.
-- Docs: https://www.superlogical.com/rex/docs/customize/config.md
--
-- Rex reads this file but never writes it, so it is safe to symlink (stow).
-- It does not watch it either: apply edits with `rex config reload`, check
-- them with `rex config check`, and see the merged result with `rex keymap`.
--
-- Appearance is NOT configurable here yet. Font, theme, "Option key" and
-- "Copy on selection" live in Rex > Settings and are stored in
-- ~/Library/Preferences/com.superlogical.rex.plist alongside window state, so
-- that plist is deliberately not in this repo. Current choices: see README.

-- Same muscle memory as the Ghostty fallback config (ghostty/).
rex.bind("cmd+d", "pane.split", { direction = "right" })
rex.bind("cmd+shift+d", "pane.split", { direction = "down" })
rex.bind("cmd+shift+enter", "pane.zoom")
