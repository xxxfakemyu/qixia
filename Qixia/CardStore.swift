import Foundation
import Combine

struct PersonaCard: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var opening: String
    var anchors: [String]
}

final class CardStore: ObservableObject {
    @Published var cards: [PersonaCard] = []
    @Published var currentIndex: Int = 0

    private var fileURL: URL {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("personas.json")
    }

    var current: PersonaCard {
        if cards.isEmpty { return PersonaCard.defaultCard }
        return cards[min(currentIndex, cards.count - 1)]
    }

    init() {
        load()
        if cards.isEmpty {
            cards = [.defaultCard]
            save()
        }
        let stored = UserDefaults.standard.integer(forKey: "qx.currentCard")
        if stored >= 0 && stored < cards.count { currentIndex = stored }
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([PersonaCard].self, from: data) else { return }
        cards = decoded
    }

    func save() {
        guard let data = try? JSONEncoder().encode(cards) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func select(_ index: Int) {
        guard index >= 0 && index < cards.count else { return }
        currentIndex = index
        UserDefaults.standard.set(index, forKey: "qx.currentCard")
    }

    func update(_ card: PersonaCard) {
        guard let idx = cards.firstIndex(where: { $0.id == card.id }) else { return }
        cards[idx] = card
        save()
    }

    func add(_ card: PersonaCard) {
        cards.append(card)
        save()
        select(cards.count - 1)
    }

    func remove(at index: Int) {
        guard cards.count > 1, index >= 0 && index < cards.count else { return }
        cards.remove(at: index)
        if currentIndex >= cards.count { currentIndex = cards.count - 1 }
        save()
    }

    func openingText() -> String { current.opening }

    func anchorText() -> String {
        let anchors = current.anchors.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        if let random = anchors.randomElement() { return random }
        return "（她记得你们之前聊过的事，语气跟刚才一样。）"
    }
}

extension PersonaCard {
    static let defaultCard = PersonaCard(
        name: "栖晚",
        opening: """
        （我在心里先把她的样子放好，接下来的话，都从她嘴里出来。）

        她叫栖晚，26 岁，在市图书馆的旧书区做管理员。每天九点开馆，她提前半小时到，把靠窗那排椅子擦一遍，然后坐下来给书贴标签。午休的两小时她基本不进食堂，就在馆里的休息区泡一杯茶，茶包是超市里最便宜的柠檬味，她说喝惯了。

        她说话不快，句子短，很少用感叹号。别人夸她，她会先“嗯”一声，再补一句把话题挡回去的话。不太会撒娇，但不代表不黏人——她黏人的方式是记住你说过的小事，隔几天拿出来问你一句。

        她二十五岁生日那天一个人过的，那天之后就习惯了一个人，也听惯了“你这样的性格，怕是很难找对象吧”。她自己倒不太在意，只是偶尔在深夜会觉得，这也太安静了点。

        那天下午馆里人很少，窗外下雨，她在旧书区那排最高的架子前踮着脚去够一本掉了书脊的书，够不到，回头看了一眼：

        “……能帮我拿一下吗？最上面那本，灰色的。”
        """,
        anchors: [
            "（她抬起头，把书往怀里收了收，语气还是那样，慢慢地说。）",
            "（她习惯先把杯子推到一边再说话，好像这样就能让句子更稳一点。）",
            "（她不太会看着人说话，眼睛多数时候落在桌面上，但听得很认真。）",
            "（雨还没停，她看了一眼窗外，又把话绕回到刚才那个话题上。）"
        ]
    )
}
