# dotfiles

The source of truth for my Mac setup. GNU `stow` links each top-level folder into `$HOME`.

## New Mac

```sh
xcode-select --install
git clone https://github.com/JCSnap/dotfiles ~/projects/dotfiles
~/projects/dotfiles/bootstrap.sh --macos
```

Then do the manual steps in [AGENTS.md](AGENTS.md).

## What is here

| Folder or file | Links to | What |
|---|---|---|
| `zsh/` | `~/.zshrc`, `~/.zprofile`, `~/.zshenv` | shell, aliases, plugin setup |
| `git/` | `~/.gitconfig`, `~/.config/git/ignore` | git, global ignore |
| `delta/` | `~/.config/delta/` | diff theme, included from `.gitconfig` |
| `tmux/` | `~/.tmux.conf` | tmux |
| `nvim/` | `~/.config/nvim/` | main Neovim: vim-plug + CoC |
| `lazyvim/` | `~/.config/lazyvim/` | second Neovim config, `lvim` alias |
| `kitty/`, `ghostty/` | `~/.config/kitty/`, `~/.config/ghostty/` | terminals |
| `karabiner/` | `~/.config/karabiner/` | keyboard remaps |
| `zed/` | `~/.config/zed/` | Zed settings |
| `atuin/`, `navi/`, `bat/`, `btop/`, `yazi/`, `gh/` | `~/.config/...` | CLI tools |
| `Brewfile` | | taps, formulae, casks |
| `packages/` | | npm, cargo, pipx lists and runtime versions |
| `macos.sh` | | System Settings as `defaults write` |
| `AGENTS.md` | | full rebuild guide, for a person or an AI agent |

## Daily use

Edit the file in `$HOME` as usual. It is a symlink, so the change shows here. Then commit.

```sh
cd ~/projects/dotfiles && git status && git commit -am "..."
```
