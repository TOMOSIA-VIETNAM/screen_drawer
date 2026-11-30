import Cocoa

final class ShapeRadioButton: IconRadioButton<DrawingViewModel.Shape> {
    var modified = false {
        didSet { updateIcon() }
    }

    override func setup() {
        super.setup()
        switch representedItem {
        case .arrow: toolTip = Copy("toolbar.shape.arrow")
        case .line: toolTip = Copy("toolbar.shape.line")
        case .rect: toolTip = Copy("toolbar.shape.rect")
        case .circle: toolTip = Copy("toolbar.shape.circle")
        case .text: toolTip = Copy("toolbar.shape.text")
        case .highlighter: toolTip = Copy("toolbar.shape.highlighter")
        case .blur: toolTip = Copy("toolbar.shape.blur")
        }
    }

    override func updateIcon() {
        if modified {
            switch representedItem {
            case .arrow: imageView.image = Image.Shape.arrowModified
            case .line: imageView.image = Image.Shape.line
            case .rect: imageView.image = Image.Shape.rectangle
            case .circle: imageView.image = Image.Shape.circle
            case .text: imageView.image = Image.Shape.text
            case .highlighter: imageView.image = Image.Shape.highlighter
            case .blur: imageView.image = Image.Shape.blur
            }
        } else {
            switch representedItem {
            case .arrow: imageView.image = Image.Shape.arrowModified
            case .line: imageView.image = Image.Shape.line
            case .rect: imageView.image = Image.Shape.rectangle
            case .circle: imageView.image = Image.Shape.circle
            case .text: imageView.image = Image.Shape.text
            case .highlighter: imageView.image = Image.Shape.highlighter
            case .blur: imageView.image = Image.Shape.blur
            }
        }
    }
}
