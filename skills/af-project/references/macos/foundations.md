# macOS Foundations

What differs on Mac. Shared rules are in [Apple Foundations](../apple/foundations.md); read that first.

---

## 1. Project

- A macOS-only app lives in `macos/`; with an iOS app too, it is one `app/` folder ([which folder](../apple/foundations.md#1-which-folder-and-guides)).
- Native macOS (`-destination 'platform=macOS'`). Never Mac Catalyst.
- App Sandbox and Hardened Runtime on; add only the entitlements the app uses.
- The Mac accent color and app icon are the `mac` entries of the asset catalog when a shared app needs them to differ from iOS.

---

## 2. Scripts

Copy from [`templates/apple/`](../../templates/apple/) and replace `<AppName>`. The project name, scheme, and app name must match.

| Script | Does |
| :--- | :--- |
| `./run.sh` | Builds Debug and launches the Mac app with logs in the terminal |
| `./test.sh` | Runs the Swift Testing suite on macOS (`DESTINATION` overrides) |
| `./release.sh` | Builds the Release Mac `.app` and moves it to `/Users/Shared/data/af-project/`, replacing the previous build of the same app |
