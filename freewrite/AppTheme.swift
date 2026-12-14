//
//  AppTheme.swift
//  freewrite
//
//  Background / text color themes for the writing view.
//

import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case light
    case lightGray
    case sepia
    case darkGray
    case black

    var id: String { rawValue }

    static let storageKey = "appTheme"

    /// Reads the saved theme, migrating the old light/dark setting.
    static func load() -> AppTheme {
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: storageKey), let theme = AppTheme(rawValue: raw) {
            return theme
        }
        return defaults.string(forKey: "colorScheme") == "dark" ? .black : .light
    }

    func save() {
        let defaults = UserDefaults.standard
        defaults.set(rawValue, forKey: AppTheme.storageKey)
        // Still written so the app-level light/dark appearance follows the theme.
        defaults.set(colorScheme == .light ? "light" : "dark", forKey: "colorScheme")
    }

    var displayName: String {
        switch self {
        case .light: return "Light"
        case .lightGray: return "Light Gray"
        case .sepia: return "Sepia"
        case .darkGray: return "Dark Gray"
        case .black: return "Black"
        }
    }

    var colorScheme: ColorScheme {
        switch self {
        case .light, .lightGray, .sepia: return .light
        case .darkGray, .black: return .dark
        }
    }

    /// Page background.
    var background: Color {
        switch self {
        case .light: return .white
        case .lightGray: return Color(red: 0.89, green: 0.89, blue: 0.89)
        case .sepia: return Color(red: 0.96, green: 0.92, blue: 0.84)
        case .darkGray: return Color(red: 0.16, green: 0.16, blue: 0.17)
        case .black: return .black
        }
    }

    /// Main writing text.
    var text: Color {
        switch self {
        case .light: return Color(red: 0.20, green: 0.20, blue: 0.20)
        case .lightGray: return Color(red: 0.15, green: 0.15, blue: 0.15)
        case .sepia: return Color(red: 0.33, green: 0.25, blue: 0.17)
        case .darkGray: return Color(red: 0.87, green: 0.87, blue: 0.87)
        case .black: return Color(red: 0.90, green: 0.90, blue: 0.90)
        }
    }

    /// Placeholder text ("Begin writing").
    var placeholder: Color {
        text.opacity(colorScheme == .light ? 0.4 : 0.45)
    }

    /// Bottom bar / sidebar controls at rest.
    var navText: Color {
        switch self {
        case .light: return .gray
        case .lightGray: return Color(red: 0.45, green: 0.45, blue: 0.45)
        case .sepia: return Color(red: 0.56, green: 0.47, blue: 0.37)
        case .darkGray: return Color(red: 0.58, green: 0.58, blue: 0.60)
        case .black: return Color.gray.opacity(0.8)
        }
    }

    /// Bottom bar / sidebar controls on hover.
    var navHover: Color {
        switch self {
        case .light, .lightGray: return .black
        case .sepia: return Color(red: 0.22, green: 0.15, blue: 0.08)
        case .darkGray, .black: return .white
        }
    }
}

/// Dropdown listing the themes with a color swatch for each.
struct ThemePickerView: View {
    let selected: AppTheme
    let onSelect: (AppTheme) -> Void

    @State private var hovered: AppTheme? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(AppTheme.allCases) { theme in
                Button(action: { onSelect(theme) }) {
                    HStack(spacing: 10) {
                        ZStack {
                            Circle().fill(theme.background)
                            Circle().strokeBorder(Color.gray.opacity(0.5), lineWidth: 1)
                            Text("A")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(theme.text)
                        }
                        .frame(width: 20, height: 20)

                        Text(theme.displayName)
                            .font(.system(size: 13))

                        Spacer(minLength: 8)

                        if theme == selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .semibold))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(hovered == theme ? Color.gray.opacity(0.12) : Color.clear)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    if hovering {
                        hovered = theme
                    } else if hovered == theme {
                        hovered = nil
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .frame(width: 180)
    }
}
