import UIKit

/// Renders a shareable one-page PDF for any NASA asset: title, image,
/// and metadata table.
@MainActor
enum PDFGenerator {
    static func makePDF(
        title: String,
        subtitle: String?,
        image: UIImage?,
        details: [(String, String)]
    ) -> Data {
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter @72dpi
        let margin: CGFloat = 48
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)

        return renderer.pdfData { context in
            context.beginPage()
            var cursorY = margin

            let titleAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 24, weight: .bold),
                .foregroundColor: UIColor.label,
            ]
            let titleRect = CGRect(x: margin, y: cursorY,
                                   width: pageRect.width - margin * 2, height: 64)
            (title as NSString).draw(in: titleRect, withAttributes: titleAttributes)
            cursorY += 60

            if let subtitle, !subtitle.isEmpty {
                let subtitleAttributes: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 13),
                    .foregroundColor: UIColor.secondaryLabel,
                ]
                (subtitle as NSString).draw(
                    in: CGRect(x: margin, y: cursorY,
                               width: pageRect.width - margin * 2, height: 40),
                    withAttributes: subtitleAttributes
                )
                cursorY += 48
            }

            if let image {
                let maxWidth = pageRect.width - margin * 2
                let maxHeight: CGFloat = 380
                let scale = min(maxWidth / image.size.width,
                                maxHeight / image.size.height, 1)
                let drawSize = CGSize(width: image.size.width * scale,
                                      height: image.size.height * scale)
                let origin = CGPoint(x: (pageRect.width - drawSize.width) / 2, y: cursorY)
                image.draw(in: CGRect(origin: origin, size: drawSize))
                cursorY += drawSize.height + 24
            }

            let keyAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11, weight: .semibold),
                .foregroundColor: UIColor.secondaryLabel,
            ]
            let valueAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 11),
                .foregroundColor: UIColor.label,
            ]
            for (key, value) in details where cursorY < pageRect.height - margin {
                (key.uppercased() as NSString).draw(
                    at: CGPoint(x: margin, y: cursorY), withAttributes: keyAttributes)
                ((value.isEmpty ? "—" : value) as NSString).draw(
                    in: CGRect(x: margin + 140, y: cursorY,
                               width: pageRect.width - margin * 2 - 140, height: 28),
                    withAttributes: valueAttributes
                )
                cursorY += 20
            }
        }
    }
}
