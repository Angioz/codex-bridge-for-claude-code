# codex-bridge-for-claude-code — Bash/Zsh shell functions
# Adds: start-codex-bridge, cc-gpt55, cc-gpt54, cc-pro, cc-bridge-status
# This file is sourced by your ~/.bashrc or ~/.zshrc after installation.

export CODEX_BRIDGE_ROOT="${CODEX_BRIDGE_ROOT:-$HOME/codex-bridge-for-claude-code}"
export CODEX_BRIDGE_PORT="${CODEX_BRIDGE_PORT:-8317}"
export CODEX_BRIDGE_KEY="${CODEX_BRIDGE_KEY:-sk-codex-bridge-local}"

_codex_bridge_listening() {
    if command -v lsof >/dev/null 2>&1; then
        lsof -iTCP:"$CODEX_BRIDGE_PORT" -sTCP:LISTEN -P -n 2>/dev/null | grep -q LISTEN
    elif command -v ss >/dev/null 2>&1; then
        ss -ltn "sport = :$CODEX_BRIDGE_PORT" 2>/dev/null | grep -q LISTEN
    else
        netstat -an 2>/dev/null | grep -q "[\.:]${CODEX_BRIDGE_PORT}.*LISTEN"
    fi
}

_codex_bridge_has_creds() {
    local cred_dir="$HOME/.auth2api"
    [ -d "$cred_dir" ] && ls "$cred_dir"/codex* >/dev/null 2>&1
}

start-codex-bridge() {
    if _codex_bridge_listening; then
        echo "codex-bridge: already running on :$CODEX_BRIDGE_PORT"
        return 0
    fi

    if ! _codex_bridge_has_creds; then
        echo "codex-bridge: No ChatGPT credentials. Starting login..."
        echo "  -> A browser window will open OR a URL will be printed."
        echo "  -> Sign in to ChatGPT, then return here."
        ( cd "$CODEX_BRIDGE_ROOT" && npm run login )
        if ! _codex_bridge_has_creds; then
            echo "codex-bridge: Login did not produce credentials. Aborting."
            return 1
        fi
        echo "codex-bridge: ChatGPT login successful."
    fi

    echo "codex-bridge: Starting server in background..."
    ( cd "$CODEX_BRIDGE_ROOT" && nohup npm start >/tmp/codex-bridge.log 2>&1 & )
    disown 2>/dev/null || true

    local i
    for i in $(seq 1 30); do
        sleep 0.5
        if _codex_bridge_listening; then
            echo "codex-bridge: Server ready on :$CODEX_BRIDGE_PORT"
            return 0
        fi
    done

    echo "codex-bridge: Server failed to start. Check /tmp/codex-bridge.log"
    return 1
}

cc-gpt55() {
    start-codex-bridge || return 1
    export ANTHROPIC_BASE_URL="http://127.0.0.1:$CODEX_BRIDGE_PORT"
    export ANTHROPIC_API_KEY="$CODEX_BRIDGE_KEY"
    unset ANTHROPIC_AUTH_TOKEN
    export ANTHROPIC_DEFAULT_OPUS_MODEL="gpt-5.5"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="gpt-5.4"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="gpt-5.4-mini"
    echo "Claude Code <- GPT-5.5 (via ChatGPT Plus)"
    claude "$@"
}

cc-gpt54() {
    start-codex-bridge || return 1
    export ANTHROPIC_BASE_URL="http://127.0.0.1:$CODEX_BRIDGE_PORT"
    export ANTHROPIC_API_KEY="$CODEX_BRIDGE_KEY"
    unset ANTHROPIC_AUTH_TOKEN
    export ANTHROPIC_DEFAULT_OPUS_MODEL="gpt-5.4"
    export ANTHROPIC_DEFAULT_SONNET_MODEL="gpt-5.4"
    export ANTHROPIC_DEFAULT_HAIKU_MODEL="gpt-5.4-mini"
    echo "Claude Code <- GPT-5.4 (via ChatGPT Plus)"
    claude "$@"
}

cc-pro() {
    unset ANTHROPIC_BASE_URL ANTHROPIC_AUTH_TOKEN
    unset ANTHROPIC_DEFAULT_OPUS_MODEL ANTHROPIC_DEFAULT_SONNET_MODEL ANTHROPIC_DEFAULT_HAIKU_MODEL
    export ANTHROPIC_API_KEY=""
    echo "Claude Code <- Anthropic native (Claude Pro)"
}

cc-bridge-status() {
    echo "=== codex-bridge status ==="
    if [ -n "$ANTHROPIC_BASE_URL" ]; then
        echo "Routing : codex-bridge ($ANTHROPIC_BASE_URL)"
        echo "Model   : ${ANTHROPIC_DEFAULT_OPUS_MODEL:-default}"
    else
        echo "Routing : Anthropic native (Claude Pro)"
    fi
    if _codex_bridge_listening; then
        echo "Server  : RUNNING on :$CODEX_BRIDGE_PORT"
    else
        echo "Server  : not running"
    fi
    if _codex_bridge_has_creds; then
        echo "Login   : ChatGPT credentials present"
    else
        echo "Login   : NOT logged in to ChatGPT"
    fi
}
