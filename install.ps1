# codex-bridge-for-claude-code — Windows Installer (PowerShell)
# Run from a fresh terminal:
#   irm https://raw.githubusercontent.com/Angioz/codex-bridge-for-claude-code/main/install.ps1 | iex
#
# What this does:
#   1. Verifies Node.js + git are installed
#   2. Clones the repo to ~/codex-bridge-for-claude-code (or pulls latest if it exists)
#   3. Runs `npm install` and `npm run build`
#   4. Adds the cc-gpt55 / cc-gpt54 / cc-pro / cc-bridge-status functions to your $PROFILE
#   5. Prints next steps

$ErrorActionPreference = "Stop"
$RepoUrl  = "https://github.com/Angioz/codex-bridge-for-claude-code.git"
$Target   = "$env:USERPROFILE\codex-bridge-for-claude-code"
$ShellSrc = "$Target\shell\codex-bridge.ps1"

Write-Host ""
Write-Host "=== codex-bridge-for-claude-code installer ===" -ForegroundColor Cyan
Write-Host ""

# 1. Check prerequisites
function Test-Cmd($name) { $null -ne (Get-Command $name -ErrorAction SilentlyContinue) }

if (-not (Test-Cmd node)) {
    Write-Host "ERROR: Node.js is not installed. Install Node 20+ from https://nodejs.org" -ForegroundColor Red
    return
}
$nodeMajor = ((node --version) -replace '^v','').Split('.')[0]
if ([int]$nodeMajor -lt 20) {
    Write-Host "ERROR: Node $nodeMajor detected. Need Node 20 or newer." -ForegroundColor Red
    return
}
Write-Host "[ok] Node $(node --version)" -ForegroundColor Green

if (-not (Test-Cmd git)) {
    Write-Host "ERROR: git is not installed. Install from https://git-scm.com" -ForegroundColor Red
    return
}
Write-Host "[ok] git $(git --version)" -ForegroundColor Green

if (-not (Test-Cmd claude)) {
    Write-Host "WARNING: claude CLI not found. Install Claude Code first: https://docs.anthropic.com/claude/code" -ForegroundColor Yellow
}

# 2. Clone or pull
if (Test-Path $Target) {
    Write-Host "[..] Existing install found at $Target — pulling latest..." -ForegroundColor Yellow
    Push-Location $Target
    git pull --ff-only
    Pop-Location
} else {
    Write-Host "[..] Cloning repo to $Target..." -ForegroundColor Yellow
    git clone $RepoUrl $Target
}

# 3. npm install + build
Push-Location $Target
Write-Host "[..] Installing dependencies (this takes ~30s)..." -ForegroundColor Yellow
npm install --silent
Write-Host "[..] Building..." -ForegroundColor Yellow
npm run build
Pop-Location
Write-Host "[ok] Build complete" -ForegroundColor Green

# 4. Wire shell functions into $PROFILE
$ProfilePath = $PROFILE
if (-not (Test-Path $ProfilePath)) {
    New-Item -ItemType File -Path $ProfilePath -Force | Out-Null
}

$Marker = "# >>> codex-bridge-for-claude-code >>>"
$EndMarker = "# <<< codex-bridge-for-claude-code <<<"
$ProfileContent = Get-Content $ProfilePath -Raw -ErrorAction SilentlyContinue
if (-not $ProfileContent) { $ProfileContent = "" }

if ($ProfileContent -match [regex]::Escape($Marker)) {
    Write-Host "[ok] Shell functions already wired into `$PROFILE — skipping" -ForegroundColor Green
} else {
    $Block = @"

$Marker
. "$ShellSrc"
$EndMarker
"@
    Add-Content -Path $ProfilePath -Value $Block
    Write-Host "[ok] Shell functions added to `$PROFILE" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== INSTALL COMPLETE ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next steps:"
Write-Host "  1. Open a NEW PowerShell window (or run: . `$PROFILE)"
Write-Host "  2. Type: cc-gpt55"
Write-Host "  3. First time only: a window will open with a ChatGPT OAuth URL — sign in"
Write-Host "  4. Claude Code will launch with GPT-5.5 routing"
Write-Host ""
Write-Host "Other commands:"
Write-Host "  cc-gpt54           - launch Claude Code with GPT-5.4 (faster)"
Write-Host "  cc-pro             - switch back to Claude Pro (Anthropic native)"
Write-Host "  cc-bridge-status   - show current routing + server state"
Write-Host ""
Write-Host "Full guide: https://ultra-skills.com/resources/claude-code-no-more-limits"
