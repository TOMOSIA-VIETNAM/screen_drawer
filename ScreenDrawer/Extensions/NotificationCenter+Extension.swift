//
//  NotificationCenter+Extension.swift
//  QuickDraw
//
//  Created by Max Chuquimia on 31/3/19.
//  Copyright © 2019 Max Chuquimia. All rights reserved.
//

import Foundation

extension NotificationCenter {
    // These can act like strongly-typed NSNotifications
    static let recordButtonPressed: Handler<Void> = .init()
    static let saveButtonPressed: Handler<Void> = .init()
    static let copyButtonPressed: Handler<Void> = .init()
    static let screenshotSuccessNotificationPressed: Handler<Void> = .init()
    static let selectScreenDrawNotification: Handler<Void> = .init()
    static let selectShorcutsNotification: Handler<Void> = .init()
    static let selectPrefercentsNotification: Handler<Void> = .init()
    static let defaultColorChanged: Handler<Int> = .init()

}
