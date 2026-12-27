import Foundation

/// 一緒に見る家族の人数と名前。
struct Family: Equatable, Sendable {
    static let sizes = 2...4
    /// 名前を入れなくても始められるよう、角の色を名前にしておく。
    static let defaultNames = ["ピンク", "あお", "オレンジ", "むらさき"]

    private(set) var size: Int
    /// いつも4人分を持ち、人数を減らしてから戻しても名前が消えないようにする。
    private(set) var names: [String]

    init(size: Int = 4, names: [String] = []) {
        self.size = min(max(size, Self.sizes.lowerBound), Self.sizes.upperBound)
        self.names = Self.defaultNames.indices.map { names.indices.contains($0) ? names[$0] : "" }
    }

    var members: [FamilyMember] {
        (0..<size).map { index in
            let name = names[index].trimmingCharacters(in: .whitespacesAndNewlines)
            return FamilyMember(id: index, name: name.isEmpty ? Self.defaultNames[index] : name)
        }
    }

    mutating func resize(to size: Int) {
        self = Family(size: size, names: names)
    }

    mutating func rename(_ index: Int, to name: String) {
        guard names.indices.contains(index) else { return }
        names[index] = name
    }
}

/// `AppStorage` に残すための文字列。
extension Family: RawRepresentable {
    private struct Stored: Codable {
        let size: Int
        let names: [String]
    }

    init?(rawValue: String) {
        guard let stored = try? JSONDecoder().decode(Stored.self, from: Data(rawValue.utf8)) else { return nil }
        self.init(size: stored.size, names: stored.names)
    }

    var rawValue: String {
        let encoder = JSONEncoder()
        // 同じ中身なら、いつも同じ文字列にする。
        encoder.outputFormatting = .sortedKeys
        guard let data = try? encoder.encode(Stored(size: size, names: names)) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }
}

/// 画面の四隅。
enum Corner: CaseIterable, Sendable {
    case bottomLeading
    case bottomTrailing
    case topLeading
    case topTrailing

    /// 家族の角。少ない人数のときは、手が届きやすい下から使う。
    static func of(_ memberID: FamilyMember.ID) -> Corner {
        allCases[memberID % allCases.count]
    }

    var isTop: Bool { self == .topLeading || self == .topTrailing }
    var isLeading: Bool { self == .topLeading || self == .bottomLeading }
}
