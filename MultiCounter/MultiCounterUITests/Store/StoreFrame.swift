//
//  StoreFrame.swift
//
//  App Store screenshots: a caption on top, the app's real screen below it.
//  The same file goes into every app; only the theme, the captions
//  (store-<language>.json) and the scenes differ. It lives in the UI test
//  target, so none of it is in the app that ships.
//

import SwiftUI
import UIKit
import XCTest

// MARK: - What an app chooses

struct StoreTheme {
    let name: String
    let top: Color
    let bottom: Color
    let title: Color
    let subtitle: Color
    /// Phone width as a share of the picture. Up to 0.7 the whole screen shows;
    /// a wider phone runs off the bottom edge.
    var phoneWidth: CGFloat = 0.68
    var design: Font.Design = .default
    /// Lighter than black where the background itself is black.
    var bezel: Color = .black
}

struct StoreCaption: Decodable {
    let title: String
    let subtitle: String
}

/// App Store Connect sizes, in points at 3x.
struct StoreSize {
    let name: String
    let points: CGSize

    /// 1320 × 2868, "iPhone with Dynamic Island (large display)"
    static let large = StoreSize(name: "large", points: CGSize(width: 440, height: 956))
    /// 1206 × 2622, "iPhone with Dynamic Island (medium display)"
    static let medium = StoreSize(name: "medium", points: CGSize(width: 402, height: 874))
}

// MARK: - The picture

struct StoreFrameView: View {
    let screen: UIImage
    let statusBackground: UIColor
    let caption: StoreCaption
    let theme: StoreTheme
    let size: CGSize

    var body: some View {
        let phone = size.width * theme.phoneWidth
        ZStack(alignment: .top) {
            LinearGradient(colors: [theme.top, theme.bottom], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                VStack(spacing: size.width * 0.026) {
                    Text(caption.title)
                        .font(.system(size: size.width * 0.086, weight: .heavy, design: theme.design))
                        .foregroundStyle(theme.title)
                        .lineLimit(2)
                    Text(caption.subtitle)
                        .font(.system(size: size.width * 0.042, weight: .semibold, design: theme.design))
                        .foregroundStyle(theme.subtitle)
                        .lineLimit(1)
                }
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .frame(width: size.width * 0.9, height: size.height * 0.235)

                StorePhone(screen: screen, statusBackground: statusBackground, bezelColor: theme.bezel, width: phone)
                Spacer(minLength: 0)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }
}

private struct StorePhone: View {
    let screen: UIImage
    let statusBackground: UIColor
    let bezelColor: Color
    let width: CGFloat

    var body: some View {
        let bezel = width * 0.028
        let radius = width * 0.135
        Image(uiImage: screen)
            .resizable()
            .interpolation(.high)
            .frame(width: width, height: width * screen.size.height / screen.size.width)
            .overlay(alignment: .top) {
                StoreStatusBar(background: statusBackground, width: width)
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .padding(bezel)
            .background {
                // On the shape alone, or the status bar would cast a shadow on the screen too.
                RoundedRectangle(cornerRadius: radius + bezel, style: .continuous)
                    .fill(bezelColor)
                    .shadow(color: .black.opacity(0.28), radius: width * 0.06, y: width * 0.03)
            }
    }
}

/// 9:41 with full signal and battery, drawn over the simulator's own status bar.
private struct StoreStatusBar: View {
    let background: UIColor
    let width: CGFloat

    var body: some View {
        // A 440pt wide phone has a 62pt status bar.
        let unit = width / 440
        let ink: Color = background.isLight ? .black : .white
        ZStack {
            Color(uiColor: background)
            HStack {
                Text(verbatim: "9:41")
                    .font(.system(size: 17 * unit, weight: .semibold))
                    .frame(width: 140 * unit)
                Spacer()
                HStack(spacing: 6 * unit) {
                    Image(systemName: "cellularbars")
                    Image(systemName: "wifi")
                    Image(systemName: "battery.100percent")
                }
                .font(.system(size: 16 * unit, weight: .medium))
                .frame(width: 140 * unit)
            }
            .foregroundStyle(ink)
            Capsule()
                .fill(.black)
                .frame(width: 124 * unit, height: 36 * unit)
        }
        .frame(width: width, height: 60 * unit)
    }
}

// MARK: - Taking the pictures

/// Base class for an app's StoreScreenshots. It has no tests of its own.
class StoreScreenshotCase: XCTestCase {
    /// Captions for one language, from store-<language>.json in this test bundle.
    func captions(_ language: String) throws -> [String: StoreCaption] {
        let url = try XCTUnwrap(
            Bundle(for: StoreScreenshotCase.self).url(forResource: "store-\(language)", withExtension: "json"),
            "store-\(language).json이 테스트 번들에 없음"
        )
        return try JSONDecoder().decode([String: StoreCaption].self, from: Data(contentsOf: url))
    }

    /// Photographs the screen as it is now and keeps one finished PNG per theme and size,
    /// named like "ko-2-pages-blue-large.png".
    @MainActor
    func shoot(
        _ scene: String, order: Int, language: String, captions: [String: StoreCaption],
        themes: [StoreTheme], sizes: [StoreSize] = [.large, .medium]
    ) throws {
        let caption = try XCTUnwrap(captions[scene], "\(language) 문구에 \(scene)이 없음")
        let screen = try XCTUnwrap(UIImage(data: XCUIScreen.main.screenshot().pngRepresentation))
        let statusBackground = try XCTUnwrap(screen.cgImage?.color(x: 6, y: 6))

        for theme in themes {
            for size in sizes {
                let renderer = ImageRenderer(content: StoreFrameView(
                    screen: screen, statusBackground: statusBackground,
                    caption: caption, theme: theme, size: size.points
                ))
                renderer.scale = 3
                renderer.isOpaque = true
                let image = try XCTUnwrap(renderer.uiImage, "\(scene) 그리기 실패")
                XCTAssertEqual(image.cgImage?.width, Int(size.points.width * 3))
                XCTAssertEqual(image.cgImage?.height, Int(size.points.height * 3))

                let name = "\(language)-\(order)-\(scene)-\(theme.name)-\(size.name).png"
                if size.name == "large" { StoreProbe.keep(name, image, width: 480, quality: 0.55) }
                let attachment = XCTAttachment(
                    data: try XCTUnwrap(image.pngData()), uniformTypeIdentifier: "public.png"
                )
                attachment.name = name
                attachment.lifetime = .keepAlways
                add(attachment)
            }
        }
    }

    @MainActor
    func tap(_ target: XCUIElement, timeout: TimeInterval = 20, in app: XCUIApplication, line: UInt = #line) {
        let element = target.firstMatch
        waitUntil("\(target) 누를 수 있음", timeout: timeout, in: app, line: line) {
            element.exists && element.isHittable && element.isEnabled
        }
        element.tap()
    }

    /// Polls until the condition holds, then lets animations finish.
    @MainActor
    func waitUntil(
        _ what: String, timeout: TimeInterval = 20, in app: XCUIApplication,
        line: UInt = #line, _ condition: () -> Bool
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() {
            guard Date() < deadline else {
                XCTFail("\(what): \(Int(timeout))초 안에 안 됨\n\(app.debugDescription.prefix(5000))", line: line)
                return
            }
            settle(0.3)
        }
    }

    func settle(_ seconds: TimeInterval) {
        RunLoop.current.run(until: Date().addingTimeInterval(seconds))
    }
}

// MARK: - Helpers

private extension CGImage {
    /// The colour of one pixel, counted from the top left.
    func color(x: Int, y: Int) -> UIColor? {
        guard let pixel = cropping(to: CGRect(x: x, y: y, width: 1, height: 1)),
              let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              )
        else { return nil }
        context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        guard let bytes = context.data?.bindMemory(to: UInt8.self, capacity: 4) else { return nil }
        return UIColor(
            red: CGFloat(bytes[0]) / 255, green: CGFloat(bytes[1]) / 255,
            blue: CGFloat(bytes[2]) / 255, alpha: 1
        )
    }
}

private extension UIColor {
    var isLight: Bool {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return 0.299 * red + 0.587 * green + 0.114 * blue > 0.55
    }
}
