#!/usr/bin/env bash
# Set up a fresh Mac from this repo.
#
#   git clone https://github.com/JCSnap/dotfiles ~/projects/dotfiles
#   ~/projects/dotfiles/bootstrap.sh            # packages + configs
#   ~/projects/dotfiles/bootstrap.sh --macos    # also apply macos.sh
#
# Safe to re-run. See AGENTS.md for the steps a script cannot do.

set -euo pipefail

DOTFILES="$(cd "$(dirname "$0")" && pwd)"
cd "$DOTFILES"

# Re-run under arm64 if Rosetta started this shell on Apple Silicon.
if [[ "$(uname -m)" == "arm64" ]] && [[ "$(arch)" != "arm64" ]]; then
  exec arch -arm64 "$0" "$@"
fi

step() { printf "\n\033[1;36m→ %s\033[0m\n" "$*"; }
note() { printf "  \033[2m%s\033[0m\n" "$*"; }

# ─── Homebrew ─────────────────────────────────────────────────────────────
step "Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"

step "brew bundle (Brewfile)"
# A formula that no longer exists upstream fails alone; the rest still install.
brew bundle install --file="$DOTFILES/Brewfile" || note "some entries failed, see output above"

# ─── zsh plugins (git clones, not brew) ───────────────────────────────────
step "zsh plugins"
mkdir -p ~/.zsh
for repo in zsh-users/zsh-syntax-highlighting zsh-users/zsh-autosuggestions \
            jeffreytse/zsh-vi-mode Aloxaf/fzf-tab; do
  name="${repo##*/}"
  [ -d "$HOME/.zsh/$name" ] && note "$name present" \
    || git clone --depth=1 "https://github.com/$repo" "$HOME/.zsh/$name"
done

# ─── vim-plug ─────────────────────────────────────────────────────────────
step "vim-plug"
PLUG_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/autoload/plug.vim"
[ -f "$PLUG_PATH" ] && note "present" || curl -fsSL --create-dirs -o "$PLUG_PATH" \
  https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim

# ─── git filter that keeps tokens out of commits ──────────────────────────
# .gitattributes names the files. The filter config is local, so set it here.
step "git redact filter"
git -C "$DOTFILES" config filter.redact-secrets.clean scripts/redact-secrets
git -C "$DOTFILES" config filter.redact-secrets.required true
note "set"

# ─── Secrets stub ─────────────────────────────────────────────────────────
step "~/.secrets.zsh"
if [ ! -f ~/.secrets.zsh ]; then
  umask 077
  cat > ~/.secrets.zsh <<'EOF'
# API keys. Never commit this file. .zshrc sources it.
# export AGNES_API_KEY=""
# export DEEPSEEK_API_KEY=""
EOF
  note "created empty stub; fill in the keys"
else
  note "present"
fi

# ─── Symlink configs with stow ────────────────────────────────────────────
# Every top-level folder is a stow package, except the ones listed here.
step "stow"
for dir in */; do
  pkg="${dir%/}"
  case "$pkg" in packages|scripts) continue ;; esac
  if stow -t "$HOME" "$pkg" 2>/tmp/stow-$pkg.err; then
    note "stowed $pkg"
  else
    note "CONFLICT in $pkg: $(head -2 /tmp/stow-$pkg.err | tail -1)"
    note "  move the existing file away, then re-run"
  fi
done

# ─── Neovim plugins ───────────────────────────────────────────────────────
step "Neovim plugins"
nvim --headless +PlugInstall +qa 2>&1 | tail -3 || true

# ─── macOS settings (opt-in) ──────────────────────────────────────────────
if [[ "${1:-}" == "--macos" ]]; then
  step "macOS settings"
  "$DOTFILES/macos.sh"
fi

cat <<'EOF'

✓ Bootstrap done. Next: read AGENTS.md, section "Manual steps".
EOF
