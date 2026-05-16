# ExamClean

ExamClean is an open-source pre-exam cleanup tool for students taking secure digital exams with Bluebook or similar testing apps.

It helps students close apps and background services that can trigger notifications, overlays, VPN/proxy routing, game acceleration, screen recording, remote access, sync popups, or other exam-day interruptions.

![ExamClean icon](assets/examclean-icon.svg)

## Why This Exists

During secure digital exams, students are often expected to run only the testing app. A single notification, VPN helper, proxy service, browser process, chat app, game overlay, or background accelerator can create risk.

ExamClean is designed to be run **before** opening Bluebook. It scans, cleans, reports, and exits.

## Safety Boundary

ExamClean is not an exam-time monitor, notification interceptor, anti-cheat bypass, or replacement for official testing guidance.

Use it before the exam, close it, then open Bluebook manually.

## Features

- Graphical local UI launched from `ExamClean.command`
- Scan for risky apps and helper processes
- Clean all matched risky apps and background processes
- Clean only VPN/proxy items
- Stop known VPN/proxy/game accelerator helpers
- Turn off macOS HTTP, HTTPS, and SOCKS proxy settings
- Save local reports to `~/Documents/ExamClean Reports`
- CLI mode for advanced users

## Covered Examples

ExamClean currently detects common categories such as:

- Messaging/social: WeChat, QQ, Discord, Telegram, Douyin, TikTok
- Browsers: Chrome, Safari, Firefox, Arc
- VPN/proxy tools: Clash Verge, ClashX, Surge, Tailscale, WireGuard, Tunnelblick, OpenVPN, GlobalProtect, Cloudflare WARP, Proton VPN, NordVPN, ExpressVPN, Mullvad, sing-box, v2ray/Xray
- Game accelerators: UU Booster, LeiGod, QiYou, XunYou, GoLink, GearUP, Biubiu
- Recording/remote tools: OBS, Loom, ScreenFlow, TeamViewer, AnyDesk
- Game/productivity helpers: Steam, Dropbox, OneDrive, Google Drive, Notion, Grammarly, Raycast, Alfred, ChatGPT

## Download

### Option 1: Download ZIP

1. Click the green `Code` button on GitHub.
2. Click `Download ZIP`.
3. Unzip the folder.
4. Double-click `ExamClean.command`.

macOS may warn that the file is from the internet. If needed, right-click `ExamClean.command`, choose `Open`, then confirm.

### Option 2: Clone

```bash
git clone https://github.com/YOUR-USERNAME/examclean.git
cd examclean
./ExamClean.command
```

Replace `YOUR-USERNAME` with the repository owner.

## Use

Double-click:

```text
ExamClean.command
```

The local UI opens in your browser at `127.0.0.1`.

Buttons:

- `Scan`: find risky apps/processes.
- `Clean All`: close matched apps, stop matched background processes, and turn off system proxies.
- `VPN Only`: clean only VPN/proxy/accelerator items.
- `Reports`: open saved reports.

Before starting the exam:

1. Run ExamClean.
2. Click `Clean All`.
3. Confirm the status is clean.
4. Turn on Do Not Disturb / Focus.
5. Close ExamClean and the browser tab.
6. Open Bluebook manually.

## Terminal Usage

```bash
bin/examclean
```

Clean all matched risky items:

```bash
bin/examclean --clean
```

Only clean VPN/proxy items:

```bash
bin/examclean --clean-vpn
```

Skip report output:

```bash
bin/examclean --no-report
```

## Reports

Reports are saved locally:

```text
~/Documents/ExamClean Reports
```

Reports are for the student’s own review. They are not official proof of compliance.

## Requirements

- macOS
- Python 3, included with modern macOS developer environments
- zsh

Some privileged VPN/proxy helpers may require administrator permission to stop.

## Development

Run the local UI:

```bash
python3 ui/server.py .
```

Run syntax checks:

```bash
zsh -n ExamClean.command
zsh -n Install.command
zsh -n bin/examclean
zsh -n lib/examclean-core.zsh
python3 -m py_compile ui/server.py
```

## Roadmap

- Native signed macOS app
- Bundle identifier based detection
- Better Focus mode guidance
- Health checks for memory, disk, battery, network, and pending updates
- Windows support
- Release ZIP / DMG packaging

## License

MIT. See [LICENSE](LICENSE).
