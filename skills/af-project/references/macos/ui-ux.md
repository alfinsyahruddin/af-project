# macOS UI/UX Design System & Desktop Best Practices

This guide establishes the visual design standards, Liquid Glass materials, corner radii hierarchy, typography, semantic colors, and desktop ergonomics for Apple-native macOS applications under the `af-project` standard.

---

## 1. Liquid Glass & Material Styling

macOS applications embrace Apple's translucent system materials and modern Liquid Glass aesthetics to create visual depth that harmonizes with the user's desktop wallpaper. The deployment target is macOS 26, so Liquid Glass APIs are used directly without `#available` fallbacks:

### 1.1 Material Containers
- Use `.background(.regularMaterial)` or `.background(.thinMaterial)` for content cards and panels.
- Avoid 100% opaque, flat color backgrounds on main canvas panels so desktop wallpaper tints bleed through subtly.
- Use interactive glass styling for clickable items:
  ```swift
  .buttonStyle(.glass)
  // or
  .glassEffect(.regular.interactive(), in: RoundedRectangle(cornerRadius: 12))
  ```

### 1.2 Corner Radii Hierarchy

To preserve visual rhythm across the application, strictly adhere to this scale:

| Radius | Usage | Examples |
| :--- | :--- | :--- |
| **`8pt`** | Inline status badges, small tag pills, micro indicators | `StatusBadge`, category tags |
| **`10pt - 14pt`** | Input fields, search bars, tooltips, tray containers | Text inputs, dropdowns, floating chart tooltips |
| **`16pt`** | Primary content cards, dashboard metric widgets | Stat cards, table cards, performance summary cards |
| **`18pt - 24pt`** | Major section containers, modal sheets, dialog windows | Form containers, settings sheets, import wizards |

### 1.3 Subtle Hairline Borders
Always apply subtle translucent borders rather than dark, solid outlines:

```swift
.overlay(
    RoundedRectangle(cornerRadius: 16)
        .stroke(Color.white.opacity(0.12), lineWidth: 1)
)
```

---

## 2. Semantic Color System

Colors convey immediate domain meaning and must adapt dynamically between macOS Light and Dark modes:

```text
┌─────────────────┬──────────────────────┬──────────────────────────────────┐
│ Semantic Role   │ Color                │ Application Usage                │
├─────────────────┼──────────────────────┼──────────────────────────────────┤
│ Profit / Gain   │ Color.green          │ Positive realized P&L, win rates │
│ Loss / Deficit  │ Color.red            │ Negative realized P&L, drawdowns │
│ Open / Neutral  │ Color.yellow/orange  │ Open positions, pending items    │
│ Label Primary   │ Color.primary        │ High-contrast headers, values    │
│ Label Muted     │ Color.secondary      │ Field labels, timestamps, units  │
└─────────────────┴──────────────────────┴──────────────────────────────────┘
```

> [!CAUTION]
> **No Hardcoded Hex Colors**: Never hardcode `#FFFFFF` or `UIColor`/`NSColor` primitives in views. Always utilize SwiftUI's adaptive semantic colors (`.primary`, `.secondary`, `.background`, `.accentColor`) to ensure seamless Light and Dark mode rendering.

---

## 3. Typography & Financial Stability

Financial figures and metrics require absolute visual stability during real-time updates and scrubbing:

### 3.1 Monospaced Digits
Always apply `.monospacedDigit()` to any text displaying numbers, quantities, prices, currency, or table data. This eliminates horizontal digit jitter when values change:

```swift
Text(FormatHelpers.currencySignedText(pnl))
    .monospacedDigit()
    .foregroundStyle(pnl >= 0 ? .green : .red)
```

### 3.2 Currency & Number Formatting (`FormatHelpers`)
All numeric presentation must be processed through dedicated helpers using the target locale (e.g. `id_ID` for Indonesian Rupiah or `en_US` for USD):

- `FormatHelpers.currencyText(Double)`: e.g. `Rp1.500.000`
- `FormatHelpers.currencySignedText(Double)`: e.g. `+Rp500.000` or `-Rp250.000`
- `FormatHelpers.priceText(Double)`: Up to 2 decimal places with localized grouping separators.
- `FormatHelpers.lotText(Int)`: Integer formatting with grouping separators.

### 3.3 Font Weights & Hierarchy
- Prefer `.bold()` over `.fontWeight(.bold)`.
- Avoid `.caption2` as it becomes illegible on high-resolution Retina displays. Prefer `.caption` with `.secondary` foreground styling.

---

## 4. Desktop Ergonomics & macOS Controls

### 4.1 Native Desktop Data Table (`Table`)
- Leverage SwiftUI's desktop-optimized `Table` view instead of wrapping iOS-style `List`:
- Implement multi-column sorting via `KeyPathComparator` or custom `SortComparator`.
- Allow column resizing and column visibility customization (`TableColumnCustomization`).
- Provide comfortable horizontal margins and row padding suitable for mouse and trackpad interactions.

### 4.2 Form Layouts & Keyboard Navigation
- Wrap order entry and configuration forms into clean horizontal rows with fixed label widths for vertical alignment.
- Support standard **Tab** key cycling through text fields and numeric inputs.
- Automatically capitalize domain ticker symbols (e.g. `BBCA`, `AAPL`) upon input.

### 4.3 Native Empty States
When a query, search filter, or data list returns zero results, always render Apple's native `ContentUnavailableView`:

```swift
ContentUnavailableView(
    "No Records Found",
    systemImage: "tray",
    description: Text("Try adjusting your date filter or search query.")
)
```

### 4.4 Contextual Presentation: Trays vs Sheets
- **Trays (`...Tray`, `.overlay(alignment: .bottom)`)**: Compact bottom-anchored panels for lightweight tasks (e.g., `ValidatePinTray`, quick price editor, date filter). Use these instead of popovers, and support dismissal with **Escape**.
- **Sheets (`...Sheet`, `.sheet`) & Alerts (`.alert`)**: Use for multi-step workflows, import wizards, or destructive confirmation dialogs (e.g., deleting a user profile).
