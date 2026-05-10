# codex-bridge-for-claude-code

> **Use your ChatGPT Plus subscription as a second engine inside Claude Code. Never hit Claude rate limits again.**

When Claude Code hits its usage limit, you have three bad options: wait hours, pay $100/month for Max (still hits limits), or switch tools and abandon your skills/MCP servers/CLAUDE.md setup.

There's a fourth option. Your $20/month ChatGPT Plus subscription includes a hidden coding-grade backend (the same one Codex CLI uses). This bridge connects it to Claude Code so when Claude runs out, GPT-5.5 picks up — same window, same skills, no interruption.

**$40/month total** (Claude Pro + ChatGPT Plus) replaces the $100/month Max plan. Two engines, one workflow.

---

## One-command install

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/Angioz/codex-bridge-for-claude-code/main/install.ps1 | iex
```

### Mac / Linux (bash / zsh)

```bash
curl -fsSL https://raw.githubusercontent.com/Angioz/codex-bridge-for-claude-code/main/install.sh | bash
```

The installer:
- Clones this repo to `~/codex-bridge-for-claude-code`
- Runs `npm install` + `npm run build`
- Wires four shell functions (`cc-gpt55`, `cc-gpt54`, `cc-pro`, `cc-bridge-status`) into your profile

---

## How to use

```bash
cc-gpt55
```

That's it.

- **First time:** a window opens with a ChatGPT OAuth URL. Sign in. Done forever.
- **After that:** the server auto-starts (if it's down), Claude Code launches routed to GPT-5.5.

Switch back to Claude Pro anytime:

```bash
cc-pro
```

Check what's running:

```bash
cc-bridge-status
```

---

## What you get

| Command | What it does |
|---------|--------------|
| `cc-gpt55` | Launch Claude Code routed to **GPT-5.5** (most capable) |
| `cc-gpt54` | Launch Claude Code routed to **GPT-5.4** (faster, lighter) |
| `cc-pro`   | Restore Claude Pro (Anthropic native) |
| `cc-bridge-status` | Show current routing + server state |

Models exposed via your ChatGPT Plus subscription:

| Model | Best for |
|-------|----------|
| GPT-5.5 | Complex coding, architecture, multi-file changes |
| GPT-5.4 | General coding, faster responses |
| GPT-5.4-mini | Quick tasks, simple edits |
| GPT-5.3-codex | Code-optimized variant |
| GPT-5.2 | Lightweight tasks |

---

## What stays the same

When you switch with `cc-gpt55`, **nothing in your Claude Code setup breaks**:

- ✅ Your skills (`~/.claude/skills/`) all work
- ✅ Your MCP servers all connect
- ✅ Your CLAUDE.md instructions are loaded
- ✅ Your slash commands fire normally
- ✅ Your hooks run as configured

The only thing that changes is **which model answers**. Same window. Same project. Same everything else.

---

## How it works (1-paragraph version)

This repo bundles a forked, pre-patched [auth2api](https://github.com/AmazingAng/auth2api) (a lightweight OAuth-to-OpenAI-compatible proxy). It runs locally on `http://127.0.0.1:8317` and translates Claude Code's Anthropic-format requests into OpenAI Responses-format requests routed through your authenticated ChatGPT Plus session. Claude Code never knows the difference — it just sees a fast, capable Claude-shaped API.

The `cc-gpt55` shell function is the magic: it checks if the bridge server is running, starts it if not, triggers OAuth login if you've never signed in, and only then launches `claude` with the right environment variables. **Self-healing on every invocation.**

---

## Requirements

- **Node.js 20+** ([nodejs.org](https://nodejs.org))
- **git**
- **Claude Code** ([install guide](https://docs.anthropic.com/claude/code))
- **ChatGPT Plus** subscription ($20/month) — free accounts won't work

---

## Token refresh

Your ChatGPT login token expires every ~10 days. When it does, just run:

```bash
cd ~/codex-bridge-for-claude-code
npm run login
```

30 seconds. Done.

---

## Troubleshooting

### `cc-gpt55: command not found`
Open a **new** terminal — your current one was open before the installer ran. Or `. $PROFILE` (Windows) / `source ~/.bashrc` (Mac/Linux).

### `EADDRINUSE: address already in use :::8317`
Another instance is already running. Either use it (`cc-bridge-status` to confirm) or free the port:

```powershell
npx kill-port 8317
```

### `model not supported`
Your ChatGPT account is on the free plan. You need at least ChatGPT Plus.

### Login window never produces credentials
Make sure your browser actually completed the redirect to `localhost:1455`. If it failed, run the login again. Check your firewall isn't blocking port 1455.

### Server won't start
Check the minimized PowerShell window (Windows) or `/tmp/codex-bridge.log` (Mac/Linux) for the actual error.

---

## Important notes

- **Personal use only.** OpenAI's terms don't officially permit relaying ChatGPT Plus through third-party clients. Use this for your own local development only.
- **Open source.** This repo is MIT-licensed. The upstream `auth2api` is also MIT — its source is preserved here under `src/` with one compatibility patch (removes the `user` parameter that Claude Code's API rejects).
- **No data leaves your machine.** The bridge runs on `127.0.0.1`. Your ChatGPT token, prompts, and responses never touch a third-party server. They go: Claude Code → localhost → OpenAI.

---

## Why this repo exists

I built this because I kept losing flow state mid-project to Claude Code's rate limits. Paying $100/month for Max didn't fix it — heavy users still hit walls. Switching to Cursor/Cline meant abandoning my Claude Code skills and MCP setup.

The Codex backend in ChatGPT Plus is a complete coding-grade model. It just needed wiring. This repo is that wiring, plus enough automation that you don't have to think about it.

Full step-by-step walkthrough, daily workflow, and curated troubleshooting library:
**[ultra-skills.com/resources/claude-code-no-more-limits](https://ultra-skills.com/resources/claude-code-no-more-limits)**

---

## Credits

- **[auth2api](https://github.com/AmazingAng/auth2api)** by AmazingAng — the proxy that makes this possible. Their upstream README is preserved as [`UPSTREAM_README.md`](./UPSTREAM_README.md).
- This repo adds: cross-platform installer, self-healing shell functions, the user-param compatibility patch for Claude Code, and a curated UX layer.

## License

MIT — see [LICENSE](./LICENSE).
