# Dotfiles task runner.  `just` with no arguments lists everything.
#
# Every top-level directory is one TOOL (holman-style topic layout). Two
# deployment mechanisms exist, and which one a tool uses is decided HERE, by
# name, never by where the directory sits:
#
#   STOW_PKGS  symlinked by `just link`. Each mirrors $HOME inside (zsh/.zshrc,
#              nvim/.config/nvim/...). Edits in ~ write through to the repo.
#   COPY_PKGS  copied by `just sync` / `just editors`. These tools REWRITE their
#              own config at runtime (Claude, Codex, Grok Build). Symlinked,
#              they would write machine state straight into the git worktree.
#
# setup/ is neither: scripts and manifests that are run, not deployed.

set shell := ["bash", "-euo", "pipefail", "-c"]

DOTFILES := justfile_directory()
STOW_PKGS := "zsh git ssh rex starship tmux nvim opencode agents agent-browser"
COPY_PKGS := "claude codex grok-build"

# .stowrc holds the same flags so a bare `stow zsh` from this directory behaves
# identically. It cannot hold comments (stow reads it word by word), so:
#
#   --no-folding is a SECURITY requirement, not a preference. Without it stow
#   "tree-folds": when ~/.ssh does not exist yet it creates
#   ~/.ssh -> dotfiles/ssh/.ssh, and every key ssh-keygen writes after that
#   lands inside this public repository. Same hazard for ~/.claude (session
#   history) and ~/.config/opencode. With --no-folding only the individual
#   files are linked; the directories stay real.
STOW := "stow --dir=" + DOTFILES + " --target=" + env_var("HOME") + " --no-folding"

# List available recipes.
default:
    @just --list --unsorted

# ─── Stow ────────────────────────────────────────────────────────────────────

# Dry run: show what `just link` would do, changing nothing.
check:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "Simulating stow into $HOME (no changes made)…"
    for pkg in {{STOW_PKGS}}; do
        echo "── $pkg"
        {{STOW}} --no --verbose=2 "$pkg" 2>&1 \
            | grep -vE '^(BUG|WARNING: in simulation mode)' | sed 's/^/   /' || true
    done

# Symlink every stow package into $HOME.
link:
    #!/usr/bin/env bash
    set -euo pipefail
    # Directories that will hold secrets or app state must exist as REAL
    # directories with the right mode before stow runs. --no-folding (see
    # .stowrc) then links only the files inside them. Without this, a fresh
    # machine would get ~/.ssh as a symlink INTO this public repository.
    install -d -m 700 "$HOME/.ssh"
    # ControlPath in .ssh/config points here. ssh never creates it, so without
    # this every connection warned and silently skipped multiplexing.
    install -d -m 700 "$HOME/.ssh/control"
    install -d -m 755 "$HOME/.config" "$HOME/.claude" "$HOME/.agents" "$HOME/.codex" "$HOME/.agent-browser"
    # All code lives here, never in Desktop or Documents (iCloud). See the
    # "Where code lives" section of the README; `just doctor` enforces it.
    install -d -m 755 "$HOME/Developer"
    for pkg in {{STOW_PKGS}}; do
        # ${pkg} braces are REQUIRED: a bare $pkg immediately followed by a
        # multi-byte character (the ellipsis) makes bash read those bytes as
        # part of the variable name, which trips `set -u`.
        echo "Linking ${pkg}..."
        {{STOW}} --restow "${pkg}"
    done
    # Codex has no import directive, so it gets a symlink to the canonical file.
    # Claude uses an @import and OpenCode an `instructions` array; both already
    # point at ~/.agents/AGENTS.md, so neither needs anything here.
    mkdir -p "$HOME/.codex"
    ln -sfn "$HOME/.agents/AGENTS.md" "$HOME/.codex/AGENTS.md"
    # agent-browser must launch signed Chrome via the stowed shim (see the comment
    # in chrome-launchservices.sh). It cannot expand ~ in executablePath, so the
    # config is generated with this machine's $HOME rather than stowed. Any other
    # keys already in the file are kept.
    ab_cfg="$HOME/.agent-browser/config.json"
    [[ -f "$ab_cfg" ]] || echo '{}' > "$ab_cfg"
    jq --arg p "$HOME/.agent-browser/chrome-launchservices.sh" '.executablePath = $p' "$ab_cfg" > "$ab_cfg.tmp"
    mv "$ab_cfg.tmp" "$ab_cfg"
    echo "Linked. Run 'just sync' for the copy-tier configs."

# Remove every symlink this repo created.
unlink:
    #!/usr/bin/env bash
    set -euo pipefail
    for pkg in {{STOW_PKGS}}; do
        echo "Unlinking ${pkg}..."
        {{STOW}} --delete "${pkg}"
    done
    rm -f "$HOME/.codex/AGENTS.md"

# Unlink then link. Use after adding or renaming files in a package.
relink: unlink link

# ─── Homebrew ────────────────────────────────────────────────────────────────

# Install everything in the Brewfile.
brew:
    brew bundle install --file="{{DOTFILES}}/Brewfile"

# Report packages installed on this machine but absent from the Brewfile.
brew-check:
    @brew bundle check --file="{{DOTFILES}}/Brewfile" --verbose || true

# Remove anything NOT in the Brewfile. Destructive; asks first.
brew-prune:
    brew bundle cleanup --file="{{DOTFILES}}/Brewfile"

# Build and install Video Calls for Calendar at a reviewed commit. Meeting links stay in its settings.
video-calls:
    #!/usr/bin/env bash
    set -euo pipefail
    revision='e732767410ea62be02b3b08a80cc4b1799aa3564'
    source_dir="$(mktemp -d)"
    trap 'rm -rf "$source_dir"' EXIT
    git -C "$source_dir" init --quiet
    git -C "$source_dir" fetch --quiet --depth=1 https://github.com/seran-shan/apple-calendar-video-calls.git "$revision"
    git -C "$source_dir" checkout --quiet --detach FETCH_HEAD
    just --justfile "$source_dir/justfile" --working-directory "$source_dir" install

# Port Menu has no Homebrew cask, so this takes the signed DMG from its GitHub
# releases; after that it updates itself (Sparkle).
#
# Install Port Menu: running dev servers by port, in the menu bar.
port-menu:
    #!/usr/bin/env bash
    set -euo pipefail
    target="/Applications/Port Menu.app"
    [[ -d "$target" ]] && { echo "Port Menu is already installed; it updates itself."; exit 0; }
    tmp="$(mktemp -d)"
    trap 'hdiutil detach -quiet "$tmp/mnt" 2>/dev/null || true; rm -rf "$tmp"' EXIT
    gh release download -R wieandteduard/port-menu --pattern '*.dmg' --dir "$tmp"
    dmgs=("$tmp"/*.dmg)
    hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mnt" "${dmgs[0]}"
    # Gatekeeper's own check: refuses anything not signed by a Developer ID and notarized by Apple.
    spctl --assess --type execute "$tmp/mnt/Port Menu.app"
    ditto "$tmp/mnt/Port Menu.app" "$target"
    open "$target"

# ─── Repositories ────────────────────────────────────────────────────────────

# Clone every repo in setup/repos.local.txt into ~/Developer/<owner>/<repo>. Skips existing clones.
repos:
    #!/usr/bin/env bash
    set -euo pipefail
    list="{{DOTFILES}}/setup/repos.local.txt"
    [[ -f "$list" ]] || { echo "no $list: cp setup/repos.local.example setup/repos.local.txt, then edit"; exit 1; }
    gh auth status >/dev/null 2>&1 || { echo "gh is not signed in: gh auth login"; exit 1; }
    failed=0
    while IFS= read -r line; do
        repo="${line%%#*}"; repo="${repo//[[:space:]]/}"
        [[ -z "$repo" ]] && continue
        owner="${repo%%/*}"; name="${repo#*/}"
        # Lowercase the owner so ~/Developer/Acme-Corp and acme-corp can
        # never both exist; APFS is case-insensitive but case-preserving.
        owner_dir="$HOME/Developer/$(tr '[:upper:]' '[:lower:]' <<<"$owner")"
        dest="$owner_dir/$name"
        if [[ -d "$dest/.git" ]]; then
            printf '   have    %s\n' "$repo"
            continue
        fi
        mkdir -p "$owner_dir"
        if gh repo clone "$repo" "$dest" -- --quiet; then
            printf '   cloned  %s\n' "$repo"
        else
            printf '   FAILED  %s\n' "$repo"; failed=1
        fi
    done < "$list"
    exit $failed

# ─── Language-manager globals ────────────────────────────────────────────────

# Install the npm / pnpm / go / uv packages listed in setup/packages/.
tools:
    #!/usr/bin/env bash
    set -euo pipefail
    strip() { grep -vE '^\s*(#|$)' "$1" || true; }

    # npm hardening, adopted from nicksp/dotfiles setup/misc.sh.
    # min-release-age is the important one: it refuses packages published in
    # the last 7 days, which is the window most supply-chain attacks live in.
    npm config set loglevel warn
    npm config set fund false
    npm config set save-exact true
    npm config set allow-git none
    npm config set min-release-age 7

    echo "── npm"
    # Built with a read loop rather than `mapfile`: macOS ships bash 3.2 and
    # /usr/bin/env bash resolves to it, where mapfile does not exist.
    # Installed in one npm call so dependencies resolve together.
    pkgs=()
    while IFS= read -r p; do [[ -n "$p" ]] && pkgs+=("$p"); done < <(strip "{{DOTFILES}}/setup/packages/npm.txt")
    # npm skips install scripts unless allowed. omo-ai's prepares its engine and
    # needs esbuild's and protobufjs's; opencode-ai's only copies a binary that
    # is already in place, so it stays off.
    [[ ${#pkgs[@]} -gt 0 ]] && npm install -g --allow-scripts=omo-ai,esbuild,protobufjs "${pkgs[@]}"

    echo "── pnpm"
    while read -r p; do [[ -n "$p" ]] && pnpm add -g "$p"; done < <(strip "{{DOTFILES}}/setup/packages/pnpm.txt")

    echo "── go"
    while read -r p; do [[ -n "$p" ]] && go install "$p"; done < <(strip "{{DOTFILES}}/setup/packages/go.txt")

    echo "── uv"
    while read -r p; do [[ -n "$p" ]] && uv tool install "$p"; done < <(strip "{{DOTFILES}}/setup/packages/uv.txt")

# Report drift between setup/packages/*.txt and what is actually installed.
tools-check:
    #!/usr/bin/env bash
    set -euo pipefail
    strip() { grep -vE '^\s*(#|$)' "$1" || true; }
    # Compare names only: drop a version pin (name@1.2.3), keeping a scope's leading @
    npm_manifest() { strip "{{DOTFILES}}/setup/packages/npm.txt" | sed -E 's/(.)@[^/@]+$/\1/' | sort -u; }
    echo "── npm: installed but not in setup/packages/npm.txt"
    comm -23 <(npm ls -g --depth=0 --parseable 2>/dev/null | sed '1d; s|.*/node_modules/||' | sort -u) \
             <(npm_manifest) | sed 's/^/   /'
    echo "── npm: in manifest but NOT installed"
    comm -13 <(npm ls -g --depth=0 --parseable 2>/dev/null | sed '1d; s|.*/node_modules/||' | sort -u) \
             <(npm_manifest) | sed 's/^/   /'

# ─── Copy-deployed tools (COPY_PKGS) ─────────────────────────────────────────

# Copy (never symlink) configs for tools that rewrite their own files.
sync:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p "$HOME/.claude" "$HOME/.codex"
    cp "{{DOTFILES}}/claude/settings.json" "$HOME/.claude/settings.json"
    cp "{{DOTFILES}}/codex/config.toml"    "$HOME/.codex/config.toml"
    echo "Copied claude/settings.json and codex/config.toml."
    echo "NOTE: codex/config.toml holds portable preferences only. Codex"
    echo "      regenerates its project-trust and marketplace state itself."

# Copy Grok Build (formerly Cursor) settings into place. The rename kept
# Cursor's on-disk layout: settings in ~/Library/Application Support/Cursor/User,
# extensions in ~/.cursor/extensions, and the `cursor` CLI (a `grok-build` CLI
# was added beside it). Copied, never symlinked: the app rewrites these files.
editors:
    #!/usr/bin/env bash
    set -euo pipefail
    src="{{DOTFILES}}/grok-build"
    dst="$HOME/Library/Application Support/Cursor/User"
    [[ -d "$dst" ]] || { echo "skip: $dst missing (open Grok Build once first)"; exit 0; }
    cp "$src/settings.json"    "$dst/settings.json"
    cp "$src/keybindings.json" "$dst/keybindings.json"
    echo "Synced Grok Build settings."

# Install the extensions listed in setup/packages/grok-build-extensions.txt.
editors-ext:
    #!/usr/bin/env bash
    set -euo pipefail
    command -v cursor >/dev/null 2>&1 || { echo "cursor CLI not on PATH (Grok Build > Install shell command)"; exit 1; }
    # One unavailable extension must not stop the rest: Grok Build installs
    # from Open VSX, where some Microsoft extensions are never published.
    failed=()
    while IFS= read -r ext; do
        [[ -z "$ext" || "$ext" == \#* ]] && continue
        echo "── $ext"
        cursor --install-extension "$ext" --force || failed+=("$ext")
    done < "{{DOTFILES}}/setup/packages/grok-build-extensions.txt"
    if (( ${#failed[@]} )); then
        printf 'Not installed: %s\n' "${failed[@]}"
        exit 1
    fi

# Re-capture the installed extensions into the manifest.
editors-ext-dump:
    #!/usr/bin/env bash
    set -euo pipefail
    out="{{DOTFILES}}/setup/packages/grok-build-extensions.txt"
    head -5 "$out" > "$out.tmp"
    # Only extension directories: the folder also holds the editor's own
    # extensions.json index, which once leaked into the manifest as an "extension".
    find "$HOME/.cursor/extensions" -mindepth 1 -maxdepth 1 -type d ! -name '.*' -exec basename {} \; \
        | sed -E 's/-[0-9]+\.[0-9]+\.[0-9]+.*$//' | sort -u >> "$out.tmp"
    mv "$out.tmp" "$out"
    echo "Captured $(grep -vcE '^\s*(#|$)' "$out") extensions."

# ─── System ──────────────────────────────────────────────────────────────────

# Create this Mac's Secure Enclave SSH key (Touch ID per use) and register it on GitHub.
ssh-key:
    bash "{{DOTFILES}}/setup/ssh-key.sh"

# Install Rex's terminfo entry and its ssh guard (once per Mac).
terminfo:
    #!/usr/bin/env bash
    set -euo pipefail
    # ~/.ssh/config already Includes the guard (see the comment there), but
    # Rex only writes the guard once ssh is seen reading it, and ssh skips a
    # missing Include silently. An empty file breaks that chicken-and-egg.
    mkdir -p "$HOME/.config/rex"
    touch "$HOME/.config/rex/ssh_config"
    rex terminfo setup
    rex terminfo status | tail -1

# Rebuild the Dock from setup/dock.sh. Never runs on its own.
dock:
    bash "{{DOTFILES}}/setup/dock.sh"

# Apply macOS system preferences. Never runs on its own.
macos:
    bash "{{DOTFILES}}/setup/macos.sh"

# Install the git hooks (prek): betterleaks, shellcheck, prettier, private-key detection.
hooks:
    prek install

# Scan the whole history for committed secrets.
scan:
    betterleaks git "{{DOTFILES}}" --verbose

# Bootstrap Neovim: installs plugins headlessly, then exits.
nvim:
    # `restore`, not `sync`: sync also UPDATES every plugin past lazy-lock.json,
    # so a fresh machine would drift from the pinned, committed versions.
    # Update deliberately with :Lazy update, then commit the lock file.
    nvim --headless "+Lazy! restore" +qa

# ─── Diagnostics ─────────────────────────────────────────────────────────────

# Verify the deployed setup: symlinks resolve, configs parse, tools present.
doctor:
    #!/usr/bin/env bash
    set -uo pipefail
    fail=0
    echo "── deployed files resolve into the repo"
    # Testing `-L` on the file itself is WRONG: stow tree-folds, symlinking a
    # whole directory (e.g. ~/.config/nvim) when the target does not exist yet.
    # The file underneath is then a real file reached THROUGH a directory
    # symlink. What actually matters is where the path physically resolves.
    for f in .zshrc .gitconfig .ssh/config .tmux.conf .config/rex/init.lua \
             .config/starship.toml \
             .config/nvim/init.lua .config/opencode/opencode.json .agents/AGENTS.md \
             .claude/CLAUDE.md .codex/AGENTS.md .agent-browser/chrome-launchservices.sh; do
        if [[ ! -e "$HOME/$f" ]]; then printf '   missing %s\n' "$f"; fail=1; continue; fi
        # `realpath` follows symlinks on the FILE too. Resolving only the
        # parent with `pwd -P` misses the common case where the file itself
        # is the symlink (which is what stow creates when it cannot fold).
        phys="$(realpath "$HOME/$f" 2>/dev/null || echo unresolved)"
        case "$phys" in
            "{{DOTFILES}}"/*) printf '   ok      %s\n' "$f" ;;
            *)                printf '   STRAY   %s -> %s\n' "$f" "$phys"; fail=1 ;;
        esac
    done
    echo "── every topic directory is claimed by exactly one mechanism"
    # A directory that is in neither list would be silently undeployed; one in
    # both would be deployed twice. Catch both at `just doctor` time.
    for d in $(ls -d "{{DOTFILES}}"/*/ | xargs -n1 basename); do
        [[ "$d" == setup ]] && continue
        in_stow=$([[ " {{STOW_PKGS}} " == *" $d "* ]] && echo 1 || echo 0)
        in_copy=$([[ " {{COPY_PKGS}} " == *" $d "* ]] && echo 1 || echo 0)
        case "$((in_stow + in_copy))" in
            1) printf '   ok      %s\n' "$d" ;;
            0) printf '   ORPHAN  %s (in neither STOW_PKGS nor COPY_PKGS)\n' "$d"; fail=1 ;;
            *) printf '   DOUBLE  %s (in both lists)\n' "$d"; fail=1 ;;
        esac
    done
    echo "── agent-browser launches signed Chrome through the shim"
    ab_want="$HOME/.agent-browser/chrome-launchservices.sh"
    ab_got="$(jq -r '.executablePath' "$HOME/.agent-browser/config.json" 2>/dev/null || echo unreadable)"
    if [[ "$ab_got" == "$ab_want" && -x "$ab_want" && -d "/Applications/Google Chrome.app" ]]; then
        echo "   ok      executablePath"
    else
        echo "   FAIL    executablePath is '$ab_got' (want $ab_want and Google Chrome installed; run 'just link')"; fail=1
    fi
    echo "── config parses"
    zsh -n "$HOME/.zshrc" 2>/dev/null && echo "   ok      .zshrc syntax" || { echo "   FAIL    .zshrc syntax"; fail=1; }
    git config --file "$HOME/.gitconfig" --list >/dev/null 2>&1 && echo "   ok      .gitconfig" || { echo "   FAIL    .gitconfig"; fail=1; }
    ssh -F "$HOME/.ssh/config" -G github.com >/dev/null 2>&1 && echo "   ok      .ssh/config" || { echo "   FAIL    .ssh/config"; fail=1; }
    echo "── no repositories or dependency trees inside iCloud"
    # Repositories and dependency trees jam iCloud's sync queue and can
    # corrupt .git (see conf.d/60-icloud-guard.zsh); live code belongs in
    # ~/Developer. Plain source files are fine (kept school work stays in
    # iCloud as files, history as a .git.bundle), so only the trees that do
    # the damage count. Spotlight answers the dependency-tree half in
    # milliseconds without walking cloud-only folders, but it does not index
    # hidden folders, so .git and .venv get a shallow find.
    icloud="$HOME/Library/Mobile Documents/com~apple~CloudDocs"
    hits=""
    for root in "$HOME/Desktop" "$HOME/Documents" "$icloud"; do
        [[ -d "$root" ]] || continue
        for marker in node_modules __pycache__ Pods; do
            hits+="$(mdfind -onlyin "$root" "kMDItemFSName == \"$marker\"" 2>/dev/null)"$'\n'
        done
        hits+="$(find "$root" -maxdepth 8 \( -name .git -o -name .venv -o -name venv \) -prune -print 2>/dev/null)"$'\n'
    done
    # Top-level project folders only: one line per project, not per file.
    projects="$(grep -v '^$' <<<"$hits" | sed -E 's#/(node_modules|__pycache__|Pods|\.git|\.venv|venv)(/.*)?$##' \
        | sort -u | awk 'NR==1 || index($0, prev"/")!=1 {print; prev=$0}' || true)"
    if [[ -z "$projects" ]]; then
        echo "   ok      Desktop, Documents and iCloud Drive hold no repos or dependency trees"
    else
        n="$(wc -l <<<"$projects" | tr -d ' ')"
        printf '   FAIL    %s folder(s) in iCloud hold a repo or dependency tree; move to ~/Developer or slim them:\n' "$n"
        head -10 <<<"$projects" | sed "s#^$HOME#~#; s/^/             /"
        (( n > 10 )) && echo "             … and $((n - 10)) more"
        fail=1
    fi
    echo "── required tools"
    for t in stow just brew git nvim fzf rg fd eza bat starship zoxide prek betterleaks; do
        command -v "$t" >/dev/null 2>&1 && printf '   ok      %s\n' "$t" || { printf '   MISSING %s\n' "$t"; fail=1; }
    done
    echo
    [[ $fail -eq 0 ]] && echo "All checks passed." || echo "Some checks failed (see above)."
    exit $fail
