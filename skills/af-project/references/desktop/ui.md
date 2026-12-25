# Desktop UI & Component Guide

Window layout, design tokens, GPUI Kit components, keyboard navigation, modals, and feedback for native desktop applications. View code patterns are in [Code Patterns](code-patterns.md#3-gpui-view--component-patterns); threading rules are in [Foundations](foundations.md#3-concurrency-model--ui-responsiveness).

---

## 1. Window Management & Workspace Layout

Desktop applications run in one responsive native window. A typical data-dense workspace:

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│ 60px App Header & Platform Window Chrome                                    │
│ [Traffic Lights / Menu]  [Title / Context / Status]  [Global Modals & Theme]│
├───────────────────┬───────────────────────────────┬─────────────────────────┤
│ Left Column (32%) │ Center Column (36%)           │ Right Column (32%)      │
│                   │                               │                         │
│ • Primary lists   │ • Main visualization          │ • Charts                │
│ • Summary         │ • Command & form entry        │ • Activity feed         │
│                   │                               │                         │
│ (Scrollable area) │ (Scrollable view + fit form)  │ (Fixed chart + scroll)  │
└───────────────────┴───────────────────────────────┴─────────────────────────┘
```

Adapt the column count to the product; the rules below apply to any layout.

### Window Dimension Rules
- **Default size**: 1440 × 900 logical pixels.
- **Minimum bounds**: clamp the window (e.g. 1100 × 720). If the primary display is smaller, clamp to its work area.
- **Restore**: reopen centered on the primary display using the saved size. Never restore raw coordinates across displays.
- **Proportional resizing**: column dividers are draggable; persist the proportions.
- **Scroll boundaries**: forms fit their content without internal scrolling; tables and lists fill the remaining height with explicit vertical scrollbars.

### Platform Chrome Integration
- **macOS**: base `WindowOptions` on `gpui_kit::component::TitleBar::window_options()` (transparent OS titlebar; never `titlebar: None`, which drops the close, minimize and resize abilities). Render the 60px header inside GPUI Kit's `TitleBar` component to keep the native traffic lights, window dragging, and double-click zoom.
- **Windows & Linux**: keep native window borders and decorations. Provide a **Menu** button or menu bar for system actions, editing, and quit.

---

## 2. Design System: Themes, Colors & Typography

Desktop apps support high-contrast dark and light themes.

### Palette Tokens

| Semantic Token | Dark Theme | Light Theme | Usage |
| :--- | :--- | :--- | :--- |
| `background` | `#0B0F19` (Deep Navy) | `#F8FAFC` (Cool Off-White) | Root window canvas |
| `surface` | `#121826` (Navy Card) | `#FFFFFF` (Pure White) | Panels, cards, modal dialogs |
| `surface_hover` | `#1E293B` | `#F1F5F9` | Hovered rows and buttons |
| `border` | `#1F2937` | `#E2E8F0` | Pane dividers, card borders |
| `text_primary` | `#F9FAFB` | `#0F172A` | Headings, numbers, critical data |
| `text_muted` | `#94A3B8` | `#64748B` | Secondary labels, timestamps, units |
| `accent` | `#FFC700` (Amber Gold) | `#D97706` | Primary emphasis, selection highlights |
| `success` | `#32D02F` (Vibrant Green) | `#16A34A` | Positive values, connected state |
| `danger` | `#FF4F4F` (Vibrant Red) | `#DC2626` | Negative values, destructive actions, errors |

These are the defaults; a product may set its own brand values for the same tokens.

### Typography
1. **Numbers and tables**: tabular or monospaced figures (e.g. *IBM Plex Mono* or the system monospace) so live values do not jitter.
2. **Labels and headings**: a clean proportional font (e.g. *Inter*).
3. **Number formatting**: localized digit grouping for large values (e.g. `10.000` or `100,000,000`).

---

## 3. GPUI Kit Components & Interactive Controls

### Segmented Controls
For mutually exclusive modes or ranges (e.g. 1m / 5m / 30m):
- A shared background pill moves between options with spring motion.
- With **Reduced Motion** active, skip the spring and jump immediately.

### Action Buttons
- Color by intent: **accent** for the primary action, **success** for confirming a positive action, **danger** for destructive ones.
- Disabled buttons are visibly distinct (reduced opacity, cursor) and never fire.

### Custom Canvas Elements
- Draw charts and other custom graphics with GPUI's `canvas()` element (`window.paint_quad` / `window.paint_path`).
- Fit data automatically with vertical padding.
- When a reference value matters, draw its line and split area fills where the series crosses it (success above, danger below).
- With no data, show a centered placeholder (e.g. `Waiting for data…`), not an empty grid.

---

## 4. View Reactivity

1. **Keep in-progress input**: background updates never overwrite a field being edited; form inputs hold local state until committed.
2. **No workers from redraws**: a redraw from `cx.notify()` only rebuilds the render tree; it never spawns timers or reconnects channels.
3. **No heavy work in `render()`**: read `Arc` projections; sort and aggregate in the controller.

---

## 5. Keyboard Navigation & Shortcuts

Every primary workflow must work without a mouse.

| Shortcut (macOS / Windows & Linux) | Scope | Action |
| :--- | :--- | :--- |
| `Cmd+Q` / `Ctrl+Q` | Global | Flush pending saves and quit |
| `Cmd+W` / `Ctrl+W` | Global | Close the window |
| `Cmd+,` / `Ctrl+,` | Global | Open settings |
| `Cmd+N` / `Ctrl+N` | Workspace | Focus the primary input |
| `Cmd+Enter` / `Ctrl+Enter` | Form / Modal | Submit the form or confirm the modal |
| `Enter` | Active input | Submit the current field |
| `Escape` | Modal / Dialog | Dismiss, or cancel an inline edit |
| `Tab` / `Shift+Tab` | Controls | Move focus forward and backward |

Never reassign a platform-standard shortcut to a product action.

### Declarative Keybindings

GPUI's `secondary` modifier is `Cmd` on macOS and `Ctrl` elsewhere, so bind each shortcut once:

```rust
use gpui_kit::{App, KeyBinding, actions};

actions!(
    workspace,
    [SubmitForm, CancelAction, FocusInput, OpenSettings]
);

pub fn register_keybindings(cx: &mut App) {
    cx.bind_keys([
        KeyBinding::new("enter", SubmitForm, Some("Form")),
        KeyBinding::new("secondary-enter", SubmitForm, None),
        KeyBinding::new("escape", CancelAction, None),
        KeyBinding::new("secondary-n", FocusInput, None),
        KeyBinding::new("secondary-,", OpenSettings, None),
    ]);
}
```

---

## 6. Modal Dialogs & Overlays

Modals are for configuration, inspection, and confirmation.

- **Backdrop**: 64% black (`rgba(0, 0, 0, 0.64)`).
- **Dismissal**: `Escape` or a backdrop click closes the modal, except while a destructive confirmation is pending.
- **Animation**: fade-and-slide in; close immediately.
- **Live updates**: an open inspection dialog stays mounted and reflects background state changes.

---

## 7. Feedback & Notifications

### Toast Levels

| Level | Visual Style | Trigger |
| :--- | :--- | :--- |
| **Success** | Green accent, check icon | An explicit user command completed (e.g. export, save) |
| **Update** | Neutral grey, info icon | Informational milestone |
| **Attention** | Amber accent, warning icon | Soft validation failure or non-critical state |
| **Error** | Red accent, alert icon | Command rejection, network or I/O failure |

### Suppression Rules
> [!IMPORTANT]
> - **Quiet background activity**: automated or periodic background work never spawns toasts.
> - **Routine events update in place**: expected data changes refresh tables and charts silently.
> - **Persistent save warnings**: a failed background save shows a persistent status banner with **Retry save**, not a short-lived toast.
> - **Safe quit**: with unwritten changes, confirm with **Retry Save**, **Quit Without Saving**, or **Cancel**.
