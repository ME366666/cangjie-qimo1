package kb.calendar

import kb.domain.*
import std.convert.*

// ============================================================
// SemesterCalendar — 学期日历换算器 (纯计算, 不可变)
// ============================================================
public class SemesterCalendar {
    let semesterStartDate: String    // "2025-09-01"
    let weekStartDay: Weekday        // Sunday 或 Monday
    let totalWeeks: Int64

    // 缓存的解析结果
    let sy: Int64   // 学期起始年
    let sm: Int64   // 学期起始月
    let sd: Int64   // 学期起始日

    public init(semesterStartDate: String, weekStartDay: Weekday, totalWeeks: Int64) {
        this.semesterStartDate = semesterStartDate
        this.weekStartDay = weekStartDay
        this.totalWeeks = totalWeeks
        let (y, m, d) = parseDateParts(semesterStartDate)
        this.sy = y
        this.sm = m
        this.sd = d
    }

    // ============ 日期解析 ============

    private static func parseDateParts(dateStr: String): (Int64, Int64, Int64) {
        let parts = dateStr.trimEnd().split("-")
        if (parts.size >= 3) {
            let year = Int64.parse(parts[0].trimEnd())
            let month = Int64.parse(parts[1].trimEnd())
            let day = Int64.parse(parts[2].trimEnd())
            (year, month, day)
        } else {
            (2025, 1, 1)
        }
    }

    // ============ 日期 → 星期几 (Zeller公式) ============

    private static func computeWeekday(year: Int64, month: Int64, day: Int64): Weekday {
        var y = year
        var m = month
        if (m < 3) {
            m += 12
            y -= 1
        }
        let k = y % 100
        let j = y / 100
        let h = (day + (13 * (m + 1)) / 5 + k + k / 4 + j / 4 + 5 * j) % 7
        // h=0→周六, 1→周日, 2→周一, 3→周二, 4→周三, 5→周四, 6→周五
        match (h) {
            case 0 => Weekday.Saturday
            case 1 => Weekday.Sunday
            case 2 => Weekday.Monday
            case 3 => Weekday.Tuesday
            case 4 => Weekday.Wednesday
            case 5 => Weekday.Thursday
            case 6 => Weekday.Friday
            case _ => Weekday.Sunday
        }
    }

    // ============ 日期 → 从学期起点算起的天数 ============

    private static func daysFrom(year1: Int64, month1: Int64, day1: Int64,
                                  year2: Int64, month2: Int64, day2: Int64): Int64 {
        // 计算 date2 - date1 的天数
        absoluteDayNumber(year2, month2, day2) - absoluteDayNumber(year1, month1, day1)
    }

    private static func absoluteDayNumber(year: Int64, month: Int64, day: Int64): Int64 {
        var days = day
        // 月份累计
        let monthDays = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        for (i in 1..month) {
            days += monthDays[i - 1]
        }
        // 闰年2月修正
        if (month > 2 && isLeap(year)) {
            days += 1
        }
        // 年份累计 (从0年开始)
        let y = year
        days += y * 365
        days += y / 4
        days -= y / 100
        days += y / 400
        days
    }

    private static func isLeap(year: Int64): Bool {
        (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)
    }

    // ============ 公开 API ============

    // 日期 → (周次, 星期)
    public func dateToWeekAndWeekday(dateStr: String): ?(Int64, Weekday) {
        let (ty, tm, td) = parseDateParts(dateStr)
        let dayOffset = daysFrom(sy, sm, sd, ty, tm, td)
        if (dayOffset < 0) {
            return None
        }
        let weekday = computeWeekday(ty, tm, td)
        let startWeekday = computeWeekday(sy, sm, sd)

        // 学期第一天在本周中的位置 (相对周首日)
        let startIdx = weekdayIndex(startWeekday)
        let wsIdx = weekdayIndex(weekStartDay)
        let weekStartOffset = (startIdx - wsIdx + 7) % 7

        let adjustedDay = dayOffset + weekStartOffset
        let week = adjustedDay / 7 + 1

        if (week < 1 || week > totalWeeks) {
            return None
        }
        Some((week, weekday))
    }

    // 日期 → 周次
    public func dateToWeek(dateStr: String): ?Int64 {
        let (ty, tm, td) = parseDateParts(dateStr)
        let dayOffset = daysFrom(sy, sm, sd, ty, tm, td)
        if (dayOffset < 0) {
            return None
        }
        let startWeekday = computeWeekday(sy, sm, sd)
        let startIdx = weekdayIndex(startWeekday)
        let wsIdx = weekdayIndex(weekStartDay)
        let weekStartOffset = (startIdx - wsIdx + 7) % 7
        let adjustedDay = dayOffset + weekStartOffset
        let week = adjustedDay / 7 + 1
        if (week < 1 || week > totalWeeks) {
            return None
        }
        Some(week)
    }

    // 日期 → 星期
    public func dateToWeekday(dateStr: String): Weekday {
        let (y, m, d) = parseDateParts(dateStr)
        computeWeekday(y, m, d)
    }

    // (周次, 星期) → 日期字符串
    public func weekAndWeekdayToDate(week: Int64, weekday: Weekday): ?String {
        if (week < 1 || week > totalWeeks) {
            return None
        }
        let startWeekday = computeWeekday(sy, sm, sd)
        let startIdx = weekdayIndex(startWeekday)
        let wsIdx = weekdayIndex(weekStartDay)
        let weekStartOffset = (startIdx - wsIdx + 7) % 7

        let targetIdx = weekdayIndex(weekday)
        let dayOffset = (week - 1) * 7 + (targetIdx - wsIdx + 7) % 7 - weekStartOffset

        let targetAbs = absoluteDayNumber(sy, sm, sd) + dayOffset
        let (y, m, d) = fromAbsoluteDayNumber(targetAbs)
        Some(formatDate(y, m, d))
    }

    // 距离学期结束天数
    public func daysUntilEnd(todayStr: String): Int64 {
        let (ty, tm, td) = parseDateParts(todayStr)
        let todayOffset = daysFrom(sy, sm, sd, ty, tm, td)
        let endOffset = totalWeeks * 7
        endOffset - todayOffset
    }

    // 某日期是否在学期内
    public func isDateInSemester(dateStr: String): Bool {
        match (dateToWeek(dateStr)) {
            case Some(_) => true
            case None => false
        }
    }

    // 当前周次
    public func currentWeek(todayStr: String): ?Int64 {
        dateToWeek(todayStr)
    }

    public func getTotalWeeks(): Int64 {
        totalWeeks
    }

    // ============ 辅助方法 ============

    private func weekdayIndex(wd: Weekday): Int64 {
        wd.toIndex()
    }

    private static func formatDate(year: Int64, month: Int64, day: Int64): String {
        let mStr = if (month < 10) { "0${month}" } else { "${month}" }
        let dStr = if (day < 10) { "0${day}" } else { "${day}" }
        "${year}-${mStr}-${dStr}"
    }

    // 从绝对天数反算日期
    private static func fromAbsoluteDayNumber(abs: Int64): (Int64, Int64, Int64) {
        // 用二分法找年份
        var lo: Int64 = 0
        var hi: Int64 = 3000
        while (lo < hi) {
            let mid = (lo + hi + 1) / 2
            if (absoluteDayNumber(mid, 1, 1) <= abs) {
                lo = mid
            } else {
                hi = mid - 1
            }
        }
        let year = lo
        let yearStart = absoluteDayNumber(year, 1, 1)
        var remaining = abs - yearStart + 1  // 第几天 (1-based)

        let monthDays = if (isLeap(year)) {
            [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        } else {
            [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
        }

        var month: Int64 = 1
        for (i in 0..12) {
            let md = monthDays[i]
            if (remaining <= md) {
                month = i + 1
                break
            }
            remaining -= md
        }
        (year, month, remaining)
    }
}
