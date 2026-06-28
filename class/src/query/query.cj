package kb.query

import kb.domain.*
import kb.calendar.*
import std.collection.*
import std.convert.*

// ============================================================
// Query — 查询意图 sealed enum
// ============================================================
public enum Query {
    | Today
    | Tomorrow
    | Yesterday
    | Day(String)          // 指定日期 "2025-09-15"
    | Week(Int64)          // 第N周
    | CurrentWeek
    | PrevWeek
    | NextWeek
    | CurrentClass(String) // 当前时刻 "14:30"
    | NextClass(String)    // 下一节课
    | Search(String)       // 搜索关键词
    | All
    | Meta                 // 学期元信息
}

// ============================================================
// QueryResult — 查询结果 sealed enum
// ============================================================
public enum QueryResult {
    | DayView(String, Int64, Weekday, ArrayList<CourseSession>)
    | WeekView(Int64, ArrayList<QueryResult>)
    | CurrentClassView(?CourseSession, ?CourseSession, ?Int64)
    | SearchResults(String, ArrayList<CourseSession>, ArrayList<String>)
    | MetaView(String, Int64, Weekday, Int64, Int64, Int64, Int64)
    | AllView(Semester)
}

// ============================================================
// QueryEngine — 查询求解器 (纯计算, 不持有 I/O)
// ============================================================
public class QueryEngine {
    public init() {}

    // ---- 主入口 ----
    public func execute(query: Query, semester: Semester, calendar: SemesterCalendar,
                        todayStr: String, currentTime: String): QueryResult {
        match (query) {
            case Today =>
                buildDayView(todayStr, semester, calendar)
            case Tomorrow =>
                let tomorrow = addDays(todayStr, 1)
                buildDayView(tomorrow, semester, calendar)
            case Yesterday =>
                let yesterday = addDays(todayStr, -1)
                buildDayView(yesterday, semester, calendar)
            case Day(dateStr) =>
                buildDayView(dateStr, semester, calendar)
            case Week(w) =>
                buildWeekView(w, semester, calendar)
            case CurrentWeek =>
                match (calendar.currentWeek(todayStr)) {
                    case Some(w) => buildWeekView(w, semester, calendar)
                    case None => QueryResult.WeekView(0, ArrayList<QueryResult>())
                }
            case PrevWeek =>
                match (calendar.currentWeek(todayStr)) {
                    case Some(w) => buildWeekView(w - 1, semester, calendar)
                    case None => QueryResult.WeekView(0, ArrayList<QueryResult>())
                }
            case NextWeek =>
                match (calendar.currentWeek(todayStr)) {
                    case Some(w) => buildWeekView(w + 1, semester, calendar)
                    case None => QueryResult.WeekView(0, ArrayList<QueryResult>())
                }
            case CurrentClass(_) =>
                buildCurrentClassView(todayStr, currentTime, semester, calendar)
            case NextClass(_) =>
                buildNextClassView(todayStr, currentTime, semester, calendar)
            case Search(keyword) =>
                buildSearchResults(keyword, semester)
            case All =>
                QueryResult.AllView(semester)
            case Meta =>
                buildMetaView(todayStr, semester, calendar)
        }
    }

    // ---- DayView 构建 ----
    private func buildDayView(dateStr: String, semester: Semester,
                               calendar: SemesterCalendar): QueryResult {
        match (calendar.dateToWeekAndWeekday(dateStr)) {
            case Some(pair) =>
                let week = pair[0]
                let weekday = pair[1]
                let sessions = filterSessionsByDate(week, weekday, semester)
                QueryResult.DayView(dateStr,week, weekday, sessions)
            case None =>
                QueryResult.DayView(dateStr,0, Weekday.Sunday, ArrayList<CourseSession>())
        }
    }

    // ---- WeekView 构建 ----
    private func buildWeekView(week: Int64, semester: Semester,
                                calendar: SemesterCalendar): QueryResult {
        let days = ArrayList<QueryResult>()
        // 从配置的周首日开始
        let wsDay = semester.weekStartDay
        for (i in 0..7) {
            let wd = Weekday.fromIndex((wsDay.toIndex() + i) % 7)
            match (calendar.weekAndWeekdayToDate(week, wd)) {
                case Some(dateStr) =>
                    let sessions = filterSessionsByDate(week, wd, semester)
                    days.add(QueryResult.DayView(dateStr,week, wd, sessions))
                case None => ()
            }
        }
        QueryResult.WeekView(week, days)
    }

    // ---- 当前课视图 ----
    private func buildCurrentClassView(dateStr: String, currentTime: String,
                                        semester: Semester,
                                        calendar: SemesterCalendar): QueryResult {
        match (calendar.dateToWeekAndWeekday(dateStr)) {
            case Some(pair) =>
                let week = pair[0]
                let weekday = pair[1]
                let sessions = filterSessionsByDate(week, weekday, semester)
                let currentMinute = parseTimeToMinutes(currentTime)

                var currentSession: ?CourseSession = None
                var nextSession: ?CourseSession = None
                var countdown: ?Int64 = None

                var minNextStart: Int64 = 24 * 60

                for (s in sessions) {
                    let startMin = getPeriodStartMinute(s.timeSlot.startPeriod, semester)
                    let endMin = getPeriodEndMinute(s.timeSlot.endPeriod, semester)

                    if (currentMinute >= startMin && currentMinute <= endMin) {
                        currentSession = Some(s)
                        countdown = Some(endMin - currentMinute)  // 距下课分钟
                    }
                }

                // 找下一节
                for (s in sessions) {
                    let startMin = getPeriodStartMinute(s.timeSlot.startPeriod, semester)
                    if (startMin > currentMinute && startMin < minNextStart) {
                        nextSession = Some(s)
                        minNextStart = startMin
                    }
                }

                match (nextSession) {
                    case Some(ns) =>
                        let nsStart = getPeriodStartMinute(ns.timeSlot.startPeriod, semester)
                        if (currentSession.isNone()) {
                            countdown = Some(nsStart - currentMinute)
                        }
                    case None => ()
                }

                QueryResult.CurrentClassView(currentSession, nextSession, countdown)
            case None =>
                QueryResult.CurrentClassView(None, None, None)
        }
    }

    // ---- 下一节课视图 ----
    private func buildNextClassView(dateStr: String, currentTime: String,
                                     semester: Semester,
                                     calendar: SemesterCalendar): QueryResult {
        buildCurrentClassView(dateStr, currentTime, semester, calendar)
    }

    // ---- 搜索 ----
    private func buildSearchResults(keyword: String, semester: Semester): QueryResult {
        let matches = ArrayList<CourseSession>()
        let fields = ArrayList<String>()

        let lowerKw = toLowerCase(keyword)
        for (s in semester.sessions) {
            if (toLowerCase(s.course.name).contains(lowerKw)) {
                matches.add(s)
            } else if (toLowerCase(s.course.teacher).contains(lowerKw)) {
                matches.add(s)
            } else if (toLowerCase(s.location).contains(lowerKw)) {
                matches.add(s)
            } else if (toLowerCase(s.course.code).contains(lowerKw)) {
                matches.add(s)
            }
        }

        QueryResult.SearchResults(keyword, matches, ArrayList.of("courseName", "teacher", "location", "courseCode"))
    }

    // ---- 元信息视图 ----
    private func buildMetaView(todayStr: String, semester: Semester,
                                calendar: SemesterCalendar): QueryResult {
        match (calendar.currentWeek(todayStr)) {
            case Some(week) =>
                let weekday = calendar.dateToWeekday(todayStr)
                let due = calendar.daysUntilEnd(todayStr)
                QueryResult.MetaView(
                    todayStr, week, weekday,
                    semester.totalWeeks,
                    due,
                    semester.sessionCount(),
                    semester.courseCount()
                )
            case None =>
                QueryResult.MetaView(todayStr, 0, Weekday.Sunday,
                    semester.totalWeeks, 0,
                    semester.sessionCount(), semester.courseCount())
        }
    }

    // ---- 辅助方法 ----

    private func filterSessionsByDate(week: Int64, weekday: Weekday,
                                       semester: Semester): ArrayList<CourseSession> {
        let result = ArrayList<CourseSession>()
        for (s in semester.sessions) {
            if (s.timeSlot.weekday == weekday && s.weekPattern.contains(week)) {
                result.add(s)
            }
        }
        // 按节次排序
        sortSessionsByPeriod(result)
        result
    }

    private func sortSessionsByPeriod(sessions: ArrayList<CourseSession>): Unit {
        // 简单冒泡排序
        let n = sessions.size
        if (n <= 1) { return }
        for (i in 0..(n - 1)) {
            for (j in 0..(n - i - 1)) {
                if (sessions[j].timeSlot.startPeriod > sessions[j + 1].timeSlot.startPeriod) {
                    let tmp = sessions[j]
                    sessions[j] = sessions[j + 1]
                    sessions[j + 1] = tmp
                }
            }
        }
    }

    private func getPeriodStartMinute(period: Int64, semester: Semester): Int64 {
        for (p in semester.periodTable) {
            if (p.periodNumber == period) {
                return parseTimeToMinutes(p.startTime)
            }
        }
        // 默认：第一节08:00开始
        8 * 60 + (period - 1) * 60
    }

    private func getPeriodEndMinute(period: Int64, semester: Semester): Int64 {
        for (p in semester.periodTable) {
            if (p.periodNumber == period) {
                return parseTimeToMinutes(p.endTime)
            }
        }
        // 默认：每节50分钟
        8 * 60 + period * 60
    }

    private func parseTimeToMinutes(time: String): Int64 {
        let parts = time.split(":")
        if (parts.size >= 2) {
            let h = Int64.tryParse(parts[0]) ?? 0
            let m = Int64.tryParse(parts[1]) ?? 0
            h * 60 + m
        } else {
            0
        }
    }

    private func addDays(dateStr: String, delta: Int64): String {
        // 简单日期加天数
        let parts = dateStr.split("-")
        if (parts.size < 3) {
            return dateStr
        }
        let year = Int64.tryParse(parts[0]) ?? 2025
        let month = Int64.tryParse(parts[1]) ?? 1
        let day = Int64.tryParse(parts[2]) ?? 1

        let monthDays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        var y = year
        var m = month
        var d = day + delta

        while (true) {
            let isLeap = (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
            var maxDay = monthDays[m - 1]
            if (m == 2 && isLeap) {
                maxDay = 29
            }
            if (d >= 1 && d <= maxDay) {
                break
            }
            if (d > maxDay) {
                d -= maxDay
                m += 1
                if (m > 12) {
                    m = 1
                    y += 1
                }
            } else if (d < 1) {
                m -= 1
                if (m < 1) {
                    m = 12
                    y -= 1
                }
                let isLeap2 = (y % 4 == 0 && y % 100 != 0) || (y % 400 == 0)
                var prevMax = monthDays[m - 1]
                if (m == 2 && isLeap2) {
                    prevMax = 29
                }
                d += prevMax
            }
        }

        let mStr = if (m < 10) { "0${m}" } else { "${m}" }
        let dStr = if (d < 10) { "0${d}" } else { "${d}" }
        "${y}-${mStr}-${dStr}"
    }

    private func toLowerCase(s: String): String {
        var result = ""
        for (c in s.runes()) {
            match (c) {
                case 'A' => result += "a"
                case 'B' => result += "b"
                case 'C' => result += "c"
                case 'D' => result += "d"
                case 'E' => result += "e"
                case 'F' => result += "f"
                case 'G' => result += "g"
                case 'H' => result += "h"
                case 'I' => result += "i"
                case 'J' => result += "j"
                case 'K' => result += "k"
                case 'L' => result += "l"
                case 'M' => result += "m"
                case 'N' => result += "n"
                case 'O' => result += "o"
                case 'P' => result += "p"
                case 'Q' => result += "q"
                case 'R' => result += "r"
                case 'S' => result += "s"
                case 'T' => result += "t"
                case 'U' => result += "u"
                case 'V' => result += "v"
                case 'W' => result += "w"
                case 'X' => result += "x"
                case 'Y' => result += "y"
                case 'Z' => result += "z"
                case _ => result += "${c}"
            }
        }
        result
    }
}
