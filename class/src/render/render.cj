package kb.render

import kb.domain.*
import kb.query.*
import std.collection.*

// ============================================================
// AnsiColor — ANSI 颜色码
// ============================================================
public enum AnsiColor {
    | Reset | Black | Red | Green | Yellow | Blue | Magenta | Cyan | White
    | BrightBlack | BrightRed | BrightGreen | BrightYellow
    | BrightBlue | BrightMagenta | BrightCyan | BrightWhite

    public func code(): String {
        match (this) {
            case Reset => "\u{001b}[0m"
            case Black => "\u{001b}[30m"
            case Red => "\u{001b}[31m"
            case Green => "\u{001b}[32m"
            case Yellow => "\u{001b}[33m"
            case Blue => "\u{001b}[34m"
            case Magenta => "\u{001b}[35m"
            case Cyan => "\u{001b}[36m"
            case White => "\u{001b}[37m"
            case BrightBlack => "\u{001b}[90m"
            case BrightRed => "\u{001b}[91m"
            case BrightGreen => "\u{001b}[92m"
            case BrightYellow => "\u{001b}[93m"
            case BrightBlue => "\u{001b}[94m"
            case BrightMagenta => "\u{001b}[95m"
            case BrightCyan => "\u{001b}[96m"
            case BrightWhite => "\u{001b}[97m"
        }
    }

    public static func color(text: String, color: AnsiColor): String {
        "${color.code()}${text}${AnsiColor.Reset.code()}"
    }

    public static func bold(text: String): String {
        "\u{001b}[1m${text}\u{001b}[0m"
    }
}

// ============================================================
// Theme — 主题接口
// ============================================================
public interface Theme {
    func name(): String
    func headerColor(): AnsiColor
    func courseColors(): ArrayList<AnsiColor>
    func weekdayColor(): AnsiColor
    func timeColor(): AnsiColor
    func locationColor(): AnsiColor
    func separatorStyle(): String
    func borderColor(): AnsiColor
}

// ---- DefaultTheme: 默认主题 ----
public class DefaultTheme <: Theme {
    public func name(): String { "default" }

    public func headerColor(): AnsiColor { AnsiColor.BrightCyan }
    public func courseColors(): ArrayList<AnsiColor> {
        ArrayList.of(AnsiColor.BrightGreen, AnsiColor.BrightYellow,
                     AnsiColor.BrightMagenta, AnsiColor.BrightBlue,
                     AnsiColor.Green, AnsiColor.Yellow)
    }
    public func weekdayColor(): AnsiColor { AnsiColor.BrightWhite }
    public func timeColor(): AnsiColor { AnsiColor.Cyan }
    public func locationColor(): AnsiColor { AnsiColor.Yellow }
    public func separatorStyle(): String { "─" }
    public func borderColor(): AnsiColor { AnsiColor.BrightBlack }
}

// ---- DarkTheme: 暗色主题 ----
public class DarkTheme <: Theme {
    public func name(): String { "dark" }

    public func headerColor(): AnsiColor { AnsiColor.BrightBlue }
    public func courseColors(): ArrayList<AnsiColor> {
        ArrayList.of(AnsiColor.BrightCyan, AnsiColor.BrightGreen,
                     AnsiColor.Cyan, AnsiColor.Green)
    }
    public func weekdayColor(): AnsiColor { AnsiColor.White }
    public func timeColor(): AnsiColor { AnsiColor.BrightBlack }
    public func locationColor(): AnsiColor { AnsiColor.BrightBlack }
    public func separatorStyle(): String { "=" }
    public func borderColor(): AnsiColor { AnsiColor.BrightBlack }
}

// ---- WarmTheme: 暖色主题 ----
public class WarmTheme <: Theme {
    public func name(): String { "warm" }

    public func headerColor(): AnsiColor { AnsiColor.BrightRed }
    public func courseColors(): ArrayList<AnsiColor> {
        ArrayList.of(AnsiColor.BrightYellow, AnsiColor.BrightRed,
                     AnsiColor.Yellow, AnsiColor.Magenta)
    }
    public func weekdayColor(): AnsiColor { AnsiColor.BrightYellow }
    public func timeColor(): AnsiColor { AnsiColor.Yellow }
    public func locationColor(): AnsiColor { AnsiColor.BrightMagenta }
    public func separatorStyle(): String { "~" }
    public func borderColor(): AnsiColor { AnsiColor.Red }
}

// ============================================================
// Mascot — 吉祥物接口
// ============================================================
public interface Mascot {
    func name(): String
    // 按场景返回形象字符画
    func greeting(): String       // 欢迎
    func normal(): String         // 普通
    func happy(): String          // 开心（有课时）
    func relaxing(): String       // 放松（无课时）
    func thinking(): String       // 思考（搜索时）
}

// ---- CatMascot: 猫咪吉祥物 ----
public class CatMascot <: Mascot {
    public func name(): String { "cat" }

    public func greeting(): String {
        "  /\\_/\\  \n" +
        " ( o.o ) 喵~ 欢迎使用 kb!\n" +
        "  > ^ <  \n"
    }

    public func normal(): String {
        "  /\\_/\\  \n" +
        " ( -.- ) \n" +
        "  > ^ <  \n"
    }

    public func happy(): String {
        "  /\\_/\\  \n" +
        " ( ^.^ ) 有课也要加油哦!\n" +
        "  > ^ <  \n"
    }

    public func relaxing(): String {
        "  /\\_/\\  \n" +
        " ( ~.~ ) zzz 没课就是爽~\n" +
        "  > ^ <  \n"
    }

    public func thinking(): String {
        "  /\\_/\\  \n" +
        " ( ?.? ) 让我找找...\n" +
        "  > ^ <  \n"
    }
}

// ---- DogMascot: 狗狗吉祥物 ----
public class DogMascot <: Mascot {
    public func name(): String { "dog" }

    public func greeting(): String {
        "  / \\__\n" +
        " (  @\\___  汪! 欢迎使用 kb!\n" +
        " /  O\n" +
        "/  (_____/\n"
    }

    public func normal(): String {
        "  / \\__\n" +
        " (  @\\___\n" +
        " /  O\n"
    }

    public func happy(): String {
        "  / \\__\n" +
        " (  @\\___  汪汪! 今天有课哦!\n" +
        " /  O\n"
    }

    public func relaxing(): String {
        "  / \\__\n" +
        " (  -\\___  zzz... 汪~\n" +
        " /  O\n"
    }

    public func thinking(): String {
        "  / \\__\n" +
        " (  ?\\___  嗯... 汪?\n" +
        " /  O\n"
    }
}

// ============================================================
// ThemeRegistry — 主题注册表
// ============================================================
public class ThemeRegistry {
    let themes: HashMap<String, Theme>

    public init() {
        this.themes = HashMap<String, Theme>()
        themes.add("default", DefaultTheme())
        themes.add("dark", DarkTheme())
        themes.add("warm", WarmTheme())
    }

    public func getTheme(name: String): Theme {
        themes.get(name) ?? DefaultTheme()
    }

    public func availableThemes(): ArrayList<String> {
        let names = ArrayList<String>()
        for (key in themes.keys()) {
            names.add(key)
        }
        names
    }
}

// ============================================================
// MascotRegistry — 吉祥物注册表
// ============================================================
public class MascotRegistry {
    let mascots: HashMap<String, Mascot>

    public init() {
        this.mascots = HashMap<String, Mascot>()
        mascots.add("cat", CatMascot())
        mascots.add("dog", DogMascot())
    }

    public func getMascot(name: String): Mascot {
        mascots.get(name) ?? CatMascot()
    }

    public func availableMascots(): ArrayList<String> {
        let names = ArrayList<String>()
        for (key in mascots.keys()) {
            names.add(key)
        }
        names
    }
}

// ============================================================
// Renderer — 渲染器 (将 QueryResult 渲染为彩色终端字符串)
// ============================================================
public class Renderer {
    let theme: Theme
    let mascot: Mascot

    public init(theme: Theme, mascot: Mascot) {
        this.theme = theme
        this.mascot = mascot
    }

    public func render(result: QueryResult): String {
        match (result) {
            case QueryResult.DayView(date, week, weekday, sessions) =>
                renderDayView(date, week, weekday, sessions)
            case QueryResult.WeekView(week, days) =>
                renderWeekView(week, days)
            case QueryResult.CurrentClassView(current, next, countdown) =>
                renderCurrentClassView(current, next, countdown)
            case QueryResult.SearchResults(keyword, matches, _) =>
                renderSearchResults(keyword, matches)
            case QueryResult.MetaView(date, week, weekday, totalWeeks,
                          daysUntilEnd, sessionCount, courseCount) =>
                renderMetaView(date, week, weekday, totalWeeks, daysUntilEnd, sessionCount, courseCount)
            case QueryResult.AllView(semester) =>
                renderAllView(semester)
        }
    }

    // ---- DayView 渲染 ----
    private func renderDayView(date: String, week: Int64, weekday: Weekday,
                                sessions: ArrayList<CourseSession>): String {
        let sep = theme.separatorStyle()
        let hdr = AnsiColor.color(AnsiColor.bold("${date} 第${week}周 ${weekday.toChinese()}"), theme.headerColor())
        let line = AnsiColor.color(repeatStr(sep, 50), theme.borderColor())

        var output: String = "\n${line}\n${hdr}\n${line}\n"

        if (sessions.size == 0) {
            output += "\n  ${mascot.relaxing()}\n"
            output += AnsiColor.color("  今日无课，享受美好一天!", AnsiColor.Green)
            output += "\n"
        } else {
            let colors = theme.courseColors()
            var idx = 0
            for (s in sessions) {
                let courseColor = colors[idx % colors.size]
                output += "\n"
                output += AnsiColor.color(
                    AnsiColor.bold("  ${s.course.name}"),
                    courseColor
                )
                output += "\n"
                output += "  ${AnsiColor.color("时间", theme.timeColor())}: 第${s.timeSlot.startPeriod}-${s.timeSlot.endPeriod}节"
                output += "  ${AnsiColor.color("地点", theme.locationColor())}: ${s.location}"
                if (s.course.teacher.size > 0) {
                    output += "  教师: ${s.course.teacher}"
                }
                output += "\n  ${AnsiColor.color("周次", theme.timeColor())}: ${s.weekPattern.toString()}"
                output += "\n"
                idx += 1
            }
            output += "\n  ${mascot.happy()}\n"
        }
        output += "${line}\n"
        output
    }

    // ---- WeekView 渲染 ----
    private func renderWeekView(week: Int64, days: ArrayList<QueryResult>): String {
        let sep = theme.separatorStyle()
        let hdr = AnsiColor.color(AnsiColor.bold("第${week}周 课表总览"), theme.headerColor())
        let line = AnsiColor.color(repeatStr(sep, 60), theme.borderColor())

        var output: String = "\n${line}\n${hdr}\n${line}\n"

        for (day in days) {
            match (day) {
                case QueryResult.DayView(date, week, weekday, sessions) =>
                    if (sessions.size > 0) {
                        output += "\n${AnsiColor.color(AnsiColor.bold("  ${weekday.toChinese()} ${date}"), theme.weekdayColor())}"
                        let colors = theme.courseColors()
                        var idx = 0
                        for (s in sessions) {
                            let courseColor = colors[idx % colors.size]
                            output += "\n    ${AnsiColor.color(s.course.name, courseColor)}"
                            output += "  ${s.timeSlot.startPeriod}-${s.timeSlot.endPeriod}节"
                            output += "  ${s.location}"
                            idx += 1
                        }
                        output += "\n"
                    }
                case _ => ()
            }
        }

        output += "\n${line}\n"
        output
    }

    // ---- 当前课视图 ----
    private func renderCurrentClassView(current: ?CourseSession,
                                         next: ?CourseSession,
                                         countdown: ?Int64): String {
        let sep = theme.separatorStyle()
        let line = AnsiColor.color(repeatStr(sep, 40), theme.borderColor())
        var output = "\n${line}\n"

        match (current) {
            case Some(cs) =>
                output += AnsiColor.color(AnsiColor.bold("  正在上课:"), theme.headerColor())
                output += "\n"
                output += "  ${AnsiColor.color(cs.course.name, AnsiColor.BrightGreen)}"
                output += "  ${cs.timeSlot.startPeriod}-${cs.timeSlot.endPeriod}节"
                output += "  ${cs.location}"
                match (countdown) {
                    case Some(cd) =>
                        output += "\n  ${AnsiColor.color("距下课: ${cd} 分钟", theme.timeColor())}"
                    case None => ()
                }
                output += "\n"
            case None =>
                output += AnsiColor.color("  当前没有在上课", AnsiColor.Yellow)
                output += "\n"
        }

        match (next) {
            case Some(ns) =>
                output += AnsiColor.color(AnsiColor.bold("  下一节课:"), theme.headerColor())
                output += "\n"
                output += "  ${AnsiColor.color(ns.course.name, AnsiColor.BrightBlue)}"
                output += "  ${ns.timeSlot.startPeriod}-${ns.timeSlot.endPeriod}节"
                output += "  ${ns.location}"
                output += "\n"
            case None =>
                output += AnsiColor.color("  今天没有更多课了!", AnsiColor.Green)
                output += "\n  ${mascot.relaxing()}"
                output += "\n"
        }

        output += "${line}\n"
        output
    }

    // ---- 搜索结果渲染 ----
    private func renderSearchResults(keyword: String,
                                      matches: ArrayList<CourseSession>): String {
        let sep = theme.separatorStyle()
        let line = AnsiColor.color(repeatStr(sep, 50), theme.borderColor())
        var output: String = "\n${mascot.thinking()}\n"
        output += "${line}\n"
        output += AnsiColor.color(AnsiColor.bold("  搜索 \"${keyword}\" 结果: ${matches.size} 条"), theme.headerColor())
        output += "\n${line}\n"

        if (matches.size == 0) {
            output += AnsiColor.color("  未找到匹配结果", AnsiColor.Yellow)
            output += "\n"
        } else {
            let colors = theme.courseColors()
            var idx = 0
            for (s in matches) {
                let c = colors[idx % colors.size]
                output += "\n  ${AnsiColor.color(s.course.name, c)}"
                output += "  ${s.timeSlot.toShortString()}  ${s.location}"
                if (s.course.teacher.size > 0) {
                    output += "  ${s.course.teacher}"
                }
                output += "\n"
                idx += 1
            }
        }
        output += "${line}\n"
        output
    }

    // ---- 元信息渲染 ----
    private func renderMetaView(date: String, week: Int64, weekday: Weekday,
                                 totalWeeks: Int64, daysUntilEnd: Int64,
                                 sessionCount: Int64, courseCount: Int64): String {
        let sep = theme.separatorStyle()
        let line = AnsiColor.color(repeatStr(sep, 40), theme.borderColor())
        let progress = if (totalWeeks > 0) { week * 100 / totalWeeks } else { 0 }

        var output: String = "\n${mascot.normal()}\n"
        output += "${line}\n"
        output += AnsiColor.color(AnsiColor.bold("  学期信息"), theme.headerColor())
        output += "\n${line}\n"
        output += "  今天: ${AnsiColor.color(date, theme.weekdayColor())}"
        output += "  ${AnsiColor.color("第${week}周 ${weekday.toChinese()}", AnsiColor.BrightWhite)}"
        output += "\n"
        output += "  学期进度: ${AnsiColor.color("${progress}%", AnsiColor.BrightGreen)}"
        output += "  (第${week}/${totalWeeks}周)"
        output += "\n"
        let endColor = if (daysUntilEnd < 14) { AnsiColor.BrightRed } else { AnsiColor.Green }
        output += "  距学期结束: ${AnsiColor.color("${daysUntilEnd} 天", endColor)}"
        output += "\n"
        output += "  课程数: ${courseCount}  排课单元: ${sessionCount}"
        output += "\n"
        output += "${line}\n"
        output
    }

    // ---- 全部课表渲染 ----
    private func renderAllView(semester: Semester): String {
        let sep = theme.separatorStyle()
        let line = AnsiColor.color(repeatStr(sep, 60), theme.borderColor())
        var output: String = "\n${line}\n"
        output += AnsiColor.color(AnsiColor.bold("  整学期课表 (共${semester.sessionCount()}条排课)"), theme.headerColor())
        output += "\n${line}\n"

        let colors = theme.courseColors()
        var idx = 0
        for (s in semester.sessions) {
            let c = colors[idx % colors.size]
            output += "\n  ${AnsiColor.color(s.course.name, c)}"
            output += "  ${s.timeSlot.toShortString()}  ${s.location}"
            output += "  ${s.weekPattern.toString()}"
            idx += 1
        }
        output += "\n${line}\n"
        output
    }

    private func repeatStr(s: String, times: Int64): String {
        var result = ""
        for (_ in 0..times) {
            result += s
        }
        result
    }
}
