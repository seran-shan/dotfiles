# dotfiles

macOS development environment, managed with [GNU Stow](https://www.gnu.org/software/stow/) and [`just`](https://github.com/casey/just). Zsh with Starship, the Rex terminal, Neovim (LazyVim), Grok Build, Homebrew, Apple's `container`, and the config for the AI coding agents I use.

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/seran-shan/dotfiles/main/install.sh)"
```

## Requirements

- macOS on Apple Silicon or Intel. Nothing here targets Linux.
- An admin account. Homebrew's installer asks for `sudo` once.
- The bootstrap installs Xcode Command Line Tools, Homebrew, and everything in the Brewfile, including `stow` and `just`.

## What's inside

One directory per tool at the root, the same layout as [holman/dotfiles](https://github.com/holman/dotfiles).

```
dotfiles
├── zsh/          .zshrc + .config/zsh/conf.d/ (numbered modules, incl. the iCloud guard)
├── git/          .gitconfig, global ignore
├── ssh/          .ssh/config (config ONLY, never keys)
├── rex/          primary terminal and multiplexer (init.lua)
├── starship/     prompt
├── tmux/         for remote hosts only
├── nvim/         LazyVim, with lazy-lock.json pinned
├── opencode/
├── agents/       AGENTS.md, one file read by Claude Code, Codex and OpenCode
├── agent-browser/  shim so agent-browser runs signed Chrome (passkeys, Touch ID)
├── claude/       settings.json
├── codex/        config.toml (portable preferences only)
├── grok-build/   settings + keybindings (formerly Cursor)
│
├── setup/        run, never deployed
│   ├── macos.sh              system preferences        just macos
│   ├── dock.sh               Dock layout               just dock
│   ├── ssh-key.sh            Secure Enclave SSH key    just ssh-key
│   ├── packages/             npm · pnpm · go · uv · Grok Build extensions
│   ├── repos.local.example   repos to clone            just repos
│   ├── gitconfig.local.example
│   ├── ssh-config.local.example
│   └── zshrc.local.example
│
├── Brewfile      every formula and cask    just brew
├── install.sh    fresh-machine bootstrap
├── justfile      every command, and which directories deploy how
└── .stowrc       makes a bare `stow zsh` behave like `just link`
```

Each tool directory mirrors `$HOME` inside: `zsh/.config/zsh/conf.d/00-path.zsh` becomes `~/.config/zsh/conf.d/00-path.zsh`.

### Two ways a directory reaches `$HOME`

The justfile lists which mechanism each tool uses. Directory location does not decide it.

|  | Tools | For | Why |
| --- | --- | --- | --- |
| **Symlink** `just link` | zsh git ssh rex starship tmux nvim opencode agents agent-browser | Config the tool only reads | Editing the file in `~` edits the repo. Nothing to sync. |
| **Copy** `just sync` · `just editors` | claude codex grok-build | Config the tool rewrites at runtime | These write project-trust records, cache paths and UI state back into their own config files. Symlinked, that machine state would land in the git worktree. |

The live `~/.codex/config.toml` is around 80% generated content. Only the portable preferences are committed.

`just doctor` checks that every directory is claimed by exactly one of the two lists, so a new tool cannot be left undeployed or deployed twice.

## Installation

### Fresh machine

Run the one-liner at the top. It is idempotent and never overwrites an existing file. In order it:

1. installs Xcode Command Line Tools (exits after the GUI prompt; re-run once done)
2. installs Homebrew
3. clones this repo to `~/dotfiles`
4. runs `brew bundle` (the slow step)
5. **checks for conflicts** and stops with a list if any file in `~` would be replaced
6. symlinks the stow packages and copies the rest
7. seeds `~/.gitconfig.local` and `~/.ssh/config.local` from their templates

It then prints the remaining steps. They are manual because they are slow or change the system in ways worth reviewing first:

```bash
just tools      # npm / pnpm / go / uv globals
just editors    # Grok Build settings (open the app once first)
just video-calls      # Zoom, Teams, Meet and more in Calendar's Add Video Call menu
just port-menu  # Port Menu from its signed GitHub release (no Homebrew cask)
just nvim       # LazyVim plugins, headless
just hooks      # prek: betterleaks, shellcheck, prettier, private-key detection
just ssh-key    # Secure Enclave SSH key, Touch ID per use, uploaded to GitHub
just repos      # clone setup/repos.local.txt into ~/Developer
just dock       # Dock layout; read setup/dock.sh first
just macos      # system preferences; read setup/macos.sh first
just doctor     # verify everything resolved
```

Then the steps no script can do:

- Edit `~/.gitconfig.local`: git cannot commit until `name` and `email` are set. Once `just ssh-key` has run, uncomment the signing lines.
- Start Apple's container runtime: `brew services start container`, then once `container system kernel set --recommended`.
- `just terminfo` so Rex's terminal type works locally and over SSH.
- Sign in to Tailscale and Grok Build, and turn on Grok Build's Privacy Mode.

### Existing machine

```bash
git clone https://github.com/seran-shan/dotfiles.git ~/dotfiles
cd ~/dotfiles
just check      # dry run: shows exactly what would be linked, changes nothing
just link       # symlink every STOW_PKGS tool
just sync       # copy claude and codex
just doctor
```

If `just check` reports conflicts, move the existing file aside (`mv ~/.zshrc ~/.zshrc.old`) and re-run. Stow does not overwrite files it did not create.

## Commands

`just` with no arguments lists everything. The ones you will actually use:

| Command | Does |
| --- | --- |
| `just check` | Dry-run the symlinking. Safe to run anytime. |
| `just link` / `unlink` / `relink` | Deploy, remove, or refresh every symlinked tool |
| `just sync` | Copy `claude/` and `codex/` into place |
| `just doctor` | Symlinks resolve into the repo, configs parse, tools present |
| `just brew` / `brew-check` / `brew-prune` | Install, diff, or remove-what's-not-listed |
| `just tools` / `tools-check` | Same for language-manager globals |
| `just repos` | Clone `setup/repos.local.txt` into `~/Developer/<owner>/<repo>`; skips existing |
| `just ssh-key` | Create this Mac's Secure Enclave SSH key and register it on GitHub |
| `just dock` / `just macos` | Apply `setup/dock.sh` / `setup/macos.sh`. Never run on their own. |
| `just scan` | betterleaks over the whole history |

## Local customizations

Anything machine-specific or private lives in gitignored files that the committed config reads at runtime. Templates for each are in `setup/`.

**`~/.gitconfig.local`**: identity, the opt-in for SSH commit signing, and the work identity. Pulled in by `[include]` from `.gitconfig`. Signing is off by default: with `gpgsign = true` and no `signingkey`, git refuses every commit, and a fresh machine could not commit until someone noticed. An `[includeIf "gitdir:~/Developer/<work-org>/"]` there switches to the work email (kept in `~/.gitconfig.work`) for every repo under that folder.

**`setup/repos.local.txt`**: the repositories `just repos` clones. Gitignored, because the names of private and work repositories should not be public.

**`~/.zshrc.local`**: sourced last by `.zshrc`, so it wins over every `conf.d` module. Client paths, work aliases, one-off `PATH` entries, and any raw API key a script needs.

**`~/.ssh/config.local`**: your servers. `Included` first thing by `.ssh/config`, so they inherit the `Host *` defaults (agent, connection reuse). Addresses and usernames stay out of the public repo.

Tool auth is not in this repo. `gh`, Claude Code and Codex each store their own OAuth token.

## Updating

Markdown is formatted by prettier with `proseWrap: never`: one paragraph per line, no hard wraps. Renderers reflow prose themselves; wrapping at 80 columns only makes a one-word edit show up as a rewrapped paragraph in every diff. The pre-commit hook enforces it, so you never run prettier by hand.

Edits to any symlinked tool are live immediately; the files in `~` are the repo files. For everything else:

```bash
just brew-check       # what's installed that the Brewfile doesn't know about
just tools-check      # same for npm globals
just editors-ext-dump # re-capture Grok Build extensions into the manifest
just relink           # after adding or renaming files inside a stow package
```

Neovim plugin versions are pinned in `nvim/.config/nvim/lazy-lock.json`. Update with `:Lazy update` inside nvim; the lock file changes, commit it.

Adding a tool: `mkdir <name>`, mirror `$HOME` inside it, add the name to `STOW_PKGS` (or `COPY_PKGS`) in the justfile, `just link`. `just doctor` will refuse to pass until the name is in one of the lists.

## Uninstall

```bash
just unlink           # removes every symlink this repo created, nothing else
```

Copied files (`~/.claude/settings.json`, editor settings) and Homebrew packages are left in place. `just brew-prune` removes packages not in the Brewfile if you want to go further.

## Secrets

This repo is public and contains no secrets. Two layers keep it that way:

1. **`.gitignore` allowlist** for SSH: `ssh/.ssh/*` is denied and only `config` re-admitted. A newly generated key, public or private, cannot be committed by default. `*.pem` and `*.key` are blocked everywhere, as are the `.local` override files.
2. **betterleaks** as a git hook (run by prek), plus `detect-private-key`. `just hooks` installs them; `just scan` audits the full history.

## Where code lives

Code lives in `~/Developer/<owner>/<repo>`, never in Desktop or Documents. Those two sync through iCloud, and iCloud Drive syncs file by file with no notion of a repository:

- thousands of small files in `node_modules`, `.venv` or `.git` jam the upload queue for everything else, so ordinary documents stop opening or downloading;
- conflict handling renames files inside `.git` (`HEAD 2`, `index 2`) and corrupts the repository;
- turning "Desktop & Documents" off later removes the local copies, repositories included.

`~/Developer` is Apple's own folder for code (Finder gives it a hammer icon) and iCloud never syncs it. Its backup is the git remote, so push branches often; uncommitted work there exists on one disk only, which Time Machine covers if you want it to. Renaming folders to `*.nosync` is not a supported iCloud feature and is not used.

Two guards keep it that way. The `60-icloud-guard.zsh` module warns when `git clone`, `git init`, `npm/pnpm/bun install` and similar run inside an iCloud folder, and `just doctor` fails if a repository (`.git`), a virtualenv or a dependency tree (`node_modules`, `__pycache__`, `Pods`) turns up in Desktop, Documents or iCloud Drive. Plain source files may stay: old school work is kept in iCloud as files, with its history in a single `<name>.git.bundle` (`git clone name.git.bundle` restores it).

**This repository is not in iCloud either.** It lives at `~/dotfiles`, with GitHub as its sync. Symlinking configs out of iCloud Drive breaks on recent macOS, and Mackup's link mode, the best-known tool for that, now warns it corrupts app preferences on Sonoma and later. The relationship is one way: the dotfiles create `~/Developer` and guard the layout, and iCloud never holds them.

## Design decisions

**Topic directories, with the mechanism named in the justfile.** An earlier version nested everything under `stow/` and `copy/` so the directory name told you how it deployed. That meant knowing how a tool deploys before you could find its config, and none of the repos I compared against do it; holman, thoughtbot, xero and theskumar all put one directory per tool at the root. So the mechanism moved into two explicit lists in the justfile, and `just doctor` enforces that every directory is in exactly one. Explicit lists were kept over stow's `.stow-local-ignore` denylist for the same reason as before: with a denylist, one forgotten entry deploys a file to your home directory.

**`--no-folding`, always.** Stow's default "tree folding" symlinks a whole directory when the target does not exist yet. On a fresh machine that makes `~/.ssh` a symlink into this public repository, and every key `ssh-keygen` writes afterwards lands in the worktree. The flag is set in both `.stowrc` and the justfile.

**`node`, `go` and `bun` are explicit Brewfile entries.** All three were once installed only as transitive dependencies; `bun` had no dependant at all. Since `npm prefix -g` is `/opt/homebrew`, every global npm package lives inside Homebrew's tree, and losing `node` would have broken all of them.

**Language globals stay native.** Only 3 of 11 have a Homebrew formula, and `wrangler` / `prisma` need per-project versions a single global copy cannot provide. They are listed in `setup/packages/` instead.

**`air` is not the Homebrew formula.** A `brew` formula named `air` exists at 0.11.0. The installed tool is `github.com/air-verse/air` v1.65, an unrelated project sharing a name.

**One Node manager.** Homebrew's `node`. `volta` was installed but managed nothing, and the `zsh-nvm` plugin created `~/.nvm` without ever providing the active `node`, so both were removed.

**`AGENTS.md` has one source.** [`agents/.agents/AGENTS.md`](agents/.agents/AGENTS.md) is canonical. Claude Code reaches it with an `@` import, OpenCode with its `instructions` array, Codex with a symlink created by `just link`. There is no generator script and nothing to keep in sync.

**One Secure Enclave SSH key per Mac, for login and signing.** `just ssh-key` creates the key inside the Secure Enclave with `sc_auth`, so the private half can never be copied off the machine, and every use needs Touch ID, including signatures an AI agent might trigger. It is uploaded to GitHub as both an authentication and a signing key. There is nothing to back up: a new Mac makes its own key. Commit signing is opt-in via `~/.gitconfig.local`.

**Post-quantum SSH key exchange first.** `KexAlgorithms ^mlkem768x25519-sha256,sntrup761x25519-sha512` moves the hybrid post-quantum algorithms to the front without removing the classical ones, so old servers still connect.

**Apple `container` instead of Docker Desktop.** Native, free, one lightweight VM per container. Tools that need the Docker API go through `socktainer` or, for Compose and Supabase, `colima`, picked with `docker context use`. `docker` is never aliased to `container`; their flags differ.

**prek and betterleaks.** prek runs the same `.pre-commit-config.yaml` as pre-commit, as one binary with no Python. betterleaks is from the gitleaks maintainers, who moved there after declaring gitleaks feature-complete.

**No `insteadOf` rewrite to SSH for GitHub.** `gh auth login` stores an OAuth token in the keychain and sets git operations to HTTPS. Rewriting URLs to SSH would fight that setup and break on networks that block port 22.

## Inspiration

- [nicksp/dotfiles](https://github.com/nicksp/dotfiles): the `setup/` split, `.local` override files, npm hardening (`save-exact`, `allow-git none`, `min-release-age 7`), and this README's section order
- [thoughtbot/dotfiles](https://github.com/thoughtbot/dotfiles): the `.gitconfig.local` include pattern
- [omerxx/dotfiles](https://github.com/omerxx/dotfiles): `.stowrc` as the place stow options live
- [magnusrodseth/dotfiles](https://github.com/magnusrodseth/dotfiles): `just` as the task runner, the `doctor` recipe, and a bootstrap that deploys config even when a package fails
- [webpro/awesome-dotfiles](https://github.com/webpro/awesome-dotfiles): the checklist this was reviewed against
- [yannbertrand/macos-defaults](https://github.com/yannbertrand/macos-defaults): documented `defaults write` keys
