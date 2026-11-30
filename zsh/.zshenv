. "$HOME/.cargo/env"
export PI_SKIP_VERSION_CHECK=1
export GOPATH="$HOME/.local/share/go"

# Leave enough descriptors for Codex skill and plugin discovery.
ulimit -Sn 8192 2>/dev/null

# Keep transcripts for Claude sessions started from inside another Claude session
export CLAUDE_CODE_FORCE_SESSION_PERSISTENCE=1
