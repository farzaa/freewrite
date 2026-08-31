import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: EntryStore
    @Binding var selectedEntryId: UUID?
    var isDark: Bool
    var onSelect: (HumanEntry) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(store.entries) { entry in
                    Button {
                        selectedEntryId = entry.id
                        onSelect(entry)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.previewText.isEmpty ? "Empty entry" : entry.previewText)
                                .font(.system(size: 15))
                                .foregroundColor(entry.previewText.isEmpty ? .gray : .primary)
                                .lineLimit(1)
                            Text(entry.date)
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 2)
                    }
                    .listRowBackground(
                        entry.id == selectedEntryId
                            ? Color.gray.opacity(0.15)
                            : Color.clear
                    )
                    .swipeActions {
                        Button(role: .destructive) {
                            deleteEntry(entry)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                        ShareLink(item: store.loadText(entry: entry)) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                        .tint(.blue)
                    }
                }
            }
            .listStyle(.plain)
            .navigationTitle("History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .preferredColorScheme(isDark ? .dark : .light)
    }

    private func deleteEntry(_ entry: HumanEntry) {
        let wasSelected = entry.id == selectedEntryId
        store.delete(entry: entry)
        if wasSelected {
            if let next = store.entries.first {
                selectedEntryId = next.id
                onSelect(next)
            } else {
                let fresh = store.createNewEntry()
                selectedEntryId = fresh.id
                onSelect(fresh)
            }
        }
    }
}
