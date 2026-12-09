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
    /// Click-through mode: the drawings stay on screen while clicks and keys reach the apps underneath
    static let isPassThrough: Watchable<Bool> = .init(false)

}
