import XCTest
@testable import Screen_Draw

final class ShapeRadioButtonTests: XCTestCase {
    private let shapes: [DrawingViewModel.Shape] = [.arrow, .line, .rect, .circle, .text, .highlighter, .blur]

    private let expectedToolTips: [DrawingViewModel.Shape: String] = [
        .arrow: Copy("toolbar.shape.arrow"),
        .line: Copy("toolbar.shape.line"),
        .rect: Copy("toolbar.shape.rect"),
        .circle: Copy("toolbar.shape.circle"),
        .text: Copy("toolbar.shape.text"),
        .highlighter: Copy("toolbar.shape.highlighter"),
        .blur: Copy("toolbar.shape.blur"),
    ]

    /// The arrow tool draws a straight arrow, so its icon is the "modified" one whether Shift is held or not.
    private let expectedIcons: [DrawingViewModel.Shape: NSImage] = [
        .arrow: Image.Shape.arrowModified,
        .line: Image.Shape.line,
        .rect: Image.Shape.rectangle,
        .circle: Image.Shape.circle,
        .text: Image.Shape.text,
        .highlighter: Image.Shape.highlighter,
        .blur: Image.Shape.blur,
    ]

    func test_setup_setsLocalizedToolTip_perShape() {
        for shape in shapes {
            XCTAssertEqual(ShapeRadioButton(item: shape).toolTip, expectedToolTips[shape], "\(shape)")
        }
    }

    func test_setup_showsShapeIcon_perShape() {
        for shape in shapes {
            let button = ShapeRadioButton(item: shape)

            XCTAssertFalse(button.modified)
            XCTAssertTrue(button.imageView.image === expectedIcons[shape], "\(shape)")
        }
    }

    func test_modified_keepsTheSameIcon_perShape() {
        for shape in shapes {
            let button = ShapeRadioButton(item: shape)
            button.imageView.image = nil

            button.modified = true

            XCTAssertTrue(button.imageView.image === expectedIcons[shape], "\(shape)")
        }
    }

    func test_modifiedBackToFalse_reloadsIcon() {
        let button = ShapeRadioButton(item: .rect)
        button.modified = true
        button.imageView.image = nil

        button.modified = false

        XCTAssertTrue(button.imageView.image === Image.Shape.rectangle)
    }
}
