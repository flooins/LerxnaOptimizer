# LerxnaOptimizer
optimize ur pc

A Windows 10 / 11 optimizer that **asks you Y/N before every change** and only asks about things that actually apply to your PC.

[![Windows tests](../../actions/workflows/test.yml/badge.svg)](../../actions/workflows/test.yml)

## How to run

1. Download the latest **`LerxnaOptimizer-vX.Y.zip`** from [Releases](../../releases) and extract it (right-click > Extract All)
2. Double-click **`Run-LerxnaOptimizer.bat`** and click **Yes** when Windows asks for Administrator

Nervous? Double-click **`Preview-LerxnaOptimizer.bat`** instead. It goes through everything the same way, but only **shows** every registry value, service and task it would change (with the current value next to it) and changes nothing. A copy of the preview is saved as a text file.

Other ways that also work:
- Right-click `LerxnaOptimizer.ps1` > **Run with PowerShell**
- From any PowerShell window:

```powershell
powershell -ExecutionPolicy Bypass -File .\LerxnaOptimizer.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File .\LerxnaOptimizer.ps1 -Preview
```

## Works on

| | |
|---|---|
| Windows 11 / Windows 10 (Home, Pro, Education, Enterprise, LTSC) | Fully supported |
| Windows 8.1 | Best effort - needs Windows Management Framework 5.1 installed (Win10/11-only options are hidden) |
| Windows Server 2016+ | Works; options that don't exist there (Store apps, Xbox) are hidden |
| Intel, AMD and ARM64 PCs, laptops and desktops, VMs | Supported |
| Windows 7 / 8 | Not supported - shows a message and exits |

It takes care of the usual problems by itself:
- Not run as admin: asks for Administrator rights and relaunches
- Opened in PowerShell 7 or 32-bit PowerShell: relaunches in 64-bit Windows PowerShell 5.1 (32-bit would save settings to the wrong place)
- Script on a network drive: copies itself locally first (admin windows can't see mapped drives)
- Script blocking (execution policy): bypassed for this run only by the launcher
- Missing Windows features or broken WMI: falls back or skips that part instead of crashing; any error returns you to the menu
- Small console window: tables shrink to fit
- Window stays open at the end so you can read the summary

Won't run on PCs where IT has locked PowerShell down (Constrained Language Mode - it tells you so) or in Windows S mode (Windows blocks PowerShell entirely there).

## What it does

### 1. Scans your PC first
Windows version, laptop vs desktop, CPU, GPU, RAM, SSD/HDD, free space, uptime, installed game launchers and everything that starts with Windows. It then gives you tips (e.g. "you haven't restarted in 9 days", "6 startup apps are safe to turn off") and hides options that don't apply (no Win11 tweaks on Win10, no Ultimate Performance on laptops, no OneDrive question if you don't have it, etc).

### 2. Startup & background apps scanner
Lists **everything** that auto-starts:
- Startup apps (registry Run keys + Startup folders)
- Microsoft Store app startup tasks
- Third-party scheduled tasks that run at logon / updaters
- Third-party services set to Automatic

For each one it shows if it's **running right now and how much RAM it uses**, who made it, and advice: `SAFE TO DISABLE`, `YOUR CHOICE` or `KEEP` (antivirus, audio/touchpad drivers, anti-cheat...). Leftovers pointing to deleted files are flagged too.

You can go one by one (Y/N), type numbers (`1,3,5-7`), or turn off everything marked safe. It can close the app right away too. It also shows what's using your RAM right now and lets you close those apps.

Startup items are turned off **the same way Task Manager does it** (nothing is deleted), so they show as "Disabled" in Task Manager and can be turned back on from the scanner or the Undo menu. Services are set to Manual, not Disabled.

### 3. 40+ tweaks in 9 categories
| Category | Examples |
|---|---|
| Fix problems found on your PC | Only shows up when something is broken: turns Windows Update, Microsoft Defender, UAC and essential services (audio, Wi-Fi, Bluetooth, printing) back on after other "debloat" tools turned them off |
| Performance | Automatic cleanup (Storage Sense), visual effects, High / Ultimate Performance plan, hibernation, Fast Startup, SysMain, search indexing, background apps, Delivery Optimization, faster shutdown, BSOD auto-restart |
| Gaming | Game Mode, Game Bar recording off, game/audio priority, HAGS, Memory Integrity off (optional), mouse acceleration off, Sticky Keys popup off, games on the fast GPU (hybrid-graphics laptops), optimizations for windowed games (Windows 11), Wi-Fi and USB power saving off while plugged in |
| Privacy & Telemetry | Telemetry + DiagTrack + telemetry tasks, cross-device features (optional), activity history, advertising ID, typing data, Cortana/Bing search, Recall/Copilot, location, error reporting, Edge background, Chrome/Brave background (optional) |
| Ads, Tips & Suggestions | Start/lock screen/Settings ads, auto-installed apps, Widgets/News |
| Appearance & Explorer | Dark mode, file extensions/hidden files, recent files, taskbar, classic right-click menu, "End task" on taskbar |
| Apps & Bloatware | Built-in app remover (only lists apps you have), Xbox apps, background updaters/telemetry, OneDrive |
| Windows Update | No forced restarts (plus active hours 8 AM - 2 AM), exclude drivers |
| Advanced | Block touch keyboard |

Three modes: **ask about everything**, **recommended** (auto-applies the safe ones, asks about the rest), or **express** (recommended only, no questions).

### 4. Junk cleanup & repair
Shows where your disk space went first, then: temp files, Windows Update cache, crash dumps, GPU shader caches, Recycle Bin, Delivery Optimization cache, DNS flush, DISM component cleanup, SFC/DISM repair. Shows how much space each one frees before asking.

### 5. Health checks
The PC report also checks:
- **Disk health**: SMART status, SSD wear and temperature for every drive, and whether TRIM is on for SSDs
- **GPU driver age**: warns if it's over a year old, or if no real driver is installed
- **RAM speed**: warns if your RAM runs slower than it's rated for (XMP / EXPO turned off in the BIOS)
- **Security**: antivirus and firewall on, virus definitions up to date, UAC on, last Windows update, pending restart
- **Is your Windows still supported?**: warns when your Windows version no longer gets security updates, and on Windows 10 shows what stands between your PC and Windows 11 (TPM, UEFI, Secure Boot, CPU)
- **Monitor refresh rate**: warns when a monitor runs slower than it can (for example 60 Hz on a 144 Hz screen)
- **CPU slowed down**: notes when heat or a power limit kept the processor below full speed
- **Games on a hard disk**: tells you when your Steam, Epic or Xbox games sit on a slow hard disk, whether an SSD has room for them, and how to move them
- **Devices with problems**: missing or broken drivers, in plain English
- **Game readiness**: Secure Boot and TPM (needed by some anti-cheats), Memory Integrity, missing page file
- **Laptop battery wear**
- **Crashes**: blue screens, hard freezes and hardware errors in the last 30 days
- **Damage from other tools**: Windows Update, Defender, UAC or essential services turned off
- **Tweaks Windows changed back** after an update

### 6. PC check-up (option 9)
- **Why is my PC slow right now?**: measures which programs use the CPU and disk for a few seconds and explains them in plain words (Defender scanning, Windows Update installing, Search indexing, RAM full...), and can close apps you pick (never Windows, antivirus, anti-cheat or driver programs). It also spots CPU throttling and too many overlays/recorders running at once
- **Why am I lagging?**: Wi-Fi or cable, signal strength, 2.4 vs 5 GHz, slow cable links, VPNs, background downloads, and (if you agree) a ping test that shows whether lag comes from your Wi-Fi/router or your internet
- **Fix games that won't start**: finds missing or outdated Visual C++ runtimes (the "MSVCP140.dll was not found" errors) and installs them
- **Why won't my PC sleep? / What woke it up?**: shows which apps or drivers keep the PC awake, what woke it recently, scheduled wake timers and which devices may wake it, and can stop a device you pick from waking the PC (undoable)
- **Crash and freeze report**: blue screens with what they usually mean, sudden shutdowns, GPU driver resets, hardware errors and the apps that crash most
- **Where did my disk space go?**: biggest folders, game libraries, Windows.old, hibernation file and largest programs, with advice, plus safe Windows.old removal
- **Update my apps**: updates the apps you pick with winget (Windows' built-in app updater)
- **Did Windows undo my tweaks?**: big Windows updates often change settings back; this shows which ones and lets you pick which to re-apply (tweaks that remove apps or need care are never re-applied automatically)
- **Before / after report**: startup items, boot time, RAM in use and free space compared with your first run

### 7. Safety
- **Preview mode** (`Preview-LerxnaOptimizer.bat`, `-Preview`, or option 8 in the menu): see every change before it happens
- **Every tweak can be undone on its own**. Before changing anything, the old value of every registry setting, service, scheduled task and power setting is saved. The Undo menu lists each tweak you applied, so you can undo all of them, pick some, or preview what undoing would do. The only things that can't be undone automatically (uninstalled apps, OneDrive, removing Windows.old) are labelled clearly; app updates and Visual C++ runtime installs are one-way too and say so before they run.
- Offers to create a **System Restore point** before anything changes
- Everything is logged to `C:\ProgramData\LerxnaOptimizer\`

## Testing
Every push runs on a real Windows machine (GitHub Actions, `windows-latest`):
1. Syntax check in Windows PowerShell 5.1 and PowerShell 7, plus PSScriptAnalyzer
2. A self-test that scans the PC and previews every tweak (`-SelfTest`)
3. A round trip that **applies every tweak, undoes it, and checks that every single setting is back to its original value** (`-SelfTest -RoundTrip`)

## Releases
To publish a release: **Actions > Release > Run workflow**, type the version (e.g. `v2.2`), and it tests the script, builds the zip and publishes it on the Releases page. Pushing a `v*` tag does the same.

**Code signing (optional):** some antivirus programs are suspicious of unsigned "optimizer" scripts. To sign releases, get a code signing certificate (for example an OV certificate from a certificate authority, or Microsoft's Azure Trusted Signing), export it as a .pfx, and add two repository secrets: `SIGNING_CERT_BASE64` (the .pfx encoded as base64) and `SIGNING_CERT_PASSWORD`. The release workflow then signs `LerxnaOptimizer.ps1` automatically. Without them, releases are simply unsigned.
