package kb.capture

import std.collection.*
import std.convert.*

// ============================================================
// JsonValue — JSON 值 enum
// ============================================================
public enum JsonValue {
    | JsonNull
    | JsonBool(Bool)
    | JsonNumber(Int64)
    | JsonString(String)
    | JsonArray(ArrayList<JsonValue>)
    | JsonObject(HashMap<String, JsonValue>)
}

// ============================================================
// JsonParser — 递归下降 JSON 解析器
// ============================================================
public class JsonParser {
    let runes: ArrayList<Rune>
    var pos: Int64

    public init(input: String) {
        var rs = ArrayList<Rune>()
        for (c in input.runes()) {
            rs.add(c)
        }
        this.runes = rs
        this.pos = 0
    }

    /// 顶层解析入口
    public func parse(): JsonValue {
        skipWhitespace()
        parseValue()
    }

    // ---- 内部: 值解析 ----

    private func parseValue(): JsonValue {
        skipWhitespace()
        if (pos >= runes.size) {
            return JsonValue.JsonNull
        }
        let c = current()
        match (c) {
            case '{' => parseObject()
            case '[' => parseArray()
            case '"' => parseString()
            case 't' => parseLiteral("true", JsonValue.JsonBool(true))
            case 'f' => parseLiteral("false", JsonValue.JsonBool(false))
            case 'n' => parseLiteral("null", JsonValue.JsonNull)
            case _ =>
                if (isDigit(c) || isMinus(c)) {
                    parseNumber()
                } else {
                    JsonValue.JsonNull
                }
        }
    }

    // ---- 内部: 对象解析 ----

    private func parseObject(): JsonValue {
        advance()  // skip '{'
        let map = HashMap<String, JsonValue>()
        skipWhitespace()
        match (current()) {
            case '}' =>
                advance()
                return JsonValue.JsonObject(map)
            case _ => ()
        }
        while (true) {
            skipWhitespace()
            let key = parseStringRaw()
            skipWhitespace()
            match (current()) {
                case ':' => advance()
                case _ => ()
            }
            skipWhitespace()
            let value = parseValue()
            map.add(key, value)
            skipWhitespace()
            match (current()) {
                case '}' =>
                    advance()
                    break
                case ',' => advance()
                case _ => ()
            }
        }
        JsonValue.JsonObject(map)
    }

    // ---- 内部: 数组解析 ----

    private func parseArray(): JsonValue {
        advance()  // skip '['
        let list = ArrayList<JsonValue>()
        skipWhitespace()
        match (current()) {
            case ']' =>
                advance()
                return JsonValue.JsonArray(list)
            case _ => ()
        }
        while (true) {
            skipWhitespace()
            let value = parseValue()
            list.add(value)
            skipWhitespace()
            match (current()) {
                case ']' =>
                    advance()
                    break
                case ',' => advance()
                case _ => ()
            }
        }
        JsonValue.JsonArray(list)
    }

    // ---- 内部: 字符串解析 ----

    private func parseString(): JsonValue {
        JsonValue.JsonString(parseStringRaw())
    }

    private func parseStringRaw(): String {
        advance()  // skip opening '"'
        var result = ""
        while (pos < runes.size) {
            let c = current()
            match (c) {
                case '"' =>
                    advance()
                    return result
                case '\\' =>
                    advance()
                    if (pos < runes.size) {
                        let esc = current()
                        advance()
                        match (esc) {
                            case '"' => result += "\""
                            case '\\' => result += "\\"
                            case '/' => result += "/"
                            case 'n' => result += "\n"
                            case 'r' => result += "\r"
                            case 't' => result += "\t"
                            case 'u' =>
                                let hex = readHex4()
                                let codePoint = hexToInt64(hex)
                                result += codePointToStr(codePoint)
                            case _ => result += "${esc}"
                        }
                    }
                case _ =>
                    result += "${c}"
                    advance()
            }
        }
        result
    }

    // ---- 内部: 数字解析 ----

    private func parseNumber(): JsonValue {
        var numStr = ""
        if (isMinus(current())) {
            numStr += "-"
            advance()
        }
        while (pos < runes.size && isDigit(current())) {
            numStr += "${current()}"
            advance()
        }
        let n = Int64.tryParse(numStr) ?? 0
        JsonValue.JsonNumber(n)
    }

    // ---- 内部: 字面量解析 (true/false/null) ----

    private func parseLiteral(expected: String, value: JsonValue): JsonValue {
        for (ec in expected.runes()) {
            if (pos < runes.size) {
                // 直接推进（因为已通过首字符判断进入此分支）
                advance()
            }
        }
        value
    }

    // ---- 内部: 辅助方法 ----

    private func skipWhitespace(): Unit {
        while (pos < runes.size) {
            let c = current()
            match (c) {
                case ' ' => advance()
                case '\t' => advance()
                case '\n' => advance()
                case '\r' => advance()
                case _ => break
            }
        }
    }

    private func current(): Rune {
        // 返回当前位置的字符；调用者应先检查 pos < runes.size
        runes[pos]
    }

    private func advance(): Unit {
        pos += 1
    }

    private func isDigit(c: Rune): Bool {
        match (c) {
            case '0' => true
            case '1' => true
            case '2' => true
            case '3' => true
            case '4' => true
            case '5' => true
            case '6' => true
            case '7' => true
            case '8' => true
            case '9' => true
            case _ => false
        }
    }

    private func isMinus(c: Rune): Bool {
        match (c) {
            case '-' => true
            case _ => false
        }
    }

    private func isHexDigit(c: Rune): Bool {
        match (c) {
            case '0' => true
            case '1' => true
            case '2' => true
            case '3' => true
            case '4' => true
            case '5' => true
            case '6' => true
            case '7' => true
            case '8' => true
            case '9' => true
            case 'a' => true
            case 'b' => true
            case 'c' => true
            case 'd' => true
            case 'e' => true
            case 'f' => true
            case 'A' => true
            case 'B' => true
            case 'C' => true
            case 'D' => true
            case 'E' => true
            case 'F' => true
            case _ => false
        }
    }

    private func readHex4(): String {
        var hex = ""
        for (_ in 0..4) {
            if (pos < runes.size && isHexDigit(current())) {
                hex += "${current()}"
                advance()
            }
        }
        hex
    }

    private func hexToInt64(hex: String): Int64 {
        var result: Int64 = 0
        for (c in hex.runes()) {
            result *= 16
            match (c) {
                case '0' => result += 0
                case '1' => result += 1
                case '2' => result += 2
                case '3' => result += 3
                case '4' => result += 4
                case '5' => result += 5
                case '6' => result += 6
                case '7' => result += 7
                case '8' => result += 8
                case '9' => result += 9
                case 'a' => result += 10
                case 'b' => result += 11
                case 'c' => result += 12
                case 'd' => result += 13
                case 'e' => result += 14
                case 'f' => result += 15
                case 'A' => result += 10
                case 'B' => result += 11
                case 'C' => result += 12
                case 'D' => result += 13
                case 'E' => result += 14
                case 'F' => result += 15
                case _ => ()
            }
        }
        result
    }

    private func codePointToStr(cp: Int64): String {
        // Unicode 代码点 → UTF-8 字符串
        if (cp <= 0x7F) {
            runeFromInt(cp)
        } else if (cp <= 0x7FF) {
            let b1 = 0xC0 | (cp >> 6)
            let b2 = 0x80 | (cp & 0x3F)
            "${runeFromInt(b1)}${runeFromInt(b2)}"
        } else {
            let b1 = 0xE0 | (cp >> 12)
            let b2 = 0x80 | ((cp >> 6) & 0x3F)
            let b3 = 0x80 | (cp & 0x3F)
            "${runeFromInt(b1)}${runeFromInt(b2)}${runeFromInt(b3)}"
        }
    }

    private func runeFromInt(n: Int64): String {
        match (n) {
            case 0 => "\0"
            case 9 => "\t"
            case 10 => "\n"
            case 13 => "\r"
            case 32 => " "
            case 34 => "\""
            case 92 => "\\"
            case _ =>
                if (n >= 32 && n <= 126) {
                    asciiChar(n)
                } else {
                    ""
                }
        }
    }

    private func asciiChar(n: Int64): String {
        let ascii = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
        var i: Int64 = 0
        for (c in ascii.runes()) {
            if (i == n - 32) {
                return "${c}"
            }
            i += 1
        }
        ""
    }

    // ---- 公开辅助: JsonValue → JSON 字符串 (调试用) ----
    public static func format(value: JsonValue, indent: String): String {
        match (value) {
            case JsonNull => "null"
            case JsonBool(b) => if (b) { "true" } else { "false" }
            case JsonNumber(n) => "${n}"
            case JsonString(s) => "\"${s}\""
            case JsonArray(arr) =>
                var s = "["
                var first = true
                for (v in arr) {
                    if (!first) { s += "," }
                    first = false
                    s += format(v, indent)
                }
                s += "]"
                s
            case JsonObject(map) =>
                var s = "{"
                var first = true
                for (key in map.keys()) {
                    if (!first) { s += "," }
                    first = false
                    s += "\"${key}\":"
                    match (map.get(key)) {
                        case Some(v) => s += format(v, indent)
                        case None => s += "null"
                    }
                }
                s += "}"
                s
        }
    }
}
