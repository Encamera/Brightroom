//
// Copyright (c) 2021 Hiroshi Kimura(Muukii) <muukii.app@gmail.com>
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

import SwiftUI

import BrightroomEngine
import BrightroomParametric

/**
 An image editor: crop and straighten, filters, adjustments, and a painted
 local blur.

 The view edits an `ImageEditorDocument` the host owns.

 - Each completed operation (a filter tap, a slider drag, a brush stroke, a
   crop applied) is written to the binding once; values in progress, such
   as a slider being dragged or a crop being adjusted, are not. Every write
   changes the feature, so a host that registers one undo step per write
   gets one step per visible change.
 - The work of one tool visit is one step of the document's history. The
   commit rides on the next visit's first write, so after Done the last
   visit's work may still be uncommitted (`hasUncommittedChanges`);
   `undo()` treats it as a step. Commit a copy before saving the history.
   Undo and redo are operations on the document value, so the host can
   drive them from its own buttons.
 - Reset, shown in every mode whenever anything differs from the initial
   values, restores every parameter at once: no filter, adjustments, or
   painted blur, and the crop the aspect-ratio policy starts with (the whole
   image, level and unturned, or under `.fixed`, the largest centered crop
   of the ratio, still locked). It is one write and a history step of its
   own (in Crop mode, a crop pending on the crop guide is applied first, as
   leaving Crop applies it), so `undo()` brings the edit back; the editor
   asks for no confirmation. Effects the host put in `effects.custom` are
   kept: the editor never edits them, so they alone are nothing to reset.
 - The editor's controls edit the feature's filter, adjustments, blur, crop,
   and vignette, never `effects.custom`: selecting a filter leaves it, and
   the filter swatches preview the presets without it.
 - The view never registers anything with an `UndoManager`, and never
   changes the document's source image.
 - A crop is at least 128 pixels on its shorter output side (the image's
   shorter side, on a smaller image), so the blur tool keeps room to paint:
   crop zoom stops there (straightened or not), a guide drag stops there
   too (under a locked ratio, at the smallest crop of that ratio in whole
   multiples of its terms, such as 240 × 135 for 16:9), and `InitialCrop`
   enlarges a smaller crop it decides. Under a locked ratio whose
   multiples reaching that size do not fit the image, the crop is the
   largest multiple that does, a few pixels shorter (224 × 126 for 16:9 of
   a 130-pixel-high image). A smaller crop the
   host puts in the document is shown exactly as it is and is not
   rewritten when it loads; the first crop gesture (a pan, a zoom, a guide
   drag, or straightening) records it grown about its center to the
   minimum, keeping a locked ratio. `CropFeature` itself accepts any size.
 - Cancel writes back the document the editor opened with, history
   included, and discards everything written since, the host's own writes
   to the binding (an undo, a redo, a change of its own) included.
 - The editor's state follows the document's source image: a document of
   another image restarts it, Cancel point included. To switch the editor
   to another document of the same image (a duplicate or a variant) with a
   Cancel point of its own, give it a new identity with `.id`; otherwise
   its tool and crop guide state carry over, and Cancel still restores the
   document it opened with.

 Render the document with `EditingDocument.render(options:)`.

 You might use `ImageEditorCanvas` to create a fully customized user interface.

 The editor is iOS only: its initializer is unavailable on macOS, where
 `ImageEditorCanvas` shows a document's output.
 */
public struct ImageEditor: View {

  public struct LocalizedStrings {

    // MARK: Toolbar buttons

    public var done: String = "Done"
    public var cancel: String = "Cancel"
    /// The button that restores every parameter to its initial value, as
    /// one undoable step and without a confirmation.
    public var reset: String = "Reset"

    // MARK: Mode titles

    public var cropMode: String = "Crop"
    public var blurMode: String = "Blur"
    public var filtersMode: String = "Filters"
    public var adjustMode: String = "Adjust"

    /// VoiceOver label for the Blur mode (distinct from its tab title).
    public var blurMasking: String = "Blur Masking"
    /// VoiceOver label for the Adjust mode (distinct from its tab title).
    public var adjustmentsMode: String = "Adjustments"

    // MARK: Crop toolbar

    public var rotate: String = "Rotate"
    public var aspectRatioButton: String = "Aspect Ratio"
    public var rotation: String = "Rotation"

    // MARK: Aspect ratios

    public var originalAspectRatio: String = "ORIGINAL"
    public var freeformAspectRatio: String = "FREEFORM"
    public var squareAspectRatio: String = "SQUARE"
    public var verticalOrientation: String = "Vertical"
    public var horizontalOrientation: String = "Horizontal"

    // MARK: Filters

    public var originalFilter: String = "ORIGINAL"

    // MARK: Adjustment parameters

    public var exposure: String = "Exposure"
    public var brightness: String = "Brightness"
    public var contrast: String = "Contrast"
    public var saturation: String = "Saturation"
    public var vibrance: String = "Vibrance"
    public var colorGrading: String = "Color Grading"
    public var warmth: String = "Warmth"
    public var highlights: String = "Highlights"
    public var shadows: String = "Shadows"
    public var blurAdjustment: String = "Blur"
    public var vignette: String = "Vignette"
    public var grain: String = "Grain"
    /// VoiceOver value of an adjustment that differs from its default.
    public var modified: String = "Modified"

    // MARK: Color grading

    public var tonalRange: String = "Tonal range"
    public var hue: String = "Hue"
    public var gradingSaturation: String = "Saturation"
    public var luminance: String = "Luminance"
    public var blending: String = "Blending"
    public var balance: String = "Balance"
    public var resetRange: String = "Reset range"
    public var resetGrading: String = "Reset grading"

    // MARK: Grain

    public var grainAmount: String = "Amount"
    public var grainSize: String = "Size"
    public var grainRoughness: String = "Roughness"
    public var resetGrain: String = "Reset grain"

    // MARK: Blur masking

    public var brushSize: String = "Brush Size"
    public var clearBlurMask: String = "Clear Blur Mask"

    // MARK: Canvas

    public var imageCouldNotBeLoaded: String = "The image could not be loaded"

    public init() {}
  }

  public struct Options: Equatable {

    /// How the crop's aspect ratio is chosen.
    ///
    /// While a ratio is locked, a crop the user frames has exactly that
    /// ratio in whole pixels when the ratio's lowest terms are both at most
    /// 32 (see `ImageEditorCanvas.CropGuide.pendingCrop`).
    public enum AspectRatioPolicy: Equatable {
      /// The user picks a ratio in crop mode, starting from freeform.
      case selectable
      /// The crop starts locked to `ratio`, and no picker is shown. Reset
      /// returns the crop to the largest centered crop of `ratio` (as
      /// `InitialCrop.aspectRatio(_:)` decides it) and keeps the lock.
      case fixed(AspectRatio)
      /// The crop is freeform, and no picker is shown.
      case freeform
    }

    public var aspectRatioPolicy: AspectRatioPolicy = .selectable

    /// The host-provided presets offered by the Filters mode.
    ///
    /// Defaults to an empty array; only Original is offered until presets are
    /// supplied. A selected preset is written to the feature's
    /// `effects.preset`; the host's `effects.custom` is left as it is.
    public var filters: [FilterFeature] = []

    #if os(iOS)
    /// The editing modes to show in the bottom toolbar, in order.
    ///
    /// Defaults to every mode in the upstream order. Pass a subset to
    /// hide modes the host doesn't need; for example, omit `.filters`
    /// when no filter presets are supplied. An empty array is treated
    /// as all modes.
    public var modes: [ImageEditor.Mode] = ImageEditor.Mode.allCases

    /// The adjustments to show in the Adjust mode, in order.
    ///
    /// Defaults to every adjustment. Pass a subset to hide adjustments the
    /// host doesn't offer; the first one is selected when the editor opens.
    /// An empty array is treated as all adjustments. Hiding an adjustment
    /// only removes its control: a value the document already has for it is
    /// still rendered, and Reset still clears it.
    public var adjustments: [ImageEditor.Adjustment] = ImageEditor.Adjustment.allCases

    /// The color of the Adjust slider's center line, and of the dot under
    /// each adjustment whose value was changed.
    ///
    /// Defaults to white, which keeps the center line in the same color as
    /// the other ticks. The Crop and Blur sliders don't use it.
    public var accentColor: Color = .white

    /// How often the Adjust slider plays a haptic.
    public enum SliderHaptics: Equatable, Sendable {
      /// Every 25 units.
      case everyMajorTick
      /// Every slider step, 4 units apart.
      case everyStep
    }

    public var sliderHaptics: SliderHaptics = .everyMajorTick

    /// Played for each haptic of the Adjust slider. nil plays the stock light
    /// impact.
    ///
    /// Closures can't be compared, so this one is left out of `==`.
    public var onSliderHaptic: (@MainActor () -> Void)? = nil

    /// The font of the names under the Adjust mode's icons.
    ///
    /// nil keeps the stock 10 pt system font, semibold when selected. A host
    /// font is used as it is, selected or not. A name too long for its button
    /// shrinks to fit.
    public var adjustmentLabelFont: Font? = nil

    /// Multiplies the size of the Adjust mode's icons (17 pt in a 30×22 frame)
    /// and of their buttons. 1 is the stock size.
    public var adjustmentIconScale: CGFloat = 1
    #endif

    public init() {

    }

    /// Compares every option except `onSliderHaptic`.
    public static func == (lhs: Self, rhs: Self) -> Bool {
      guard
        lhs.aspectRatioPolicy == rhs.aspectRatioPolicy,
        lhs.filters == rhs.filters
      else {
        return false
      }
      #if os(iOS)
      return lhs.modes == rhs.modes
        && lhs.adjustments == rhs.adjustments
        && lhs.accentColor == rhs.accentColor
        && lhs.sliderHaptics == rhs.sliderHaptics
        && lhs.adjustmentLabelFont == rhs.adjustmentLabelFont
        && lhs.adjustmentIconScale == rhs.adjustmentIconScale
      #else
      return true
      #endif
    }
  }

  @Binding private var document: ImageEditorDocument
  private let options: Options
  private let localizedStrings: LocalizedStrings
  private let onDone: @MainActor () -> Void
  private let onCancel: (@MainActor () -> Void)?

  /// Creates the editor.
  ///
  /// - Parameters:
  ///   - document: The edited document. Create it before showing the editor,
  ///     with `ImageEditorDocument(source:)` or, for a policy-decided initial
  ///     crop, `ImageEditorDocument(source:initialCrop:)`. A document of
  ///     another source image restarts the editor.
  ///   - options: The editor options.
  ///   - localizedStrings: The button titles.
  ///   - onDone: Called after the binding received the last change.
  ///   - onCancel: Called when the user cancels, after the binding received
  ///     the document as it was when the editor opened (history included),
  ///     whatever the host wrote to the binding meanwhile.
  ///     nil hides the Cancel button, for example in a document window where
  ///     every change is kept. That restoring write is a write like any
  ///     other: a host that registers an undo step per write (FileDocument,
  ///     `UndoManager`) would let the user undo the Cancel. Such a host
  ///     either hides Cancel, or binds the editor to a copy and assigns the
  ///     copy to its document on Done.
  @available(macOS, unavailable, message: "The built-in editor is iOS only; use ImageEditorCanvas to view a document on macOS.")
  public init(
    document: Binding<ImageEditorDocument>,
    options: Options = .init(),
    localizedStrings: LocalizedStrings = .init(),
    onDone: @escaping @MainActor () -> Void,
    onCancel: (@MainActor () -> Void)? = nil
  ) {
    self._document = document
    self.options = options
    self.localizedStrings = localizedStrings
    self.onDone = onDone
    self.onCancel = onCancel
  }

  public var body: some View {
    // One loader per source image, shared by the canvas and the filter swatches.
    PreviewSourceReader(source: document.source) { previewSourceLoader in
      #if os(iOS)
      ImageEditorContent(
        document: $document,
        previewSourceLoader: previewSourceLoader,
        options: options,
        localizedStrings: localizedStrings,
        onDone: onDone,
        onCancel: onCancel
      )
      #else
      // Unreachable: the initializer is unavailable outside iOS.
      EmptyView()
      #endif
    }
    .id(document.source)
  }
}

// MARK: - LocalizedStrings lookup helpers

#if os(iOS)
extension ImageEditor.LocalizedStrings {

  func title(for mode: ImageEditor.Mode) -> String {
    switch mode {
    case .crop: return cropMode
    case .localBlur: return blurMode
    case .filters: return filtersMode
    case .adjust: return adjustMode
    }
  }

  func accessibilityLabel(for mode: ImageEditor.Mode) -> String {
    switch mode {
    case .crop: return cropMode
    case .localBlur: return blurMasking
    case .filters: return filtersMode
    case .adjust: return adjustmentsMode
    }
  }

  /// The VoiceOver value of an adjustment's button.
  func accessibilityValue(isSelected: Bool, isModified: Bool) -> String {
    let selection = isSelected ? "selected" : "not selected"
    return isModified ? "\(modified), \(selection)" : selection
  }

  func title(for adjustment: ImageEditor.Adjustment) -> String {
    switch adjustment {
    case .exposure: return exposure
    case .brightness: return brightness
    case .contrast: return contrast
    case .saturation: return saturation
    case .vibrance: return vibrance
    case .colorGrading: return colorGrading
    case .warmth: return warmth
    case .highlights: return highlights
    case .shadows: return shadows
    case .gaussianBlur: return blurAdjustment
    case .vignette: return vignette
    case .grain: return grain
    }
  }
}
#endif

// MARK: - Mode and adjustment resolution

#if os(iOS)
extension ImageEditor.Options {

  /// The modes the editor will show, deduped, order-preserved.
  ///
  /// An empty input falls back to every mode. Exposed as a pure
  /// function so unit tests can verify mode filtering without a view.
  public static func resolvedModes(
    from modes: [ImageEditor.Mode]
  ) -> [ImageEditor.Mode] {
    var seen = Set<ImageEditor.Mode>()
    let unique = modes.filter { seen.insert($0).inserted }
    return unique.isEmpty ? ImageEditor.Mode.allCases : unique
  }

  /// The adjustments the Adjust mode will show, deduped, order-preserved.
  ///
  /// An empty input falls back to every adjustment.
  public static func resolvedAdjustments(
    from adjustments: [ImageEditor.Adjustment]
  ) -> [ImageEditor.Adjustment] {
    var seen = Set<ImageEditor.Adjustment>()
    let unique = adjustments.filter { seen.insert($0).inserted }
    return unique.isEmpty ? ImageEditor.Adjustment.allCases : unique
  }

  /// Whether the mode toolbar should be visible.
  public static func shouldShowModeToolbar(
    resolvedModes: [ImageEditor.Mode]
  ) -> Bool {
    resolvedModes.count > 1
  }
}

// MARK: - Adjust mode appearance

extension ImageEditor.Options {

  /// The font size and frame of an Adjust mode icon at `scale`.
  static func adjustmentIconMetrics(
    scale: CGFloat
  ) -> (fontSize: CGFloat, frame: CGSize) {
    (17 * scale, CGSize(width: 30 * scale, height: 22 * scale))
  }

  /// The distance between two steps of the Adjust slider, in slider units.
  static let adjustmentSliderStep: Double = 4

  /// Identifies the haptic for an Adjust slider value: one plays when the
  /// identity changes to a new value, and none plays for nil.
  static func sliderHapticIdentity(
    value: Double,
    haptics: SliderHaptics
  ) -> AnyHashable? {
    switch haptics {
    case .everyMajorTick:
      let value = Int(value.rounded())
      return value.isMultiple(of: 25) ? AnyHashable(value) : nil
    case .everyStep:
      return AnyHashable(Int((value / adjustmentSliderStep).rounded()))
    }
  }
}
#endif
