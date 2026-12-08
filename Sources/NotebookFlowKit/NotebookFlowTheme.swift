import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

/// Visual styling configuration applied to ``NotebookFlowView``.
///
/// Use ``basic`` for native system colors, pick one of the built-in presets (``ocean``, ``forest``, ``warm``),
/// or create a custom theme tailored to your brand:
///
/// ```swift
/// let brandTheme = NotebookFlowTheme(
///     accentColor: .indigo,
///     cornerRadius: 12,
///     spacing: 18
/// )
///
/// NotebookFlowView(fileName: "starter_flow", theme: brandTheme) { result in
///     print(result.answers)
/// }
/// ```
public struct NotebookFlowTheme: Equatable, Sendable {
    /// Background color filling the flow container. Defaults to the platform's primary window/system background.
    public let backgroundColor: Color

    /// Primary text color used for screen titles and unselected option labels.
    public let foregroundColor: Color

    /// Secondary text color used for subtitles, step counters, and unselected option icons.
    public let secondaryForegroundColor: Color

    /// Highlight color applied to primary buttons, progress bars, and selected option borders/icons.
    public let accentColor: Color

    /// Fill color for unselected option rows.
    public let optionBackgroundColor: Color

    /// Stroke color for unselected option row borders.
    public let optionBorderColor: Color

    /// Fill color for selected option rows.
    public let selectedOptionBackgroundColor: Color

    /// Text color for selected option rows.
    public let selectedOptionForegroundColor: Color

    /// Corner radius applied to option cards.
    public let cornerRadius: CGFloat

    /// Vertical spacing between major sections of a flow screen.
    public let spacing: CGFloat

    /// Creates a customized ``NotebookFlowTheme``.
    public init(
        backgroundColor: Color? = nil,
        foregroundColor: Color = Color.primary,
        secondaryForegroundColor: Color = Color.secondary,
        accentColor: Color = Color(red: 0, green: 0.48, blue: 1),
        optionBackgroundColor: Color? = nil,
        optionBorderColor: Color = Color.gray.opacity(0.2),
        selectedOptionBackgroundColor: Color = Color(red: 0, green: 0.48, blue: 1).opacity(0.12),
        selectedOptionForegroundColor: Color = Color.primary,
        cornerRadius: CGFloat = 8,
        spacing: CGFloat = 16
    ) {
        self.backgroundColor = backgroundColor ?? .notebookSystemBackground
        self.foregroundColor = foregroundColor
        self.secondaryForegroundColor = secondaryForegroundColor
        self.accentColor = accentColor
        self.optionBackgroundColor = optionBackgroundColor ?? .notebookSecondarySystemBackground
        self.optionBorderColor = optionBorderColor
        self.selectedOptionBackgroundColor = selectedOptionBackgroundColor
        self.selectedOptionForegroundColor = selectedOptionForegroundColor
        self.cornerRadius = cornerRadius
        self.spacing = spacing
    }

    /// Clean, system-adaptive default theme for iOS and macOS.
    public static let basic = NotebookFlowTheme()

    /// Crisp ocean-blue preset with rounded option cards.
    public static let ocean = NotebookFlowTheme(
        accentColor: Color(red: 0.02, green: 0.52, blue: 0.78),
        selectedOptionBackgroundColor: Color(red: 0.02, green: 0.52, blue: 0.78).opacity(0.14),
        cornerRadius: 12
    )

    /// Calm forest-green preset well-suited for wellness, learning, and habit apps.
    public static let forest = NotebookFlowTheme(
        accentColor: Color(red: 0.13, green: 0.58, blue: 0.36),
        selectedOptionBackgroundColor: Color(red: 0.13, green: 0.58, blue: 0.36).opacity(0.14),
        cornerRadius: 12
    )

    /// Warm terracotta preset with soft rounded corners.
    public static let warm = NotebookFlowTheme(
        accentColor: Color(red: 0.85, green: 0.38, blue: 0.16),
        selectedOptionBackgroundColor: Color(red: 0.85, green: 0.38, blue: 0.16).opacity(0.14),
        cornerRadius: 14
    )
}

private extension Color {
    static var notebookSystemBackground: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #elseif canImport(UIKit)
        Color(uiColor: .systemBackground)
        #else
        Color.white
        #endif
    }

    static var notebookSecondarySystemBackground: Color {
        #if os(macOS)
        Color(nsColor: .controlBackgroundColor)
        #elseif canImport(UIKit)
        Color(uiColor: .secondarySystemBackground)
        #else
        Color.gray.opacity(0.08)
        #endif
    }
}
