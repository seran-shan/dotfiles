# Brewfile. Install with `just brew` (or `brew bundle --file Brewfile`).
#
# Explicit leaves only, never `brew list` (which includes every transitive
# dependency). Dependencies resolve automatically; listing them is noise.
#
# Package names were re-verified against Homebrew 7 on 2026-12-04: several
# formulae moved to casks and two names now point at unrelated projects (see
# "Not installed, on purpose" at the bottom).

# ═══ Dotfiles machinery ══════════════════════════════════════════════════════
brew "stow"                   # symlink manager; the whole repo depends on it
brew "just"                   # task runner; see justfile
brew "prek"                   # git hook runner, drop-in for pre-commit (same
                              # .pre-commit-config.yaml), one Rust binary, no Python
brew "prettier"               # markdown formatting via the hook (.prettierrc)
brew "shellcheck"             # shell linting via the hook
brew "betterleaks"            # secret scanner. Replaces gitleaks, whose README
                              # now says "feature complete, security patches only";
                              # the same maintainers moved to betterleaks
brew "dockutil"               # Dock layout, applied by `just dock`
brew "pam-reattach"           # Touch ID for sudo inside Rex and tmux; wired up by `just macos`

# ═══ Shell ═══════════════════════════════════════════════════════════════════
brew "starship"               # prompt (there was none). Not powerlevel10k: its
                              # README now says most bugs will go unfixed
brew "zoxide"                 # `z <partial name>` jumps to frecent directories
brew "atuin"                  # searchable shell history
brew "fzf"                    # fuzzy finder; powers fzf-tab completion
brew "eza"                    # ls replacement
brew "bat"                    # cat with syntax highlighting
brew "fd"                     # find replacement
brew "ripgrep"                # grep replacement
brew "jq"                     # JSON processor
brew "wget"
brew "tmux"                   # for remote hosts; Rex is the local multiplexer

# ═══ Git ═════════════════════════════════════════════════════════════════════
brew "git"
brew "gh"                     # GitHub CLI
brew "git-delta"              # diff pager; configured in git/.gitconfig
brew "git-lfs"
brew "lazygit"                # terminal git UI
tap "withgraphite/tap"
brew "withgraphite/tap/graphite"  # `gt`, stacked pull requests. Not in homebrew-core,
                              # where `graphite2` is an unrelated font library

# ═══ Editor ══════════════════════════════════════════════════════════════════
brew "neovim"                 # LazyVim config lives in nvim/

# ═══ Runtimes ════════════════════════════════════════════════════════════════
# Runtimes are explicit leaves, never left to survive as someone's dependency:
# dropping an unrelated package must not silently remove a runtime.
# `npm prefix -g` is /opt/homebrew, so global npm packages live inside brew's
# tree; losing node would break every one of them.
brew "node"
brew "go"
brew "bun"                    # in homebrew-core and bottled now; the oven-sh tap
                              # is no longer needed
brew "uv"                     # Python packaging + tool runner
brew "pnpm"

# ═══ Language servers and linters ════════════════════════════════════════════
# Owned by Homebrew, not by `go install` / rustup, so each exists exactly once.
brew "gopls"
brew "rust-analyzer"
brew "yaml-language-server"
brew "golangci-lint"
brew "biome"
brew "ast-grep"               # structural search/rewrite

# ═══ Cloud and infrastructure ════════════════════════════════════════════════
# azure-cli and vercel are casks now; see the Casks block.
brew "doctl"                  # DigitalOcean
brew "helm"
brew "argocd"
brew "supabase"
brew "mkcert"                 # locally-trusted dev certificates
tap "hashicorp/tap"
brew "hashicorp/tap/terraform"  # HashiCorp's own tap: homebrew-core dropped the
                              # formula after the licence changed to BUSL

# ═══ Databases ═══════════════════════════════════════════════════════════════
# 15 reaches end of life in Nov 2027. 18 is the newest major with a long
# runway that production platforms broadly offer; match prod if it differs.
brew "postgresql@18"
brew "redis"                  # open source again (AGPLv3) since Redis 8

# ═══ Containers ══════════════════════════════════════════════════════════════
# Apple's `container` is the default runtime: native, one lightweight VM per
# container, no licence question. As of 1.7 it has no Docker Engine API and no
# Compose, so tools that expect DOCKER_HOST (Testcontainers, Dev Containers,
# `supabase start`, act, compose stacks) go through the two bridges below,
# chosen per tool with `docker context use <name>`. Never alias docker to
# container: verbs, flags and the API differ, and scripts break confusingly.
brew "container"              # Apple's runtime. `brew services start container`,
                              # then once: container system kernel set --recommended
brew "socktainer"             # Docker-API socket in front of `container`
                              # (context "socktainer"); partial but improving
brew "colima"                 # free (MIT) Docker-compatible VM for what still
                              # needs real Docker: supabase, compose, buildx.
                              # Docker Desktop / OrbStack need paid licences at work
brew "docker"                 # CLI only, no daemon; talks to either context
brew "docker-compose"
brew "docker-buildx"

# ═══ Language-specific tooling ═══════════════════════════════════════════════
brew "maven"                  # Java (pulls openjdk)
brew "go-blueprint"           # Go project scaffolding

# ═══ Documents and media ═════════════════════════════════════════════════════
brew "pandoc"                 # markdown -> HTML/PDF
brew "poppler"                # pdftotext, pdfimages
brew "mas"                    # Mac App Store CLI

# ═══ Fonts ═══════════════════════════════════════════════════════════════════
# LazyVim's file tree, git signs and statusline draw glyphs from the Nerd Font
# private-use range, which render as empty boxes without one.
cask "font-jetbrains-mono-nerd-font"

# ═══ Terminal and editors ════════════════════════════════════════════════════
cask "rex-app"                # primary terminal and multiplexer; config in rex/.
                              # NOT `brew "rex"`, an unrelated deployment tool
cask "zed"                    # GUI editor in the Dock: native, fast, own agent panel
cask "grok-build-app"         # GUI editor, formerly Cursor (renamed after SpaceX bought
                              # it). `cask "cursor"` is only an alias now. Settings: grok-build/.
                              # Turn on Privacy Mode in the account settings: its CLI was
                              # caught uploading whole repos in July 2026

# ═══ AI ══════════════════════════════════════════════════════════════════════
cask "claude"                 # desktop app
cask "claude-code"
cask "chatgpt"
cask "codexbar"               # menu-bar usage limits for the coding agents
cask "opencode-desktop"        # the opencode CLI is pinned in setup/packages/npm.txt
cask "t3-code"                # minimal GUI for coding agents

# ═══ Work ════════════════════════════════════════════════════════════════════
cask "microsoft-outlook"
cask "microsoft-teams"
cask "microsoft-word"
cask "microsoft-excel"
cask "microsoft-powerpoint"
cask "onedrive"
cask "slack"
cask "granola"                # meeting notes
cask "zoom"
cask "windows-app"            # Microsoft's remote desktop client
cask "whatsapp"

# ═══ System and utilities ════════════════════════════════════════════════════
cask "raycast"                # free tier: snippets, extensions. Spotlight in macOS 26/27
                              # still has no snippets. Skip Raycast AI
cask "rectangle"              # window snapping with ready-made shortcuts; Raycast's
                              # window commands ship with no hotkeys bound
cask "tailscale-app"          # standalone app (bundles the `tailscale` CLI). Sign-in
                              # is per machine; tailnet hosts go in ~/.ssh/config.local.
                              # Tailscale Funnel also replaces ngrok for public URLs
cask "google-chrome"        # NOT the daily browser (Safari is). Kept for agent-browser,
                              # which drives signed Chrome so passkeys and Touch ID work
cask "mole-app"               # tw93's Mac cleaner, as an app. The `mole` formula is
                              # the same tool's CLI, not an SSH tunnel tool
cask "iina"                   # video player, native macOS UI
cask "spotify"
# Port Menu (dev servers by port, in the menu bar) has no cask: `just port-menu`

# ═══ Cloud CLIs distributed as casks ═════════════════════════════════════════
cask "gcloud-cli"
cask "azure-cli"              # was a formula until homebrew/core dropped it
cask "vercel"                 # likewise; `brew "vercel"` no longer resolves

# ═══ Not installed, on purpose ═══════════════════════════════════════════════
# docker-desktop  replaced by Apple's `container`; both Docker Desktop and
#                 OrbStack need a paid licence for company use
# gitleaks        superseded by betterleaks (same maintainers)
# pre-commit      superseded by prek (same config file)
# gitmoji         unmaintained since May 2025, and pulled in node for itself
# 1password       Apple's Passwords app covers passwords, passkeys and 2FA codes
# vlc             IINA covers playback with a native UI
# ngrok           Tailscale Funnel covers public URLs without another account
# postgresql@15   end of life Nov 2027; @18 instead
# sl              ASCII train joke package
# sshpass         password-based SSH; discouraged, and keys are in use
# msodbcsql18     MS SQL ODBC driver, no longer needed
# openai-whisper  heavy (pulls PyTorch); macOS dictation (Fn Fn) covers it
# volta           Homebrew node is the single Node source
# mactex          ~6 GB LaTeX distribution
# libreoffice     large office suite
# warp            Rex is primary; Warp keeps config in its own app state
# ghostty         no second terminal: Terminal.app is the fallback if Rex breaks
# wispr-flow      macOS dictation (press Fn twice) covers voice input
#
# air / benchstat / jscan stay as `go install` (setup/packages/go.txt). brew's
# `air` is version 0.11.0 while the Go live-reload tool is v1.x: different
# packages sharing a name, the same trap as `mole` and `rex`.
