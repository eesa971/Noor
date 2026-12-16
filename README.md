# Noor

SwiftUI iPhone app: prayer times, Quran, tasbeeh, Qibla — Liquid Glass UI (iOS 26) with a material fallback on iOS 17–25.

## Build without a Mac
1. Create a GitHub repo and push this folder to it.
2. Open the repo > Actions > "Build Noor IPA" > Run workflow (it also runs on every push).
3. When it finishes, download the `Noor-ipa` artifact and unzip it to get `Noor.ipa`.
4. On Windows: install iTunes (Apple's version) + Sideloadly, plug in your iPhone, sign in with your free Apple ID, drag in `Noor.ipa`, press Start.
5. On the iPhone: Settings > General > VPN & Device Management > trust your Apple ID. Re-sign every 7 days (free Apple ID limit).

## Your own mosque image
Put a PNG named `mosque.png` (transparent background works best) in the `Noor/` folder. It replaces the placeholder on the Times screen.

## Notes
- Quran text comes from api.alquran.cloud the first time you open each surah and is cached for offline use.
- Prayer times use the Adhan library (UAE method by default; change in the gear menu).
- Adhan notifications are local notifications scheduled 12 days ahead; they refresh whenever you open the app.

## Live Activity & Dynamic Island
- The app starts a prayer countdown Live Activity when you open it (iOS only lets apps start one in the foreground) and refreshes it when the next prayer changes.
- Toggle it in Noor's settings (gear) or in iOS Settings > Noor > Live Activities.
- Dynamic Island exists on iPhone 14 Pro and newer (so iPhone 15 and 16). iPhone 13 shows it on the Lock Screen only.
- Without a paid developer account the activity can't be updated in the background, so after a prayer time passes it shows "Time for X" until you open Noor again.

## Quran audio
- Open any surah and tap Listen, or tap a verse to play from there. Playback continues in the background and has Lock Screen controls.
- Audio streams verse by verse from the Al Quran Cloud CDN (needs internet). Pick a reciter from the menu in the surah header.

## App icon (Liquid Glass)
`Noor/AppIcon.icon` is an Apple Icon Composer file (layered SVGs + icon.json). Xcode 26 compiles it, so on iOS 26 the icon gets real Liquid Glass depth, highlights and light/dark/tinted looks. Older iOS versions get an automatically flattened version.
To change the colours or shapes, edit the SVGs in `Noor/AppIcon.icon/Assets/` or the background colour in `icon.json`.
