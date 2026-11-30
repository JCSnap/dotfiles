#!/usr/bin/env bash
# Re-capture installed packages into this repo. Run it after you install or
# remove tools, then review `git diff` and commit.

set -euo pipefail
cd "$(dirname "$0")"
mkdir -p packages

# --tap/--formula/--cask/--mas skips editor extensions. The Cursor dumper
# fails when only the `cursor agent` CLI is present.
brew bundle dump --force --tap --formula --cask --mas --file=Brewfile

npm ls -g --depth=0 --parseable 2>/dev/null | sed 1d | sed 's|.*/node_modules/||' | sort > packages/npm-global.txt
cargo install --list 2>/dev/null | grep -E '^[a-z]' | awk '{print $1}' | sort > packages/cargo.txt
pipx list --short 2>/dev/null | awk '{print $1}' | sort > packages/pipx.txt

{
  echo "node (nvm default): $(zsh -ic 'nvm version default' 2>/dev/null | tail -1)"
  echo "nvm installed: $(ls ~/.nvm/versions/node 2>/dev/null | tr '\n' ' ')"
  echo "pyenv global: $(pyenv global 2>/dev/null | tr '\n' ' ')"
  echo "pyenv installed: $(pyenv versions --bare 2>/dev/null | tr '\n' ' ')"
  echo "rustup default: $(rustup default 2>/dev/null)"
  echo "bun: $(bun --version 2>/dev/null)"
  echo "uv: $(uv --version 2>/dev/null)"
} > packages/runtimes.txt

find packages -empty -delete
git status --short Brewfile packages
