//
// Copyright (c) 2026 Muukii <muukii.app@gmail.com>
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

#if os(iOS)

import SwiftUI
import Testing
@testable import BrightroomUI

@Suite("ImageEditor Appearance Options")
struct ImageEditorAppearanceOptionsTests {

  typealias Options = ImageEditor.Options

  // MARK: - Accent color

  @Test("The default accent color is white")
  func defaultAccentColorIsWhite() {
    #expect(Options().accentColor == .white)
  }

  @Test("The accent color is part of options equality")
  func accentColorIsPartOfOptionsEquality() {
    var green = Options()
    green.accentColor = .green
    #expect(green != Options())
  }

  @Test("The tick at the center line takes the accent color")
  @MainActor func centerTickTakesTheAccentColor() throws {
    let center = try Self.tickColor(accentColor: Self.accent, activeProgress: 1, isMajor: false)
    #expect(center.green > 200)
    #expect(center.red < 40)

    let away = try Self.tickColor(accentColor: Self.accent, activeProgress: 0, isMajor: false)
    let stock = try Self.tickColor(accentColor: .white, activeProgress: 0, isMajor: false)
    #expect(away == stock)
  }

  @Test("The default accent color keeps the center tick's stock color", arguments: [true, false])
  @MainActor func defaultAccentKeepsTheStockCenterTick(isMajor: Bool) throws {
    let center = try Self.tickColor(
      accentColor: Options().accentColor, activeProgress: 1, isMajor: isMajor
    )
    let away = try Self.tickColor(
      accentColor: Options().accentColor, activeProgress: 0, isMajor: isMajor
    )
    #expect(center == away)
  }

  // MARK: - Helpers

  private static let accent = Color(.sRGB, red: 0, green: 1, blue: 0)

  private struct Pixel: Equatable {
    var red: UInt8
    var green: UInt8
    var blue: UInt8
  }

  /// The color at the middle of a rendered slider tick, over black.
  @MainActor private static func tickColor(
    accentColor: Color,
    activeProgress: CGFloat,
    isMajor: Bool
  ) throws -> Pixel {
    let renderer = ImageRenderer(
      content: AdjustmentSliderTick(
        context: .init(index: 0, value: 0, isMajor: isMajor, activeProgress: activeProgress),
        accentColor: accentColor
      )
      .frame(width: 20, height: 20)
      .background(Color.black)
      .environment(\.colorScheme, .dark)
    )
    let image = try #require(renderer.cgImage)
    var bytes = [UInt8](repeating: 0, count: 4)
    let context = try #require(
      CGContext(
        data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
      )
    )
    // Draws the image so that its center lands on the only pixel.
    context.draw(
      image,
      in: CGRect(
        x: -image.width / 2, y: -image.height / 2,
        width: image.width, height: image.height
      )
    )
    return Pixel(red: bytes[0], green: bytes[1], blue: bytes[2])
  }
}

#endif
