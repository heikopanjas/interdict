import Foundation

/// Closes a JSON text that breaks off anywhere, so that what has arrived can be decoded.
internal enum PartialJSON {
    private static let quote = UInt8(ascii: "\"")
    private static let backslash = UInt8(ascii: "\\")

    /// Keeps a string value that breaks off up to its last whole character, drops any other unfinished member or element, and closes
    /// the open objects and arrays.
    internal static func closed(_ text: String) -> Data {
        let bytes = Array(text.utf8)
        var closers: [UInt8] = []
        /// The end of the last whole value, or of the last bracket that opened an object or array.
        var end = 0
        var expectsKey = false
        var index = 0
        while index < bytes.count {
            switch bytes[index] {
                case Self.quote:
                    let string = Self.scanString(in: bytes, from: index + 1)
                    guard let next = string.next else {
                        if expectsKey == false {
                            return Data(bytes[..<string.readableEnd] + [Self.quote] + closers.reversed())
                        }
                        return Data(bytes[..<end] + closers.reversed())
                    }
                    index = next
                    if expectsKey == false {
                        end = index
                    }
                    continue
                case UInt8(ascii: "{"):
                    closers.append(UInt8(ascii: "}"))
                    expectsKey = true
                    end = index + 1
                case UInt8(ascii: "["):
                    closers.append(UInt8(ascii: "]"))
                    expectsKey = false
                    end = index + 1
                case UInt8(ascii: "}"), UInt8(ascii: "]"):
                    _ = closers.popLast()
                    expectsKey = false
                    end = index + 1
                case UInt8(ascii: ","):
                    end = index
                    expectsKey = closers.last == UInt8(ascii: "}")
                case UInt8(ascii: ":"):
                    expectsKey = false
                default:
                    // Part of a number or literal, which counts once the comma or bracket after it has arrived.
                    break
            }
            index += 1
        }
        return Data(bytes[..<end] + closers.reversed())
    }

    /// Reads a string from after its opening quote. `next` is the index after its closing quote, or `nil` when it breaks off.
    /// `readableEnd` is the end of its last whole character: an unfinished escape or half a surrogate pair cannot be decoded.
    private static func scanString(in bytes: [UInt8], from start: Int) -> (next: Int?, readableEnd: Int) {
        var index = start
        var readableEnd = start
        while index < bytes.count {
            if bytes[index] == Self.quote {
                return (index + 1, index)
            }
            var length = 1
            var isHighSurrogate = false
            if bytes[index] == Self.backslash {
                let isUnicode = index + 1 < bytes.count && bytes[index + 1] == UInt8(ascii: "u")
                length = (isUnicode == true) ? 6 : 2
                if index + length > bytes.count {
                    return (nil, readableEnd)
                }
                if isUnicode == true {
                    let code = UInt16(String(decoding: bytes[index + 2 ..< index + 6], as: UTF8.self), radix: 16)
                    isHighSurrogate = code.map { UTF16.isLeadSurrogate($0) } == true
                }
            }
            index += length
            if isHighSurrogate == false {
                readableEnd = index
            }
        }
        return (nil, readableEnd)
    }
}
