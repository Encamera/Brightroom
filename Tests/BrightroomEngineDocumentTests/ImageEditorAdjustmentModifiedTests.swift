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

import BrightroomParametric
import CoreGraphics
import Testing
@testable import BrightroomUI

@Suite("ImageEditor Modified Adjustments")
struct ImageEditorAdjustmentModifiedTests {

  typealias Adjustment = ImageEditor.Adjustment

  private func modified(in feature: ImageEditorFeature) -> [Adjustment] {
    Adjustment.allCases.filter { $0.isModified(in: feature) }
  }

  @Test("An unchanged feature has no modified adjustments")
  func unchangedFeatureHasNoModifiedAdjustments() {
    #expect(modified(in: ImageEditorFeature(imageSize: CGSize(width: 100, height: 100))).isEmpty)
  }

  @Test(
    "A slider is modified while it is away from zero",
    arguments: Adjustment.allCases.filter { $0.sliderRange != nil }
  )
  func slidersReportModifiedWhenAwayFromZero(adjustment: Adjustment) {
    var feature = ImageEditorFeature(imageSize: CGSize(width: 100, height: 100))
    adjustment.apply(sliderValue: 10, to: &feature)
    #expect(adjustment.isModified(in: feature))
    adjustment.apply(sliderValue: 0, to: &feature)
    #expect(!adjustment.isModified(in: feature))
  }

  @Test("Changing one adjustment only marks that one")
  func changingOneAdjustmentOnlyMarksThatOne() {
    var feature = ImageEditorFeature(imageSize: CGSize(width: 100, height: 100))
    Adjustment.saturation.apply(sliderValue: 10, to: &feature)
    #expect(modified(in: feature) == [.saturation])
  }

  @Test("Color Grading is modified when it isn't the default")
  func colorGradingReportsModifiedWhenNotDefault() {
    var feature = ImageEditorFeature(imageSize: CGSize(width: 100, height: 100))
    feature.effects.colorGrading = .init()
    #expect(modified(in: feature).isEmpty)

    var grading = ColorGradingFeature()
    grading.balance = 20
    feature.effects.colorGrading = grading
    #expect(modified(in: feature) == [.colorGrading])
  }

  @Test("Grain is modified when its amount isn't zero")
  func grainReportsModifiedWhenAmountNonZero() {
    var feature = ImageEditorFeature(imageSize: CGSize(width: 100, height: 100))
    feature.effects.grain = .init(amount: 0, size: 80)
    #expect(modified(in: feature).isEmpty)

    feature.effects.grain = .init(amount: 30)
    #expect(modified(in: feature) == [.grain])
  }

  @Test("VoiceOver hears the host's word for a modified adjustment")
  func accessibilityValueNamesAModifiedAdjustment() {
    var strings = ImageEditor.LocalizedStrings()
    strings.modified = "Geändert"
    #expect(strings.accessibilityValue(isSelected: true, isModified: true) == "Geändert, selected")
    #expect(strings.accessibilityValue(isSelected: true, isModified: false) == "selected")
    #expect(strings.accessibilityValue(isSelected: false, isModified: false) == "not selected")
  }
}

#endif
