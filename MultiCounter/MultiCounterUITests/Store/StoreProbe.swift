//  Temporary: hands small copies back through failure messages. Removed before merging.

import UIKit
import XCTest

enum StoreProbe {
    nonisolated(unsafe) static var pictures: [(name: String, data: Data)] = []

    static func keep(_ name: String, _ image: UIImage, width: CGFloat, quality: CGFloat) {
        let size = CGSize(width: width, height: (width * image.size.height / image.size.width).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let data = UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: quality) { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        pictures.append((name, data))
    }

    static func report(chunk: Int = 6000) {
        for picture in pictures {
            let text = Array(picture.data.base64EncodedString())
            let count = (text.count + chunk - 1) / chunk
            for index in 0..<count {
                let part = String(text[(index * chunk)..<min((index + 1) * chunk, text.count)])
                XCTFail("SHOT|\(picture.name)|\(index + 1)/\(count)|\(part)|END")
            }
        }
        pictures = []
    }
}
