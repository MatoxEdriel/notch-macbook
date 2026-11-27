import Foundation

@MainActor
final class AppSettings: ObservableObject {
    @Published var musicEnabled: Bool { didSet { save(musicEnabled, Self.musicKey) } }
    @Published var clipboardEnabled: Bool { didSet { save(clipboardEnabled, Self.clipboardKey) } }
    @Published var dockerEnabled: Bool { didSet { save(dockerEnabled, Self.dockerKey) } }
    @Published var notesEnabled: Bool { didSet { save(notesEnabled, Self.notesKey) } }
    @Published var calculatorEnabled: Bool { didSet { save(calculatorEnabled, Self.calculatorKey) } }
    @Published var wellnessEnabled: Bool { didSet { save(wellnessEnabled, Self.wellnessKey) } }
    @Published var extendedEnabled: Bool { didSet { save(extendedEnabled, Self.extendedKey) } }

    var onChange: (() -> Void)?

    private static let musicKey = "section.music.enabled"
    private static let clipboardKey = "section.clipboard.enabled"
    private static let dockerKey = "section.docker.enabled"
    private static let notesKey = "section.notes.enabled"
    private static let calculatorKey = "section.calculator.enabled"
    private static let wellnessKey = "section.wellness.enabled"
    private static let extendedKey = "screens.extended.enabled"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Self.musicKey: true, Self.clipboardKey: true, Self.dockerKey: true,
                                      Self.notesKey: true, Self.calculatorKey: true,
                                      Self.wellnessKey: true, Self.extendedKey: true])
        musicEnabled = defaults.bool(forKey: Self.musicKey)
        clipboardEnabled = defaults.bool(forKey: Self.clipboardKey)
        dockerEnabled = defaults.bool(forKey: Self.dockerKey)
        notesEnabled = defaults.bool(forKey: Self.notesKey)
        calculatorEnabled = defaults.bool(forKey: Self.calculatorKey)
        wellnessEnabled = defaults.bool(forKey: Self.wellnessKey)
        extendedEnabled = defaults.bool(forKey: Self.extendedKey)
    }

    func isEnabled(_ tab: NotchViewModel.Tab) -> Bool {
        switch tab {
        case .music: return musicEnabled
        case .clipboard: return clipboardEnabled
        case .docker: return dockerEnabled
        case .notes: return notesEnabled
        case .calculator: return calculatorEnabled
        case .wellness: return wellnessEnabled
        case .settings: return true
        }
    }

    private func save(_ value: Bool, _ key: String) {
        defaults.set(value, forKey: key)
        onChange?()
    }
}
