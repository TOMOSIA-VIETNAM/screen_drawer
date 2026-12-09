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

func die(file: String = #file, function: String = #function, line: Int = #line) -> Never { fatalError("\(file):\(function):\(line)") } // unreachable: ends the test process

func Log(_ items: Any..., highlighted: Bool = false, file: String = #file) {
    let icon = highlighted ? "🔵" : "⚪️"
    print(items.reduce(icon + logPrefix(file: file), { $0 + " \($1)" }))
}

func LogError(_ items: Any..., file: String = #file) {
    print(items.reduce("🔴" + logPrefix(file: file), { $0 + " \($1)" }))
}

private func logPrefix(file: String) -> String {
    // `components(separatedBy:)` always returns at least one element
    let name = file.components(separatedBy: "/").last!.replacingOccurrences(of: ".swift", with: "")
    return " [\(name)]"
}
