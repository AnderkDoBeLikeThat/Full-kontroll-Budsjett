import Foundation
#if canImport(FoundationModels)
import FoundationModels

@available(iOS 26.0, *)
@Generable
private struct SortedItem {
    @Guide(description: "The number of the item")
    var number: Int
    @Guide(description: "The best matching group name, copied exactly from the list")
    var group: String
}

@available(iOS 26.0, *)
@Generable
private struct SortedItems { var items: [SortedItem] }
#endif

/// Bruker språkmodellen som ligger på nyere iPhoner til å plassere varer ordlisten ikke kjenner.
/// Den får aldri røre beløp, og svaret godtas bare hvis gruppen finnes fra før.
enum SmartSort {
    static var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) { return SystemLanguageModel.default.isAvailable }
        #endif
        return false
    }

    static func groups(for names: [String]) async -> [String: String] {
        guard !names.isEmpty, isAvailable else { return [:] }
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            var out: [String: String] = [:]
            let known = Set(Catalog.groups.map(\.name))
            for start in stride(from: 0, to: min(names.count, 40), by: 8) {
                let part = Array(names[start..<min(start + 8, names.count)])
                let session = LanguageModelSession(instructions: """
                    You sort products from Norwegian receipts into groups. Pick the group that fits best, copied exactly. \
                    Skip a product when no group fits. Groups: \(Catalog.groups.map(\.name).joined(separator: "; "))
                    """)
                let list = part.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
                guard let r = try? await session.respond(to: list, generating: SortedItems.self) else { continue }
                for i in r.content.items where known.contains(i.group) && (1...part.count).contains(i.number) { out[part[i.number - 1]] = i.group }
            }
            return out
        }
        #endif
        return [:]
    }
}
