import Foundation
import SwiftUI

struct NotesTabView: View {
    @ObservedObject var store: NotesStore

    var body: some View {
        VStack(spacing: 6) {
            InputField(placeholder: "Escribe una nota y pulsa Enter", text: $store.draft, onSubmit: store.addDraft)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(RoundedRectangle(cornerRadius: 9).fill(Color.white.opacity(0.1)))

            if store.notes.isEmpty {
                Text("Sin notas todavía")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.4))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 2) {
                        ForEach(store.notes) { note in
                            HStack(spacing: 8) {
                                Circle().fill(Color.white.opacity(0.5)).frame(width: 4, height: 4)
                                Text(note.text)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(.white.opacity(0.9))
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                    .help(note.text)
                                Spacer()
                                RowIconButton(symbol: "xmark", help: "Borrar nota") {
                                    withAnimation(.easeOut(duration: 0.2)) { store.remove(note) }
                                }
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 24)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .animation(.easeOut(duration: 0.2), value: store.notes)
                }
                .scrollIndicators(.never)
            }
        }
        .frame(height: 100)
    }
}
