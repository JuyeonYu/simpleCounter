// App Store "Header and Search Results" 크리에이티브 시안 생성
// 실행: swift make_creatives.swift <앱 스크린샷.png> <출력 폴더>
// 규격: https://developer.apple.com/help/app-store-connect/reference/app-information/creative-assets-specifications/

import AppKit

let args = CommandLine.arguments
guard args.count == 3, let shot = NSImage(contentsOfFile: args[1]) else {
  print("usage: swift make_creatives.swift <screenshot.png> <outdir>")
  exit(1)
}
let outDir = URL(fileURLWithPath: args[2])

// 앱 화면에서 쓰는 색 (다크 모드 시스템 색)
let appRed = NSColor(srgbRed: 1.0, green: 0.27, blue: 0.23, alpha: 1)
let appBlue = NSColor(srgbRed: 0.04, green: 0.52, blue: 1.0, alpha: 1)
let dimWhite = NSColor(white: 1, alpha: 0.55)

let headline = "Just count!"
let sublines = ["No ads.", "No subscription."]

// MARK: - 그리기 도구

func render(width: Int, height: Int, to name: String, draw: (CGContext) -> Void) {
  let cs = CGColorSpace(name: CGColorSpace.sRGB)!
  // 알파 채널 없는 PNG (Apple 규격)
  let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                      bytesPerRow: 0, space: cs,
                      bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
  // 왼쪽 위 원점으로 맞춤
  ctx.translateBy(x: 0, y: CGFloat(height))
  ctx.scaleBy(x: 1, y: -1)
  NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
  ctx.setFillColor(NSColor.black.cgColor)
  ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
  draw(ctx)
  NSGraphicsContext.current = nil
  let url = outDir.appendingPathComponent(name)
  let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, ctx.makeImage()!, nil)
  CGImageDestinationFinalize(dest)
  print("wrote \(url.path) \(width)x\(height)")
}

func glow(_ ctx: CGContext, center: CGPoint, radius: CGFloat, color: NSColor, alpha: CGFloat) {
  let colors = [color.withAlphaComponent(alpha).cgColor, color.withAlphaComponent(0).cgColor] as CFArray
  let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors, locations: [0, 1])!
  ctx.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
}

func symbol(_ name: String, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular) -> NSImage {
  let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight)
    .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
  return NSImage(systemSymbolName: name, accessibilityDescription: nil)!.withSymbolConfiguration(config)!
}

func drawImage(_ image: NSImage, centeredAt c: CGPoint, height: CGFloat) {
  let w = height * image.size.width / image.size.height
  image.draw(in: CGRect(x: c.x - w / 2, y: c.y - height / 2, width: w, height: height),
             from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
}

func text(_ s: String, size: CGFloat, weight: NSFont.Weight, color: NSColor) -> NSAttributedString {
  NSAttributedString(string: s, attributes: [
    .font: NSFont.systemFont(ofSize: size, weight: weight),
    .foregroundColor: color,
    .kern: -size * 0.02,
  ])
}

/// 아이폰 모양 틀 안에 실제 앱 화면
func drawPhone(_ ctx: CGContext, center c: CGPoint, height h: CGFloat) {
  let w = h * shot.size.width / shot.size.height
  let screen = CGRect(x: c.x - w / 2, y: c.y - h / 2, width: w, height: h)
  let bezel = h * 0.018
  let radius = w * 0.14
  let frame = screen.insetBy(dx: -bezel, dy: -bezel)

  // 테두리 (티타늄 느낌의 회색 두 겹)
  ctx.saveGState()
  ctx.addPath(CGPath(roundedRect: frame.insetBy(dx: -bezel * 0.35, dy: -bezel * 0.35),
                     cornerWidth: radius + bezel * 1.35, cornerHeight: radius + bezel * 1.35, transform: nil))
  ctx.setFillColor(NSColor(white: 0.42, alpha: 1).cgColor)
  ctx.fillPath()
  ctx.addPath(CGPath(roundedRect: frame, cornerWidth: radius + bezel, cornerHeight: radius + bezel, transform: nil))
  ctx.setFillColor(NSColor(white: 0.06, alpha: 1).cgColor)
  ctx.fillPath()
  ctx.restoreGState()

  ctx.saveGState()
  ctx.addPath(CGPath(roundedRect: screen, cornerWidth: radius, cornerHeight: radius, transform: nil))
  ctx.clip()
  shot.draw(in: screen, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
  ctx.restoreGState()

  // 다이내믹 아일랜드
  let island = CGRect(x: c.x - w * 0.155, y: screen.minY + h * 0.016, width: w * 0.31, height: w * 0.09)
  ctx.addPath(CGPath(roundedRect: island, cornerWidth: island.height / 2, cornerHeight: island.height / 2, transform: nil))
  ctx.setFillColor(NSColor.black.cgColor)
  ctx.fillPath()
}

/// 안전 영역 확인용 (preview 파일에만)
func outlineSafeArea(_ ctx: CGContext, _ r: CGRect) {
  ctx.setStrokeColor(NSColor.systemGreen.cgColor)
  ctx.setLineWidth(6)
  ctx.setLineDash(phase: 0, lengths: [30, 20])
  ctx.stroke(r)
}

// MARK: - 검색 결과 (3:2, 3840x2560, 안전 영역 2168x1030 @ 836,765)

let searchSafe = CGRect(x: 836, y: 765, width: 2168, height: 1030)

func drawSearch(_ ctx: CGContext) {
  let phoneCenter = CGPoint(x: 1190, y: 1280)
  glow(ctx, center: phoneCenter, radius: 1300, color: appRed, alpha: 0.28)
  drawPhone(ctx, center: phoneCenter, height: 1780)

  // 문구 — 안전 영역 오른쪽 부분에 세로 가운데 정렬
  let left: CGFloat = 1700
  let sub = sublines.map { text($0, size: 140, weight: .semibold, color: dimWhite) }
  let head = text(headline, size: 228, weight: .heavy, color: .white)
  let lineGap: CGFloat = 12
  let total = sub.reduce(0) { $0 + $1.size().height + lineGap } + 40 + head.size().height
  var y = searchSafe.midY - total / 2
  for s in sub {
    s.draw(at: CGPoint(x: left, y: y))
    y += s.size().height + lineGap
  }
  y += 40
  head.draw(at: CGPoint(x: left - 8, y: y))
}

// MARK: - 제품 페이지 헤더 (21:9, 3840x1646, 안전 영역 1646x661 @ 1097,493)

let headerSafe = CGRect(x: 1097, y: 493, width: 1646, height: 661)

func drawHeader(_ ctx: CGContext) {
  let midY: CGFloat = 1646 / 2
  // 양옆 모드 버튼 — 잘려도 되는 바깥 영역에 배치
  glow(ctx, center: CGPoint(x: 560, y: midY), radius: 900, color: appRed, alpha: 0.30)
  glow(ctx, center: CGPoint(x: 3280, y: midY), radius: 900, color: appBlue, alpha: 0.30)
  drawImage(symbol("plus.circle", size: 900, color: appRed), centeredAt: CGPoint(x: 560, y: midY), height: 820)
  drawImage(symbol("minus.circle", size: 900, color: appBlue), centeredAt: CGPoint(x: 3280, y: midY), height: 820)

  // 가운데 문구
  let head = text(headline, size: 280, weight: .heavy, color: .white)
  let sub = text(sublines.joined(separator: " "), size: 118, weight: .semibold, color: dimWhite)
  let gap: CGFloat = 10
  let total = head.size().height + gap + sub.size().height
  let top = headerSafe.midY - total / 2
  head.draw(at: CGPoint(x: headerSafe.midX - head.size().width / 2, y: top))
  sub.draw(at: CGPoint(x: headerSafe.midX - sub.size().width / 2, y: top + head.size().height + gap))
}

render(width: 3840, height: 2560, to: "search-results.png", draw: drawSearch)
render(width: 3840, height: 1646, to: "header.png", draw: drawHeader)
// 안전 영역 표시한 확인용
render(width: 3840, height: 2560, to: "preview-search-results-safe-area.png") { drawSearch($0); outlineSafeArea($0, searchSafe) }
render(width: 3840, height: 1646, to: "preview-header-safe-area.png") { drawHeader($0); outlineSafeArea($0, headerSafe) }
