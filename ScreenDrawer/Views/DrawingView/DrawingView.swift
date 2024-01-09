//
//  DrawingView.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 5/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Cocoa

final class DrawingView: NSView, Watcher {
    private enum Metrics {
        static let defaultSpacing: CGFloat = 30.0
        static let defaultBottomSpacing: CGFloat = Metrics.defaultSpacing + Metrics.menuBarHeight
        static let menuBarHeight = NSApplication.shared.mainMenu?.menuBarHeight ?? 0.0
    }

    let keyEquivalentHandler: Delegate<NSEvent, Bool> = .init(false)

    let colorsRadioGroup = RadioButtonGroup(options: [
        ColorRadioButton(item: .systemRed, title: ""),
        ColorRadioButton(item: .systemYellow, title: ""),
        ColorRadioButton(item: .systemGreen, title: ""),
        ColorRadioButton(item: .systemBlue, title: ""),
        ColorRadioButton(item: .systemPurple, title: ""),
    ])

    let shapesRadioGroup = RadioButtonGroup<DrawingViewModel.Shape, ShapeRadioButton>(options: [
        ShapeRadioButton(item: .line),
        ShapeRadioButton(item: .arrow),
        ShapeRadioButton(item: .rect),
        ShapeRadioButton(item: .circle),
        ShapeRadioButton(item: .text),
        ShapeRadioButton(item: .screenshot),
        ShapeRadioButton(item: .editBrush),
        ShapeRadioButton(item: .pickerColor),
    ])

    private var drawings: [Renderable] = []

    private let brush: InteractionDisabledView = create {
        $0.setFrameSize(NSSize(width: Constants.brushWidth, height: Constants.brushWidth))
        $0.wantsLayer = true
        $0.layer?.cornerRadius = $0.frame.size.height / 2.0
    }

    private let infoView: InfoView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var menuView: MenuView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var recommendColorView: ColorView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var textBarView: TextBarView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var fontListView: FontListView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    private var screenShotAreaView: ScreenshotAreaView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    var sliderBrushView: SliderBrushView = create {
        $0.translatesAutoresizingMaskIntoConstraints = false
    }

    override var mouseDownCanMoveWindow: Bool { return false }
    override var acceptsFirstResponder: Bool { return true }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        colorsRadioGroup.selectedItem += weak(Function.update(selectedColor:))
        sliderBrushView.onchangedValue += weak(Function.update(brushWidth:))
        createLayout()

        if Persistence.infoMessageHidden.value == true {
            infoView.isHidden = true
        }

        if Persistence.lowerToolbarHidden.value == true {
            colorsRadioGroup.isHidden = true
            shapesRadioGroup.isHidden = true
        }
    }

    private func createLayout() {
        addSubview(menuView)
        addSubview(recommendColorView)
        addSubview(brush)
        fontListView.isHidden = false
        colorsRadioGroup.translatesAutoresizingMaskIntoConstraints = false
        colorsRadioGroup.stack.spacing = 5
        recommendColorView.addSubview(colorsRadioGroup)

        shapesRadioGroup.translatesAutoresizingMaskIntoConstraints = false
        menuView.addSubview(shapesRadioGroup)
        fontListView.tableView.reloadData()
        NSLayoutConstraint.activate(
            menuView.widthAnchor.constraint(equalToConstant: 60),
            menuView.leftAnchor.constraint(equalTo: leftAnchor, constant: 40),
            menuView.centerYAnchor.constraint(equalTo: centerYAnchor),
            recommendColorView.leftAnchor.constraint(equalTo: menuView.rightAnchor),
            recommendColorView.centerYAnchor.constraint(equalTo: menuView.centerYAnchor),
            colorsRadioGroup.topAnchor.constraint(equalTo: recommendColorView.topAnchor, constant: 10),
            colorsRadioGroup.leftAnchor.constraint(equalTo: recommendColorView.leftAnchor, constant: 5),
            colorsRadioGroup.bottomAnchor.constraint(equalTo: recommendColorView.bottomAnchor, constant: -10),
            colorsRadioGroup.rightAnchor.constraint(equalTo: recommendColorView.rightAnchor, constant: -5),
            shapesRadioGroup.topAnchor.constraint(equalTo: menuView.topAnchor, constant: 10),
            shapesRadioGroup.leftAnchor.constraint(equalTo: menuView.leftAnchor, constant: 0),
            shapesRadioGroup.bottomAnchor.constraint(equalTo: menuView.bottomAnchor, constant: -10),
            shapesRadioGroup.rightAnchor.constraint(equalTo: menuView.rightAnchor, constant: 0)
//            fontListView.widthAnchor.constraint(equalToConstant: 150),
//            fontListView.heightAnchor.constraint(equalToConstant: 300),
//            fontListView.bottomAnchor.constraint(equalTo: textBarView.topAnchor, constant: 0),
//            fontListView.leftAnchor.constraint(equalTo: textBarView.leftAnchor, constant: 0)
        )
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
//        subviews.filter { $0 is Renderable }.forEach { $0.removeFromSuperview() }
        drawings.forEach {
            if $0 is RenderableText {
                addSubview($0)
            }
            $0.render()
        }
    }

    // Stop the bell sound from playing on known key presses that the system doesn't know we will handle
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        return keyEquivalentHandler.execute(event)
    }

    func displayTextBarView(_ isShow: Bool) {
        if textBarView.superview == nil {
            addSubview(textBarView)
            textBarView.frame.origin = CGPoint(x: menuView.frame.maxX + 40,
                                               y: menuView.frame.minY)
        }
        textBarView.isHidden = !isShow
    }

    func displayScreenShotAreaView(_ isShow: Bool) {
        if screenShotAreaView.superview == nil {
            addSubview(screenShotAreaView, positioned: .below, relativeTo: self)
            screenShotAreaView.frame = .init(x: 0, y: 0,
                                             width: bounds.width, height: bounds.height)
        }
        screenShotAreaView.isHidden = !isShow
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
}

// MARK: - Bindings

extension DrawingView {
    func redraw(renderables: [Renderable]) {
        drawings = renderables
        needsDisplay = true
    }

    func model(isTracking: Bool) {
        brush.isHidden = isTracking
        needsDisplay = true

        if isTracking && !infoView.isHidden {
            infoView.isHidden = true
        }
    }

    func keyboardPressedSlash() {
        infoView.isHidden = !infoView.isHidden
        Persistence.infoMessageHidden.value = infoView.isHidden
    }

    func keyboardPressedOptionSlash() {
        menuView.isHidden = !menuView.isHidden
        recommendColorView.isHidden = !recommendColorView.isHidden
    }

    func configure(forScreenshot isScreenshot: Bool) {
        menuView.isHidden = isScreenshot
        recommendColorView.isHidden = isScreenshot
        brush.isHidden = isScreenshot
        textBarView.isHidden = true
    }

    func keyboard(selectedColor index: Int) {
        colorsRadioGroup.select(item: index)
    }

    func keyboard(selectedShape index: Int) {
        shapesRadioGroup.select(item: index)
    }

    func update(selectedColor: NSColor) {
        brush.layer?.backgroundColor = selectedColor.cgColor
        shapesRadioGroup.buttons.forEach({ $0.tintColor = selectedColor })
        sliderBrushView.updateColor(selectedColor)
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
        let location = event.locationInWindow.offset(x: -brush.frame.width / 2, y: -brush.frame.width / 2)
        brush.setFrameOrigin(location)
    }

    func changeWidthBrush(_ width: CGFloat) {
        brush.setFrameSize(.init(width: width, height: width))
        brush.layer?.cornerRadius = width / 2.0
    }
}

extension DrawingView {
    func getHeightMenuView() -> CGFloat {
        return menuView.frame.height
    }

    func getFrameAreaViewScreenshot() -> CGRect {
        return screenShotAreaView.areaView.frame
    }
}
