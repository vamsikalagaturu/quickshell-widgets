# Quickshell Widgets

Hyprland/Quickshell widgets, all loaded by one quickshell process from the root `shell.qml`:

| Widget | Key | What |
|---|---|---|
| `usage/` | SUPER + ; | Codex (weekly) and Claude Code (5-hour + weekly) usage bars; shows for 5s on startup |
| `launcher/` | SUPER + D | app launcher (replaces walker) |
| `clipboard/` | SUPER + C | clipboard history picker |
| `powermenu/` | SUPER + Escape | power menu |
| `panel/` | SUPER + S; waybar network/bluetooth/volume clicks open it at that section (`quickshell ipc call panel toggle <section>`) | searchable control panel: Overview, Connectivity, Volume, Displays, Power, Appearance, Wallpaper, AI Usage, GitHub, Ports |
| `osd/` | media keys | volume / mic / brightness on-screen display |
| `calendar/` | click waybar's clock | month calendar above the clock; ‹ › or h/l month, k/j year, t today |
| `keybinds/` | SUPER + Shift + K | searchable list of the live Hyprland binds (`hyprctl binds -j`) |
| `calc/` | SUPER + Alt + C / SUPER + = | `qalc` calculator; result updates as you type, Enter copies it |
| `recorder/` | SUPER + F10 / SUPER + Shift + R | screen recorder (`wf-recorder`, NVIDIA NVENC): pick a monitor or region, audio and countdown; a draggable pill with timer, stop and discard (⇄ moves it between screens; drop it on waybar to dock into `group/recorder`); the same key stops |

`common/` holds what they share: `Theme` (Nord Polar Night palette and the `s()` scale), `Popup` (a focusable panel toggled by a global shortcut; widgets override `open()`/`close()`), `Card`, `Toggle`, `ScrollTrack`, `Icon` (Lucide SVGs in `common/icons`) and `Paths.local()` for scripts next to a QML file. Every widget file imports it with `import "../common"`.

`panel/` is the control panel: `ui/` its shared components, `sections/` one page per sidebar entry, and `services/<name>/` the data each page reads (`*Service.qml` singletons and their scripts).

## Dependencies

- [Quickshell](https://quickshell.org) 0.3.0+ (Wayland shell framework)
- `python3`
- no extra deps for Claude — uses the OAuth token already in `~/.claude/.credentials.json`
- [JetBrainsMono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (falls back to monospace if missing)
- Hyprland (for the global keybind) — or any compositor with the GlobalShortcuts portal

> On NVIDIA + nixpkgs, Qt fails to init GL against the proprietary EGL driver; run quickshell with `QT_QUICK_BACKEND=software`.

## Setup

### 1. Install

Clone the repo and link the root `shell.qml` and every folder into the quickshell config dir (linked individually because widgets keep state files such as `network.json` in that dir):

```sh
git clone https://github.com/vamsikalagaturu/quickshell-widgets ~/quickshell-widgets
mkdir -p ~/.config/quickshell
ln -s ~/quickshell-widgets/shell.qml ~/.config/quickshell/shell.qml
for d in common usage launcher clipboard powermenu osd calendar keybinds calc recorder panel; do
  ln -s ~/quickshell-widgets/$d ~/.config/quickshell/$d
done
```

Test it:

```sh
QT_QUICK_BACKEND=software quickshell -p ~/.config/quickshell
```

### 2. Codex usage

`usage.py` calls `https://chatgpt.com/backend-api/codex/usage` directly with your Codex auth tokens. Put them in `~/.codex/auth.json` (your existing Codex login already has these):

```json
{ "tokens": { "access_token": "...", "account_id": "..." } }
```

Requires a ChatGPT Plus/Pro subscription that includes Codex.

### 3. Claude Code usage

`usage.py` queries `https://api.anthropic.com/api/oauth/usage` directly using the OAuth access token Claude Code already stores in `~/.claude/.credentials.json` (same token Claude Code uses). No extra setup needed — Claude Code refreshes the token on every run.

Requires a Claude.ai Pro/Max subscription. Responses are cached 5 min in `~/.cache/claude_usage.json` because the endpoint rate-limits aggressive polling; the cache is dropped early once a window's reset time has passed, so a rolled-over window never shows stale numbers.

Endpoint details (undocumented API, reverse-engineered): [gist.github.com/jtbr/4f99671d1cee06b44106456958caba8b](https://gist.github.com/jtbr/4f99671d1cee06b44106456958caba8b)

### 4. Autostart + keybind (Hyprland)

With Hyprland's Lua config, one line in `~/.config/hypr/lua/startup.lua`, inside the
`hl.on("hyprland.start", ...)` handler (Lua's replacement for `exec-once`), starts every widget:

```lua
hl.exec_cmd("env QT_QUICK_BACKEND=software quickshell -p " .. home .. "/.config/quickshell")
```

In `~/.config/hypr/lua/keybinds.lua`, bind each widget's global shortcut (`quickshell:toggle-<widget>`; the osd owns `quickshell:volume-*`, `mic-mute` and `brightness-*`), e.g.:

```lua
hl.bind(mainMod .. " + semicolon", hl.dsp.global("quickshell:toggle-usage"), desc("toggle usage widget"))
hl.bind(mainMod .. " + D", hl.dsp.global("quickshell:toggle-launcher"), desc("app launcher"))
```

Anything else (waybar, scripts) opens a widget with `hyprctl dispatch 'hl.dsp.global("quickshell:toggle-<widget>")'`.

The control panel registers `quickshell:toggle-panel`; bind it to a key of your choice.

Reload: `hyprctl reload`. Verify registration: `hyprctl globalshortcuts`.

## Notes

- Data is fetched on startup and every time you toggle the widget (**SUPER + ;**); `--fresh` bypasses the Codex 5-min cache in `~/.cache/codex_usage.json`.

## `panel/services/github/` — GitHub data (panel's GitHub section)

Unread notifications, review requests, your open pull requests (with check state), assigned issues and failed workflow runs, shown in the panel's GitHub section as four tiles (Reviews, My PRs, CI failing, Inbox) that pick the list below.

Excluded orgs persist to `~/.config/quickshell/github-excluded-orgs.json`; the panel has no editor for them yet.

Dependencies: [`gh`](https://cli.github.com/) (authenticated — `gh auth login`, plus `gh auth refresh -h github.com -s notifications -s repo` for notifications/private repos) and `jq`.

### Attribution

`Service.qml` and `github-fetch` are ported near-verbatim from [robzolkos/omarchy-github](https://github.com/robzolkos/omarchy-github) (MIT License, Copyright (c) 2026 Rob Zolkos) — a plugin for [Omarchy Quattro](https://github.com/basecamp/omarchy)'s Quickshell bar. That data layer had no Omarchy-specific coupling to begin with.

## `panel/services/ports/` — dev servers (panel's Ports section)

Every TCP socket you have in `LISTEN` state, one row per **process** rather than
per port, labelled with the git project it was started in.

Only sockets whose owning process the kernel reveals are listed, which is exactly
your own processes — the DNS resolver and the print spooler never show up. A Godot
editor holding two ports is one row; a pre-forking server's master and workers are
one row marked `+ workers`. A row bound past loopback is marked `exposed`.

The globe glyph appears only on rows that answered an HTTP `HEAD`, so a database or
debug port never sends you to a browser tab that spins forever. Each socket is asked
once, when it first appears, and the answer is dropped when that socket goes away.

Stopping is two separate decisions, and neither signal is aimed at a remembered pid.
Confirming sends `SIGTERM` via `ports-stop`, which first re-derives the pid, the
start time in `/proc/<pid>/stat` that a recycled pid cannot match, and the sockets
the row was built from — and refuses, saying why, if any of it moved. If the server
is still listening five seconds later the panel reopens to ask a second, separate
question before anything sends `SIGKILL`. Nothing escalates on its own.

The panel scans every 2s while open and every 30s while closed; the slow scan is
what keeps the five-second `SIGKILL` check honest if you closed the panel after
confirming a stop.

Dependencies: `ss` (iproute2), `jq`, `curl`, `wl-copy`, `xdg-open`.

### Attribution

The idea, `ports-scan`, `ports-stop` and the scanner in `PortsService.qml` come from
[rubenmeza/omarchy-ports](https://github.com/rubenmeza/omarchy-ports) (MIT License,
Copyright (c) 2026 Ruben Meza) — a plugin for [Omarchy
Quattro](https://github.com/basecamp/omarchy)'s Quickshell bar. The two bash helpers
are vendored unmodified apart from an attribution header: they are plain `ss`/`/proc`
scripts with no Omarchy coupling, and the pid-identity check in `ports-stop` is the
most careful part of the original. The scanner is a light port — the plugin
settings object became plain properties, the helper paths point here, and
`omarchy-launch-browser` became `xdg-open`, which is what the other widgets in this
repo open URLs with.
