package kb.config

import kb.domain.*
import std.fs.*

// ============================================================
// Credentials — 凭证值对象（敏感信息）
// ============================================================
public struct Credentials {
    public let studentId: String
    public let password: String

    public init(studentId: String, password: String) {
        this.studentId = studentId
        this.password = password
    }

    public func masked(): String {
        if (studentId.size <= 4) {
            return "***"
        }
        var result = ""
        var i: Int64 = 0
        for (c in studentId.runes()) {
            if (i < 2) {
                result += "${c}"
            }
            i += 1
        }
        result += "****"
        i = 0
        let total = studentId.size
        for (c in studentId.runes()) {
            if (i >= total - 2) {
                result += "${c}"
            }
            i += 1
        }
        result
    }

    public func toString(): String {
        "Credentials(${masked()})"
    }
}

// ============================================================
// AppConfig — 用户配置聚合根 (class)
// ============================================================
public class AppConfig {
    public var schoolId: String
    public var scheduleUrl: String
    public var credentials: Credentials
    public var semesterStartDate: String
    public var weekStartDay: Weekday
    public var themeName: String
    public var mascotName: String

    public init(
        schoolId: String,
        scheduleUrl: String,
        studentId: String,
        password: String,
        semesterStartDate: String,
        weekStartDay: Weekday,
        themeName: String,
        mascotName: String
    ) {
        this.schoolId = schoolId
        this.scheduleUrl = scheduleUrl
        this.credentials = Credentials(studentId, password)
        this.semesterStartDate = semesterStartDate
        this.weekStartDay = weekStartDay
        this.themeName = themeName
        this.mascotName = mascotName
    }

    public static func defaultConfig(): AppConfig {
        AppConfig(
            "NEU",
            "https://jwxt.neu.edu.cn/jwapp/sys/homeapp/home/index.html",
            "",
            "",
            "2025-09-01",
            Weekday.Monday,
            "default",
            "cat"
        )
    }

    // 序列化为简单文本格式 (每行 key=value)
    public func serialize(): String {
        var s = ""
        s += "schoolId=${schoolId}\n"
        s += "scheduleUrl=${scheduleUrl}\n"
        s += "studentId=${credentials.studentId}\n"
        s += "password=${credentials.password}\n"
        s += "semesterStartDate=${semesterStartDate}\n"
        s += "weekStartDay=${weekStartDay.toChinese()}\n"
        s += "themeName=${themeName}\n"
        s += "mascotName=${mascotName}\n"
        s
    }

    // 从文本格式反序列化
    public static func deserialize(content: String): AppConfig {
        let config = defaultConfig()
        // 统一换行符: \r\n → \n
        var normalized = ""
        for (c in content.runes()) {
            match (c) {
                case '\r' => ()  // 跳过 \r
                case _ => normalized += "${c}"
            }
        }
        let lines = normalized.split("\n")
        for (line in lines) {
            let trimmed = line.trimEnd()  // 去除尾部空格
            if (trimmed.size == 0) { continue }
            let parts = trimmed.split("=")
            if (parts.size >= 2) {
                let key = parts[0]
                var value = parts[1]
                for (i in 2..parts.size) {
                    value += "=" + parts[i]
                }
                match (key) {
                    case "schoolId" => config.schoolId = value
                    case "scheduleUrl" => config.scheduleUrl = value
                    case "studentId" => config.credentials = Credentials(value, config.credentials.password)
                    case "password" => config.credentials = Credentials(config.credentials.studentId, value)
                    case "semesterStartDate" => config.semesterStartDate = value
                    case "weekStartDay" =>
                        config.weekStartDay = if (value == "周日") { Weekday.Sunday } else { Weekday.Monday }
                    case "themeName" => config.themeName = value
                    case "mascotName" => config.mascotName = value
                    case _ => ()
                }
            }
        }
        config
    }

}

// ============================================================
// ConfigRepository — 配置持久化 (文本文件读写)
// ============================================================
public class ConfigRepository {
    let configPath: String

    public init(dataDir: String) {
        this.configPath = "${dataDir}/config.txt"
    }

    public func load(): ?AppConfig {
        try {
            let bytes = File.readFrom(configPath)
            let content = String.fromUtf8(bytes)
            Some(AppConfig.deserialize(content))
        } catch (_) {
            None
        }
    }

    public func save(config: AppConfig): Bool {
        let content = config.serialize()
        // 从 configPath 反推目录
        let dirPath = parentDir(configPath)
        if (!exists(Path(dirPath))) {
            try {
                Directory.create(Path(dirPath), recursive: true)
            } catch (_) {
                return false
            }
        }
        try {
            File.writeTo(Path(configPath), content.toArray())
            true
        } catch (_) {
            false
        }
    }

    private func parentDir(path: String): String {
        var lastSep: Int64 = -1
        var i: Int64 = 0
        for (c in path.runes()) {
            match (c) {
                case '/' => lastSep = i
                case '\\' => lastSep = i
                case _ => ()
            }
            i += 1
        }
        if (lastSep <= 0) {
            return "."
        }
        // 返回最后一个分隔符之前的部分
        var result = ""
        var j: Int64 = 0
        for (c in path.runes()) {
            if (j >= lastSep) { break }
            result += "${c}"
            j += 1
        }
        result
    }

    public func exists(): Bool {
        exists(Path(configPath))
    }
}
