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

import UserNotifications

/// The real notification center behind `Screenshotter` and `NotificationDelegate`; unit tests inject fakes in its place
enum SystemNotifications {
    static let deliver: (UNNotificationRequest) -> Void = { UNUserNotificationCenter.current().add($0) }

    static let removeDelivered: () -> Void = { UNUserNotificationCenter.current().removeAllDeliveredNotifications() }

    static let requestAuthorization: (UNAuthorizationOptions, @escaping (Bool, Error?) -> Void) -> Void = {
        UNUserNotificationCenter.current().requestAuthorization(options: $0, completionHandler: $1)
    }
}
