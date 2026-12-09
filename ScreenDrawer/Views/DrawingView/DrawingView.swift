// Screen Draw
// Copyright (C) 2023 TOMOSIA
// Based on QuickDraw, Copyright (C) Max Chuquimia
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import Cocoa

final class DrawingView: NSView, Watcher {
    private enum Metrics {
        static let defaultSpacing: CGFloat = 30.0
        static let defaultBottomSpacing: CGFloat = Metrics.defaultSpacing + Metrics.menuBarHeight
        static let menuBarHeight = NSApplication.shared.mainMenu?.menuBarHeight ?? 0.0 // unreachable: Metrics is currently unused
    }

    let keyEquivalentHandler: Delegate<NSEvent, Bool> = .init(false)
    var currentMouseLocation: CGPoint = .zero

    let colorsRadioGroup = RadioButtonGroup(options: Constants.colors.map {
        ColorRadioButton(item: $0.color, title: "")
    })

    let shapesRadioGroup = RadioButtonGroup<DrawingViewModel.Shape, ShapeRadioButton>(options: [
        ShapeRadioButton(item: .arrow),
        ShapeRadioButton(item: .line),
        ShapeRadioButton(item: .rect),
        ShapeRadioButton(item: .circle),
        ShapeRadioButton(item: .text),
        ShapeRadioButton(item: .highlighter),
        ShapeRadioButton(item: .blur),
    ])

    let actionsRadioGroup = RadioButtonGroup<DrawingViewModel.Action, ActionRadioButton>(options: [
        ActionRadioButton(item: .screenshot),
        ActionRadioButton(item: .editBrush),
        ActionRadioButton(item: .pickerColor),
    ])

    private var drawings: [Renderable] = []

    private let brush: InteractionDisabledView = create {
        $0.setFrameSize(NSSize(width: Constants.brushWidth, height: Constants.brushWidth))
        $0.wantsLayer = true
        $0.layer?.cornerRadius = $0.frame.size.height / 2.0
    }

    /// Pulsing ring around the cursor so it is obvious that Screen Draw is capturing the mouse
    private let cursorHalo: InteractionDisabledView = create {
        $0.wantsLayer = true
    }

    private let cursorHaloRing: CALayer = {
        let layer = CALayer()
        layer.borderWidth = 2
        layer.borderColor = NSColor.white.withAlphaComponent(0.8).cgColor
        layer.backgroundColor = NSColor.clear.cgColor
        return layer
    }()

    private let shortcutView: InfoView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var menuView: MenuView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var recommendColorView: ColorView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    /// Badge on the toolbar's top-right corner that hides Screen Draw
    private lazy var closeButton: NSButton = {
        let button = NSButton(image: Self.closeBadgeImage, target: self, action: #selector(onTapCloseButton))
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.translatesAutoresizingMaskIntoConstraints = false
        button.toolTip = Copy("statusMenu.hide")
        button.setAccessibilityLabel(Copy("statusMenu.hide"))
        return button
    }()

    private static let closeBadgeImage = NSImage(size: NSSize(width: 20, height: 20), flipped: false) { rect in
        let circle = NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5))
        NSColor(white: 0.15, alpha: 0.95).setFill()
        circle.fill()
        NSColor.white.withAlphaComponent(0.3).setStroke()
        circle.lineWidth = 1
        circle.stroke()

        let cross = NSBezierPath()
        let inset = rect.insetBy(dx: 6.5, dy: 6.5)
        cross.move(to: NSPoint(x: inset.minX, y: inset.minY))
        cross.line(to: NSPoint(x: inset.maxX, y: inset.maxY))
        cross.move(to: NSPoint(x: inset.minX, y: inset.maxY))
        cross.line(to: NSPoint(x: inset.maxX, y: inset.minY))
        cross.lineWidth = 1.5
        cross.lineCapStyle = .round
        NSColor.white.setStroke()
        cross.stroke()
        return true
    }

    /// Keeps the close badge shown exactly while the toolbar is
    private var menuViewHiddenObservation: NSKeyValueObservation?
    /// Whether the canvas is set up for click-through (see `configure(forPassThrough:)`)
    private var isPassThrough = false

    /// Splits the drawing tools from the screenshot/record actions in the toolbar
    private let toolbarSeparator: NSView = create {
        $0.wantsLayer = true
        $0.layer?.backgroundColor = NSColor.white.withAlphaComponent(0.2).cgColor
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var areaDrawingView: AreaDrawingView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
        $0.isHidden = true
    }

    var sliderBrushView: SliderBrushView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var drawingDetectView: ScreenshotAreaView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var splitMenuView: NSView?
    lazy var saveButton: ActionRadioButton = {
        let button = ActionRadioButton(item: .save)
        button.target = self
        button.action = #selector(onTapSaveButton)
        return button
    }()

    lazy var recordButton: ActionRadioButton = {
        let button = ActionRadioButton(item: .record)
        button.target = self
        button.action = #selector(onTapRecordButton)
        return button
    }()

    /// Where the toolbar's Save and Record buttons announce a press (app-wide by default)
    var saveButtonPressed: Handler<Void> = NotificationCenter.saveButtonPressed
    var recordButtonPressed: Handler<Void> = NotificationCenter.recordButtonPressed

    var isEditingText = false
    override var mouseDownCanMoveWindow: Bool { return false }
    override var acceptsFirstResponder: Bool { return true }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        shortcutView.isHidden = true
        shapesRadioGroup.selectedItem += weak(Function.update(selectedShape:))
        colorsRadioGroup.selectedItem += weak(Function.update(selectedColor:))
        sliderBrushView.onchangedValue += weak(Function.update(brushWidth:))
        NotificationCenter.selectScreenDrawNotification += weak(Function.showScreenDraw)
        NotificationCenter.selectShorcutsNotification += weak(Function.showShortcut)
        shortcutView.closeRequested += weak(Function.hideShortcut)
        NotificationCenter.selectPrefercentsNotification += weak(Function.showPreferences)
        NotificationCenter.isPassThrough += weak(Function.configure(forPassThrough:))
        // However Screen Draw is hidden (status bar menu, toolbar close button, ⌥⇥), it comes back without leftover panels
        NotificationCenter.default.addObserver(self, selector: #selector(applicationDidHide),
                                               name: NSApplication.didHideNotification, object: nil)
        createLayout()

        if Persistence.infoMessageHidden.value == true {
            shortcutView.isHidden = true
        }

        if Persistence.lowerToolbarHidden.value == true {
            colorsRadioGroup.isHidden = true
            shapesRadioGroup.isHidden = true
        }
    }

    private func createLayout() {
        addSubview(menuView)
        addSubview(recommendColorView)
        addSubview(closeButton)
        menuViewHiddenObservation = menuView.observe(\.isHidden, options: [.initial, .new]) { [weak self] menuView, _ in
            self?.closeButton.isHidden = menuView.isHidden
        }
        addSubview(cursorHalo)
        addSubview(brush)
        setupCursorHalo()
        addSubview(shortcutView, positioned: .above, relativeTo: self)

        colorsRadioGroup.translatesAutoresizingMaskIntoConstraints = false
        colorsRadioGroup.stack.spacing = 5
        recommendColorView.addSubview(colorsRadioGroup)
        colorsRadioGroup.buttons.enumerated().forEach { index, button in
            button.toolTip = Copy("toolbar.color.\(index + 1)")
        }

        shapesRadioGroup.translatesAutoresizingMaskIntoConstraints = false
        menuView.addSubview(shapesRadioGroup)
        menuView.addSubview(toolbarSeparator)

        actionsRadioGroup.translatesAutoresizingMaskIntoConstraints = false
        menuView.addSubview(actionsRadioGroup)

        actionsRadioGroup.stack.addArrangedSubview(saveButton)
        actionsRadioGroup.stack.addArrangedSubview(recordButton)

        NSLayoutConstraint.activate(
            shortcutView.centerXAnchor.constraint(equalTo: centerXAnchor),
            shortcutView.centerYAnchor.constraint(equalTo: centerYAnchor),
            menuView.widthAnchor.constraint(equalToConstant: 60),
            menuView.leftAnchor.constraint(equalTo: leftAnchor, constant: 40),
            closeButton.centerXAnchor.constraint(equalTo: menuView.rightAnchor, constant: -2),
            closeButton.centerYAnchor.constraint(equalTo: menuView.topAnchor, constant: 2),
            closeButton.widthAnchor.constraint(equalToConstant: 20),
            closeButton.heightAnchor.constraint(equalToConstant: 20),
            menuView.centerYAnchor.constraint(equalTo: centerYAnchor),
            recommendColorView.leftAnchor.constraint(equalTo: menuView.rightAnchor, constant: 5),
            recommendColorView.centerYAnchor.constraint(equalTo: menuView.centerYAnchor),
            colorsRadioGroup.topAnchor.constraint(equalTo: recommendColorView.topAnchor, constant: 10),
            colorsRadioGroup.leftAnchor.constraint(equalTo: recommendColorView.leftAnchor, constant: 10),
            colorsRadioGroup.bottomAnchor.constraint(equalTo: recommendColorView.bottomAnchor, constant: -10),
            colorsRadioGroup.rightAnchor.constraint(equalTo: recommendColorView.rightAnchor, constant: -10),
            shapesRadioGroup.topAnchor.constraint(equalTo: menuView.topAnchor, constant: 10),
            shapesRadioGroup.leftAnchor.constraint(equalTo: menuView.leftAnchor, constant: 0),
            shapesRadioGroup.rightAnchor.constraint(equalTo: menuView.rightAnchor, constant: 0),

            toolbarSeparator.topAnchor.constraint(equalTo: shapesRadioGroup.bottomAnchor, constant: 12),
            toolbarSeparator.centerXAnchor.constraint(equalTo: menuView.centerXAnchor),
            toolbarSeparator.widthAnchor.constraint(equalToConstant: 28),
            toolbarSeparator.heightAnchor.constraint(equalToConstant: 1),

            actionsRadioGroup.topAnchor.constraint(equalTo: toolbarSeparator.bottomAnchor, constant: 12),
            actionsRadioGroup.leftAnchor.constraint(equalTo: menuView.leftAnchor, constant: 0),
            actionsRadioGroup.bottomAnchor.constraint(equalTo: menuView.bottomAnchor, constant: -10),
            actionsRadioGroup.rightAnchor.constraint(equalTo: menuView.rightAnchor, constant: 0)
        )

        menuView.isHidden = true
        recommendColorView.isHidden = true
        drawingDetectView.isHidden = true
        areaDrawingView.isDrawingRect += weak(Function.isDrawingsAreaView(_:))
        drawingDetectView.selectionChanged += weak(Function.rememberSelectedArea)
    }

    func showScreenDraw() {
        menuView.isHidden = false
        recommendColorView.isHidden = false
        if let location = window?.mouseLocationOutsideOfEventStream {
            moveBrush(to: location)
        }
    }

    private func showShortcut() {
        shortcutView.isHidden = false
    }

    private func hideShortcut() {
        shortcutView.isHidden = true
        Persistence.infoMessageHidden.value = true
    }

    /// Closes the Shortcuts and Preferences panels without touching the persisted Shortcuts preference
    @objc private func applicationDidHide() {
        shortcutView.isHidden = true
        closeSplitMenuView()
    }

    func showPreferences() {
        displaySplitMenuView(true)
    }

    private func isDrawingsAreaView(_ isDrawing: Bool) {
        // An empty area means the click selected nothing: keep asking for one
        if !isDrawing && areaDrawingView.firstDisplay && !areaDrawingView.areaFrame.isEmpty {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.displayAreaDrawingView(false)
                self.drawingDetectView.frame = self.frame
                self.drawingDetectView.updateNewFrame(self.areaDrawingView.areaFrame)
                self.drawingDetectView.isHidden = false
                self.addSubview(self.drawingDetectView, positioned: .below, relativeTo: nil)
                self.areaDrawingView.reset()
                self.rememberSelectedArea()
                self.drawInSelectedArea()
            }
        }
    }

    /// Shows the area selected last time instead of asking for a new one.
    /// Returns `false` when there is nothing to restore (first use, an area is already shown, or it no longer fits this screen).
    func restoreLastSelectedArea() -> Bool {
        guard drawingDetectView.isHidden, let value = Persistence.lastSelectedArea.value else { return false }
        let rect = NSRectFromString(value)
        // The resize border sticks out of the screen when the area touches its edges (e.g. a full-screen window)
        let border = drawingDetectView.borderWidth
        guard !rect.isEmpty, bounds.insetBy(dx: -border, dy: -border).contains(rect) else { return false }

        displayAreaDrawingView(false)
        drawingDetectView.frame = frame
        drawingDetectView.restore(selectionFrame: rect)
        drawingDetectView.isHidden = false
        addSubview(drawingDetectView, positioned: .below, relativeTo: nil)
        return true
    }

    /// Lets drags move and resize the selected area; only the area action does this, a shape tool turns it off again
    func editSelectedArea() {
        drawingDetectView.disableGesture(false)
    }

    /// Goes back to the selected shape tool so drags draw inside the area instead of moving it
    func drawInSelectedArea() {
        shapesRadioGroup.select(shapesRadioGroup.selectedItem.value)
    }

    func rememberSelectedArea() {
        guard !drawingDetectView.isHidden else { return }
        Persistence.lastSelectedArea.value = NSStringFromRect(drawingDetectView.selectionFrame)
    }

    @objc private func onTapSaveButton() {
        saveButtonPressed.send()
    }

    @objc func onTapRecordButton() {
        recordButtonPressed.send()
    }

    @objc private func onTapCloseButton() {
        AppDelegate.shared.hideScreenDraw()
    }

    @objc private func onTapSettingButton() {
        displaySplitMenuView(true)
    }

    /// Draws `drawing` as one picture at its opacity, so overlapping parts (a stroke and its arrow head) do not show through each other
    private func renderWithOpacity(_ drawing: Renderable) {
        guard drawing.opacity < 1, let context = NSGraphicsContext.current?.cgContext else {
            drawing.render()
            return
        }
        context.saveGState()
        context.setAlpha(max(drawing.opacity, 0))
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        drawing.render()
        context.endTransparencyLayer()
        context.restoreGState()
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        drawings.forEach {
            renderWithOpacity($0)
            if $0 is RenderableText {
                let renderText = ($0 as? RenderableText)
                renderText?.didBeginEditing = { [weak self] in
                    guard let self = self, let renderText = renderText else { return }
                    self.isEditingText = true
                }

                renderText?.didEndEditing = { [weak self] in
                    guard let self = self else { return }
                    self.isEditingText = false
                }

                if let renderText = renderText, renderText.superview == nil {
                    addSubview(renderText, positioned: .below, relativeTo: shortcutView)
                    if !renderText.isPlaced {
                        renderText.isPlaced = true
                        renderText.handleDoubleTapGesture(gesture: nil)
                        renderText.setFrameOrigin(currentMouseLocation)
                    }
                }
            }

            if ($0 is RenderableRect || $0 is RenderableCircle) && $0.superview == nil {
                addSubview($0, positioned: .below, relativeTo: shortcutView)
            }
        }
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        currentMouseLocation = event.locationInWindow
    }

    // Stop the bell sound from playing on known key presses that the system doesn't know we will handle
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        return keyEquivalentHandler.execute(event)
    }

    func displayAreaDrawingView(_ isShow: Bool) {
        if areaDrawingView.superview == nil {
            addSubview(areaDrawingView, positioned: .below, relativeTo: self)
            NSLayoutConstraint.activate(
                areaDrawingView.constraintsFillingSuperview()
            )
            areaDrawingView.firstDisplay = true
        }
        areaDrawingView.isHidden = !isShow
    }

    func displaySliderBrushView(_ isShow: Bool) {
        if sliderBrushView.superview == nil {
            addSubview(sliderBrushView, positioned: .below, relativeTo: self)
            NSLayoutConstraint.activate(
                sliderBrushView.widthAnchor.constraint(equalToConstant: 200),
                sliderBrushView.heightAnchor.constraint(equalToConstant: 50),
                sliderBrushView.leftAnchor.constraint(equalTo: menuView.rightAnchor, constant: 0),
                sliderBrushView.topAnchor.constraint(equalTo: recommendColorView.bottomAnchor, constant: 20)
            )
        }
        sliderBrushView.isHidden = !isShow
    }

    func closeSplitMenuView() {
        displaySplitMenuView(false)
    }

    func displaySplitMenuView(_ isShow: Bool) {
        guard let splitMenuView else { return }
        splitMenuView.translatesAutoresizingMaskIntoConstraints = false
        if splitMenuView.superview == nil {
            addSubview(splitMenuView, positioned: .above, relativeTo: self)
            NSLayoutConstraint.activate(
                splitMenuView.centerXAnchor.constraint(equalTo: centerXAnchor),
                splitMenuView.centerYAnchor.constraint(equalTo: centerYAnchor)
            )
        }
        splitMenuView.isHidden = !isShow
    }
}

// MARK: - Bindings

extension DrawingView {
    func redraw(renderables: [Renderable]) {
        drawings = renderables
        needsDisplay = true
    }

    func model(isTracking: Bool) {
        brush.isHidden = isTracking
        cursorHalo.isHidden = isTracking
        needsDisplay = true
    }

    func keyboardPressedSlash() {
        shortcutView.isHidden = !shortcutView.isHidden
        Persistence.infoMessageHidden.value = shortcutView.isHidden
    }

    func keyboardPressedOptionSlash() {
        menuView.isHidden = !menuView.isHidden
        recommendColorView.isHidden = !recommendColorView.isHidden
    }

    func configure(forScreenshot isScreenshot: Bool) {
        menuView.isHidden = isScreenshot
        recommendColorView.isHidden = isScreenshot
        brush.isHidden = isScreenshot
        cursorHalo.isHidden = isScreenshot
    }

    /// Clicks pass through to the apps underneath, so the toolbar, brush and panels go away and only the drawings stay
    func configure(forPassThrough isOn: Bool) {
        // Only a change counts: the value reported on subscribing must not show a toolbar that is still hidden
        guard isOn != isPassThrough else { return }
        isPassThrough = isOn
        configure(forScreenshot: isOn)
        if isOn {
            shortcutView.isHidden = true
            closeSplitMenuView()
        }
    }

    func keyboard(selectedColor index: Int) {
        colorsRadioGroup.select(item: index)
    }

    func keyboard(selectedShape index: Int) {
        shapesRadioGroup.select(item: index)
    }

    func update(selectedColor: NSColor) {
        brush.layer?.backgroundColor = selectedColor.cgColor
        cursorHaloRing.borderColor = selectedColor.withAlphaComponent(0.8).cgColor
        shapesRadioGroup.buttons.forEach({ $0.tintColor = selectedColor })
        actionsRadioGroup.buttons.forEach({ $0.tintColor = selectedColor })
        sliderBrushView.updateColor(selectedColor)
    }

    func update(selectedShape: DrawingViewModel.Shape) {
        drawingDetectView.disableGesture(true)
    }

    func set(modified: Bool) {
        shapesRadioGroup.buttons.forEach({ $0.modified = modified })
    }

    func hideRecommendColor(_ isHidden: Bool) {
        recommendColorView.isHidden = isHidden
    }

    func resetStateColorGroup(_ state: RadioButton<NSColor>.State = .normal, colorSelected: NSColor) {
        colorsRadioGroup.buttons.forEach {
            $0.radioState = $0.representedItem == colorSelected ? .selected : .normal
        }
    }

    func update(brushWidth: CGFloat) {
        changeWidthBrush(brushWidth)
    }
}

// MARK: - Public

extension DrawingView {
    func updateBrush(for event: NSEvent) {
        moveBrush(to: event.locationInWindow)
    }

    func changeWidthBrush(_ width: CGFloat) {
        let center = CGPoint(x: brush.frame.midX, y: brush.frame.midY)
        brush.setFrameSize(.init(width: width, height: width))
        brush.layer?.cornerRadius = width / 2.0

        let haloSize = max(28, width + 16)
        cursorHalo.setFrameSize(.init(width: haloSize, height: haloSize))
        cursorHaloRing.frame = cursorHalo.bounds
        cursorHaloRing.cornerRadius = haloSize / 2.0
        moveBrush(to: center)
    }
}

private extension DrawingView {
    func setupCursorHalo() {
        cursorHalo.layer?.addSublayer(cursorHaloRing)
        changeWidthBrush(brush.frame.width)
        updateCursorHaloPulse()
    }
}

extension DrawingView {
    /// Pulses the cursor halo, unless the system asks to reduce motion
    func updateCursorHaloPulse(reduceMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) {
        guard !reduceMotion else {
            cursorHaloRing.removeAnimation(forKey: "pulse")
            return
        }
        let scale = CABasicAnimation(keyPath: "transform.scale")
        scale.fromValue = 0.85
        scale.toValue = 1.1
        let opacity = CABasicAnimation(keyPath: "opacity")
        opacity.fromValue = 1.0
        opacity.toValue = 0.35
        let pulse = CAAnimationGroup()
        pulse.animations = [scale, opacity]
        pulse.duration = 0.9
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        cursorHaloRing.add(pulse, forKey: "pulse")
    }
}

private extension DrawingView {
    func moveBrush(to location: CGPoint) {
        brush.setFrameOrigin(location.offset(x: -brush.frame.width / 2, y: -brush.frame.height / 2))
        cursorHalo.setFrameOrigin(location.offset(x: -cursorHalo.frame.width / 2, y: -cursorHalo.frame.height / 2))
    }
}

extension DrawingView {
    func getHeightMenuView() -> CGFloat {
        return menuView.frame.height
    }

    func getFrameAreaViewScreenshot() -> CGRect {
        return areaDrawingView.areaFrame
    }
}
