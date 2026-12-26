# Artix Mobile Launcher — Native iOS Edition

A **100% standalone, native iOS application (`.ipa`)** inspired by **Artix Game Launcher** and **AQW Pocket** (`anthony-hyo/aqw-mobile`), built on **ActionScript 3 + HARMAN AIR 51.3 (`ipa-test-interpreter`)**.

- **No URL, no Safari tab, no local PC server, no jailbreak, no JIT required.**
- Runs anywhere on your iPhone or iPad over Wi-Fi or 4G/5G cellular data.
- Connects **directly** to official Artix Entertainment servers (zero third-party proxy, zero bytecode patching).

---

## Supported Games

| Game | Engine on iOS | Capabilities |
| :--- | :--- | :--- |
| **AdventureQuest Worlds (AQW)** | **Native AS3 (AVM2)** | Official live `api/data/gameversion` client, direct SmartFoxServer TCP, 360° analog joystick, slow-walk, edge dash, skill pads (1–6), shortcut bar, Hide Other Players FPS boost, iOS chat keyboard helper. |
| **AQW PTR / Test** | **Native AS3 (AVM2)** | Official `Loader_Spider.swf` endpoint from Artix Game Launcher. |
| **EpicDuel** | **Native AS3 (AVM2)** | Official `omegaLoader14.swf` native AS3 runtime. |
| **OverSoul** | **Native AS3 (AVM2)** | Official 60 FPS `OSGame0_9_4g.swf` native AS3 runtime. |
| **IdleQuest** | **Embedded Native WebView** | Native iOS `WKWebView` (`StageWebView`) with Launcher Hub bar. |
| **AdventureQuest 3D** | **Native iOS App Handoff** | Launches the official AQ3D iOS app via `aq3d://` (or App Store). |
| **DragonFable / AQ Classic / MechQuest** | **Desktop AS2 Archive** | Built on legacy ActionScript 2 (AVM1). HARMAN AIR on iOS executes AVM2/AS3 natively; use the Desktop AIR build or Ruffle Desktop for AS2 titles. |

---

## Features Built for iPhone & iPad

- **Native Launcher Hub**: Dark obsidian & Artix crimson/gold dashboard with live AQW server/version detection, quick-launch hero banner, and built-in cache clearing.
- **Multi-Touch 360° Virtual Analog Joystick**: Tracks its own `touchPointID` so you can move smoothly with your left thumb while tapping skills with your right thumb. Includes optional **Slow Walk** and **Edge-Push Dash**.
- **Tactile Skill Pads (1–6)**: Switch between **Classic** square buttons and **Infinity** circular rune rings.
- **Quick Shortcut Strip**: One-tap `TAB` (target next), `REST`, `INV`, `QUEST`, `MAP`, and `CHAT` (summons native iOS keyboard directly into AQW's chat box).
- **Drag-and-Drop HUD Layout Editor**: Tap the floating **ARTIX** pill → **Controls → Edit HUD Layout** to drag, snap-to-grid, and resize (`−` / `+`) every control. Saved persistently on device.
- **Performance Controls**: `24 / 30 / 60 FPS`, `Low / Med / High` render quality, `Fit / Fill` viewport scaling, **Hide Other Players** (huge FPS boost in Yulgar & Ultra Boss rooms on iPhone XR), live FPS counter, and runtime debug log viewer.

---

## How to Build & Install the `.ipa` on Your iPhone (No Mac Required!)

### Step 1: Build the `.ipa` in the Cloud (Free via GitHub Actions)
1. Push this folder to a GitHub repository (public or private).
2. Open the **Actions** tab on GitHub and run **Build Native iOS IPA & Desktop Launcher** (it also runs automatically on every push to `main`).
3. Download the **`ArtixMobileLauncher-iOS-IPA`** artifact (~2 minutes) and unzip `ArtixMobileLauncher-iOS-v1.0.0.ipa`.

### Step 2: Sideload onto Your iPhone / iPad (Windows or Mac)
1. Install **[Sideloadly](https://sideloadly.io/)** (or **AltStore** / **SideStore**) on your PC.
2. Connect your iPhone via USB, unlock it, and tap **Trust**.
3. Drag `ArtixMobileLauncher-iOS-v1.0.0.ipa` into Sideloadly, enter your Apple ID, and click **Start**.
4. On your iPhone:
   - Go to **Settings → General → VPN & Device Management** and **Trust** your Apple ID profile.
   - On iOS 16+, enable **Settings → Privacy & Security → Developer Mode** and restart once.
5. Launch **Artix Launcher** straight from your iPhone Home Screen!

> **Note:** Free Apple IDs require re-signing every 7 days (Sideloadly Wi-Fi auto-refresh or SideStore can renew automatically over Wi-Fi).

---

## Project Structure

```text
Artix-Launcher-iOS/
├── ArtixLauncher-app.xml            # HARMAN AIR 51.3 iOS + Desktop app descriptor
├── adt.cfg                          # PackageValidation=disable for Sideloadly/AltStore re-signing
├── assets/icons/                    # 25 generated PNG app icons (16px through 1024px)
├── src/
│   ├── ArtixLauncher.as             # Main document class & lifecycle controller
│   ├── config/
│   │   ├── GameCatalog.as           # Artix games registry & official endpoints
│   │   ├── GameEntry.as             # Game metadata model
│   │   └── SettingsStore.as         # SharedObject persistent preferences & HUD layouts
│   ├── runtime/
│   │   ├── GameHost.as              # Native live SWF loader (loadBytes + allowCodeImport) & StageWebView
│   │   └── AQWBridge.as             # Zero-patch safe runtime hooks for AQW movement, skills, chat & FPS boost
│   ├── ui/
│   │   ├── Theme.as                 # Obsidian & Artix crimson/gold vector UI system
│   │   ├── LauncherHub.as           # Native multi-game launcher hub UI + loading/error modals
│   │   ├── TouchHUD.as              # In-game HUD + drag-and-drop snap-to-grid Layout Editor
│   │   ├── VirtualJoystick.as       # Multi-touch 360° analog joystick
│   │   ├── SkillOverlay.as          # Classic & Infinity multi-touch skill pad cluster (1–6)
│   │   ├── ShortcutBar.as           # Quick action bar (TAB, REST, INV, QUEST, MAP, CHAT)
│   │   ├── ControlDrawer.as         # 4-tab slide-over control center (Launcher, Controls, Display, Debug)
│   │   ├── WebViewBar.as            # Native navigation bar for embedded WebView titles
│   │   └── ToastOverlay.as          # Floating toast notifications
│   └── util/
│       └── Logger.as                # Ring-buffer + Documents log file diagnostics
├── scripts/
│   ├── generate-icons.mjs           # Zero-dependency 1024px icon renderer & resizer
│   ├── build-ipa.py                 # Automated macOS/CI arm64 IPA packager
│   ├── build-desktop.ps1            # Windows AIR local compiler & desktop bundler
│   └── verify-project.mjs           # Static AS3, XML, icon, and workflow verifier
└── .github/workflows/
    └── build-ios-ipa.yml            # GitHub Actions CI for iOS IPA + Windows Preview
```

> **Disclaimer:** This is an unofficial, open-source community launcher and is not affiliated with or endorsed by Artix Entertainment, LLC. All game assets and trademarks belong to Artix Entertainment, LLC.
