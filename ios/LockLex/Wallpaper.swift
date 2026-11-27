import UIKit

@MainActor enum Wallpaper {
    // Conservative margins for the clock, notifications and bottom controls.
    static func render(_ deck: Deck, date: Date = Date(), screenSize: CGSize = UIScreen.main.bounds.size) -> UIImage {
        let width: CGFloat = 1080
        let height = width * max(screenSize.height / max(screenSize.width, 1), 1.8)
        let size = CGSize(width: width, height: height)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor(red: 0.055, green: 0.075, blue: 0.10, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let cards = deck.dailyCards(on: date)
            let left = width * 0.09
            let usable = width - 2 * left
            let top = height * 0.32
            let rowHeight = height * 0.50 / CGFloat(max(cards.count, 1))
            func draw(_ text: String, x: CGFloat, y: CGFloat, maxWidth: CGFloat, fontSize: CGFloat, color: UIColor) {
                var size = fontSize
                var attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: size), .foregroundColor: color]
                while (text as NSString).size(withAttributes: attrs).width > maxWidth && size > 12 {
                    size -= 1
                    attrs[.font] = UIFont.systemFont(ofSize: size)
                }
                (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: attrs)
            }
            draw(deck.title.uppercased(), x: left, y: top - 56, maxWidth: usable, fontSize: 28, color: .lightGray)
            for (i, card) in cards.enumerated() {
                let y = top + CGFloat(i) * rowHeight
                draw(card.front, x: left, y: y, maxWidth: usable, fontSize: min(48, rowHeight * 0.43), color: .white)
                let translation = [card.reading, card.back].compactMap { $0 }.joined(separator: "  ·  ")
                draw(translation, x: left, y: y + rowHeight * 0.47, maxWidth: usable, fontSize: min(32, rowHeight * 0.30), color: UIColor(red: 0.63, green: 0.77, blue: 0.78, alpha: 1))
            }
        }
    }
}
