import Foundation

/// Reusable number, currency, and date formatting utilities for macOS
nonisolated public enum FormatHelpers {
    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.locale = Locale(identifier: "id_ID")
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    private static let decimalFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "id_ID")
        formatter.maximumFractionDigits = 2
        return formatter
    }()

    private static let integerFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "id_ID")
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    /// Formats currency with target locale (e.g. Rp1.500.000)
    public static func currencyText(_ value: Double) -> String {
        return currencyFormatter.string(from: NSNumber(value: value)) ?? "\(Int(value))"
    }

    /// Formats signed currency with explicit plus/minus (e.g. +Rp500.000 or -Rp250.000)
    public static func currencySignedText(_ value: Double) -> String {
        let formatted = currencyText(abs(value))
        if value > 0 {
            return "+\(formatted)"
        } else if value < 0 {
            return "-\(formatted)"
        } else {
            return formatted
        }
    }

    /// Formats decimal prices up to 2 decimal places with localized grouping
    public static func priceText(_ value: Double) -> String {
        return decimalFormatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
    }

    /// Formats integer quantities with localized grouping
    public static func lotText(_ value: Int) -> String {
        return integerFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }
}
