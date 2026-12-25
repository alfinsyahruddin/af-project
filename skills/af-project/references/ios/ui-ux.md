# iOS UI/UX

What differs on iPhone and iPad. Materials, colors, typography, empty states and toasts are in [Apple UI/UX](../apple/ui-ux.md).

---

## 1. Navigation

- Top level is a `TabView` with a `Tab` per `MainTab` case (`#if os(iOS)` in `HomePage`; the Mac uses a sidebar).
- Each tab owns a `NavigationStack` with its own `[HomeRoute]` path.
- Account and admin destinations are toolbar buttons (`.topBarLeading`, `.primaryAction`), not extra tabs.
- Titles use `.toolbarTitleDisplayMode(.inline)` unless the page calls for a large title.

---

## 2. Sheets and Forms

- A form sheet is a `NavigationStack` with an inline title, a cancel button (`.cancellationAction`) and its main button in `.safeAreaBar(edge: .bottom)`.
- Give short forms detents and a drag indicator: `.presentationDetents([.height(...), .large])`, `.presentationDragIndicator(.visible)`.
- Use `.scrollDismissesKeyboard(.interactively)`.
- Keep edits in local state and apply them when the user confirms; dismissing changes nothing.
- A sheet that can show an error adds `.toastHost()`.

---

## 3. Keyboard and Input

- Set the keyboard and capitalization with the wrappers in `Extension+View+TextInput.swift` (`numberPadKeyboard()`, `emailKeyboard()`, `noAutocapitalization()`, `allCharactersCapitalization()`), so shared pages compile on Mac.
- Email fields turn off auto-capitalization.
- iPad with a keyboard gets the menu commands' shortcuts from the same `AppMenuCommands` as the Mac.

---

## 4. Layout

- Support Dynamic Type; prefer system text styles. A brand font goes through one `Font` extension in `Extensions/`, and the Mac may keep the system font.
- Lay out for any width (iPad split view): cap readable content (for example `.frame(maxWidth: 720)`) instead of fixing sizes per device.
- Do not rely on hover. Touch targets are at least 44×44 pt.
