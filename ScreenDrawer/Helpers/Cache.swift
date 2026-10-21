import Foundation

final class Cache<Key: Hashable, Value> {

    private var data: [Key: Value] = [:]

    subscript(key: Key) -> Value? {
        set(newValue) {
            data[key] = newValue
        }
        get {
            return data[key]
        }
    }

}
