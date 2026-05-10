# codex-bridge-for-claude-code — PowerShell shell functions
# Adds: Start-CodexBridge, cc-gpt55, cc-gpt54, cc-pro, cc-bridge-status
# This file is sourced by your $PROFILE after installation.

$global:CodexBridgeRoot = "$env:USERPROFILE\codex-bridge-for-claude-code"
$global:CodexBridgePort = 8317
$global:CodexBridgeKey  = "sk-codex-bridge-local"

function Start-CodexBridge {
    <#
    .SYNOPSIS
    Ensures the codex-bridge server is running. Auto-starts it if needed,
    auto-launches the OAuth login if no ChatGPT credentials exist.
    .OUTPUTS
    [bool] $true if the server is ready on port 8317, $false otherwise.
    #>
    $bridgeDir = $global:CodexBridgeRoot
    $credDir   = "$env:USERPROFILE\.auth2api"

    $listening = netstat -ano 2>$null | Select-String ":$($global:CodexBridgePort).*LISTENING"
    if ($listening) {
        Write-Host "codex-bridge: already running on :$($global:CodexBridgePort)" -ForegroundColor Green
        return $true
    }

    $hasCreds = $false
    if (Test-Path $credDir) {
        $codexFiles = Get-ChildItem $credDir -Filter "codex*" -ErrorAction SilentlyContinue
        if ($codexFiles) { $hasCreds = $true }
    }

    if (-not $hasCreds) {
        Write-Host "codex-bridge: No ChatGPT credentials. Opening login window..." -ForegroundColor Yellow
        Write-Host "  -> A new PowerShell window will show the OAuth URL." -ForegroundColor Yellow
        Write-Host "  -> Sign in to ChatGPT in your browser, then return here." -ForegroundColor Yellow

        $loginCmd = "cd '$bridgeDir'; npm run login; Write-Host '`nLogin complete. You can close this window.' -ForegroundColor Green; pause"
        Start-Process powershell -ArgumentList "-NoExit","-Command",$loginCmd

        Write-Host "codex-bridge: Waiting for login to complete (5 min timeout)..." -ForegroundColor Cyan
        for ($i = 0; $i -lt 300; $i++) {
            Start-Sleep -Seconds 1
            if (Test-Path $credDir) {
                $codexFiles = Get-ChildItem $credDir -Filter "codex*" -ErrorAction SilentlyContinue
                if ($codexFiles) { $hasCreds = $true; break }
            }
        }
        if (-not $hasCreds) {
            Write-Host "codex-bridge: Login timed out. Complete it in the other window, then re-run." -ForegroundColor Red
            return $false
        }
        Write-Host "codex-bridge: ChatGPT login successful." -ForegroundColor Green
    }

    Write-Host "codex-bridge: Starting server..." -ForegroundColor Cyan
    Start-Process powershell -ArgumentList "-NoExit","-Command","cd '$bridgeDir'; npm start" -WindowStyle Minimized

    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Milliseconds 500
        $up = netstat -ano 2>$null | Select-String ":$($global:CodexBridgePort).*LISTENING"
        if ($up) {
            Write-Host "codex-bridge: Server ready on :$($global:CodexBridgePort)" -ForegroundColor Green
            return $true
        }
    }

    Write-Host "codex-bridge: Server failed to start. Check the minimized PowerShell window." -ForegroundColor Red
    return $false
}

function cc-gpt55 {
    <#
    .SYNOPSIS
    Launches Claude Code routed to GPT-5.5 via your ChatGPT Plus subscription.
    Auto-starts the codex-bridge server and handles login if needed.
    #>
    if (-not (Start-CodexBridge)) { return }
    $env:ANTHROPIC_BASE_URL = "http://127.0.0.1:$($global:CodexBridgePort)"
    $env:ANTHROPIC_API_KEY = $global:CodexBridgeKey
    Remove-Item Env:\ANTHROPIC_AUTH_TOKEN -ErrorAction SilentlyContinue
    $env:ANTHROPIC_DEFAULT_OPUS_MODEL = "gpt-5.5"
    $env:ANTHROPIC_DEFAULT_SONNET_MODEL = "gpt-5.4"
    $env:ANTHROPIC_DEFAULT_HAIKU_MODEL = "gpt-5.4-mini"
    Write-Host "Claude Code <- GPT-5.5 (via ChatGPT Plus)" -ForegroundColor Magenta
    claude $args
}

function cc-gpt54 {
    <#
    .SYNOPSIS
    Launches Claude Code routed to GPT-5.4 (faster, lighter than GPT-5.5).
    #>
    if (-not (Start-CodexBridge)) { return }
    $env:ANTHROPIC_BASE_URL = "http://127.0.0.1:$($global:CodexBridgePort)"
    $env:ANTHROPIC_API_KEY = $global:CodexBridgeKey
    Remove-Item Env:\ANTHROPIC_AUTH_TOKEN -ErrorAction SilentlyContinue
    $env:ANTHROPIC_DEFAULT_OPUS_MODEL = "gpt-5.4"
    $env:ANTHROPIC_DEFAULT_SONNET_MODEL = "gpt-5.4"
    $env:ANTHROPIC_DEFAULT_HAIKU_MODEL = "gpt-5.4-mini"
    Write-Host "Claude Code <- GPT-5.4 (via ChatGPT Plus)" -ForegroundColor Magenta
    claude $args
}

function cc-pro {
    <#
    .SYNOPSIS
    Restores Claude Code to its native Anthropic OAuth (your Claude Pro subscription).
    Does NOT stop the codex-bridge server — only resets routing.
    #>
    Remove-Item -Path Env:ANTHROPIC_BASE_URL -ErrorAction SilentlyContinue
    Remove-Item -Path Env:ANTHROPIC_AUTH_TOKEN -ErrorAction SilentlyContinue
    Remove-Item -Path Env:ANTHROPIC_DEFAULT_OPUS_MODEL -ErrorAction SilentlyContinue
    Remove-Item -Path Env:ANTHROPIC_DEFAULT_SONNET_MODEL -ErrorAction SilentlyContinue
    Remove-Item -Path Env:ANTHROPIC_DEFAULT_HAIKU_MODEL -ErrorAction SilentlyContinue
    $env:ANTHROPIC_API_KEY = ""
    Write-Host "Claude Code <- Anthropic native (Claude Pro)" -ForegroundColor Green
}

function cc-bridge-status {
    <#
    .SYNOPSIS
    Reports current routing + server state.
    #>
    Write-Host "=== codex-bridge status ===" -ForegroundColor Cyan
    if ($env:ANTHROPIC_BASE_URL) {
        Write-Host "Routing : codex-bridge ($env:ANTHROPIC_BASE_URL)" -ForegroundColor Yellow
        Write-Host "Model   : $env:ANTHROPIC_DEFAULT_OPUS_MODEL" -ForegroundColor Yellow
    } else {
        Write-Host "Routing : Anthropic native (Claude Pro)" -ForegroundColor Green
    }
    $up = netstat -ano 2>$null | Select-String ":$($global:CodexBridgePort).*LISTENING"
    if ($up) {
        Write-Host "Server  : RUNNING on :$($global:CodexBridgePort)" -ForegroundColor Green
    } else {
        Write-Host "Server  : not running" -ForegroundColor DarkGray
    }
    $credDir = "$env:USERPROFILE\.auth2api"
    if (Test-Path $credDir) {
        $codexFiles = Get-ChildItem $credDir -Filter "codex*" -ErrorAction SilentlyContinue
        if ($codexFiles) {
            Write-Host "Login   : ChatGPT credentials present" -ForegroundColor Green
        } else {
            Write-Host "Login   : NOT logged in to ChatGPT" -ForegroundColor Red
        }
    } else {
        Write-Host "Login   : NOT logged in to ChatGPT" -ForegroundColor Red
    }
}
