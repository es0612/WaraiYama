#if DEBUG
import Foundation

extension LaughMountain {
    /// プレビューとテストで、画面を確かめるためのサンプル。
    static let sample = LaughMountain(
        duration: 240,
        members: [
            FamilyMember(id: 0, name: "おねえ"),
            FamilyMember(id: 1, name: "おとうと"),
            FamilyMember(id: 2, name: "すえっこ"),
            FamilyMember(id: 3, name: "おや"),
        ],
        laughs: [
            (20, 3), (54.4, 0), (55.6, 1), (57.6, 1), (56.8, 2), (59.2, 3), (60.8, 0), (88, 2),
            (115.2, 1), (116, 0), (116.8, 2), (118, 3), (119.6, 2), (120.8, 1), (122.4, 0),
            (148, 1), (150.4, 2), (186.8, 0), (187.6, 2), (188.4, 1), (190, 2), (191.6, 3), (193.6, 1), (216, 3),
        ].map { Laugh(time: $0.0, memberID: $0.1) }
    )
}
#endif
