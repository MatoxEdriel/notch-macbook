import SwiftUI

struct SettingsTabView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 18), GridItem(.flexible())], spacing: 2) {
            SettingRow(symbol: "music.note", title: "Música",
                       detail: "Music, Spotify y YouTube", isOn: $settings.musicEnabled)
            SettingRow(symbol: "doc.on.clipboard", title: "Portapapeles",
                       detail: "Historial de lo que copias", isOn: $settings.clipboardEnabled)
            SettingRow(symbol: "shippingbox", title: "Docker",
                       detail: "Contenedores en ejecución", isOn: $settings.dockerEnabled)
            SettingRow(symbol: "note.text", title: "Notas",
                       detail: "Apuntes rápidos", isOn: $settings.notesEnabled)
            SettingRow(symbol: "plus.forwardslash.minus", title: "Calculadora",
                       detail: "Operaciones al vuelo", isOn: $settings.calculatorEnabled)
            SettingRow(symbol: "drop.fill", title: "Bienestar",
                       detail: "Pomodoro, agua y pausas", isOn: $settings.wellnessEnabled)
            SettingRow(symbol: "display", title: "Notch extendido",
                       detail: "Isla en las otras pantallas", isOn: $settings.extendedEnabled)
        }
    }
}

struct SettingRow: View {
    let symbol: String
    let title: String
    let detail: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white.opacity(isOn ? 0.9 : 0.4))
                .frame(width: 26, height: 26)
                .background(RoundedRectangle(cornerRadius: 7).fill(Color.white.opacity(0.1)))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                Text(detail).font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
            }
            Spacer()
            Toggle("", isOn: $isOn.animation(.spring(response: 0.35, dampingFraction: 0.72)))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
        }
        .frame(height: 30)
    }
}
