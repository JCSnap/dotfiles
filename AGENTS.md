# AGENTS.md

This repo is the source of truth for one macOS laptop. Use it to rebuild that
setup on a new Mac, or to add a config to it. The user is JCSnap.

## Rebuild a new Mac

1. Install the Xcode command line tools: `xcode-select --install`.
2. Clone to `~/projects/dotfiles`. Use this exact path, all lowercase.
   Symlinks are path text, and `stow` treats `Projects` and `projects` as
   two different paths.
3. Run `./bootstrap.sh --macos`. It installs Homebrew, the `Brewfile`, zsh
   plugins and vim-plug. It creates a `~/.secrets.zsh` stub, stows every
   folder and applies `macos.sh`.
4. If `stow` reports a conflict, a default file already exists at the target.
   Move it to `<name>.orig` and re-run. Do not delete it before you compare.
5. Do the manual steps below.

## Manual steps

The script cannot do these. Ask the user when a step needs a login.

- **Secrets.** Fill in `~/.secrets.zsh`. Get the values from the user. Never
  write them into a tracked file.
- **Tokens inside app configs.** Some files hold `Bearer <SECRET>` in place
  of a real token, such as the PostHog MCP server in Zed's `settings.json`.
  Ask the user for the token and paste it into the live file. A git clean
  filter strips it again on commit, so `git status` stays clean.
- **Logins.** `gh auth login`. `atuin login` for history sync. `aws configure`
  and `gcloud auth login` if the user needs them.
- **Runtimes.** Install the versions in `packages/runtimes.txt`:
  - Node: install nvm, then `nvm install <each version>` and
    `nvm alias default <default>`.
  - Python: `pyenv install <each version>` and `pyenv global <global>`.
  - Rust: `rustup-init`. Pick the **aarch64** toolchain. The old laptop has
    an x86_64 default, which is a mistake that runs under Rosetta.
  - Bun: `curl -fsSL https://bun.sh/install | bash`.
- **Global packages.** Install from `packages/`:
  `npm i -g <each line of npm-global.txt>`, `cargo install <each line>`,
  `pipx install <each line>`. Skip a package that fails and report it.
- **Karabiner-Elements.** Open the app once. Grant the input monitoring and
  driver permissions in System Settings. The config is already linked.
- **Neovim CoC.** Run `:CocInstall` for the language servers the user wants.

## Not in this repo, on purpose

- `~/.claude*`, `~/.codex*` and other AI agent homes. They are large and hold
  credentials. The user manages them separately.
- GUI apps that do not come from Homebrew. The user reinstalls them by hand.
- Shell history, caches, `~/Library`, `gh/hosts.yml` (holds a token).

## Rules for changing this repo

- **No secrets.** The repo is public. Before each commit, run
  `git diff --cached | grep -iE 'key|token|secret|password|bearer'`. Put a
  shell secret in `~/.secrets.zsh` and source it. For an app config that
  cannot read env vars, add the file to `.gitattributes` with
  `filter=redact-secrets`, and extend `scripts/redact-secrets` if the token
  is not a `Bearer` header. GitHub push protection is the last guard. If it
  blocks a push, fix the commit. Never use its "allow secret" link.
- **Add a config:** move the real file or folder into `<pkg>/<path from $HOME>`,
  then `stow -t ~ <pkg>`. Example: `~/.config/foo/` goes to `foo/.config/foo/`.
- **An app that rewrites its own config** (Karabiner, Zed, btop) must get a
  folder symlink, not a file symlink. A rewrite replaces a file symlink with a
  real file, and the repo silently stops tracking it. To get a folder symlink,
  move the whole folder, so the target does not exist when you stow.
- **Do not use `sed -i` on `~/.zshrc` or other linked files.** It writes a new
  file and breaks the symlink. Edit the file in the repo, or append with `>>`.
- **Drift check:** this prints any linked file that a tool replaced:
  `for f in ~/.zshrc ~/.zprofile ~/.zshenv ~/.gitconfig ~/.tmux.conf; do [ -L $f ] || echo "DRIFT $f"; done`
- **Packages changed?** Run `./snapshot.sh`, check `git diff`, commit.
- **Mac settings changed?** Read the value with `defaults read <domain> <key>`
  and add one line to `macos.sh`.

