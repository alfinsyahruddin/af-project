# macOS UI/UX

What differs on Mac. Materials, colors, typography, empty states and toasts are in [Apple UI/UX](../apple/ui-ux.md).

---

## 1. Window and Navigation

- Top level is a `NavigationSplitView` with a sidebar listing the `MainTab` cases (`#if os(macOS)` in `HomePage`). The detail holds one `NavigationStack`.
- Only the selected page exists, so a page restores what it shows from saved data.
- Account and admin destinations sit at the bottom of the sidebar (`.safeAreaInset(edge: .bottom)`).
- Set `.frame(minWidth:minHeight:)` on the root, `.defaultSize(...)` and `.windowResizability(.contentMinSize)`.
- A custom sidebar row is needed only when the accent color makes the default selection unreadable.

---

## 2. Menu Bar and Keyboard

- Every main action has a menu item with a shortcut, in `Components/AppMenuCommands.swift`. It sends an `AppCommand` through `AppCommandCenter`; the page on screen handles it with `.onAppCommand { ... }`.
- Remove menu groups the app does not use (for example `.newItem` in a one-window app).
- Support **Tab** between fields, **Return** for the main button (`.keyboardShortcut(.defaultAction)`) and **Escape** to cancel (`.cancelAction`).

---

## 3. Data Tables

- Use SwiftUI's `Table` instead of an iOS-style `List` for columnar data.
- Sort with `KeyPathComparator` or a `SortComparator`; sort when inputs change, not inside `body`.
- Allow column resizing and visibility (`TableColumnCustomization`).

---

## 4. Forms and Sheets

- Presentation detents do not apply: give sheets a size with `.frame(width:height:)`.
- Use `.formStyle(.grouped)` with Cancel and the default button bottom-right.
- Where a page draws custom button labels on its own background, set `.buttonStyle(.plain)` so macOS does not draw a push button around them.
- Automatically capitalize domain ticker symbols (e.g. `BBCA`, `AAPL`) on input.
