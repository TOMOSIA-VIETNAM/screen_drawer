import Foundation

func Copy(_ key: String) -> String {
    return NSLocalizedString(key, tableName: "Copy", bundle: Bundle.main, comment: key)
}

func Copy(_ key: String, _ value: String...) -> String {
    let format = NSLocalizedString(key, tableName: "Copy", bundle: Bundle.main, comment: key)
    return String(format: format, arguments: value)
}

