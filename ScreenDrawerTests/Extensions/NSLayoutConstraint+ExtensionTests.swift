//
//  NSLayoutConstraint+ExtensionTests.swift
//  ScreenDrawerTests
//
//  Copyright © 2026 TOMOSIA. All rights reserved.
//

import XCTest
@testable import Screen_Draw

final class NSLayoutConstraintExtensionTests: XCTestCase {

    private var container: NSView!
    private var child: NSView!

    override func setUp() {
        super.setUp()
        container = NSView(frame: NSRect(x: 0, y: 0, width: 200, height: 100))
        child = NSView(frame: .zero)
        container.addSubview(child)
    }

    func test_constraintsFillingSuperview_pinsAllEdgesWithInsets() {
        let constraints = child.constraintsFillingSuperview(insets: NSEdgeInsets(top: 1, left: 2, bottom: 3, right: 4))

        XCTAssertFalse(child.translatesAutoresizingMaskIntoConstraints)
        XCTAssertEqual(constraints.count, 4)
        XCTAssertTrue(constraints.allSatisfy { $0.firstItem === child && $0.secondItem === container })
        XCTAssertEqual(constraints.map { $0.firstAttribute }, [.top, .left, .right, .bottom])
        XCTAssertEqual(constraints.map { $0.constant }, [1, 2, -4, -3])
        XCTAssertTrue(constraints.allSatisfy { !$0.isActive })
    }

    func test_constraintsFillingSuperview_defaultInsets_areZero_andLayoutFills() {
        NSLayoutConstraint.activate(child.constraintsFillingSuperview())
        container.layoutSubtreeIfNeeded()
        assertEqual(child.frame, container.bounds)
    }

    func test_activate_variadicConstraints_activatesEach() {
        let a = child.widthAnchor.constraint(equalToConstant: 10)
        let b = child.heightAnchor.constraint(equalToConstant: 20)
        NSLayoutConstraint.activate(a, b)
        XCTAssertTrue(a.isActive)
        XCTAssertTrue(b.isActive)
    }

    func test_activate_variadicArrays_activatesAllFlattened() {
        let fill = child.constraintsFillingSuperview(insets: .allEdges(10))
        let extra = [container.widthAnchor.constraint(equalToConstant: 300)]
        NSLayoutConstraint.activate(fill, extra)
        XCTAssertTrue((fill + extra).allSatisfy { $0.isActive })
        container.layoutSubtreeIfNeeded()
        assertEqual(child.frame, NSRect(x: 10, y: 10, width: 280, height: 80))
    }
}
