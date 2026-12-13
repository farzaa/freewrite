//
//  FontPickerView.swift
//  freewrite
//
//  Dropdown font picker listing every font family installed on the Mac,
//  with the ability to star up to 4 favorites that appear in the bottom bar.
//

import SwiftUI
import AppKit

enum FontLibrary {
    static let maxFavorites = 4
    static let defaultFavorites = ["Lato", "Arial", "Times New Roman"]

    /// All user-visible font families installed on this Mac, alphabetically.
    static func allFamilies() -> [String] {
        NSFontManager.shared.availableFontFamilies
            .filter { !$0.hasPrefix(".") }
            .sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    /// The font name of the regular face of a family (what the editor uses).
    static func fontName(forFamily family: String) -> String {
        let manager = NSFontManager.shared
        if let font = manager.font(withFamily: family, traits: [], weight: 5, size: 12) {
            return font.fontName
        }
        if let firstMember = manager.availableMembers(ofFontFamily: family)?.first,
           let name = firstMember.first as? String {
            return name
        }
        return family
    }

    /// The family a font name belongs to (e.g. "Lato-Regular" -> "Lato").
    static func familyName(forFontName name: String) -> String {
        NSFont(name: name, size: 12)?.familyName ?? name
    }

    static func decodeFavorites(_ raw: String) -> [String] {
        raw.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
    }

    static func encodeFavorites(_ favorites: [String]) -> String {
        favorites.joined(separator: "\n")
    }
}

struct FontPickerView: View {
    let families: [String]
    let selectedFamily: String
    let favorites: [String]
    let onSelect: (String) -> Void
    let onToggleFavorite: (String) -> Void

    @State private var searchText = ""
    @State private var hoveredFamily: String? = nil

    private var filteredFamilies: [String] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return families }
        return families.filter { $0.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField("Search fonts", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .padding(.horizontal, 10)
                .padding(.top, 10)
                .padding(.bottom, 6)

            Text("Click a font to use it. Star up to \(FontLibrary.maxFavorites) favorites for the bottom bar (\(favorites.count)/\(FontLibrary.maxFavorites)).")
                .font(.system(size: 11))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 10)
                .padding(.bottom, 8)

            Divider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(filteredFamilies, id: \.self) { family in
                        row(for: family)
                    }

                    if filteredFamilies.isEmpty {
                        Text("No fonts match \"\(searchText)\"")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                            .padding(10)
                    }
                }
            }
            .frame(height: 360)
        }
        .frame(width: 300)
    }

    @ViewBuilder
    private func row(for family: String) -> some View {
        let isFavorite = favorites.contains(family)
        let canToggleFavorite = isFavorite || favorites.count < FontLibrary.maxFavorites

        HStack(spacing: 8) {
            Button(action: { onSelect(family) }) {
                HStack(spacing: 6) {
                    Text(family)
                        .font(.custom(FontLibrary.fontName(forFamily: family), size: 14))
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 4)
                    if family == selectedFamily {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .semibold))
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: { onToggleFavorite(family) }) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .font(.system(size: 12))
                    .foregroundColor(isFavorite ? .orange : .secondary)
            }
            .buttonStyle(.plain)
            .disabled(!canToggleFavorite)
            .opacity(canToggleFavorite ? 1 : 0.3)
            .help(isFavorite
                  ? "Remove from favorites"
                  : (canToggleFavorite ? "Add to favorites" : "You already have \(FontLibrary.maxFavorites) favorites"))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(hoveredFamily == family ? Color.gray.opacity(0.12) : Color.clear)
        .onHover { hovering in
            if hovering {
                hoveredFamily = family
            } else if hoveredFamily == family {
                hoveredFamily = nil
            }
        }
    }
}
