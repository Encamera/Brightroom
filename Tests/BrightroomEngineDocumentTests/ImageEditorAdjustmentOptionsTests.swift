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

import Testing
@testable import BrightroomUI

@Suite("ImageEditor Adjustment Options")
struct ImageEditorAdjustmentOptionsTests {

  typealias Adjustment = ImageEditor.Adjustment
  typealias Options = ImageEditor.Options

  @Test("Default options offer every adjustment in order")
  func defaultOptionsOfferEveryAdjustmentInOrder() {
    #expect(Options.resolvedAdjustments(from: Options().adjustments) == Adjustment.allCases)
  }

  @Test("A subset is kept in the given order")
  func subsetIsKeptInGivenOrder() {
    #expect(Options.resolvedAdjustments(from: [.warmth, .exposure]) == [.warmth, .exposure])
  }

  @Test("An empty list means all adjustments")
  func emptyListMeansAllAdjustments() {
    #expect(Options.resolvedAdjustments(from: []) == Adjustment.allCases)
  }

  @Test("Duplicates are removed")
  func duplicatesAreRemoved() {
    #expect(Options.resolvedAdjustments(from: [.grain, .grain, .vignette]) == [.grain, .vignette])
  }

  @Test("Omitting Color Grading never offers it")
  func omittingColorGradingNeverOffersIt() {
    let resolved = Options.resolvedAdjustments(
      from: Adjustment.allCases.filter { $0 != .colorGrading }
    )
    #expect(!resolved.contains(.colorGrading))
    #expect(resolved.count == Adjustment.allCases.count - 1)
  }
}

#endif
