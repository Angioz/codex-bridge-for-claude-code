#!/usr/bin/env bash
# codex-bridge-for-claude-code — Mac/Linux Installer (Bash/Zsh)
# Run from a fresh terminal:
#   curl -fsSL https://raw.githubusercontent.com/Angioz/codex-bridge-for-claude-code/main/install.sh | bash
#
# What this does:
#   1. Verifies Node.js + git are installed
#   2. Clones the repo to ~/codex-bridge-for-claude-code (or pulls latest)
#   3. Runs `npm install` and `npm run build`
#   4. Adds the cc-gpt55 / cc-gpt54 / cc-pro / cc-bridge-status functions to your shell profile
#   5. Prints next steps

set -e

REPO_URL="https://github.com/Angioz/codex-bridge-for-claude-code.git"
TARGET="$HOME/codex-bridge-for-claude-code"
SHELL_SRC="$TARGET/shell/codex-bridge.sh"

echo ""
echo "=== codex-bridge-for-claude-code installer ==="
echo ""

# 1. Prerequisites
have() { command -v "$1" >/dev/null 2>&1; }

if ! have node; then
    echo "ERROR: Node.js is not installed. Install Node 20+ from https://nodejs.org"
    exit 1
fi
NODE_MAJOR=$(node --version | sed 's/^v//' | cut -d. -f1)
if [ "$NODE_MAJOR" -lt 20 ]; then
    echo "ERROR: Node $NODE_MAJOR detected. Need Node 20 or newer."
    exit 1
fi
echo "[ok] Node $(node --version)"

if ! have git; then
    echo "ERROR: git is not installed."
    exit 1
fi
echo "[ok] git $(git --version | head -n1)"

if ! have claude; then
    echo "WARNING: claude CLI not found. Install Claude Code first: https://docs.anthropic.com/claude/code"
fi

# 2. Clone or pull
if [ -d "$TARGET" ]; then
    echo "[..] Existing install at $TARGET — pulling latest..."
    ( cd "$TARGET" && git pull --ff-only )
else
    echo "[..] Cloning repo to $TARGET..."
    git clone "$REPO_URL" "$TARGET"
fi

# 3. npm install + build
echo "[..] Installing dependencies (~30s)..."
( cd "$TARGET" && npm install --silent )
echo "[..] Building..."
( cd "$TARGET" && npm run build )
echo "[ok] Build complete"

# 4. Wire shell functions
detect_profile() {
    if [ -n "$ZSH_VERSION" ] || [ "${SHELL##*/}" = "zsh" ]; then
        echo "$HOME/.zshrc"
    elif [ -f "$HOME/.bashrc" ]; then
        echo "$HOME/.bashrc"
    elif [ -f "$HOME/.bash_profile" ]; then
        echo "$HOME/.bash_profile"
    else
        echo "$HOME/.bashrc"
    fi
}
PROFILE_PATH=$(detect_profile)
touch "$PROFILE_PATH"

MARKER="# >>> codex-bridge-for-claude-code >>>"
END_MARKER="# <<< codex-bridge-for-claude-code <<<"

if grep -qF "$MARKER" "$PROFILE_PATH"; then
    echo "[ok] Shell functions already wired in $PROFILE_PATH — skipping"
else
    {
        echo ""
        echo "$MARKER"
        echo "[ -f \"$SHELL_SRC\" ] && source \"$SHELL_SRC\""
        echo "$END_MARKER"
    } >> "$PROFILE_PATH"
    echo "[ok] Shell functions added to $PROFILE_PATH"
fi

echo ""
echo "=== INSTALL COMPLETE ==="
echo ""
echo "Next steps:"
echo "  1. Open a NEW terminal (or run: source $PROFILE_PATH)"
echo "  2. Type: cc-gpt55"
echo "  3. First time only: a ChatGPT OAuth URL will print — open it, sign in"
echo "  4. Claude Code will launch with GPT-5.5 routing"
echo ""
echo "Other commands:"
echo "  cc-gpt54           launch Claude Code with GPT-5.4 (faster)"
echo "  cc-pro             switch back to Claude Pro (Anthropic native)"
echo "  cc-bridge-status   show current routing + server state"
echo ""
echo "Full guide: https://ultra-skills.com/resources/claude-code-no-more-limits"
