import AppKit
import SwiftUI

@MainActor
final class CalculatorModel: ObservableObject {
    @Published private(set) var input = CalcInput()
    @Published private(set) var history: [CalcEntry] = []
    @Published private(set) var copiedID: UUID?

    private let maxHistory = 20
    private let repository: CalcHistoryRepository

    init(repository: CalcHistoryRepository = FileCalcHistoryRepository()) {
        self.repository = repository
        history = repository.load()
    }

    var fieldText: Binding<String> {
        Binding(get: { self.input.raw }, set: { self.input.update($0) })
    }

    func clear() { input.clear() }

    func commit() {
        guard !input.tokens.isEmpty, let value = input.result else { return }
        let entry = CalcEntry(expression: input.displayText, result: Calculator.format(value))
        history.insert(entry, at: 0)
        if history.count > maxHistory { history.removeLast(history.count - maxHistory) }
        input.clear()
        save()
    }

    func copy(_ entry: CalcEntry) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(entry.result, forType: .string)
        copiedID = entry.id
        let id = entry.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
            if self?.copiedID == id { self?.copiedID = nil }
        }
    }

    func remove(_ entry: CalcEntry) {
        history.removeAll { $0.id == entry.id }
        save()
    }

    private func save() {
        repository.save(history)
    }
}
