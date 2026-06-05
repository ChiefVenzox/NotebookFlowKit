import SwiftUI
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

public struct NotebookFlowTheme: Sendable {
    public let backgroundColor: Color
    public let foregroundColor: Color
    public let secondaryForegroundColor: Color
    public let accentColor: Color
    public let optionBackgroundColor: Color
    public let optionBorderColor: Color
    public let selectedOptionBackgroundColor: Color
    public let selectedOptionForegroundColor: Color
    public let cornerRadius: CGFloat
    public let spacing: CGFloat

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

    public static let basic = NotebookFlowTheme()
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
