import UIKit

@MainActor enum Wallpaper {
    // Keep the clock area and bottom lock-screen controls clear.
    static func render(_ deck: Deck, date: Date = Date(), screenSize: CGSize = UIScreen.main.bounds.size, cards overrideCards: [Card]? = nil) -> UIImage {
        let width: CGFloat = 1080
        let height = width * max(screenSize.height / max(screenSize.width, 1), 1.8)
        let size = CGSize(width: width, height: height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            let background = UIColor(red: 14/255, green: 19/255, blue: 26/255, alpha: 1)
            let primary = UIColor(red: 248/255, green: 245/255, blue: 236/255, alpha: 1)
            let secondary = UIColor(red: 170/255, green: 205/255, blue: 195/255, alpha: 1)
            let separator = UIColor(red: 42/255, green: 54/255, blue: 60/255, alpha: 1)
            background.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let cards = overrideCards ?? deck.dailyCards(on: date)
            let left = width * 0.085
            let usable = width - 2 * left
            let top = height * 0.30
            let rowHeight = height * 0.55 / CGFloat(max(cards.count, 1))

            func attributes(_ fontSize: CGFloat, _ weight: UIFont.Weight, _ color: UIColor) -> [NSAttributedString.Key: Any] {
                [.font: UIFont.systemFont(ofSize: fontSize, weight: weight), .foregroundColor: color]
            }
            func draw(_ text: String, x: CGFloat, y: CGFloat, maxWidth: CGFloat,
                      fontSize: CGFloat, weight: UIFont.Weight, color: UIColor, rightAligned: Bool = false) {
                var attrs = attributes(fontSize, weight, color)
                var font = fontSize
                let value = text as NSString
                while value.size(withAttributes: attrs).width > maxWidth && font > 12 {
                    font -= 1
                    attrs = attributes(font, weight, color)
                }
                let textWidth = value.size(withAttributes: attrs).width
                value.draw(at: CGPoint(x: rightAligned ? x + maxWidth - textWidth : x, y: y), withAttributes: attrs)
            }
            func rule(_ y: CGFloat) {
                separator.setFill()
                context.fill(CGRect(x: left, y: y, width: usable, height: 1.5))
            }

            draw(deck.language.uppercased() + "  /  LEVEL \(deck.level)",
                 x: left, y: top - 60, maxWidth: usable * 0.68,
                 fontSize: 30, weight: .semibold, color: secondary)
            draw("\(cards.count) CARDS", x: left + usable * 0.70, y: top - 60,
                 maxWidth: usable * 0.30, fontSize: 27, weight: .medium, color: secondary, rightAligned: true)
            rule(top - 14)

            for (i, card) in cards.enumerated() {
                let y = top + CGFloat(i) * rowHeight
                draw(card.front, x: left, y: y + rowHeight * 0.13, maxWidth: usable,
                     fontSize: min(88, rowHeight * 0.22), weight: .semibold, color: primary)
                let translation = [card.reading ?? "", card.back].filter { !$0.isEmpty }.joined(separator: "  ·  ")
                draw(translation, x: left, y: y + rowHeight * 0.39, maxWidth: usable,
                     fontSize: min(54, rowHeight * 0.14), weight: .regular, color: secondary)
                if i < cards.count - 1 { rule(y + rowHeight - 4) }
            }
        }
    }
}
