# iOS Foundations

What differs on iPhone and iPad. Shared rules are in [Apple Foundations](../apple/foundations.md); read that first.

---

## 1. Project

- An iOS-only app lives in `ios/`; with a macOS app too, it is one `app/` folder ([which folder](../apple/foundations.md#1-which-folder-and-guides)).
- Universal by default (`TARGETED_DEVICE_FAMILY = 1,2`). Ask before limiting to iPhone.
- Orientations: iPhone portrait and both landscapes; iPad all four.
- Generate the launch screen (`INFOPLIST_KEY_UILaunchScreen_Generation = YES`); no storyboards.
- Custom fonts go in `Resources/Fonts/` and are listed under `UIAppFonts` in `Info.plist`.

---

## 2. Scripts

iOS-only projects copy [`templates/apple/ios/`](../../templates/apple/ios/):

| Script | Does |
| :--- | :--- |
| `./run.sh` | Builds Debug, boots the simulator, installs and launches the app with its logs |
| `./test.sh` | Runs the tests on the simulator |

`SIMULATOR='<name>' ./run.sh` picks another device (`xcrun simctl list devices available`).

There is **no `release.sh`**: install on a device, or distribute, from Xcode. In a shared `app/`, `release.sh` builds the Mac app only.

---

## 3. Running on a Device

- Signing needs the user's development team. Do not invent or commit one without being asked.
- Set `BASE_URL` to an address the phone can reach; `localhost` is the phone itself.
